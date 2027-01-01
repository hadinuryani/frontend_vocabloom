import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../data/demo_vocabulary.dart';
import '../data/thematic_catalog.dart';
import '../models/part_of_speech.dart';
import '../models/vocabloom_models.dart';
import '../utils/local_srs_scheduler.dart';
import '../utils/local_state_store.dart';
import 'vocabloom_api_client.dart';

/// Offline-first application state & background sync controller.
///
/// All daily vocabulary browsing, study queues, SM-2 scheduling, flashcards,
/// quizzes, and garden mastery metrics execute instantaneously against local
/// device storage (`0 ms`). When authenticated and online, pending local
/// reviews sync in batches to PostgreSQL while Admin catalog updates delta-pull
/// back to the device in background.
class VocabloomController extends ChangeNotifier {
  VocabloomController({
    String baseUrl = defaultBaseUrl,
    http.Client? httpClient,
    LocalStateStore? store,
  }) : _api = VocabloomApiClient(baseUrl: baseUrl, httpClient: httpClient),
       _store = store ?? LocalStateStore.platform();

  static const String defaultBaseUrl = String.fromEnvironment(
    'VOCABLOOM_API_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );
  static const String _storageKey = 'vocabloom_local_progress_v1';
  static const String _catalogAssetPath = 'assets/vocab_2000.json';
  static const int _maxSyncBatchSize = 200;

  final VocabloomApiClient _api;
  final LocalStateStore _store;

  VocabUser? _user;
  GardenOverview? _garden;
  GardenOverview? _serverOverview;
  bool _isOfflineDemo = false;
  bool _isGuest = true;
  bool _busy = false;
  bool _isSyncing = false;
  bool _isDarkMode = false;
  bool _hasCompletedOnboarding = false;
  bool _hasCompletedNamePrompt = false;
  bool _catalogHydrated = false;
  bool _hasHydratedCloudProgress = false;
  bool _syncPendingIsFirstGuestMerge = false;
  String? _errorMessage;
  String? _lastCatalogSyncAt;
  int _serverCatalogTotal = 0;
  DateTime? _lastSyncedAt;
  Future<bool>? _activeSyncFuture;
  TreeLevelUpEvent? _pendingLevelUp;

  // Authoritative local catalog + SRS state on the device
  final List<VocabCard> _localCards = [];
  final Set<String> _bundledTerms = {};
  final Map<String, VocabCard> _deltaCatalogCards = {};
  final Set<String> _removedCatalogTerms = {};
  final List<PendingGuestReview> _pendingGuestReviews = [];
  final Map<String, ({int total, int correct})> _dailyStats = {};
  int _localReviewedToday = 0;
  int _localNewLearnedToday = 0;
  String _lastStudiedDate = '';

  String get baseUrl => _api.baseUrl;
  int get pendingGuestSyncCount => _pendingGuestReviews.length;
  int get localCatalogCount => _localCards.length;
  bool get isCloudConnected => !_isGuest && _api.token != null;

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  bool get isGuest => _isGuest;
  bool get isOfflineDemo => _isOfflineDemo;
  bool get isBusy => _busy;
  bool get isSyncing => _isSyncing;
  bool get isDarkMode => _isDarkMode;
  bool get shouldShowOnboarding =>
      !_hasCompletedOnboarding && _isGuest && _localReviewedToday == 0;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;

  String get displayFirstName {
    final trimmed = _user?.name.trim() ?? '';
    if (trimmed.isEmpty || trimmed == 'Tamu') return 'Learner';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  DateTime? get lastSyncedAt => _lastSyncedAt;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;
  String? get errorMessage => _errorMessage;
  VocabUser? get user => _user;
  GardenOverview? get garden => _garden;
  TreeLevelUpEvent? get pendingLevelUp => _pendingLevelUp;

  TreeLevelUpEvent? takePendingLevelUp() {
    final event = _pendingLevelUp;
    _pendingLevelUp = null;
    return event;
  }

  TreeGrowth get treeGrowth =>
      _garden?.treeGrowth ??
      const TreeGrowth(
        level: 1,
        maxLevel: 10,
        name: 'Tunas Awal',
        learnedCount: 0,
        totalCount: 0,
        masteryPercent: 0,
      );

  /// Synchronously prepares local storage so UI can render on frame 0 without
  /// network calls.
  void ensureReady({String direction = 'mixed'}) {
    if (_user != null) return;
    if (_restoreLocalState()) {
      _rollDailyCounterIfNeeded();
      _rebuildLocalOverview();
      notifyListeners();
      return;
    }
    startLocalPractice(direction: direction, asGuest: true);
  }

  /// Hydrates the full 2,000-word bundled offline asset asynchronously after
  /// initial frame render and kicks off a silent background sync.
  Future<void> bootstrapLocalFirst() async {
    ensureReady();
    await hydrateBundledCatalog();
    unawaited(syncNow(silent: true));
  }

  /// Loads `assets/vocab_2000.json` + thematic topic entries into local memory
  /// once per session while preserving every existing user SRS override.
  Future<void> hydrateBundledCatalog() async {
    if (_catalogHydrated) return;
    ensureReady();

    try {
      final raw = await rootBundle.loadString(_catalogAssetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;

      final existingByTerm = <String, VocabCard>{
        for (final c in _localCards) c.normalizedTerm: c,
      };
      final merged = <VocabCard>[];
      final seenTerms = <String>{};
      final bundledTerms = <String>{};

      var idx = 1;
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final seedCard = VocabCard.fromCatalogJson(item, fallbackId: idx++);
        final key = seedCard.normalizedTerm;
        if (key.isEmpty) continue;
        bundledTerms.add(key);
        if (_removedCatalogTerms.contains(key) || !seenTerms.add(key)) {
          continue;
        }
        final resolved = _mergeCatalogWithExisting(
          seedCard,
          existingByTerm[key],
        );
        merged.add(resolved);
      }

      // Include starter words, thematic topic words, and any Admin-added cards.
      for (final topicCard in _allThematicSeedCards()) {
        final key = topicCard.normalizedTerm;
        if (key.isEmpty) continue;
        bundledTerms.add(key);
        if (_removedCatalogTerms.contains(key) || !seenTerms.add(key)) {
          continue;
        }
        merged.add(_mergeCatalogWithExisting(topicCard, existingByTerm[key]));
      }

      for (final existing in _localCards) {
        final key = existing.normalizedTerm;
        if (key.isEmpty ||
            _removedCatalogTerms.contains(key) ||
            !seenTerms.add(key)) {
          continue;
        }
        merged.add(existing);
      }

      for (final adminCard in _deltaCatalogCards.values) {
        final key = adminCard.normalizedTerm;
        if (key.isEmpty || _removedCatalogTerms.contains(key)) continue;
        final existingIdx = merged.indexWhere((c) => c.normalizedTerm == key);
        if (existingIdx >= 0) {
          merged[existingIdx] = _mergeCatalogMetadata(
            base: merged[existingIdx],
            catalogUpdate: adminCard,
          );
        } else {
          merged.add(adminCard);
        }
      }

      for (final starterCard in DemoVocabularySeed.cards()) {
        if (starterCard.normalizedTerm.isNotEmpty) {
          bundledTerms.add(starterCard.normalizedTerm);
        }
      }

      _bundledTerms
        ..clear()
        ..addAll(bundledTerms);
      _deltaCatalogCards.removeWhere((term, _) => _bundledTerms.contains(term));

      _localCards
        ..clear()
        ..addAll(merged);
      _catalogHydrated = true;
      _rebuildLocalOverview();
      notifyListeners();
    } catch (_) {
      // Minimal widget tests without rootBundle asset manifest stay on DemoVocabularySeed.
    }
  }

  void toggleDarkMode([bool? value]) {
    _isDarkMode = value ?? !_isDarkMode;
    _persistLocalState();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void setBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    _api.baseUrl = trimmed.replaceAll(RegExp(r'/+$'), '');
    _persistLocalState();
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      final res = await _api.login(email: email, password: password);
      return await _completeAuthenticatedSession(res);
    } catch (_) {
      _errorMessage = 'Tidak dapat terhubung ke server Vocabloom';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String studyDirection = 'en_to_id',
  }) async {
    _setBusy(true);
    _errorMessage = null;
    try {
      final res = await _api.register(
        name: name,
        email: email,
        password: password,
        studyDirection: studyDirection,
      );
      return await _completeAuthenticatedSession(res);
    } catch (_) {
      _errorMessage = 'Gagal mendaftar. Pastikan server backend berjalan.';
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> _completeAuthenticatedSession(AuthResult res) async {
    if (!res.isSuccess) {
      _errorMessage = res.error;
      return false;
    }

    _api.token = res.token;
    _user = res.user;
    _isOfflineDemo = false;
    _isGuest = false;
    _hasCompletedOnboarding = true;
    _hasCompletedNamePrompt = true;
    _hasHydratedCloudProgress = false;
    if (_pendingGuestReviews.isNotEmpty) {
      _syncPendingIsFirstGuestMerge = true;
    }
    _persistLocalState();

    await syncNow(silent: true, includeServerCardsPull: true);
    return true;
  }

  void startLocalPractice({String direction = 'mixed', bool asGuest = true}) {
    _errorMessage = null;
    _pendingLevelUp = null;
    _api.token = null;
    _serverOverview = null;
    _isOfflineDemo = true;
    _isGuest = asGuest;
    _hasHydratedCloudProgress = false;
    _seedLocalDemo(direction, asGuest: asGuest);
    _persistLocalState();
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // Offline logout still succeeds cleanly on device.
    }
    _errorMessage = null;
    _pendingLevelUp = null;
    _api.token = null;
    _isOfflineDemo = true;
    _isGuest = true;
    _serverOverview = null;
    _hasHydratedCloudProgress = false;
    _syncPendingIsFirstGuestMerge = false;
    _lastSyncedAt = null;
    _user = VocabUser(
      id: 1,
      name: 'Tamu',
      email: '',
      studyDirection: _user?.studyDirection ?? 'en_to_id',
      dailyNewLimit: _user?.dailyNewLimit ?? 10,
      dailyReviewLimit: _user?.dailyReviewLimit ?? 50,
      currentStreak: _user?.currentStreak ?? 0,
      longestStreak: _user?.longestStreak ?? 0,
      quizPoints: 0,
    );
    _rebuildLocalOverview();
    _persistLocalState();
    notifyListeners();
  }

  Future<void> refreshAll() async {
    await syncNow(silent: true, includeServerCardsPull: true);
  }

  /// Synchronizes local progress and server catalog without blocking offline
  /// study or failing loudly during background refreshes.
  Future<bool> syncNow({
    bool silent = false,
    bool includeServerCardsPull = false,
  }) async {
    final inFlight = _activeSyncFuture;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _runSync(
      silent: silent,
      includeServerCardsPull: includeServerCardsPull,
    );
    _activeSyncFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_activeSyncFuture, future)) {
        _activeSyncFuture = null;
      }
    }
  }

  Future<bool> _runSync({
    required bool silent,
    required bool includeServerCardsPull,
  }) async {
    _isSyncing = true;
    if (!silent) {
      _errorMessage = null;
      notifyListeners();
    }

    var allOk = true;
    try {
      // 1. Push queued offline reviews BEFORE pulling remote summaries so
      // server streaks & counts stay accurate and consistent.
      if (isCloudConnected && _pendingGuestReviews.isNotEmpty) {
        final mode = _syncPendingIsFirstGuestMerge ? 'merge_new' : 'apply';
        while (_pendingGuestReviews.isNotEmpty) {
          final count = math.min(
            _maxSyncBatchSize,
            _pendingGuestReviews.length,
          );
          final chunk = _pendingGuestReviews.sublist(0, count);
          final res = await _api.syncReviewsBatch(chunk, mode: mode);
          if (res == null) {
            allOk = false;
            break;
          }
          _pendingGuestReviews.removeRange(0, count);
          final srvStreak = (res['current_streak'] as num?)?.toInt();
          final srvLongest = (res['longest_streak'] as num?)?.toInt();
          final srvPoints = (res['quiz_points'] as num?)?.toInt();
          if (_user != null &&
              (srvStreak != null || srvLongest != null || srvPoints != null)) {
            _user = _user!.copyWith(
              currentStreak: srvStreak ?? _user!.currentStreak,
              longestStreak: srvLongest ?? _user!.longestStreak,
              quizPoints: srvPoints != null
                  ? math.max(srvPoints, _user!.quizPoints)
                  : _user!.quizPoints,
            );
          }
        }
        if (_pendingGuestReviews.isEmpty) {
          _syncPendingIsFirstGuestMerge = false;
        }
        _persistLocalState();
      }

      // 2. Pull cloud account garden summary & restore remote card progress when
      // cleanly synced.
      var pulledServerCardsThisRun = false;
      if (isCloudConnected && _pendingGuestReviews.isEmpty) {
        try {
          final overview = await _api.fetchGarden();
          if (overview != null) {
            _serverOverview = overview;
            if (overview.user.id > 0 && overview.user.email.isNotEmpty) {
              _user = overview.user;
            }
          }
        } catch (_) {
          allOk = false;
        }

        if (includeServerCardsPull || !_hasHydratedCloudProgress) {
          try {
            final serverCards = await _api.fetchCards();
            if (serverCards.isNotEmpty) {
              _mergeServerCardsProgress(serverCards);
              _hasHydratedCloudProgress = true;
              pulledServerCardsThisRun = true;
              _lastCatalogSyncAt ??= DateTime.now().toUtc().toIso8601String();
              if (_serverCatalogTotal == 0) {
                _serverCatalogTotal = _localCards.length;
              }
            }
          } catch (_) {
            allOk = false;
          }
        }
      }

      // 3. Delta-pull new/edited Admin vocabulary from public catalog endpoint
      // whenever we didn't just pull full server cards in this cycle.
      if (!pulledServerCardsThisRun &&
          (!isCloudConnected || _pendingGuestReviews.isEmpty)) {
        try {
          var catalog = await _api.fetchCatalog(
            updatedSince: _lastCatalogSyncAt,
          );
          if (catalog != null) {
            if (catalog.isDelta &&
                _serverCatalogTotal > 0 &&
                catalog.totalCards < _serverCatalogTotal) {
              final fullSnapshot = await _api.fetchCatalog();
              if (fullSnapshot != null) {
                catalog = fullSnapshot;
                _reconcileDeletedServerTerms(fullSnapshot.cards);
              }
            }
            _applyCatalogDelta(catalog);
          }
        } catch (_) {
          // Catalog delta pull is purely opportunistic and never blocks study.
        }
      }

      if (allOk) {
        _lastSyncedAt = DateTime.now().toUtc();
      }
      _rebuildLocalOverview();
      _persistLocalState();
    } catch (_) {
      allOk = false;
      if (!silent) {
        _errorMessage = 'Sinkronisasi tertunda — progres aman di perangkat.';
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }

    return allOk;
  }

  Future<void> updateStudyPreferences({
    String? studyDirection,
    int? dailyNewLimit,
    int? dailyReviewLimit,
  }) async {
    if (_user == null) return;
    _user = _user!.copyWith(
      studyDirection: studyDirection,
      dailyNewLimit: dailyNewLimit,
      dailyReviewLimit: dailyReviewLimit,
    );
    _rebuildLocalOverview();
    _persistLocalState();
    notifyListeners();

    if (isCloudConnected) {
      unawaited(() async {
        try {
          final updated = await _api.updatePreferences(
            studyDirection: studyDirection,
            dailyNewLimit: dailyNewLimit,
            dailyReviewLimit: dailyReviewLimit,
          );
          if (updated != null) {
            _user = updated;
            _persistLocalState();
            notifyListeners();
          }
        } catch (_) {}
      }());
    }
  }

  Future<void> completeOnboarding({
    String? displayName,
    bool skipName = false,
  }) async {
    ensureReady();
    _hasCompletedOnboarding = true;
    await setDisplayName(displayName, skip: skipName);
  }

  Future<void> setDisplayName(String? rawName, {bool skip = false}) async {
    ensureReady();
    _hasCompletedNamePrompt = true;
    final trimmed = (rawName ?? '').trim();
    if (!skip && trimmed.isNotEmpty && _user != null) {
      _user = _user!.copyWith(name: trimmed);
      _rebuildLocalOverview();
    }
    _persistLocalState();
    notifyListeners();

    if (!skip && trimmed.isNotEmpty && isCloudConnected) {
      unawaited(() async {
        try {
          final updated = await _api.updatePreferences(name: trimmed);
          if (updated != null) {
            _user = updated;
            _persistLocalState();
            notifyListeners();
          }
        } catch (_) {}
      }());
    }
  }

  List<VocabCard> cardsByPartOfSpeech(String pos) {
    final target = pos.trim().toLowerCase();
    return [
      for (final c in _localCards)
        if (c.partOfSpeech.toLowerCase() == target) c,
    ];
  }

  /// Instant offline dictionary search across all locally hydrated cards
  /// (prioritizing exact & prefix matches first).
  List<VocabCard> searchLocalVocabulary(String query, {int limit = 40}) {
    ensureReady();
    final q = normalizeVocabularySearch(query);
    if (q.isEmpty) return const [];

    final exactMatches = <VocabCard>[];
    final prefixMatches = <VocabCard>[];
    final substringMatches = <VocabCard>[];

    for (final card in _localCards) {
      final en = card.englishTerm.toLowerCase();
      final id = normalizeVocabularySearch(card.indonesianMeaning);
      if (en == q || id == q) {
        exactMatches.add(card);
      } else if (en.startsWith(q) || id.startsWith(q)) {
        prefixMatches.add(card);
      } else if (en.contains(q) || id.contains(q)) {
        substringMatches.add(card);
      }
    }

    return [
      ...exactMatches,
      ...prefixMatches,
      ...substringMatches,
    ].take(limit).toList();
  }

  /// Normalizes common Indonesian colloquial spellings (e.g. "klengkeng" <-> "kelengkeng")
  /// so learners find words naturally regardless of spelling variant.
  static String normalizeVocabularySearch(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll('kelengkeng', 'lengkeng')
        .replaceAll('klengkeng', 'lengkeng')
        .replaceAll('apokat', 'alpukat')
        .replaceAll('nenas', 'nanas')
        .replaceAll('duren', 'durian');
  }

  /// Returns all locally available vocabulary cards at 0 ms.
  Future<List<VocabCard>> fetchAllQuizCards() async {
    ensureReady();
    return _cardsWithThematicFallback();
  }

  /// Returns cards for a thematic topic or part-of-speech at 0 ms from local
  /// storage (including synced Admin additions merged into `_localCards`).
  Future<List<VocabCard>> fetchCardsForTopic(
    String topicId, {
    String? partOfSpeechKey,
  }) async {
    ensureReady();
    final targetTopic = topicId.trim().toLowerCase();
    final targetPos = partOfSpeechKey?.trim().toLowerCase();

    if (targetPos != null && targetPos.isNotEmpty) {
      return cardsByPartOfSpeech(targetPos);
    }

    final merged = _cardsWithThematicFallback(topic: targetTopic);
    return merged
        .where((c) => (c.topic ?? '').toLowerCase() == targetTopic)
        .toList();
  }

  /// Generates multiple-choice quiz questions locally at 0 ms across all
  /// bundled + synced cards, zero network wait or bottleneck.
  Future<List<QuizQuestion>> fetchQuizQuestions({
    String? partOfSpeech,
    String? topic,
    String direction = 'en_to_id',
    int limit = 15,
  }) async {
    ensureReady();
    final pool = _cardsWithThematicFallback(topic: topic);
    return LocalSrsScheduler.buildQuizQuestions(
      pool,
      partOfSpeech: partOfSpeech,
      topic: topic,
      direction: direction,
      limit: limit,
    );
  }

  /// Builds today's prioritized SM-2 flashcard queue locally at 0 ms.
  Future<List<StudyQueueItem>> fetchStudyQueue({
    String? partOfSpeech,
    String? topic,
    String? direction,
    int limit = 20,
  }) async {
    ensureReady();
    final pool = _cardsWithThematicFallback(topic: topic);
    return LocalSrsScheduler.buildStudyQueue(
      pool,
      partOfSpeech: partOfSpeech,
      topic: topic,
      direction: direction ?? _user?.studyDirection ?? 'en_to_id',
      limit: limit,
    );
  }

  List<StudyQueueItem> buildCustomQueue(
    List<VocabCard> cards, {
    String? partOfSpeech,
    String? direction,
    int limit = 20,
  }) {
    return LocalSrsScheduler.buildStudyQueue(
      cards,
      partOfSpeech: partOfSpeech,
      direction: direction ?? _user?.studyDirection ?? 'en_to_id',
      limit: limit,
    );
  }

  /// Schedules SM-2 progression locally at `0 ms`, updates Garden & streak
  /// counters immediately, persists atomically to disk, and queues background
  /// sync when signed in to a cloud account.
  Future<String> submitReview({
    required int cardId,
    required int rating,
    String? direction,
    String? reviewMode,
    int durationMs = 0,
    String? partOfSpeech,
    String? topic,
    String? englishTerm,
    String? indonesianMeaning,
    String? phonetic,
  }) async {
    ensureReady();
    final now = DateTime.now().toUtc();
    final effectiveDirection =
        direction ??
        (_user?.studyDirection == 'id_to_en' ? 'id_to_en' : 'en_to_id');
    final effectiveMode = reviewMode ?? 'flip';

    var index = _localCards.indexWhere(
      (c) =>
          c.id == cardId ||
          (englishTerm != null &&
              englishTerm.trim().isNotEmpty &&
              c.normalizedTerm == englishTerm.trim().toLowerCase()),
    );

    if (index < 0 &&
        englishTerm != null &&
        englishTerm.trim().isNotEmpty &&
        indonesianMeaning != null &&
        indonesianMeaning.trim().isNotEmpty) {
      _localCards.add(
        VocabCard(
          id: cardId,
          englishTerm: englishTerm.trim(),
          indonesianMeaning: indonesianMeaning.trim(),
          phonetic: phonetic,
          partOfSpeech: partOfSpeech ?? 'noun',
          topic: topic,
        ),
      );
      index = _localCards.length - 1;
    }

    var newStage = 'sprout';
    var wasNewWord = false;
    String recordedTerm = englishTerm?.trim() ?? '';
    if (index >= 0) {
      final current = _localCards[index];
      wasNewWord = current.stage == 'seed';
      recordedTerm = current.englishTerm;
      final outcome = LocalSrsScheduler.scheduleCard(current, rating, now);
      _localCards[index] = outcome.card;
      newStage = outcome.effectiveStage;
    }

    if (recordedTerm.isNotEmpty) {
      _pendingGuestReviews.add(
        PendingGuestReview(
          englishTerm: recordedTerm,
          rating: rating,
          direction: effectiveDirection,
          reviewMode: effectiveMode,
          durationMs: math.max(0, durationMs),
          reviewedAt: now,
        ),
      );
    }

    final earnedPoints = LocalSrsScheduler.pointsForReview(
      rating: rating,
      reviewMode: effectiveMode,
    );
    if (earnedPoints > 0 && _user != null) {
      _user = _user!.copyWith(quizPoints: _user!.quizPoints + earnedPoints);
    }

    final previousLevel = _garden?.treeGrowth.level ?? 1;
    _rebuildLocalOverview(
      incrementReview: true,
      isCorrectReview: rating >= 3,
      wasNewWord: wasNewWord,
    );
    final nextTree = _garden?.treeGrowth;
    if (nextTree != null && nextTree.level > previousLevel) {
      _pendingLevelUp = TreeLevelUpEvent(
        fromLevel: _pendingLevelUp?.fromLevel ?? previousLevel,
        toLevel: nextTree.level,
        tree: nextTree,
      );
    }
    _persistLocalState();
    notifyListeners();

    if (isCloudConnected) {
      unawaited(Future.microtask(() => syncNow(silent: true)));
    }

    return newStage;
  }

  List<VocabCard> _cardsWithThematicFallback({String? topic}) {
    if (_catalogHydrated || topic == null || topic.trim().isEmpty) {
      if (_catalogHydrated) return List<VocabCard>.from(_localCards);
    }
    final existingTerms = <String>{
      for (final c in _localCards) c.normalizedTerm,
    };
    final result = List<VocabCard>.from(_localCards);
    final normalizedTopic = topic?.trim().toLowerCase();

    for (final section in ThematicCatalog.sections) {
      for (final t in section.topics) {
        if (normalizedTopic != null && t.id != normalizedTopic) continue;
        for (var i = 0; i < t.words.length; i++) {
          final w = t.words[i];
          final key = w.english.trim().toLowerCase();
          if (existingTerms.add(key)) {
            result.add(
              VocabCard(
                id: 10000 + t.id.hashCode.abs() % 50000 + i,
                englishTerm: w.english,
                indonesianMeaning: w.indonesian,
                phonetic: w.phonetic,
                partOfSpeech: w.partOfSpeech,
                topic: t.id,
              ),
            );
          }
        }
      }
    }
    return result;
  }

  Iterable<VocabCard> _allThematicSeedCards() sync* {
    var syntheticId = 200000;
    for (final section in ThematicCatalog.sections) {
      for (final t in section.topics) {
        for (final w in t.words) {
          yield VocabCard(
            id: syntheticId++,
            englishTerm: w.english,
            indonesianMeaning: w.indonesian,
            phonetic: w.phonetic,
            partOfSpeech: w.partOfSpeech,
            topic: t.id,
          );
        }
      }
    }
  }

  VocabCard _mergeCatalogWithExisting(VocabCard seed, VocabCard? existing) {
    if (existing == null) return seed;
    return seed.copyWith(
      topic: existing.topic ?? seed.topic,
      stage: existing.stage,
      easeFactor: existing.easeFactor,
      stability: existing.stability,
      intervalDays: existing.intervalDays,
      repetitions: existing.repetitions,
      lapses: existing.lapses,
      isLeech: existing.isLeech,
      dueAt: existing.dueAt,
      lastReviewedAt: existing.lastReviewedAt,
    );
  }

  VocabCard _mergeCatalogMetadata({
    required VocabCard base,
    required VocabCard catalogUpdate,
  }) {
    return base.copyWith(
      id: catalogUpdate.id > 0 ? catalogUpdate.id : base.id,
      englishTerm: catalogUpdate.englishTerm,
      indonesianMeaning: catalogUpdate.indonesianMeaning,
      phonetic: catalogUpdate.phonetic ?? base.phonetic,
      partOfSpeech: catalogUpdate.partOfSpeech,
      topic: catalogUpdate.topic ?? base.topic,
      updatedAt: catalogUpdate.updatedAt ?? base.updatedAt,
    );
  }

  void _applyCatalogDelta(CatalogSyncResult catalog) {
    for (final incoming in catalog.cards) {
      final key = incoming.normalizedTerm;
      if (key.isEmpty) continue;
      _removedCatalogTerms.remove(key);
      _deltaCatalogCards[key] = incoming;

      final existingIdx = _localCards.indexWhere(
        (c) => c.normalizedTerm == key,
      );
      if (existingIdx >= 0) {
        _localCards[existingIdx] = _mergeCatalogMetadata(
          base: _localCards[existingIdx],
          catalogUpdate: incoming,
        );
      } else {
        _localCards.add(incoming);
      }
    }

    if (catalog.serverTime.isNotEmpty) {
      _lastCatalogSyncAt = catalog.serverTime;
    }
    if (catalog.totalCards > 0) {
      _serverCatalogTotal = catalog.totalCards;
    }
  }

  void _reconcileDeletedServerTerms(List<VocabCard> serverSnapshot) {
    final activeTerms = <String>{
      for (final c in serverSnapshot) c.normalizedTerm,
    };
    _deltaCatalogCards.removeWhere((k, _) => !activeTerms.contains(k));
    for (final card in _localCards) {
      final key = card.normalizedTerm;
      if (!activeTerms.contains(key)) {
        _removedCatalogTerms.add(key);
      }
    }
    _localCards.removeWhere(
      (c) => _removedCatalogTerms.contains(c.normalizedTerm),
    );
  }

  void _mergeServerCardsProgress(List<VocabCard> serverCards) {
    for (final srv in serverCards) {
      final key = srv.normalizedTerm;
      if (key.isEmpty) continue;
      _removedCatalogTerms.remove(key);

      final existingIdx = _localCards.indexWhere(
        (c) => c.normalizedTerm == key || (c.id > 0 && c.id == srv.id),
      );
      if (existingIdx < 0) {
        _deltaCatalogCards[key] = srv;
        _localCards.add(srv);
        continue;
      }

      final local = _localCards[existingIdx];
      // Preserve strictly newer local offline study if timestamps conflict.
      final localNewer =
          local.lastReviewedAt != null &&
          (srv.lastReviewedAt == null ||
              local.lastReviewedAt!.isAfter(srv.lastReviewedAt!));

      final merged = local.copyWith(
        id: srv.id > 0 ? srv.id : local.id,
        englishTerm: srv.englishTerm,
        indonesianMeaning: srv.indonesianMeaning,
        phonetic: srv.phonetic ?? local.phonetic,
        partOfSpeech: srv.partOfSpeech,
        topic: srv.topic ?? local.topic,
        updatedAt: srv.updatedAt ?? local.updatedAt,
        stage: localNewer ? local.stage : srv.stage,
        easeFactor: localNewer ? local.easeFactor : srv.easeFactor,
        stability: localNewer ? local.stability : srv.stability,
        intervalDays: localNewer ? local.intervalDays : srv.intervalDays,
        repetitions: localNewer ? local.repetitions : srv.repetitions,
        lapses: localNewer ? local.lapses : srv.lapses,
        isLeech: localNewer ? local.isLeech : srv.isLeech,
        dueAt: localNewer ? local.dueAt : srv.dueAt,
        lastReviewedAt: localNewer ? local.lastReviewedAt : srv.lastReviewedAt,
      );
      _localCards[existingIdx] = merged;
      if (!_hasBundledTerm(key)) {
        _deltaCatalogCards[key] = merged;
      }
    }
  }

  bool _hasBundledTerm(String normalizedTerm) {
    if (_bundledTerms.contains(normalizedTerm)) {
      return true;
    }
    return DemoVocabularySeed.cards().any(
      (c) => c.normalizedTerm == normalizedTerm,
    );
  }

  /// Fetches leaderboard rankings from the backend when reachable and merges
  /// the learner's live local points so rank updates immediately offline or online.
  Future<LeaderboardResult> fetchLeaderboard() async {
    ensureReady();
    final currentUser = _user;
    final myPoints = currentUser?.quizPoints ?? 0;
    final myName =
        displayFirstName == 'Learner' &&
            (currentUser?.name.trim() == 'Tamu' ||
                (currentUser?.name.trim().isEmpty ?? true))
        ? 'Kamu (Tamu)'
        : (currentUser?.name.trim().isNotEmpty == true
              ? currentUser!.name.trim()
              : 'Kamu');
    final myStreak = currentUser?.currentStreak ?? 0;
    final myLongest = currentUser?.longestStreak ?? 0;

    LeaderboardResult? remote;
    try {
      remote = await _api.fetchLeaderboard();
    } catch (_) {
      remote = null;
    }

    final rawEntries = remote != null
        ? List<LeaderboardEntry>.from(remote.entries)
        : _offlineCommunityLeaderboardSeed();

    final hasMeOnServer =
        remote != null && rawEntries.any((entry) => entry.isMe);
    final merged = <LeaderboardEntry>[];

    for (final entry in rawEntries) {
      if (entry.isMe) {
        final effectivePoints = math.max(entry.quizPoints, myPoints);
        merged.add(entry.copyWith(quizPoints: effectivePoints, isMe: true));
      } else {
        merged.add(entry);
      }
    }

    if (!hasMeOnServer && currentUser != null) {
      merged.add(
        LeaderboardEntry(
          rank: 0,
          userId: currentUser.id,
          name: myName,
          quizPoints: myPoints,
          currentStreak: myStreak,
          longestStreak: myLongest,
          isMe: true,
        ),
      );
    }

    merged.sort((a, b) {
      final pointCmp = b.quizPoints.compareTo(a.quizPoints);
      if (pointCmp != 0) return pointCmp;
      final streakCmp = b.currentStreak.compareTo(a.currentStreak);
      if (streakCmp != 0) return streakCmp;
      if (a.isMe != b.isMe) return a.isMe ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    final ranked = <LeaderboardEntry>[];
    var myRank = 0;
    for (var i = 0; i < merged.length; i++) {
      final rank = i + 1;
      final entry = merged[i].copyWith(rank: rank);
      ranked.add(entry);
      if (entry.isMe) {
        myRank = rank;
      }
    }

    return LeaderboardResult(
      entries: ranked,
      myRank: myRank,
      myQuizPoints: myPoints,
      isFromServer: remote != null,
    );
  }

  List<LeaderboardEntry> _offlineCommunityLeaderboardSeed() {
    return const [
      LeaderboardEntry(
        rank: 1,
        userId: 101,
        name: 'Siti Rahma',
        quizPoints: 420,
        currentStreak: 12,
        longestStreak: 12,
        isMe: false,
      ),
      LeaderboardEntry(
        rank: 2,
        userId: 102,
        name: 'Budi Santoso',
        quizPoints: 310,
        currentStreak: 8,
        longestStreak: 8,
        isMe: false,
      ),
      LeaderboardEntry(
        rank: 3,
        userId: 103,
        name: 'Citra Dewi',
        quizPoints: 240,
        currentStreak: 6,
        longestStreak: 6,
        isMe: false,
      ),
      LeaderboardEntry(
        rank: 4,
        userId: 104,
        name: 'Rizky Pratama',
        quizPoints: 160,
        currentStreak: 5,
        longestStreak: 5,
        isMe: false,
      ),
      LeaderboardEntry(
        rank: 5,
        userId: 105,
        name: 'Nadia Putri',
        quizPoints: 90,
        currentStreak: 3,
        longestStreak: 3,
        isMe: false,
      ),
    ];
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  void _seedLocalDemo(String direction, {bool asGuest = true}) {
    _user = VocabUser(
      id: 1,
      name: asGuest ? 'Tamu' : 'Ahmad Learner',
      email: asGuest ? '' : 'demo@vocabloom.app',
      studyDirection: direction,
      dailyNewLimit: 10,
      dailyReviewLimit: 50,
      currentStreak: asGuest ? 0 : 4,
      longestStreak: asGuest ? 0 : 7,
    );

    _localCards
      ..clear()
      ..addAll(DemoVocabularySeed.cards());

    _dailyStats.clear();
    _hasCompletedOnboarding = !asGuest;
    _hasCompletedNamePrompt = !asGuest;
    _localReviewedToday = 0;
    _localNewLearnedToday = 0;
    _lastStudiedDate = '';
    _rebuildLocalOverview();
  }

  static String _dateKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  static String _weekdayShort(DateTime dt) {
    const names = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return names[(dt.weekday - 1).clamp(0, 6)];
  }

  void _rollDailyCounterIfNeeded() {
    final today = _dateKey(DateTime.now());
    if (_lastStudiedDate.isNotEmpty && _lastStudiedDate != today) {
      _localReviewedToday = 0;
      _localNewLearnedToday = 0;
    }
  }

  void _persistLocalState() {
    if (_user == null) return;
    try {
      final progressOverrides = <String, dynamic>{};
      for (final card in _localCards) {
        if (card.stage != 'seed' ||
            card.repetitions > 0 ||
            card.lapses > 0 ||
            card.intervalDays > 0) {
          progressOverrides[card.normalizedTerm] = card.toProgressJson();
        }
      }

      final payload = <String, dynamic>{
        'version': 3,
        'base_url': baseUrl,
        'auth_token': _isGuest ? null : _api.token,
        'is_guest': _isGuest,
        'is_dark_mode': _isDarkMode,
        'has_completed_onboarding': _hasCompletedOnboarding,
        'has_completed_name_prompt': _hasCompletedNamePrompt,
        'reviewed_today': _localReviewedToday,
        'new_learned_today': _localNewLearnedToday,
        'last_studied_date': _lastStudiedDate,
        'daily_stats': _dailyStats.map(
          (k, v) => MapEntry(k, {'total': v.total, 'correct': v.correct}),
        ),
        'last_catalog_sync_at': _lastCatalogSyncAt,
        'server_catalog_total': _serverCatalogTotal,
        'last_synced_at': _lastSyncedAt?.toUtc().toIso8601String(),
        'has_hydrated_cloud_progress': _hasHydratedCloudProgress,
        'sync_pending_is_first_guest_merge': _syncPendingIsFirstGuestMerge,
        'user': _user!.toJson(),
        // Keep starter cards compact when full 2k bundle isn't loaded yet, plus
        // Admin catalog deltas + user SRS overrides for instant restarts.
        'cards': !_catalogHydrated
            ? _localCards.map((c) => c.toJson()).toList()
            : const <dynamic>[],
        'progress_overrides': progressOverrides,
        'catalog_delta_cards': _deltaCatalogCards.values
            .map((c) => c.toJson())
            .toList(),
        'removed_terms': _removedCatalogTerms.toList(),
        'pending_guest_reviews': _pendingGuestReviews
            .map((r) => r.toJson())
            .toList(),
      };
      _store.write(_storageKey, jsonEncode(payload));
    } catch (_) {
      // Never block UI interactions if local storage fails.
    }
  }

  bool _restoreLocalState() {
    try {
      final raw = _store.read(_storageKey);
      if (raw == null || raw.trim().isEmpty) return false;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;

      final savedUser = decoded['user'];
      if (savedUser is! Map<String, dynamic>) return false;

      final savedToken = decoded['auth_token'] as String?;
      final savedIsGuest = (decoded['is_guest'] as bool?) ?? true;
      final hasCloudAuth =
          !savedIsGuest && savedToken != null && savedToken.trim().isNotEmpty;

      _api.token = hasCloudAuth ? savedToken : null;
      _isGuest = !hasCloudAuth;
      _isOfflineDemo = !hasCloudAuth;
      _hasHydratedCloudProgress =
          (decoded['has_hydrated_cloud_progress'] as bool?) ?? false;
      _syncPendingIsFirstGuestMerge =
          (decoded['sync_pending_is_first_guest_merge'] as bool?) ?? false;
      _lastCatalogSyncAt = decoded['last_catalog_sync_at'] as String?;
      _serverCatalogTotal =
          (decoded['server_catalog_total'] as num?)?.toInt() ?? 0;
      final rawSyncedAt = decoded['last_synced_at'] as String?;
      _lastSyncedAt = rawSyncedAt != null
          ? DateTime.tryParse(rawSyncedAt)?.toUtc()
          : null;

      _deltaCatalogCards.clear();
      final deltaRaw = decoded['catalog_delta_cards'];
      if (deltaRaw is List) {
        for (final item in deltaRaw.whereType<Map<String, dynamic>>()) {
          final card = VocabCard.fromJson(item);
          if (card.englishTerm.isNotEmpty) {
            _deltaCatalogCards[card.normalizedTerm] = card;
          }
        }
      }

      _removedCatalogTerms.clear();
      final removedRaw = decoded['removed_terms'];
      if (removedRaw is List) {
        for (final term in removedRaw.whereType<String>()) {
          if (term.isNotEmpty) _removedCatalogTerms.add(term);
        }
      }

      final progressMap = <String, Map<String, dynamic>>{};
      final rawProgress = decoded['progress_overrides'];
      if (rawProgress is Map<String, dynamic>) {
        rawProgress.forEach((k, v) {
          if (v is Map<String, dynamic>) progressMap[k] = v;
        });
      }

      final restoredCards = <VocabCard>[];
      final flatCards = decoded['cards'];
      if (flatCards is List && flatCards.isNotEmpty) {
        restoredCards.addAll(
          flatCards.whereType<Map<String, dynamic>>().map(VocabCard.fromJson),
        );
      } else if (decoded['cards_by_deck'] is Map<String, dynamic>) {
        final grouped = decoded['cards_by_deck'] as Map<String, dynamic>;
        for (final list in grouped.values) {
          if (list is List) {
            restoredCards.addAll(
              list.whereType<Map<String, dynamic>>().map(VocabCard.fromJson),
            );
          }
        }
      } else {
        restoredCards.addAll(DemoVocabularySeed.cards());
      }

      // Overlay saved delta cards + progress overrides cleanly on restored base
      final seen = <String>{};
      final resolved = <VocabCard>[];
      for (final card in restoredCards) {
        final key = card.normalizedTerm;
        if (key.isEmpty ||
            _removedCatalogTerms.contains(key) ||
            !seen.add(key)) {
          continue;
        }
        var next = card;
        final delta = _deltaCatalogCards[key];
        if (delta != null) {
          next = _mergeCatalogMetadata(base: next, catalogUpdate: delta);
        }
        final prog = progressMap[key];
        if (prog != null) {
          next = next.withProgressJson(prog);
        }
        resolved.add(next);
      }
      for (final delta in _deltaCatalogCards.values) {
        final key = delta.normalizedTerm;
        if (key.isEmpty ||
            _removedCatalogTerms.contains(key) ||
            !seen.add(key)) {
          continue;
        }
        var next = delta;
        final prog = progressMap[key];
        if (prog != null) {
          next = next.withProgressJson(prog);
        }
        resolved.add(next);
      }
      if (resolved.isEmpty) return false;

      _user = VocabUser.fromJson(savedUser);
      final savedBaseUrl = decoded['base_url'] as String?;
      if (savedBaseUrl != null && savedBaseUrl.trim().isNotEmpty) {
        _api.baseUrl = savedBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      }
      _isDarkMode = (decoded['is_dark_mode'] as bool?) ?? false;
      final restoredUserName = (savedUser['name'] as String?)?.trim() ?? '';
      _localReviewedToday = (decoded['reviewed_today'] as num?)?.toInt() ?? 0;
      _hasCompletedNamePrompt =
          (decoded['has_completed_name_prompt'] as bool?) ??
          (!_isGuest ||
              _localReviewedToday > 0 ||
              (restoredUserName.isNotEmpty && restoredUserName != 'Tamu'));
      _hasCompletedOnboarding =
          (decoded['has_completed_onboarding'] as bool?) ??
          (_hasCompletedNamePrompt ||
              !_isGuest ||
              _localReviewedToday > 0 ||
              (restoredUserName.isNotEmpty && restoredUserName != 'Tamu'));
      _localNewLearnedToday =
          (decoded['new_learned_today'] as num?)?.toInt() ?? 0;
      _lastStudiedDate = (decoded['last_studied_date'] as String?) ?? '';

      _dailyStats.clear();
      final rawStats = decoded['daily_stats'];
      if (rawStats is Map<String, dynamic>) {
        rawStats.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            final t = (v['total'] as num?)?.toInt() ?? 0;
            final c = (v['correct'] as num?)?.toInt() ?? 0;
            if (t > 0) _dailyStats[k] = (total: t, correct: c);
          }
        });
      }

      _localCards
        ..clear()
        ..addAll(resolved);

      _pendingGuestReviews.clear();
      final pendingRaw = decoded['pending_guest_reviews'];
      if (pendingRaw is List) {
        _pendingGuestReviews.addAll(
          pendingRaw
              .whereType<Map<String, dynamic>>()
              .map(PendingGuestReview.fromJson)
              .where((item) => item.englishTerm.isNotEmpty),
        );
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  void _rebuildLocalOverview({
    bool incrementReview = false,
    bool isCorrectReview = true,
    bool wasNewWord = false,
  }) {
    if (_user == null) return;
    final nowLocal = DateTime.now();
    final nowUtc = nowLocal.toUtc();

    if (incrementReview) {
      final today = _dateKey(nowLocal);
      if (_lastStudiedDate != today) {
        final yesterday = _dateKey(nowLocal.subtract(const Duration(days: 1)));
        final nextStreak =
            (_lastStudiedDate.isEmpty || _lastStudiedDate == yesterday)
            ? (_user!.currentStreak + 1)
            : 1;
        final nextLongest = nextStreak > _user!.longestStreak
            ? nextStreak
            : _user!.longestStreak;
        _user = _user!.copyWith(
          currentStreak: nextStreak,
          longestStreak: nextLongest,
        );
        _lastStudiedDate = today;
      }
      _localReviewedToday++;
      if (wasNewWord) {
        _localNewLearnedToday++;
      }

      final prev = _dailyStats[today] ?? (total: 0, correct: 0);
      _dailyStats[today] = (
        total: prev.total + 1,
        correct: prev.correct + (isCorrectReview ? 1 : 0),
      );
      if (_dailyStats.length > 14) {
        final oldestKeys = _dailyStats.keys.toList()..sort();
        for (var i = 0; i < oldestKeys.length - 14; i++) {
          _dailyStats.remove(oldestKeys[i]);
        }
      }
    }

    int seed = 0, sprout = 0, bud = 0, bloom = 0, wilted = 0, dueNow = 0;
    final posCounts = {for (final c in PartOfSpeechCatalog.all) c.key: 0};
    final posLearnedCounts = {
      for (final c in PartOfSpeechCatalog.all) c.key: 0,
    };

    for (final c in _localCards) {
      final stage = c.effectiveStageAt(nowUtc);
      if (c.stage != 'seed' && (c.dueAt == null || !c.dueAt!.isAfter(nowUtc))) {
        dueNow++;
      }
      final key = c.partOfSpeech.toLowerCase();
      if (posCounts.containsKey(key)) {
        posCounts[key] = (posCounts[key] ?? 0) + 1;
        if (stage != 'seed') {
          posLearnedCounts[key] = (posLearnedCounts[key] ?? 0) + 1;
        }
      }
      switch (stage) {
        case 'sprout':
          sprout++;
        case 'bud':
          bud++;
        case 'bloom':
          bloom++;
        case 'wilted':
          wilted++;
        default:
          seed++;
      }
    }

    final stageCounts = StageCounts(
      seed: seed,
      sprout: sprout,
      bud: bud,
      bloom: bloom,
      wilted: wilted,
      total: seed + sprout + bud + bloom + wilted,
    );

    final useServerStats =
        _serverOverview != null &&
        isCloudConnected &&
        _pendingGuestReviews.isEmpty;

    final todayKey = _dateKey(nowLocal);
    var totalAttempted = 0;
    var totalCorrect = 0;
    _dailyStats.forEach((_, stat) {
      totalAttempted += stat.total;
      totalCorrect += stat.correct;
    });
    final realLocalAccuracy = totalAttempted == 0
        ? 100
        : ((totalCorrect * 100) / totalAttempted).round().clamp(0, 100);

    final realWeekly = <DayActivity>[
      for (var offset = 6; offset >= 0; offset--)
        () {
          final day = nowLocal.subtract(Duration(days: offset));
          final key = _dateKey(day);
          final recorded = _dailyStats[key]?.total ?? 0;
          final count = key == todayKey
              ? math.max(recorded, _localReviewedToday)
              : recorded;
          return DayActivity(
            date: key,
            label: offset == 0 ? 'Hari Ini' : _weekdayShort(day),
            count: count,
          );
        }(),
    ];

    _garden = GardenOverview(
      user: _user!,
      counts: stageCounts,
      reviewedToday: useServerStats
          ? math.max(_serverOverview!.reviewedToday, _localReviewedToday)
          : _localReviewedToday,
      newLearnedToday: useServerStats
          ? math.max(_serverOverview!.newLearnedToday, _localNewLearnedToday)
          : _localNewLearnedToday,
      dueNowCount: dueNow,
      accuracyPercent: useServerStats
          ? _serverOverview!.accuracyPercent
          : realLocalAccuracy,
      studiedToday:
          (useServerStats && _serverOverview!.studiedToday) ||
          _localReviewedToday > 0,
      weeklyActivity:
          useServerStats && _serverOverview!.weeklyActivity.isNotEmpty
          ? _serverOverview!.weeklyActivity
          : realWeekly,
      leeches: [
        for (final c in _localCards)
          if (c.isLeech)
            LeechAlert(
              cardId: c.id,
              englishTerm: c.englishTerm,
              indonesianMeaning: c.indonesianMeaning,
              lapses: c.lapses,
            ),
      ],
      treeGrowth: TreeGrowth.fromCounts(stageCounts),
      partOfSpeechCounts: posCounts,
      partOfSpeechLearnedCounts: posLearnedCounts,
    );
  }
}
