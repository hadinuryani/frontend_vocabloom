import 'dart:math' as math;

import '../models/vocabloom_models.dart';

class LocalSrsOutcome {
  const LocalSrsOutcome({
    required this.card,
    required this.previousStage,
    required this.effectiveStage,
    required this.nextReviewText,
    required this.stagePromoted,
    required this.scheduledDays,
  });

  final VocabCard card;
  final String previousStage;
  final String effectiveStage;
  final String nextReviewText;
  final bool stagePromoted;
  final int scheduledDays;
}

/// Pure-Dart offline SM-2 scheduler matching backend `actions/srs.go` 1:1.
abstract final class LocalSrsScheduler {
  static const int ratingAgain = 1;
  static const int ratingHard = 2;
  static const int ratingGood = 3;
  static const int ratingEasy = 4;

  static LocalSrsOutcome scheduleCard(
    VocabCard card,
    int rating,
    DateTime now,
  ) {
    final utcNow = now.toUtc();
    final previousStage = card.effectiveStageAt(utcNow);

    var ef = card.easeFactor;
    if (ef < 1.3 || ef > 3.5) {
      ef = 2.5;
    }
    var reps = card.repetitions;
    var interval = card.intervalDays;
    var lapses = card.lapses;

    late Duration nextDueDelta;
    late int scheduledDays;
    late double stability;

    switch (rating) {
      case ratingAgain:
        if (card.stage != 'seed') {
          lapses++;
        }
        reps = 0;
        interval = 0;
        ef = math.max(1.3, ef - 0.2);
        stability = math.max(0.4, card.stability * 0.5);
        nextDueDelta = const Duration(minutes: 10);
        scheduledDays = 0;
      case ratingHard:
        if (reps == 0) {
          scheduledDays = 1;
        } else {
          final rawNext = (math.max(1, interval) * 1.2).round();
          scheduledDays = rawNext <= interval ? interval + 1 : rawNext;
        }
        ef = math.max(1.3, ef - 0.15);
        reps++;
        interval = scheduledDays;
        stability = scheduledDays * 0.9;
        nextDueDelta = Duration(days: scheduledDays);
      case ratingEasy:
        if (reps == 0) {
          scheduledDays = 4;
        } else if (reps == 1) {
          scheduledDays = 7;
        } else {
          final rawNext = (math.max(2, interval) * ef * 1.3).round();
          scheduledDays = rawNext <= interval ? interval + 2 : rawNext;
        }
        ef = math.min(3.2, ef + 0.15);
        reps++;
        interval = scheduledDays;
        stability = scheduledDays * 1.25;
        nextDueDelta = Duration(days: scheduledDays);
      default: // ratingGood
        if (reps == 0) {
          scheduledDays = 1;
        } else if (reps == 1) {
          scheduledDays = 3;
        } else {
          final rawNext = (math.max(1, interval) * ef).round();
          scheduledDays = rawNext <= interval ? interval + 1 : rawNext;
        }
        reps++;
        interval = scheduledDays;
        stability = scheduledDays.toDouble();
        nextDueDelta = Duration(days: scheduledDays);
    }

    final newStage = _stageForInterval(reps, interval);
    final updatedCard = card.copyWith(
      stage: newStage,
      easeFactor: ef,
      stability: stability,
      intervalDays: interval,
      repetitions: reps,
      lapses: lapses,
      isLeech: lapses >= 5,
      dueAt: utcNow.add(nextDueDelta),
      lastReviewedAt: utcNow,
    );

    final effectiveStage = updatedCard.effectiveStageAt(utcNow);
    final nextReviewText = formatDuration(nextDueDelta);

    return LocalSrsOutcome(
      card: updatedCard,
      previousStage: previousStage,
      effectiveStage: effectiveStage,
      nextReviewText: nextReviewText,
      stagePromoted: _stageRank(newStage) > _stageRank(previousStage),
      scheduledDays: scheduledDays,
    );
  }

