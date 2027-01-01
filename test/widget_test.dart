import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_vocabloom/core/api/vocabloom_controller.dart';
import 'package:frontend_vocabloom/core/data/thematic_topics_basic_daily.dart';
import 'package:frontend_vocabloom/core/models/vocabloom_models.dart';
import 'package:frontend_vocabloom/core/theme/vocabloom_theme.dart';
import 'package:frontend_vocabloom/core/utils/local_srs_scheduler.dart';
import 'package:frontend_vocabloom/core/utils/local_state_store.dart';
import 'package:frontend_vocabloom/core/widgets/tactile_components.dart';
import 'package:frontend_vocabloom/core/widgets/vocabloom_brand.dart';
import 'package:frontend_vocabloom/features/pos/topic_vocabulary_screen.dart';
import 'package:frontend_vocabloom/features/quiz/quiz_mode_screen.dart';
import 'package:frontend_vocabloom/features/quiz/quiz_result_screen.dart';
import 'package:frontend_vocabloom/features/quiz/quiz_session_screen.dart';
import 'package:frontend_vocabloom/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Splash animates Vocabloom wordmark per-letter, then opens Home directly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        VocabloomApp(
          controller: VocabloomController(store: MemoryStateStore()),
        ),
      );

      // Exact per-letter animated wordmark artwork (9 letters + sprouting leaf)
      expect(find.byType(AnimatedVocabloomWordmark), findsOneWidget);

      // Mid-animation frame check
      await tester.pump(const Duration(milliseconds: 900));

      // Advance past the 2.65s splash timer -> lands on Onboarding for fresh install
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('onboarding_screen')), findsOneWidget);
      expect(find.byKey(const Key('onboarding_skip_btn')), findsOneWidget);

      // Tapping 'Lewati' opens Home directly
      await tester.tap(find.byKey(const Key('onboarding_skip_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Mulai Sesi Hafalan'), findsOneWidget);
      expect(find.text('Peta Pertumbuhan Memori'), findsOneWidget);
      expect(find.byKey(const Key('tree_avatar_trigger')), findsOneWidget);
    },
  );

  testWidgets(
    'Garden, Tree sheet, POS practice, Quiz, Profile, and Study work cleanly',
    (WidgetTester tester) async {
      final controller = VocabloomController(store: MemoryStateStore());
      controller.startLocalPractice(direction: 'mixed', asGuest: true);

      Future<void> advance() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));
      }

      for (final size in [const Size(390, 844), const Size(1280, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          VocabloomApp(
            controller: controller,
            skipSplash: true,
            skipOnboarding: true,
          ),
        );
        await advance();

        // Garden renders cleanly with circular auto-evolving Tree Avatar & animated theme toggle
        expect(find.text('Mulai Sesi Hafalan'), findsOneWidget);
        expect(find.byKey(const Key('tree_avatar_trigger')), findsOneWidget);
        expect(find.byKey(const Key('theme_toggle_btn')), findsOneWidget);

        // Toggle animated dark mode on & back off cleanly
        final beforeDark = controller.isDarkMode;
        await tester.tap(find.byKey(const Key('theme_toggle_btn')));
        await advance();
        expect(controller.isDarkMode, !beforeDark);
        await tester.tap(find.byKey(const Key('theme_toggle_btn')));
        await advance();
        expect(controller.isDarkMode, beforeDark);

        // Tap circular Tree Avatar beside greeting -> shows 10-level Tree Growth sheet
        await tester.tap(find.byKey(const Key('tree_avatar_trigger')));
        await advance();
        expect(find.text('Perkembangan Pohon (10 Level)'), findsOneWidget);
        expect(find.textContaining('Pohon Vocabloom Agung'), findsOneWidget);
        Navigator.of(tester.element(find.text('Perkembangan Pohon (10 Level)')))
            .pop();
        await advance();

        // Navigate to Kelas Kata tab -> verify thematic 4-tier grid, open Nama Buah topic, & drill Flashcard
        await tester.tap(find.text('Kelas Kata'));
        await advance();
        expect(find.text('Kelas Kata & Topik'), findsOneWidget);
        expect(find.text('BASIC VOCABULARY'), findsOneWidget);
        expect(find.text('DAILY VOCABULARY'), findsOneWidget);

        await tester.tap(find.byKey(const Key('topic_tile_fruits')));
        await advance();
        expect(find.byKey(const Key('topic_flashcard_btn')), findsOneWidget);
        expect(find.byKey(const Key('topic_autoplay_btn')), findsOneWidget);
        expect(find.text('1.'), findsOneWidget);
        expect(find.text('2.'), findsOneWidget);
        expect(find.text('apple'), findsOneWidget);
        expect(find.text('apel'), findsOneWidget);

        // Run Auto Play with default pause -> advances cleanly & shows thumb-zone Stop bar
        await tester.tap(find.byKey(const Key('topic_autoplay_btn')));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('Berhenti'), findsOneWidget);
        expect(find.textContaining('Memutar 1/'), findsOneWidget);
        expect(
          find.byKey(const Key('topic_autoplay_stop_bar_btn')),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 1400));
        expect(find.textContaining('Memutar 2/'), findsOneWidget);
        await tester.tap(find.byKey(const Key('topic_autoplay_stop_bar_btn')));
        await advance();
        expect(find.text('Auto Play'), findsOneWidget);
        await tester.tap(find.byKey(const Key('topic_flashcard_btn')));
        await advance();
        expect(find.byKey(const Key('direction_opt_en_to_id')), findsOneWidget);
        await tester.tap(find.byKey(const Key('direction_opt_en_to_id')));
        await advance();
        expect(find.text('INGGRIS → INDONESIA'), findsOneWidget);
        expect(find.text('apple'), findsAtLeastNWidgets(1));

        // Verify top live score (Hafal / Belum Hafal), 3 bottom controls, flip & Undo
        expect(find.text('Hafal: 0'), findsOneWidget);
        expect(find.text('Belum Hafal: 0'), findsOneWidget);
        expect(find.text('Belum Hafal'), findsOneWidget);
        expect(find.byKey(const Key('flashcard_play_btn')), findsOneWidget);
        expect(find.text('Hafal'), findsOneWidget);

        // Tap & long-press audio speaker button cleanly
        await tester.tap(find.byKey(const Key('flashcard_play_btn')));
        await advance();
        await tester.longPress(find.byKey(const Key('flashcard_play_btn')));
        await advance();

        // Tap card to flip -> shows pure meaning side ('ARTI')
        await tester.tap(find.text('Ketuk kartu untuk melihat arti'));
        await advance();
        expect(find.text('ARTI'), findsOneWidget);

        // Tap Belum Hafal -> Belum Hafal becomes 1 & thumb-zone Undo pill appears
        await tester.tap(find.text('Belum Hafal'));
        await advance();
        expect(find.text('Belum Hafal: 1'), findsOneWidget);
        expect(find.text('Ditandai Belum Hafal'), findsOneWidget);

        // Tap Hafal -> Hafal becomes 1
        await tester.tap(find.text('Hafal'));
        await advance();
        expect(find.text('Hafal: 1'), findsOneWidget);
        expect(find.text('Ditandai Hafal'), findsOneWidget);

        // Tap thumb-zone Undo -> reverts Hafal back to 0
        await tester.tap(find.byKey(const Key('flashcard_undo_btn')));
        await advance();
        expect(find.text('Hafal: 0'), findsOneWidget);

        // Mid-session close prompts calm confirmation (with Belum Hafal=1 already answered)
        await tester.tap(find.byTooltip('Keluar'));
        await advance();
        expect(find.text('Akhiri sesi sekarang?'), findsOneWidget);
        await tester.tap(find.text('Lanjutkan'));
        await advance();
        await tester.tap(find.byTooltip('Keluar'));
        await advance();
        await tester.tap(find.text('Keluar'));
        await advance();
        await tester.tap(find.byTooltip('Kembali'));
        await advance();

        // Navigate to Kuis tab (Flashcard & Pilihan Ganda mode selection per category)
        await tester.tap(find.text('Kuis'));
        await advance();
        expect(find.text('Kuis & Latihan'), findsOneWidget);
        expect(find.text('Semua Kosakata'), findsOneWidget);

        // Tap Verb -> shows all 4 active modes: Flashcard, Pilihan Ganda, Dengan Suara, Isian
        await tester.tap(find.text('Verb'));
        await advance();
        expect(find.text('Pilih Mode Latihan'), findsOneWidget);
        expect(find.byKey(const Key('quiz_mode_flashcard')), findsOneWidget);
        expect(
          find.byKey(const Key('quiz_mode_multiple_choice')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('quiz_mode_audio')), findsOneWidget);
        expect(find.byKey(const Key('quiz_mode_typing')), findsOneWidget);
        expect(find.text('Segera Hadir'), findsNothing);

        // Test Dengan Suara (Audio Quiz) -> pick question count in sheet, then shows speaker replay button
        await tester.tap(find.byKey(const Key('quiz_mode_audio')));
        await advance();
        await tester.tap(find.byKey(const Key('session_start_audio_btn')));
        await advance();
        expect(find.byKey(const Key('quiz_audio_replay_btn')), findsOneWidget);
        expect(find.textContaining('DENGARKAN & PILIH ARTI'), findsOneWidget);
        await tester.tap(find.byTooltip('Keluar Kuis'));
        await advance();

        // Test Isian (Typing Quiz) -> opens direction picker then typing box
        await tester.ensureVisible(find.byKey(const Key('quiz_mode_typing')));
        await advance();
        await tester.tap(find.byKey(const Key('quiz_mode_typing')));
        await advance();
        await tester.tap(find.byKey(const Key('direction_opt_en_to_id')));
        await advance();
        expect(find.byKey(const Key('quiz_typing_input')), findsOneWidget);
        expect(find.byKey(const Key('quiz_typing_submit')), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('quiz_typing_input')),
          'menguji jawaban',
        );
        await tester.tap(find.byKey(const Key('quiz_typing_submit')));
        await advance();
        expect(find.textContaining('Jawaban benar:'), findsOneWidget);
        await tester.tap(find.byTooltip('Keluar Kuis'));
        await advance();
        if (find.text('Keluar').evaluate().isNotEmpty) {
          await tester.tap(find.text('Keluar'));
          await advance();
        }

        // Launch Verb Flashcard from Kuis mode picker
        await tester.ensureVisible(
          find.byKey(const Key('quiz_mode_flashcard')),
        );
        await advance();
        await tester.tap(find.byKey(const Key('quiz_mode_flashcard')));
        await advance();
        expect(find.byKey(const Key('direction_opt_en_to_id')), findsOneWidget);
        await tester.tap(find.byKey(const Key('direction_opt_en_to_id')));
        await advance();
        expect(find.textContaining('VERB'), findsOneWidget);
        await tester.tap(find.byTooltip('Keluar'));
        await advance();
        await tester.ensureVisible(find.byTooltip('Kembali'));
        await advance();
        await tester.tap(find.byTooltip('Kembali'));
        await advance();

        // Launch Idiom quiz (2 questions) via Idiom -> Pilihan Ganda -> 1-tap direction popup
        await tester.ensureVisible(find.text('Idiom'));
        await tester.tap(find.text('Idiom'));
        await advance();
        await tester.tap(find.byKey(const Key('quiz_mode_multiple_choice')));
        await advance();
        expect(find.byKey(const Key('direction_opt_en_to_id')), findsOneWidget);
        await tester.tap(find.byKey(const Key('direction_opt_en_to_id')));
        await advance();
        expect(find.text('Benar: 0'), findsOneWidget);
        expect(find.text('Salah: 0'), findsOneWidget);
        expect(find.byKey(const Key('quiz_option_A')), findsOneWidget);
        expect(find.byKey(const Key('quiz_option_D')), findsOneWidget);

        // Complete all questions in the quiz (handles both 14 starter cards and 2,000-word catalog)
        for (var q = 0; q < 20; q++) {
          if (find.text('Kuis Selesai!').evaluate().isNotEmpty) break;
          await tester.tap(find.byKey(const Key('quiz_option_A')));
          await advance();
          if (find
              .byKey(const Key('tree_level_up_continue_btn'))
              .evaluate()
              .isNotEmpty) {
            await tester.tap(
              find.byKey(const Key('tree_level_up_continue_btn')),
            );
            await advance();
          }
          await tester.tap(find.byKey(const Key('quiz_next_btn')));
          await advance();
        }

        expect(find.text('Kuis Selesai!'), findsOneWidget);
        expect(find.text('Pembahasan Jawaban Benar'), findsOneWidget);
        expect(find.textContaining('Jawaban benar:'), findsAtLeastNWidgets(2));

        // Finish quiz and return from mode picker back to Kuis hub
        await tester.tap(find.text('Selesai'));
        await advance();
        await tester.tap(find.byTooltip('Kembali'));
        await advance();

        // Navigate to Profile tab -> verify circular Tree Avatar, Level progress bar & Auth Sheet
        await tester.tap(find.text('Profil'));
        await advance();
        expect(find.byKey(const Key('profile_tree_avatar')), findsOneWidget);
        expect(
          find.byKey(const Key('profile_level_progress_bar')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('profile_level_percent')), findsOneWidget);
        expect(find.text('Sinkronisasi Akun'), findsNothing);
        expect(find.text('Server Backend'), findsNothing);
        expect(
          find.byKey(const Key('profile_account_sync_tile')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const Key('profile_account_sync_tile')),
        );
        await advance();
        await tester.tap(find.byKey(const Key('profile_account_sync_tile')));
        await advance();
        expect(find.text('Masuk ke Vocabloom'), findsOneWidget);
        Navigator.of(tester.element(find.text('Masuk ke Vocabloom'))).pop();
        await advance();

        // Return to Beranda cleanly
        await tester.tap(find.text('Kebun'));
        await advance();
      }

      tester.view.resetPhysicalSize();
    },
  );

  test('Auto-save restores theme, study prefs, and review progress across restarts', () async {
    final sharedStore = MemoryStateStore();

    final firstSession = VocabloomController(store: sharedStore);
    firstSession.ensureReady();
    final initialReviewed = firstSession.garden!.reviewedToday;

    firstSession.toggleDarkMode(true);
    await firstSession.updateStudyPreferences(
      studyDirection: 'id_to_en',
      dailyNewLimit: 20,
    );
    await firstSession.submitReview(
      cardId: 201,
      rating: 3,
      direction: 'en_to_id',
      reviewMode: 'flip',
      durationMs: 1200,
    );

    // Simulate full app restart using a brand new controller on the same store
    final restoredSession = VocabloomController(store: sharedStore);
    restoredSession.ensureReady();

    expect(restoredSession.isDarkMode, isTrue);
    expect(restoredSession.user!.studyDirection, 'id_to_en');
    expect(restoredSession.user!.dailyNewLimit, 20);
    expect(restoredSession.garden!.reviewedToday, initialReviewed + 1);
    final verbs = restoredSession.cardsByPartOfSpeech('verb');
    final mitigate = verbs.firstWhere((c) => c.id == 201);
    expect(mitigate.stage, 'sprout');
    expect(mitigate.intervalDays, 1);
  });

  test('Tree Growth automatically levels up from Lv.3 to Lv.10 as words are memorized', () async {
    final controller = VocabloomController(store: MemoryStateStore());
    controller.ensureReady();

    // Initially 3 of 14 cards learned (21%) -> Level 3 Tunas Muda
    expect(controller.treeGrowth.level, 3);
    expect(controller.treeGrowth.maxLevel, 10);
    expect(controller.treeGrowth.name, 'Tunas Muda');

    // Memorize remaining cards -> reaches >= 90% -> automatically evolves to Level 10 Pohon Vocabloom Agung
    final allCards = await controller.fetchAllQuizCards();
    for (final c in allCards) {
      await controller.submitReview(
        cardId: c.id,
        rating: 3,
        direction: 'en_to_id',
        reviewMode: 'flip',
        durationMs: 900,
      );
    }

    expect(controller.treeGrowth.masteryPercent, 100);
    expect(controller.treeGrowth.level, 10);
    expect(controller.treeGrowth.name, 'Pohon Vocabloom Agung');
  });

  test(
    'VocabCard preserves topic field and filters study queue by topic',
    () async {
      final controller = VocabloomController(store: MemoryStateStore());
      controller.ensureReady();

      final parsed = VocabCard.fromJson(const {
        'id': 901,
        'english_term': 'mango',
        'indonesian_meaning': 'mangga',
        'phonetic': '/ˈmæŋɡoʊ/',
        'part_of_speech': 'noun',
        'topic': 'fruits',
        'stage': 'sprout',
        'interval_days': 1,
      });
      expect(parsed.topic, 'fruits');
      expect(parsed.toJson()['topic'], 'fruits');

      final customQueue = controller.buildCustomQueue([parsed]);
      expect(customQueue.length, 1);
      expect(customQueue.first.card.topic, 'fruits');

      final fruitCards = await controller.fetchCardsForTopic('fruits');
      expect(fruitCards, isNotEmpty);
    },
  );

  test('Local-first submitReview updates SM-2 at 0ms when server fails and syncs batch on reconnect', () async {
    var serverOnline = false;
    var syncCalls = 0;
    String? syncMode;
    List<dynamic> syncedReviews = const [];

    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/login')) {
        return http.Response(
          jsonEncode({
            'token': 'offline-first-token',
            'user': {
              'id': 2,
              'name': 'Demo',
              'email': 'demo@vocabloom.app',
              'study_direction': 'mixed',
              'daily_new_limit': 10,
              'daily_review_limit': 50,
              'current_streak': 4,
              'longest_streak': 7,
            },
          }),
          200,
        );
      }
      if (path.endsWith('/study/sync')) {
        syncCalls++;
        if (!serverOnline) {
          return http.Response('{"message":"busy"}', 503);
        }
        final decoded = jsonDecode(request.body) as Map<String, dynamic>;
        syncMode = decoded['mode'] as String?;
        syncedReviews = (decoded['reviews'] as List<dynamic>?) ?? const [];
        return http.Response(
          jsonEncode({
            'synced_count': syncedReviews.length,
            'skipped_count': 0,
            'current_streak': 5,
            'longest_streak': 7,
          }),
          200,
        );
      }
      if (path.endsWith('/garden')) {
        return http.Response(
          jsonEncode({
            'user': {
              'id': 2,
              'name': 'Demo',
              'email': 'demo@vocabloom.app',
              'study_direction': 'mixed',
              'daily_new_limit': 10,
              'daily_review_limit': 50,
              'current_streak': 5,
              'longest_streak': 7,
            },
            'counts': {
              'seed': 0,
              'sprout': 1,
              'bud': 0,
              'bloom': 0,
              'wilted': 0,
              'total': 1,
            },
            'today': {
              'reviewed_today': 1,
              'new_learned_today': 1,
              'due_now_count': 1,
              'accuracy_percent': 100,
            },
            'streak': {
              'current_streak': 5,
              'longest_streak': 7,
              'studied_today': true,
            },
            'weekly_activity': [
              {'date': '2026-12-25', 'label': 'Hari Ini', 'count': 1},
            ],
          }),
          200,
        );
      }
      if (path.endsWith('/cards')) {
        return http.Response(
          jsonEncode({
            'cards': [
              {
                'id': 42,
                'english_term': 'mitigate',
                'indonesian_meaning': 'meredakan',
                'part_of_speech': 'verb',
                'stage': 'seed',
                'interval_days': 0,
              },
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final controller = VocabloomController(
      baseUrl: 'http://localhost:8000/api/v1',
      httpClient: mockHttp,
      store: MemoryStateStore(),
    );

    final loggedIn = await controller.login(
      email: 'demo@vocabloom.app',
      password: 'password',
    );
    expect(loggedIn, isTrue);

    // Even when server returns 503 during high traffic, submitReview completes locally at 0ms
    final stage = await controller.submitReview(
      cardId: 42,
      rating: 3,
      direction: 'en_to_id',
      reviewMode: 'flip',
      durationMs: 1100,
    );
    await Future<void>.delayed(Duration.zero);

    expect(stage, 'sprout');
    expect(controller.pendingGuestSyncCount, 1);
    expect(controller.garden!.counts.sprout, 1);
    expect(controller.garden!.partOfSpeechLearnedCounts['verb'], 1);

    // Once connection / server recovers, batch sync pushes pending local reviews with mode=apply
    serverOnline = true;
    final syncedOk = await controller.syncNow();
    expect(syncedOk, isTrue);
    expect(syncCalls, greaterThanOrEqualTo(1));
    expect(syncMode, 'apply');
    expect(syncedReviews.length, 1);
    expect(controller.pendingGuestSyncCount, 0);
    expect(controller.user!.currentStreak, 5);
  });

  test('Local-first fetchQuizQuestions generates MCQ locally with zero network dependency', () async {
    var quizCalls = 0;
    final mockHttp = MockClient((request) async {
      if (request.url.path.endsWith('/quiz/questions')) {
        quizCalls++;
      }
      return http.Response('{}', 503);
    });

    final controller = VocabloomController(
      baseUrl: 'http://localhost:8000/api/v1',
      httpClient: mockHttp,
      store: MemoryStateStore(),
    )..ensureReady();

    final questions = await controller.fetchQuizQuestions(
      partOfSpeech: 'verb',
      direction: 'en_to_id',
    );

    expect(quizCalls, 0);
    expect(questions, isNotEmpty);
    for (final q in questions) {
      expect(q.card.partOfSpeech, 'verb');
      expect(q.options.length, 4);
      expect(q.options[q.correctIndex], q.correctAnswer);
    }
  });

  test('Guest offline reviews persist and sync cleanly on login before garden refresh', () async {
    final sharedStore = MemoryStateStore();
    final guest = VocabloomController(store: sharedStore);
    guest.ensureReady();

    await guest.submitReview(
      cardId: 201,
      englishTerm: 'mitigate',
      rating: 3,
      direction: 'en_to_id',
      reviewMode: 'flip',
      durationMs: 900,
    );
    await guest.submitReview(
      cardId: -1,
      englishTerm: 'apple',
      rating: 3,
      direction: 'en_to_id',
      reviewMode: 'flip',
      durationMs: 800,
    );
    expect(guest.pendingGuestSyncCount, 2);

    final callOrder = <String>[];
    List<dynamic> syncedPayload = const [];
    final mockHttp = MockClient((request) async {
      final path = request.url.path;
      callOrder.add(path);
      if (path.endsWith('/login')) {
        return http.Response(
          jsonEncode({
            'token': 'synced-token',
            'user': {
              'id': 8,
              'name': 'Learner',
              'email': 'demo@vocabloom.app',
              'study_direction': 'mixed',
              'daily_new_limit': 10,
              'daily_review_limit': 50,
              'current_streak': 1,
              'longest_streak': 1,
            },
          }),
          200,
        );
      }
      if (path.endsWith('/study/sync')) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        syncedPayload = (body['reviews'] as List<dynamic>?) ?? const [];
        return http.Response(
          jsonEncode({
            'synced_count': 2,
            'skipped_count': 0,
            'current_streak': 1,
            'longest_streak': 1,
          }),
          200,
        );
      }
      if (path.endsWith('/garden')) {
        return http.Response(
          jsonEncode({
            'user': {
              'id': 8,
              'name': 'Learner',
              'email': 'demo@vocabloom.app',
              'study_direction': 'mixed',
              'daily_new_limit': 10,
              'daily_review_limit': 50,
              'current_streak': 1,
              'longest_streak': 1,
            },
            'counts': {
              'seed': 1998,
              'sprout': 2,
              'bud': 0,
              'bloom': 0,
              'wilted': 0,
              'total': 2000,
            },
            'today': {
              'reviewed_today': 2,
              'new_learned_today': 2,
              'due_now_count': 0,
              'accuracy_percent': 100,
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final restored = VocabloomController(
      baseUrl: 'http://localhost:8000/api/v1',
      httpClient: mockHttp,
      store: sharedStore,
    );
    restored.ensureReady();
    expect(restored.pendingGuestSyncCount, 2);

    final ok = await restored.login(
      email: 'demo@vocabloom.app',
      password: 'password',
    );
    expect(ok, isTrue);
    expect(restored.pendingGuestSyncCount, 0);
    expect(syncedPayload.length, 2);
    expect(callOrder.first, '/api/v1/login');
    expect(
      callOrder.indexOf('/api/v1/study/sync'),
      lessThan(callOrder.indexOf('/api/v1/garden')),
    );
  });

  testWidgets(
    'TopicVocabularyScreen displays extra Admin-added topic words alongside curated items',
    (WidgetTester tester) async {
      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/login')) {
          return http.Response(
            jsonEncode({
              'token': 'topic-token',
              'user': {
                'id': 4,
                'name': 'TopicTester',
                'email': 'demo@vocabloom.app',
                'study_direction': 'en_to_id',
                'daily_new_limit': 10,
                'daily_review_limit': 50,
                'current_streak': 1,
                'longest_streak': 1,
              },
            }),
            200,
          );
        }
        if (path.endsWith('/garden')) {
          return http.Response(
            jsonEncode({
              'counts': {'total': 2001},
            }),
            200,
          );
        }
        if (path.endsWith('/cards')) {
          return http.Response(
            jsonEncode({
              'cards': [
                {
                  'id': 1,
                  'english_term': 'apple',
                  'indonesian_meaning': 'apel',
                  'part_of_speech': 'noun',
                  'topic': 'fruits',
                  'stage': 'bud',
                  'interval_days': 3,
                },
                {
                  'id': 2001,
                  'english_term': 'dragonfruit',
                  'indonesian_meaning': 'buah naga',
                  'part_of_speech': 'noun',
                  'topic': 'fruits',
                  'stage': 'seed',
                  'interval_days': 0,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final controller = VocabloomController(
        baseUrl: 'http://localhost:8000/api/v1',
        httpClient: mockHttp,
        store: MemoryStateStore(),
      );
      await controller.login(email: 'demo@vocabloom.app', password: 'password');

      final fruitsTopic = basicVocabularyTopics.firstWhere(
        (t) => t.id == 'fruits',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: TopicVocabularyScreen(
            controller: controller,
            topic: fruitsTopic,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('apple'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('dragonfruit'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('dragonfruit'), findsOneWidget);
      expect(find.text('buah naga'), findsOneWidget);
    },
  );

  test('Delta catalog sync pulls Admin card updates while preserving local user SRS progress', () async {
    var calls = 0;
    final mockHttp = MockClient((request) async {
      if (request.url.path.endsWith('/catalog')) {
        calls++;
        if (calls == 1) {
          return http.Response(
            jsonEncode({
              'cards': [
                {
                  'id': 2005,
                  'english_term': 'pomegranate',
                  'indonesian_meaning': 'delima',
                  'part_of_speech': 'noun',
                  'topic': 'fruits',
                },
              ],
              'server_time': '2026-12-25T10:00:00Z',
              'total_cards': 2001,
              'is_delta': false,
            }),
            200,
          );
        }
        expect(
          request.url.queryParameters['updated_since'],
          '2026-12-25T10:00:00Z',
        );
        return http.Response(
          jsonEncode({
            'cards': [
              {
                'id': 201,
                'english_term': 'mitigate',
                'indonesian_meaning': 'mengurangi risiko, meredakan',
                'part_of_speech': 'verb',
              },
            ],
            'server_time': '2026-12-25T10:05:00Z',
            'total_cards': 2001,
            'is_delta': true,
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final controller = VocabloomController(
      baseUrl: 'http://localhost:8000/api/v1',
      httpClient: mockHttp,
      store: MemoryStateStore(),
    )..ensureReady();

    // User learns 'mitigate' locally -> twice Good => bud (intervalDays=3)
    await controller.submitReview(cardId: 201, rating: 3);
    await controller.submitReview(cardId: 201, rating: 3);
    expect(
      controller
          .cardsByPartOfSpeech('verb')
          .firstWhere((c) => c.id == 201)
          .stage,
      'bud',
    );

    // First catalog sync adds 'pomegranate'
    await controller.syncNow();
    final fruitCards = await controller.fetchCardsForTopic('fruits');
    expect(fruitCards.any((c) => c.englishTerm == 'pomegranate'), isTrue);

    // Second delta sync updates 'mitigate' meaning from Admin WITHOUT resetting 'bud' stage
    await controller.syncNow();
    final updatedMitigate = controller
        .cardsByPartOfSpeech('verb')
        .firstWhere((c) => c.englishTerm == 'mitigate');
    expect(updatedMitigate.indonesianMeaning, 'mengurangi risiko, meredakan');
    expect(updatedMitigate.stage, 'bud');
  });

  testWidgets(
    'Design system supports 1.6x font scaling, reduce motion, Indonesian stages, and flat disabled buttons',
    (WidgetTester tester) async {
      expect(VocabloomColors.stageShortLabel('seed'), 'Benih');
      expect(VocabloomColors.stageShortLabel('sprout'), 'Tunas');
      expect(VocabloomColors.stageShortLabel('bud'), 'Kuncup');
      expect(VocabloomColors.stageShortLabel('bloom'), 'Mekar');

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = VocabloomController(store: MemoryStateStore());
      controller.startLocalPractice(direction: 'mixed', asGuest: true);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(1.6),
            disableAnimations: true,
          ),
          child: VocabloomApp(
            controller: controller,
            skipSplash: true,
            skipOnboarding: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Unified Indonesian stage labels render on Kebun without overflow at 1.6x text scale
      expect(find.text('Kuncup'), findsOneWidget);
      expect(find.text('Mekar'), findsOneWidget);

      // Verify disabled TactileButton renders flat (no 3D drop-shadow ledge) and exposes disabled semantics
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TactileButton(onPressed: null, child: Text('Terkunci')),
          ),
        ),
      );
      final animatedContainer = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TactileButton),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final decoration = animatedContainer.decoration as BoxDecoration;
      expect(decoration.boxShadow, isNull);
    },
  );

  test('Real local analytics track exact daily review count and accuracy without static defaults', () async {
    final controller = VocabloomController(store: MemoryStateStore())
      ..ensureReady();

    expect(controller.garden!.reviewedToday, 0);
    expect(controller.garden!.accuracyPercent, 100);
    expect(controller.garden!.weeklyActivity.length, 7);
    // Prior unstudied days start at 0 rather than fake hardcoded activity
    expect(
      controller.garden!.weeklyActivity.take(6).every((d) => d.count == 0),
      isTrue,
    );

    await controller.submitReview(cardId: 201, rating: 3);
    await controller.submitReview(cardId: 202, rating: 1);

    expect(controller.garden!.reviewedToday, 2);
    expect(controller.garden!.weeklyActivity.last.count, 2);
    expect(controller.garden!.accuracyPercent, 50);
  });

  test('Global local search prioritizes exact/prefix matches and typing matcher accepts synonym clauses', () {
    final controller = VocabloomController(store: MemoryStateStore())
      ..ensureReady();

    final hits = controller.searchLocalVocabulary('mitigate');
    expect(hits, isNotEmpty);
    expect(hits.first.englishTerm, 'mitigate');

    const question = QuizQuestion(
      card: VocabCard(
        id: 201,
        englishTerm: 'mitigate',
        indonesianMeaning: 'meredakan, mengurangi dampak buruk (kata kerja)',
        partOfSpeech: 'verb',
      ),
      direction: 'en_to_id',
      prompt: 'mitigate',
      correctAnswer: 'meredakan, mengurangi dampak buruk (kata kerja)',
      options: [
        'meredakan, mengurangi dampak buruk (kata kerja)',
        'berlari',
        'membaca',
        'menulis',
      ],
      correctIndex: 0,
    );

    expect(LocalSrsScheduler.matchesTypedAnswer('meredakan', question), isTrue);
    expect(
      LocalSrsScheduler.matchesTypedAnswer('mengurangi dampak buruk', question),
      isTrue,
    );
    expect(LocalSrsScheduler.matchesTypedAnswer('tidur', question), isFalse);
  });

  testWidgets(
    'First-launch 4-slide Onboarding introduces features, saves nickname, and is skipped on restart',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final sharedStore = MemoryStateStore();
      final controller = VocabloomController(store: sharedStore)..ensureReady();

      Future<void> advance() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));
      }

      await tester.pumpWidget(
        VocabloomApp(controller: controller, skipSplash: true),
      );
      await advance();

      // Slide 1 -> 2 -> 3 -> 4 (Nickname)
      expect(find.byKey(const Key('onboarding_slide_0')), findsOneWidget);
      await tester.tap(find.byKey(const Key('onboarding_next_btn')));
      await advance();
      expect(find.byKey(const Key('onboarding_slide_1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_next_btn')));
      await advance();
      expect(find.byKey(const Key('onboarding_slide_2')), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_next_btn')));
      await advance();
      expect(find.byKey(const Key('onboarding_slide_3')), findsOneWidget);
      expect(find.text('Pratinjau sapaan: Welcome, Learner'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('onboarding_name_input')),
        'Ahmad Hadi',
      );
      await tester.pump();
      expect(find.text('Pratinjau sapaan: Welcome, Ahmad'), findsOneWidget);

      await tester.tap(find.byKey(const Key('onboarding_start_btn')));
      await advance();

      expect(find.byKey(const Key('onboarding_screen')), findsNothing);
      expect(find.text('Welcome, Ahmad'), findsOneWidget);

      // Re-open with persisted storage -> skips Onboarding and keeps Welcome, Ahmad
      final restored = VocabloomController(store: sharedStore)..ensureReady();
      expect(restored.shouldShowOnboarding, isFalse);
      expect(restored.displayFirstName, 'Ahmad');

      await tester.pumpWidget(
        VocabloomApp(controller: restored, skipSplash: true),
      );
      await advance();
      expect(find.byKey(const Key('onboarding_screen')), findsNothing);
      expect(find.text('Welcome, Ahmad'), findsOneWidget);
    },
  );

  testWidgets(
    'Quiz reviews earn points (+10 MCQ, +15 Typing), persist locally, and render on QuizResultScreen',
    (WidgetTester tester) async {
      final sharedStore = MemoryStateStore();
      final controller = VocabloomController(store: sharedStore)..ensureReady();
      await controller.setDisplayName('Bima');
      expect(controller.user!.quizPoints, 0);

      await controller.submitReview(cardId: 201, rating: 3, reviewMode: 'quiz');
      expect(controller.user!.quizPoints, 10);

      await controller.submitReview(
        cardId: 202,
        rating: 3,
        reviewMode: 'typing',
      );
      expect(controller.user!.quizPoints, 25);

      // Wrong quiz answer and flashcard flip do not add quiz points.
      await controller.submitReview(cardId: 203, rating: 1, reviewMode: 'quiz');
      await controller.submitReview(cardId: 204, rating: 3, reviewMode: 'flip');
      expect(controller.user!.quizPoints, 25);

      final restored = VocabloomController(store: sharedStore)..ensureReady();
      expect(restored.user!.quizPoints, 25);

      await tester.pumpWidget(
        MaterialApp(
          theme: VocabloomTheme.light(),
          home: Scaffold(
            body: QuizResultScreen(
              treeLevel: 2,
              quizTitle: 'Pilihan Ganda',
              correctCount: 2,
              wrongCount: 1,
              earnedPoints: 25,
              totalPoints: restored.user!.quizPoints,
              records: const [],
              onRetry: () {},
              onDone: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.text('+25'), findsOneWidget);
      expect(find.text('Poin Kuis'), findsOneWidget);
      expect(find.text('Total poin kamu: 25 poin'), findsOneWidget);
    },
  );

  test(
    'buildQuizQuestions always shuffles across the entire category pool',
    () {
      final cards = [
        for (var i = 1; i <= 120; i++)
          VocabCard(
            id: i,
            englishTerm: 'word_$i',
            indonesianMeaning: 'arti_$i',
            partOfSpeech: 'noun',
          ),
      ];

      final firstRun = LocalSrsScheduler.buildQuizQuestions(
        cards,
        limit: 10,
        random: math.Random(1),
      );
      final secondRun = LocalSrsScheduler.buildQuizQuestions(
        cards,
        limit: 10,
        random: math.Random(99),
      );

      final firstIds = [for (final q in firstRun) q.card.id];
      final secondIds = [for (final q in secondRun) q.card.id];

      expect(firstIds.length, 10);
      expect(secondIds.length, 10);
      expect(firstIds, isNot(equals(secondIds)));
      expect([...firstIds, ...secondIds].any((id) => id > 45), isTrue);
    },
  );

  testWidgets(
    'Profile leaderboard button opens LeaderboardScreen and climbs rank as points increase',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final mockHttp = MockClient((request) async {
        if (request.url.path.endsWith('/leaderboard')) {
          return http.Response(
            jsonEncode({
              'entries': [
                {
                  'rank': 1,
                  'user_id': 5,
                  'name': 'Siti Rahma',
                  'quiz_points': 420,
                  'current_streak': 12,
                  'longest_streak': 12,
                  'is_me': false,
                },
                {
                  'rank': 2,
                  'user_id': 6,
                  'name': 'Budi Santoso',
                  'quiz_points': 310,
                  'current_streak': 8,
                  'longest_streak': 8,
                  'is_me': false,
                },
                {
                  'rank': 3,
                  'user_id': 8,
                  'name': 'Rizky Pratama',
                  'quiz_points': 160,
                  'current_streak': 5,
                  'longest_streak': 5,
                  'is_me': false,
                },
              ],
              'my_rank': 0,
              'my_quiz_points': 0,
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final controller = VocabloomController(
        baseUrl: 'http://localhost:8000/api/v1',
        httpClient: mockHttp,
        store: MemoryStateStore(),
      )..ensureReady();
      await controller.setDisplayName('Ahmad Hadi');

      Future<void> advance() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));
      }

      await tester.pumpWidget(
        VocabloomApp(
          controller: controller,
          skipSplash: true,
          skipOnboarding: true,
        ),
      );
      await advance();

      await tester.tap(find.text('Profil'));
      await advance();

      expect(find.byKey(const Key('profile_leaderboard_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_leaderboard_btn')));
      await advance();

      expect(find.text('Peringkat'), findsOneWidget);
      expect(find.text('Papan Peringkat'), findsOneWidget);
      expect(find.text('Siti Rahma'), findsAtLeastNWidgets(1));
      expect(find.text('Ahmad Hadi (Kamu)'), findsOneWidget);
      expect(find.text('#4'), findsAtLeastNWidgets(1));

      // Pop back, earn 180 typing points (12 * 15 = 180 -> ahead of Rizky's 160), and re-check rank!
      await tester.pageBack();
      await advance();

      for (var i = 0; i < 12; i++) {
        await controller.submitReview(
          cardId: 201 + i,
          rating: 3,
          reviewMode: 'typing',
        );
      }
      await advance();
      if (find
          .byKey(const Key('tree_level_up_continue_btn'))
          .evaluate()
          .isNotEmpty) {
        await tester.tap(find.byKey(const Key('tree_level_up_continue_btn')));
        await advance();
      }

      await tester.tap(find.byKey(const Key('profile_leaderboard_btn')));
      await advance();

      expect(
        tester
            .widget<Text>(find.byKey(const Key('leaderboard_my_points')))
            .data,
        '180 poin',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('leaderboard_my_rank'))).data,
        '#3',
      );
      expect(
        find.byKey(const Key('leaderboard_podium_rank_3')),
        findsOneWidget,
      );
      expect(find.text('#3'), findsAtLeastNWidgets(2));
    },
  );

  testWidgets(
    'Session setup sheet lets user pick 10, 15, or 25 questions for Quiz',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = VocabloomController(store: MemoryStateStore())
        ..ensureReady();

      await tester.pumpWidget(
        MaterialApp(
          theme: VocabloomTheme.light(),
          home: QuizModeScreen(
            controller: controller,
            categoryTitle: 'Verb',
            categorySubtitle: 'Kata Kerja',
            totalWords: 40,
            partOfSpeech: 'verb',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      await tester.tap(find.byKey(const Key('quiz_mode_multiple_choice')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.text('Jumlah Soal'), findsOneWidget);
      expect(find.byKey(const Key('session_count_10')), findsOneWidget);
      expect(find.byKey(const Key('session_count_15')), findsOneWidget);
      expect(find.byKey(const Key('session_count_25')), findsOneWidget);

      await tester.tap(find.byKey(const Key('session_count_25')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('direction_opt_en_to_id')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.byKey(const Key('quiz_option_A')), findsOneWidget);
      final session = tester.widget<QuizSessionScreen>(
        find.byType(QuizSessionScreen),
      );
      expect(session.questionLimit, 25);
    },
  );

  test('SRS scheduler protects seed lapses, halves stability on Again, and excludes future cards from dueNowCount', () async {
    final now = DateTime.utc(2026, 12, 28, 10, 0);

    const seedCard = VocabCard(
      id: 1,
      englishTerm: 'diligent',
      indonesianMeaning: 'rajin',
      partOfSpeech: 'adjective',
    );
    final seedAgain = LocalSrsScheduler.scheduleCard(
      seedCard,
      LocalSrsScheduler.ratingAgain,
      now,
    );
    expect(seedAgain.card.lapses, 0);
    expect(seedAgain.card.stability, 0.4);

    const matureCard = VocabCard(
      id: 2,
      englishTerm: 'endure',
      indonesianMeaning: 'bertahan',
      partOfSpeech: 'verb',
      stage: 'bud',
      stability: 10.0,
      intervalDays: 10,
      repetitions: 3,
    );
    final matureAgain = LocalSrsScheduler.scheduleCard(
      matureCard,
      LocalSrsScheduler.ratingAgain,
      now,
    );
    expect(matureAgain.card.lapses, 1);
    expect(matureAgain.card.stability, 5.0);

    final controller = VocabloomController(store: MemoryStateStore())
      ..ensureReady();
    final dueBefore = controller.garden!.dueNowCount;

    await controller.submitReview(
      cardId: 202,
      rating: LocalSrsScheduler.ratingGood,
      reviewMode: 'flip',
    );
    expect(controller.garden!.dueNowCount, dueBefore);
  });

  testWidgets(
    'Tree level-up triggers animated growth popup and opens 10-stage sheet',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = VocabloomController(store: MemoryStateStore())
        ..startLocalPractice(direction: 'mixed', asGuest: true);

      await tester.pumpWidget(
        VocabloomApp(
          controller: controller,
          skipSplash: true,
          skipOnboarding: true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Starts at 3/14 (21% -> Lv. 3). Reviewing 1 new card (4/14 = 28%) stays Lv. 3 -> no popup.
      await controller.submitReview(
        cardId: 201,
        rating: LocalSrsScheduler.ratingGood,
        reviewMode: 'flip',
      );
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const Key('tree_level_up_dialog')), findsNothing);

      // Reviewing a 2nd new card reaches 5/14 (35% -> Lv. 4 Bibit Berdaun) -> triggers animated popup!
      await controller.submitReview(
        cardId: 202,
        rating: LocalSrsScheduler.ratingGood,
        reviewMode: 'flip',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('tree_level_up_dialog')), findsOneWidget);
      expect(find.text('POHON TUMBUH!'), findsOneWidget);
      expect(find.text('Lv. 3'), findsOneWidget);
      expect(find.text('Lv. 4'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('tree_level_up_stage_name')))
            .data,
        'Bibit Berdaun',
      );

      // Advance through full 1.45s growth & burst animation cleanly
      await tester.pump(const Duration(milliseconds: 1200));

      // Tapping 'Lihat 10 Tahap Pohon' dismisses popup and opens roadmap sheet
      await tester.tap(find.byKey(const Key('tree_level_up_stages_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));

      expect(find.byKey(const Key('tree_level_up_dialog')), findsNothing);
      expect(find.text('Perkembangan Pohon (10 Level)'), findsOneWidget);
    },
  );
}
