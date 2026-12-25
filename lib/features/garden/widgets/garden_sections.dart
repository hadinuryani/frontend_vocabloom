import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/models/part_of_speech.dart';
import '../../../core/models/vocabloom_models.dart';
import '../../../core/theme/vocabloom_theme.dart';
import '../../../core/widgets/session_widgets.dart';
import '../../../core/widgets/tactile_components.dart';

/// Horizontal quick-launch cards showing `learned/total` progress per Part of Speech.
class PartOfSpeechStrip extends StatelessWidget {
  const PartOfSpeechStrip({
    super.key,
    required this.counts,
    required this.learnedCounts,
    required this.onSeeAll,
    required this.onSelect,
  });

  final Map<String, int> counts;
  final Map<String, int> learnedCounts;
  final VoidCallback onSeeAll;
  final void Function(String posKey, String title) onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Latih per Kelas Kata',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onSeeAll,
                child: const Text(
                  'Semua',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: VocabloomColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(PartOfSpeechCatalog.all.length, (index) {
                final item = PartOfSpeechCatalog.all[index];
                final total = counts[item.key] ?? 0;
                final learned = learnedCounts[item.key] ?? 0;
                final ratio = total == 0
                    ? 0.0
                    : (learned / total).clamp(0.0, 1.0);

                return Padding(
                  padding: EdgeInsets.only(
                    right: index == PartOfSpeechCatalog.all.length - 1 ? 0 : 10,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 138,
                      maxWidth: 152,
                      minHeight: 104,
                    ),
                    child: ElevatedSurface(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      borderRadius: 18,
                      onTap: () => onSelect(item.key, 'Latihan ${item.title}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: item.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '$learned/$total',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: learned > 0
                                      ? item.accent
                                      : palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              Text(
                                item.indonesian,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 4,
                              backgroundColor: palette.surfaceSoft,
                              color: item.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

/// Calm reminder banner when cards pass their optimal review time.
class DueReminderBanner extends StatelessWidget {
  const DueReminderBanner({
    super.key,
    required this.wiltedCount,
    required this.onTap,
  });

  final int wiltedCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return LeftAccentBanner(
      accentColor: VocabloomColors.primaryBlue,
      borderRadius: 18,
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$wiltedCount kata melewati jadwal ulasan',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ulas sebentar agar ingatannya kembali kuat.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Ulas →',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: VocabloomColors.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean typographic 4-stage memory growth overview card.
class MemoryGrowthCard extends StatelessWidget {
  const MemoryGrowthCard({super.key, required this.counts});

  final StageCounts counts;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final total = math.max(1, counts.total);
    final bloomPct = ((counts.bloom * 100) / total).round();

    final stages = [
      (
        VocabloomColors.stageShortLabel('seed'),
        counts.seed,
        VocabloomColors.slateMuted,
      ),
      (
        VocabloomColors.stageShortLabel('sprout'),
        counts.sprout,
        VocabloomColors.primaryBlue,
      ),
      (
        VocabloomColors.stageShortLabel('bud'),
        counts.bud,
        VocabloomColors.skyBlue,
      ),
      (
        VocabloomColors.stageShortLabel('bloom'),
        counts.bloom,
        VocabloomColors.sproutGreen,
      ),
    ];

    return ElevatedSurface(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Peta Pertumbuhan Memori',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              Text(
                '$bloomPct% mekar',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: VocabloomColors.bloomGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  if (counts.bloom > 0)
                    Expanded(
                      flex: counts.bloom,
                      child: Container(color: VocabloomColors.sproutGreen),
                    ),
                  if (counts.bud > 0)
                    Expanded(
                      flex: counts.bud,
                      child: Container(color: VocabloomColors.skyBlue),
                    ),
                  if (counts.sprout > 0)
                    Expanded(
                      flex: counts.sprout,
                      child: Container(color: VocabloomColors.primaryBlue),
                    ),
                  if (counts.seed + counts.wilted > 0)
                    Expanded(
                      flex: counts.seed + counts.wilted,
                      child: Container(color: palette.surfaceSoft),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: List.generate(stages.length, (i) {
              final item = stages[i];
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: i > 0
                      ? BoxDecoration(
                          border: Border(
                            left: BorderSide(color: palette.border),
                          ),
                        )
                      : null,
                  child: Column(
                    children: [
                      Text(
                        '${item.$2}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: item.$3,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              item.$1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// 7-day review activity bar chart.
class WeeklyActivityCard extends StatelessWidget {
  const WeeklyActivityCard({
    super.key,
    required this.activities,
    required this.accuracyPercent,
    required this.reviewedToday,
  });

  final List<DayActivity> activities;
  final int accuracyPercent;
  final int reviewedToday;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    var maxVal = 8;
    for (final a in activities) {
      if (a.count > maxVal) maxVal = a.count;
    }

    return ElevatedSurface(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ritme 7 Hari Terakhir',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
              letterSpacing: -0.2,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '$reviewedToday ulasan hari ini · akurasi $accuracyPercent%',
            style: TextStyle(fontSize: 12.5, color: palette.textSecondary),
          ),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 136),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(activities.length, (i) {
                final day = activities[i];
                final isToday = i == activities.length - 1;
                final factor = maxVal == 0 ? 0.0 : (day.count / maxVal);
                final barHeight = 12 + (72 * factor);

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${day.count}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isToday
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isToday
                              ? VocabloomColors.bloomGreen
                              : palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 22,
                        height: barHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: day.count > 0
                              ? LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: isToday
                                      ? const [
                                          VocabloomColors.bloomGreen,
                                          VocabloomColors.mintGreen,
                                        ]
                                      : const [
                                          VocabloomColors.primaryBlue,
                                          VocabloomColors.skyBright,
                                        ],
                                )
                              : null,
                          color: day.count == 0 ? palette.surfaceSoft : null,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        isToday ? 'Kini' : day.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isToday
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: isToday
                              ? palette.textPrimary
                              : palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick-launch Multiple-Choice Quiz card on Kebun.
class QuickQuizCard extends StatelessWidget {
  const QuickQuizCard({
    super.key,
    required this.counts,
    required this.onBrowseAll,
    required this.onStartQuiz,
  });

  final Map<String, int> counts;
  final VoidCallback onBrowseAll;
  final void Function(String? posKey, String title) onStartQuiz;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final totalAll = counts.values.fold<int>(0, (sum, v) => sum + v);
    final verbMeta = PartOfSpeechCatalog.byKey('verb');
    final nounMeta = PartOfSpeechCatalog.byKey('noun');

    final quickItems = [
      (null, 'Kuis Semua Kosakata', totalAll, VocabloomColors.primaryBlue),
      (
        verbMeta.key,
        'Kuis ${verbMeta.title} (${verbMeta.indonesian})',
        counts[verbMeta.key] ?? 0,
        verbMeta.accent,
      ),
      (
        nounMeta.key,
        'Kuis ${nounMeta.title} (${nounMeta.indonesian})',
        counts[nounMeta.key] ?? 0,
        nounMeta.accent,
      ),
    ];

    return ElevatedSurface(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kuis Pilihan Ganda',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    letterSpacing: -0.2,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onBrowseAll,
                child: const Text(
                  'Semua',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: VocabloomColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...List.generate(quickItems.length, (idx) {
            final item = quickItems[idx];

            return Column(
              children: [
                if (idx > 0) Divider(height: 1, color: palette.border),
                InkWell(
                  onTap: item.$3 > 0
                      ? () => onStartQuiz(item.$1, item.$2)
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: item.$4,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.$3} soal',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: VocabloomColors.primaryBlue,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// Calm reminder banner listing recurring difficult words (`leeches`).
class LeechNoteBanner extends StatelessWidget {
  const LeechNoteBanner({super.key, required this.leeches});

  final List<LeechAlert> leeches;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return LeftAccentBanner(
      accentColor: VocabloomColors.bloomGreen,
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Perlu Perhatian Khusus',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            leeches
                .map((l) => '${l.englishTerm} (${l.indonesianMeaning})')
                .join(' · '),
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