  static IntervalPreview previewIntervals(VocabCard card) {
    final now = DateTime.now().toUtc();
    return IntervalPreview(
      again: scheduleCard(card, ratingAgain, now).nextReviewText,
      hard: scheduleCard(card, ratingHard, now).nextReviewText,
      good: scheduleCard(card, ratingGood, now).nextReviewText,
      easy: scheduleCard(card, ratingEasy, now).nextReviewText,
    );
  }

  static String formatDuration(Duration delta) {
    if (delta.inMinutes < 60) {
      return '${math.max(1, delta.inMinutes)} mnt';
    }
    final days = (delta.inHours / 24).round();
    if (days < 7) {
      return '$days hr';
    }
    if (days < 30) {
      return '${(days / 7).round()} mgg';
    }
    return '${(days / 30).round()} bln';
  }

  static List<StudyQueueItem> buildStudyQueue(
    List<VocabCard> cards, {
    String? partOfSpeech,
    String? topic,
    String direction = 'en_to_id',
    int limit = 20,
    DateTime? now,
  }) {
    final utcNow = (now ?? DateTime.now()).toUtc();
    final filtered = filterCards(
      cards,
      partOfSpeech: partOfSpeech,
      topic: topic,
    );

    final dueItems = <VocabCard>[];
    final newItems = <VocabCard>[];

    for (final c in filtered) {
      final stage = c.effectiveStageAt(utcNow);
      if (c.stage == 'seed') {
        newItems.add(c);
      } else if (stage == 'wilted' ||
          c.dueAt == null ||
          !c.dueAt!.isAfter(utcNow)) {
        dueItems.add(c);
      }
    }

    dueItems.sort((a, b) {
      final dueA =
          a.dueAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final dueB =
          b.dueAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      return dueA.compareTo(dueB);
    });

    final selected = <StudyQueueItem>[];
    for (final c in dueItems) {
      if (selected.length >= limit) break;
      selected.add(
        StudyQueueItem(
          card: c,
          effectiveStage: c.effectiveStageAt(utcNow),
          direction: direction,
          suggestedMode: 'flip',
          intervals: previewIntervals(c),
          isNew: false,
        ),
      );
    }

    for (final c in newItems) {
      if (selected.length >= limit) break;
      selected.add(
        StudyQueueItem(
          card: c,
          effectiveStage: 'seed',
          direction: direction,
          suggestedMode: 'flip',
          intervals: previewIntervals(c),
          isNew: true,
        ),
      );
    }

    return selected;
  }

  static List<QuizQuestion> buildQuizQuestions(
    List<VocabCard> allCards, {
    String? partOfSpeech,
    String? topic,
    String direction = 'en_to_id',
    int limit = 15,
    math.Random? random,
  }) {
    final rng = random ?? math.Random();
    final filtered = filterCards(
      allCards,
      partOfSpeech: partOfSpeech,
      topic: topic,
    );
    if (filtered.isEmpty) return const [];

    // Always randomize across the entire eligible pool so each quiz session feels fresh.
    final candidates = List<VocabCard>.from(filtered)..shuffle(rng);
    final chosen = candidates.take(math.min(limit, candidates.length)).toList();

    final questions = <QuizQuestion>[];
    for (var i = 0; i < chosen.length; i++) {
      final card = chosen[i];
      final effectiveDir = direction == 'mixed'
          ? (i.isEven ? 'en_to_id' : 'id_to_en')
          : direction;

      final prompt = effectiveDir == 'id_to_en'
          ? card.indonesianMeaning
          : card.englishTerm;
      final correct = effectiveDir == 'id_to_en'
          ? card.englishTerm
          : card.indonesianMeaning;

      final samePosPool =
          allCards
              .where(
                (other) =>
                    other.id != card.id &&
                    other.normalizedTerm != card.normalizedTerm &&
                    other.partOfSpeech == card.partOfSpeech,
              )
              .toList()
            ..shuffle(rng);

      final distractors = <String>[];
      final used = <String>{correct.trim().toLowerCase()};

      void collectFrom(List<VocabCard> source) {
        for (final other in source) {
          if (distractors.length >= 3) break;
          final candidate = effectiveDir == 'id_to_en'
              ? other.englishTerm
              : other.indonesianMeaning;
          final key = candidate.trim().toLowerCase();
          if (key.isNotEmpty && used.add(key)) {
            distractors.add(candidate);
          }
        }
      }

      collectFrom(samePosPool);
      if (distractors.length < 3) {
        final globalPool = List<VocabCard>.from(allCards)..shuffle(rng);
        collectFrom(globalPool);
      }

      final options = <String>[correct, ...distractors]..shuffle(rng);
      final correctIdx = options.indexOf(correct);

      questions.add(
        QuizQuestion(
          card: card,
          direction: effectiveDir,
          prompt: prompt,
          correctAnswer: correct,
          options: options,
          correctIndex: correctIdx < 0 ? 0 : correctIdx,
        ),
      );
    }

    return questions;
  }

