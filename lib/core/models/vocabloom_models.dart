class VocabUser {
  const VocabUser({
    required this.id,
    required this.name,
    required this.email,
    required this.studyDirection,
    required this.dailyNewLimit,
    required this.dailyReviewLimit,
    required this.currentStreak,
    required this.longestStreak,
    this.quizPoints = 0,
  });

  final int id;
  final String name;
  final String email;
  final String studyDirection;
  final int dailyNewLimit;
  final int dailyReviewLimit;
  final int currentStreak;
  final int longestStreak;
  final int quizPoints;

  factory VocabUser.fromJson(Map<String, dynamic> json) {
    return VocabUser(
      id: (json['id'] as num?)?.toInt() ?? 1,
      name: (json['name'] as String?) ?? 'Learner',
      email: (json['email'] as String?) ?? '',
      studyDirection: (json['study_direction'] as String?) ?? 'mixed',
      dailyNewLimit: (json['daily_new_limit'] as num?)?.toInt() ?? 10,
      dailyReviewLimit: (json['daily_review_limit'] as num?)?.toInt() ?? 50,
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      quizPoints: (json['quiz_points'] as num?)?.toInt() ?? 0,
    );
  }

  VocabUser copyWith({
    String? name,
    String? studyDirection,
    int? dailyNewLimit,
    int? dailyReviewLimit,
    int? currentStreak,
    int? longestStreak,
    int? quizPoints,
  }) {
    return VocabUser(
      id: id,
      name: name ?? this.name,
      email: email,
      studyDirection: studyDirection ?? this.studyDirection,
      dailyNewLimit: dailyNewLimit ?? this.dailyNewLimit,
      dailyReviewLimit: dailyReviewLimit ?? this.dailyReviewLimit,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      quizPoints: quizPoints ?? this.quizPoints,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'study_direction': studyDirection,
    'daily_new_limit': dailyNewLimit,
    'daily_review_limit': dailyReviewLimit,
    'current_streak': currentStreak,
    'longest_streak': longestStreak,
    'quiz_points': quizPoints,
  };
}

class StageCounts {
  const StageCounts({
    required this.seed,
    required this.sprout,
    required this.bud,
    required this.bloom,
    required this.wilted,
    required this.total,
  });

  final int seed;
  final int sprout;
  final int bud;
  final int bloom;
  final int wilted;
  final int total;

  factory StageCounts.fromJson(Map<String, dynamic> json) {
    return StageCounts(
      seed: (json['seed'] as num?)?.toInt() ?? 0,
      sprout: (json['sprout'] as num?)?.toInt() ?? 0,
      bud: (json['bud'] as num?)?.toInt() ?? 0,
      bloom: (json['bloom'] as num?)?.toInt() ?? 0,
      wilted: (json['wilted'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  StageCounts adjusted({
    required String previousStage,
    required String nextStage,
  }) {
    if (previousStage == nextStage) return this;
    int nextSeed = seed;
    int nextSprout = sprout;
    int nextBud = bud;
    int nextBloom = bloom;
    int nextWilted = wilted;

    switch (previousStage) {
      case 'bloom':
        if (nextBloom > 0) nextBloom--;
      case 'bud':
        if (nextBud > 0) nextBud--;
      case 'sprout':
        if (nextSprout > 0) nextSprout--;
      case 'wilted':
        if (nextWilted > 0) nextWilted--;
      default:
        if (nextSeed > 0) nextSeed--;
    }

    switch (nextStage) {
      case 'bloom':
        nextBloom++;
      case 'bud':
        nextBud++;
      case 'sprout':
        nextSprout++;
      case 'wilted':
        nextWilted++;
      default:
        nextSeed++;
    }

    return StageCounts(
      seed: nextSeed,
      sprout: nextSprout,
      bud: nextBud,
      bloom: nextBloom,
      wilted: nextWilted,
      total: total,
    );
  }
}

class ReviewOutcome {
  const ReviewOutcome({
    required this.partOfSpeech,
    required this.previousStage,
    required this.effectiveStage,
    required this.currentStreak,
    required this.longestStreak,
    required this.stagePromoted,
  });

  final String partOfSpeech;
  final String previousStage;
  final String effectiveStage;
  final int currentStreak;
  final int longestStreak;
  final bool stagePromoted;

  factory ReviewOutcome.fromJson(Map<String, dynamic> json) {
    return ReviewOutcome(
      partOfSpeech: ((json['part_of_speech'] as String?) ?? '').toLowerCase(),
      previousStage: (json['previous_stage'] as String?) ?? 'seed',
      effectiveStage: (json['effective_stage'] as String?) ?? 'sprout',
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      stagePromoted: (json['stage_promoted'] as bool?) ?? false,
    );
  }
}

class DayActivity {
  const DayActivity({
    required this.date,
    required this.label,
    required this.count,
  });

  final String date;
  final String label;
  final int count;

  factory DayActivity.fromJson(Map<String, dynamic> json) {
    return DayActivity(
      date: (json['date'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class LeechAlert {
  const LeechAlert({
    required this.cardId,
    required this.englishTerm,
    required this.indonesianMeaning,
    required this.lapses,
    this.mnemonicHint,
  });

  final int cardId;
  final String englishTerm;
  final String indonesianMeaning;
  final int lapses;
  final String? mnemonicHint;

  factory LeechAlert.fromJson(Map<String, dynamic> json) {
    return LeechAlert(
      cardId: (json['card_id'] as num?)?.toInt() ?? 0,
      englishTerm: (json['english_term'] as String?) ?? '',
      indonesianMeaning: (json['indonesian_meaning'] as String?) ?? '',
      lapses: (json['lapses'] as num?)?.toInt() ?? 0,
      mnemonicHint: json['mnemonic_hint'] as String?,
    );
  }
}

class TreeGrowth {
  const TreeGrowth({
    required this.level,
    required this.maxLevel,
    required this.name,
    required this.learnedCount,
    required this.totalCount,
    required this.masteryPercent,
  });

  final int level;
  final int maxLevel;
  final String name;
  final int learnedCount;
  final int totalCount;
  final int masteryPercent;

  factory TreeGrowth.fromCounts(StageCounts counts) {
    final learned = counts.sprout + counts.bud + counts.bloom;
    final pct = counts.total <= 0
        ? 0
        : ((learned * 100) ~/ counts.total).clamp(0, 100);
    final (int lvl, String label) = switch (pct) {
      >= 90 => (10, 'Pohon Vocabloom Agung'),
      >= 80 => (9, 'Pohon Berbunga'),
      >= 70 => (8, 'Pohon Rindang'),
      >= 60 => (7, 'Pohon Rimba'),
      >= 50 => (6, 'Pohon Muda'),
      >= 40 => (5, 'Tanaman Ranting'),
      >= 30 => (4, 'Bibit Berdaun'),
      >= 20 => (3, 'Tunas Muda'),
      >= 10 => (2, 'Tunas Tumbuh'),
      _ => (1, 'Tunas Awal'),
    };
    return TreeGrowth(
      level: lvl,
      maxLevel: 10,
      name: label,
      learnedCount: learned,
      totalCount: counts.total,
      masteryPercent: pct,
    );
  }

  factory TreeGrowth.fromJson(
    Map<String, dynamic>? json,
    StageCounts fallbackCounts,
  ) {
    if (json == null || json.isEmpty) {
      return TreeGrowth.fromCounts(fallbackCounts);
    }
    return TreeGrowth(
      level: ((json['level'] as num?)?.toInt() ?? 1).clamp(1, 10),
      maxLevel: (json['max_level'] as num?)?.toInt() ?? 10,
      name: (json['name'] as String?) ?? 'Tunas Awal',
      learnedCount: (json['learned_count'] as num?)?.toInt() ?? 0,
      totalCount:
          (json['total_count'] as num?)?.toInt() ?? fallbackCounts.total,
      masteryPercent: ((json['mastery_percent'] as num?)?.toInt() ?? 0).clamp(
        0,
        100,
      ),
    );
  }
}

class GardenOverview {
  const GardenOverview({
    required this.user,
    required this.counts,
    required this.reviewedToday,
    required this.newLearnedToday,
    required this.dueNowCount,
    required this.accuracyPercent,
    required this.studiedToday,
    required this.weeklyActivity,
    required this.leeches,
    required this.treeGrowth,
    this.partOfSpeechCounts = const {},
    this.partOfSpeechLearnedCounts = const {},
  });

  final VocabUser user;
  final StageCounts counts;
  final int reviewedToday;
  final int newLearnedToday;
  final int dueNowCount;
  final int accuracyPercent;
  final bool studiedToday;
  final List<DayActivity> weeklyActivity;
  final List<LeechAlert> leeches;
  final TreeGrowth treeGrowth;
  final Map<String, int> partOfSpeechCounts;
  final Map<String, int> partOfSpeechLearnedCounts;

  factory GardenOverview.fromJson(Map<String, dynamic> json) {
    final today = (json['today'] as Map<String, dynamic>?) ?? const {};
    final streak = (json['streak'] as Map<String, dynamic>?) ?? const {};
    final weeklyRaw = (json['weekly_activity'] as List<dynamic>?) ?? const [];
    final leechesRaw = (json['leeches'] as List<dynamic>?) ?? const [];
    final posRaw =
        (json['part_of_speech_counts'] as Map<String, dynamic>?) ?? const {};
    final posLearnedRaw =
        (json['part_of_speech_learned_counts'] as Map<String, dynamic>?) ??
        const {};
    final parsedCounts = StageCounts.fromJson(
      (json['counts'] as Map<String, dynamic>?) ?? const {},
    );

    return GardenOverview(
      user: VocabUser.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
      counts: parsedCounts,
      reviewedToday: (today['reviewed_today'] as num?)?.toInt() ?? 0,
      newLearnedToday: (today['new_learned_today'] as num?)?.toInt() ?? 0,
      dueNowCount: (today['due_now_count'] as num?)?.toInt() ?? 0,
      accuracyPercent: (today['accuracy_percent'] as num?)?.toInt() ?? 100,
      studiedToday: (streak['studied_today'] as bool?) ?? false,
      weeklyActivity: weeklyRaw
          .map((e) => DayActivity.fromJson(e as Map<String, dynamic>))
          .toList(),
      leeches: leechesRaw
          .map((e) => LeechAlert.fromJson(e as Map<String, dynamic>))
          .toList(),
      treeGrowth: TreeGrowth.fromJson(
        json['tree_growth'] as Map<String, dynamic>?,
        parsedCounts,
      ),
      partOfSpeechCounts: posRaw.map(
        (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
      ),
      partOfSpeechLearnedCounts: posLearnedRaw.map(
        (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
      ),
    );
  }

  GardenOverview copyWith({
    VocabUser? user,
    StageCounts? counts,
    int? reviewedToday,
    int? newLearnedToday,
    int? dueNowCount,
    int? accuracyPercent,
    bool? studiedToday,
    List<DayActivity>? weeklyActivity,
    TreeGrowth? treeGrowth,
    Map<String, int>? partOfSpeechLearnedCounts,
  }) {
    return GardenOverview(
      user: user ?? this.user,
      counts: counts ?? this.counts,
      reviewedToday: reviewedToday ?? this.reviewedToday,
      newLearnedToday: newLearnedToday ?? this.newLearnedToday,
      dueNowCount: dueNowCount ?? this.dueNowCount,
      accuracyPercent: accuracyPercent ?? this.accuracyPercent,
      studiedToday: studiedToday ?? this.studiedToday,
      weeklyActivity: weeklyActivity ?? this.weeklyActivity,
      leeches: leeches,
      treeGrowth: treeGrowth ?? this.treeGrowth,
      partOfSpeechCounts: partOfSpeechCounts,
      partOfSpeechLearnedCounts:
          partOfSpeechLearnedCounts ?? this.partOfSpeechLearnedCounts,
    );
  }
}

class VocabCard {
  const VocabCard({
    required this.id,
    required this.englishTerm,
    required this.indonesianMeaning,
    this.phonetic,
    required this.partOfSpeech,
    this.topic,
    this.stage = 'seed',
    this.easeFactor = 2.5,
    this.stability = 0.0,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.lapses = 0,
    this.isLeech = false,
    this.dueAt,
    this.lastReviewedAt,
    this.updatedAt,
  });

  final int id;
  final String englishTerm;
  final String indonesianMeaning;
  final String? phonetic;
  final String partOfSpeech;
  final String? topic;
  final String stage;
  final double easeFactor;
  final double stability;
  final int intervalDays;
  final int repetitions;
  final int lapses;
  final bool isLeech;
  final DateTime? dueAt;
  final DateTime? lastReviewedAt;
  final DateTime? updatedAt;

  String get normalizedTerm => englishTerm.trim().toLowerCase();

  String effectiveStageAt(DateTime now) {
    if (stage != 'seed' &&
        repetitions > 0 &&
        dueAt != null &&
        !dueAt!.isAfter(now)) {
      return 'wilted';
    }
    return stage;
  }

  factory VocabCard.fromJson(Map<String, dynamic> json) {
    return VocabCard(
      id: (json['id'] as num?)?.toInt() ?? 0,
      englishTerm:
          (json['english_term'] as String?) ?? (json['term'] as String?) ?? '',
      indonesianMeaning:
          (json['indonesian_meaning'] as String?) ??
          (json['meaning'] as String?) ??
          '',
      phonetic: json['phonetic'] as String?,
      partOfSpeech:
          (json['part_of_speech'] as String?) ??
          (json['pos'] as String?) ??
          'noun',
      topic: json['topic'] as String?,
      stage: (json['stage'] as String?) ?? 'seed',
      easeFactor: (json['ease_factor'] as num?)?.toDouble() ?? 2.5,
      stability: (json['stability'] as num?)?.toDouble() ?? 0.0,
      intervalDays: (json['interval_days'] as num?)?.toInt() ?? 0,
      repetitions: (json['repetitions'] as num?)?.toInt() ?? 0,
      lapses: (json['lapses'] as num?)?.toInt() ?? 0,
      isLeech: (json['is_leech'] as bool?) ?? false,
      dueAt: _parseOptionalDate(json['due_at']),
      lastReviewedAt: _parseOptionalDate(json['last_reviewed_at']),
      updatedAt: _parseOptionalDate(json['updated_at']),
    );
  }

  factory VocabCard.fromCatalogJson(
    Map<String, dynamic> json, {
    int fallbackId = 0,
  }) {
    final parsedId = (json['id'] as num?)?.toInt();
    return VocabCard(
      id: parsedId ?? fallbackId,
      englishTerm:
          (json['english_term'] as String?) ?? (json['term'] as String?) ?? '',
      indonesianMeaning:
          (json['indonesian_meaning'] as String?) ??
          (json['meaning'] as String?) ??
          '',
      phonetic: json['phonetic'] as String?,
      partOfSpeech:
          (json['part_of_speech'] as String?) ??
          (json['pos'] as String?) ??
          'noun',
      topic: json['topic'] as String?,
      updatedAt: _parseOptionalDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'english_term': englishTerm,
    'indonesian_meaning': indonesianMeaning,
    'phonetic': phonetic,
    'part_of_speech': partOfSpeech,
    'topic': topic,
    'stage': stage,
    'ease_factor': easeFactor,
    'stability': stability,
    'interval_days': intervalDays,
    'repetitions': repetitions,
    'lapses': lapses,
    'is_leech': isLeech,
    if (dueAt != null) 'due_at': dueAt!.toUtc().toIso8601String(),
    if (lastReviewedAt != null)
      'last_reviewed_at': lastReviewedAt!.toUtc().toIso8601String(),
    if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
  };

  Map<String, dynamic> toProgressJson() => {
    'stage': stage,
    'ease_factor': easeFactor,
    'stability': stability,
    'interval_days': intervalDays,
    'repetitions': repetitions,
    'lapses': lapses,
    'is_leech': isLeech,
    if (dueAt != null) 'due_at': dueAt!.toUtc().toIso8601String(),
    if (lastReviewedAt != null)
      'last_reviewed_at': lastReviewedAt!.toUtc().toIso8601String(),
  };

  VocabCard withProgressJson(Map<String, dynamic> json) {
    return copyWith(
      stage: (json['stage'] as String?) ?? stage,
      easeFactor: (json['ease_factor'] as num?)?.toDouble() ?? easeFactor,
      stability: (json['stability'] as num?)?.toDouble() ?? stability,
      intervalDays: (json['interval_days'] as num?)?.toInt() ?? intervalDays,
      repetitions: (json['repetitions'] as num?)?.toInt() ?? repetitions,
      lapses: (json['lapses'] as num?)?.toInt() ?? lapses,
      isLeech: (json['is_leech'] as bool?) ?? isLeech,
      dueAt: _parseOptionalDate(json['due_at']) ?? dueAt,
      lastReviewedAt:
          _parseOptionalDate(json['last_reviewed_at']) ?? lastReviewedAt,
    );
  }

  VocabCard copyWith({
    int? id,
    String? englishTerm,
    String? indonesianMeaning,
    String? phonetic,
    String? partOfSpeech,
    String? topic,
    String? stage,
    double? easeFactor,
    double? stability,
    int? intervalDays,
    int? repetitions,
    int? lapses,
    bool? isLeech,
    DateTime? dueAt,
    DateTime? lastReviewedAt,
    DateTime? updatedAt,
  }) {
    return VocabCard(
      id: id ?? this.id,
      englishTerm: englishTerm ?? this.englishTerm,
      indonesianMeaning: indonesianMeaning ?? this.indonesianMeaning,
      phonetic: phonetic ?? this.phonetic,
      partOfSpeech: partOfSpeech ?? this.partOfSpeech,
      topic: topic ?? this.topic,
      stage: stage ?? this.stage,
      easeFactor: easeFactor ?? this.easeFactor,
      stability: stability ?? this.stability,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      lapses: lapses ?? this.lapses,
      isLeech: isLeech ?? this.isLeech,
      dueAt: dueAt ?? this.dueAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseOptionalDate(dynamic raw) {
    if (raw is! String || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim())?.toUtc();
  }
}

class IntervalPreview {
  const IntervalPreview({
    required this.again,
    required this.hard,
    required this.good,
    required this.easy,
  });

  final String again;
  final String hard;
  final String good;
  final String easy;

  factory IntervalPreview.fromJson(Map<String, dynamic> json) {
    return IntervalPreview(
      again: (json['again'] as String?) ?? '10m',
      hard: (json['hard'] as String?) ?? '1d',
      good: (json['good'] as String?) ?? '3d',
      easy: (json['easy'] as String?) ?? '4d',
    );
  }
}

class StudyQueueItem {
  const StudyQueueItem({
    required this.card,
    required this.effectiveStage,
    required this.direction,
    required this.suggestedMode,
    required this.intervals,
    required this.isNew,
  });

  final VocabCard card;
  final String effectiveStage;
  final String direction; // 'en_to_id' | 'id_to_en'
  final String suggestedMode; // 'flip'
  final IntervalPreview intervals;
  final bool isNew;

  factory StudyQueueItem.fromJson(Map<String, dynamic> json) {
    return StudyQueueItem(
      card: VocabCard.fromJson(
        (json['card'] as Map<String, dynamic>?) ?? const {},
      ),
      effectiveStage: (json['effective_stage'] as String?) ?? 'seed',
      direction: (json['direction'] as String?) ?? 'en_to_id',
      suggestedMode: (json['suggested_mode'] as String?) ?? 'flip',
      intervals: IntervalPreview.fromJson(
        (json['intervals'] as Map<String, dynamic>?) ?? const {},
      ),
      isNew: (json['is_new'] as bool?) ?? true,
    );
  }
}

class QuizQuestion {
  const QuizQuestion({
    required this.card,
    required this.direction,
    required this.prompt,
    required this.correctAnswer,
    required this.options,
    required this.correctIndex,
  });

  final VocabCard card;
  final String direction;
  final String prompt;
  final String correctAnswer;
  final List<String> options;
  final int correctIndex;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final opts = ((json['options'] as List<dynamic>?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final rawIdx = (json['correct_index'] as num?)?.toInt() ?? 0;
    final safeIdx = opts.isEmpty ? 0 : rawIdx.clamp(0, opts.length - 1);

    return QuizQuestion(
      card: VocabCard.fromJson(
        (json['card'] as Map<String, dynamic>?) ?? const {},
      ),
      direction: (json['direction'] as String?) ?? 'en_to_id',
      prompt: (json['prompt'] as String?) ?? '',
      correctAnswer: (json['correct_answer'] as String?) ?? '',
      options: opts,
      correctIndex: safeIdx,
    );
  }
}

class PendingGuestReview {
  const PendingGuestReview({
    required this.englishTerm,
    required this.rating,
    required this.direction,
    required this.reviewMode,
    required this.durationMs,
    this.reviewedAt,
  });

  final String englishTerm;
  final int rating;
  final String direction;
  final String reviewMode;
  final int durationMs;
  final DateTime? reviewedAt;

  factory PendingGuestReview.fromJson(Map<String, dynamic> json) {
    final rawAt = json['reviewed_at'] as String?;
    return PendingGuestReview(
      englishTerm: (json['english_term'] as String?) ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 3,
      direction: (json['direction'] as String?) ?? 'en_to_id',
      reviewMode: (json['review_mode'] as String?) ?? 'flip',
      durationMs: (json['duration_ms'] as num?)?.toInt() ?? 0,
      reviewedAt: (rawAt != null && rawAt.isNotEmpty)
          ? DateTime.tryParse(rawAt)?.toUtc()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'english_term': englishTerm,
    'rating': rating,
    'direction': direction,
    'review_mode': reviewMode,
    'duration_ms': durationMs,
    if (reviewedAt != null)
      'reviewed_at': reviewedAt!.toUtc().toIso8601String(),
  };
}

class CatalogSyncResult {
  const CatalogSyncResult({
    required this.cards,
    required this.serverTime,
    required this.totalCards,
    required this.isDelta,
  });

  final List<VocabCard> cards;
  final String serverTime;
  final int totalCards;
  final bool isDelta;

  factory CatalogSyncResult.fromJson(Map<String, dynamic> json) {
    final rawCards = (json['cards'] as List<dynamic>?) ?? const [];
    return CatalogSyncResult(
      cards: rawCards
          .whereType<Map<String, dynamic>>()
          .map(VocabCard.fromJson)
          .where((c) => c.englishTerm.isNotEmpty)
          .toList(),
      serverTime: (json['server_time'] as String?) ?? '',
      totalCards: (json['total_cards'] as num?)?.toInt() ?? rawCards.length,
      isDelta: (json['is_delta'] as bool?) ?? false,
    );
  }
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.name,
    required this.quizPoints,
    required this.currentStreak,
    required this.longestStreak,
    required this.isMe,
  });

  final int rank;
  final int userId;
  final String name;
  final int quizPoints;
  final int currentStreak;
  final int longestStreak;
  final bool isMe;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? 'Learner',
      quizPoints: (json['quiz_points'] as num?)?.toInt() ?? 0,
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      isMe: (json['is_me'] as bool?) ?? false,
    );
  }

  LeaderboardEntry copyWith({int? rank, int? quizPoints, bool? isMe}) {
    return LeaderboardEntry(
      rank: rank ?? this.rank,
      userId: userId,
      name: name,
      quizPoints: quizPoints ?? this.quizPoints,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      isMe: isMe ?? this.isMe,
    );
  }
}

class LeaderboardResult {
  const LeaderboardResult({
    required this.entries,
    required this.myRank,
    required this.myQuizPoints,
    this.isFromServer = false,
  });

  final List<LeaderboardEntry> entries;
  final int myRank;
  final int myQuizPoints;
  final bool isFromServer;

  factory LeaderboardResult.fromJson(
    Map<String, dynamic> json, {
    bool isFromServer = true,
  }) {
    final rawEntries = (json['entries'] as List<dynamic>?) ?? const [];
    return LeaderboardResult(
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntry.fromJson)
          .toList(),
      myRank: (json['my_rank'] as num?)?.toInt() ?? 0,
      myQuizPoints: (json['my_quiz_points'] as num?)?.toInt() ?? 0,
      isFromServer: isFromServer,
    );
  }
}