  /// Calculates quiz points earned for a review submission.
  /// Correct answers earn +10 (Pilihan Ganda / Dengan Suara) or +15 (Isian); wrong = 0.
  static int pointsForReview({
    required int rating,
    required String reviewMode,
  }) {
    if (rating < 3) return 0;
    switch (reviewMode.toLowerCase()) {
      case 'typing':
        return 15;
      case 'quiz':
      case 'cloze':
        return 10;
      default:
        return 0;
    }
  }

  static bool matchesTypedAnswer(String rawInput, QuizQuestion question) {
    final normalizedInput = _normalizeAnswer(rawInput);
    if (normalizedInput.isEmpty) return false;

    final candidates = <String>{};

    void addVariants(String source) {
      final base = _normalizeAnswer(source);
      if (base.isNotEmpty) candidates.add(base);
      // Strip parenthetical clarifications e.g. "milikmu (kata ganti)" -> "milikmu"
      final withoutParens = _normalizeAnswer(
        source.replaceAll(RegExp(r'\([^)]*\)'), ' '),
      );
      if (withoutParens.isNotEmpty) candidates.add(withoutParens);
      for (final part in source.split(RegExp(r'[,/;]'))) {
        final cleanedPart = _normalizeAnswer(
          part.replaceAll(RegExp(r'\([^)]*\)'), ' '),
        );
        if (cleanedPart.isNotEmpty) candidates.add(cleanedPart);
      }
    }

    addVariants(question.correctAnswer);
    if (question.direction == 'id_to_en') {
      final term = _normalizeAnswer(question.card.englishTerm);
      if (term.startsWith('to ') && term.length > 3) {
        candidates.add(term.substring(3));
      }
    }

    return candidates.contains(normalizedInput);
  }

  static String _normalizeAnswer(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'[.,!?;:"`]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<VocabCard> filterCards(
    List<VocabCard> cards, {
    String? partOfSpeech,
    String? topic,
  }) {
    final pos = partOfSpeech?.trim().toLowerCase();
    final t = topic?.trim().toLowerCase();
    if ((pos == null || pos.isEmpty) && (t == null || t.isEmpty)) {
      return cards;
    }
    return cards.where((c) {
      if (pos != null &&
          pos.isNotEmpty &&
          c.partOfSpeech.toLowerCase() != pos) {
        return false;
      }
      final cardTopic = (c.topic ?? '').toLowerCase();
      if (pos == 'idiom' &&
          (t == null || t.isEmpty) &&
          cardTopic == 'grammar_interjection') {
        return false;
      }
      if (t != null && t.isNotEmpty && cardTopic != t) {
        return false;
      }
      return true;
    }).toList();
  }

  static String _stageForInterval(int reps, int intervalDays) {
    if (reps == 0) return 'sprout';
    if (intervalDays >= 21) return 'bloom';
    if (intervalDays >= 3) return 'bud';
    return 'sprout';
  }

  static int _stageRank(String stage) {
    switch (stage) {
      case 'bloom':
        return 4;
      case 'bud':
        return 3;
      case 'sprout':
        return 2;
      case 'wilted':
        return 1;
      default:
        return 0;
    }
  }
}
