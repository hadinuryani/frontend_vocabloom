import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/models/part_of_speech.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/tactile_components.dart';
import 'quiz_mode_screen.dart';

/// Tab 3: Hub for Flashcard & Multiple-Choice Quiz divided by Part of Speech + All Vocabulary.
class QuizHubScreen extends StatelessWidget {
  const QuizHubScreen({super.key, required this.controller});

  final VocabloomController controller;

  void _openModePicker(
    BuildContext context, {
    String? partOfSpeech,
    required String title,
    required String subtitle,
    required int totalWords,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizModeScreen(
          controller: controller,
          partOfSpeech: partOfSpeech,
          categoryTitle: title,
          categorySubtitle: subtitle,
          totalWords: totalWords,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final counts = controller.garden?.partOfSpeechCounts ?? const {};
    final totalAll = counts.values.fold<int>(0, (sum, v) => sum + v);

    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveCenter(
          maxWidth: 840,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Kuis & Latihan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Pilih kategori kosakata lalu tentukan mode Flashcard atau Pilihan Ganda',
                style: TextStyle(fontSize: 13, color: palette.textSecondary),
              ),
              const SizedBox(height: 18),
              _AllVocabularyQuizBanner(
                totalWords: totalAll,
                onTap: totalAll > 0
                    ? () => _openModePicker(
                        context,
                        title: 'Semua Kosakata',
                        subtitle: 'Campuran seluruh kelas kata',
                        totalWords: totalAll,
                      )
                    : null,
              ),
              const SizedBox(height: 20),
              Text(
                'Pilih Berdasarkan Kelas Kata',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 660 ? 2 : 1;
                  const gap = 14.0;
                  final width =
                      (constraints.maxWidth - (gap * (cols - 1))) / cols;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: PartOfSpeechCatalog.all.map((cat) {
                      final total = counts[cat.key] ?? 0;

                      return SizedBox(
                        width: width,
                        child: _QuizCategoryCard(
                          meta: cat,
                          totalWords: total,
                          onTap: total > 0
                              ? () => _openModePicker(
                                  context,
                                  partOfSpeech: cat.key,
                                  title: cat.title,
                                  subtitle: cat.indonesian,
                                  totalWords: total,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllVocabularyQuizBanner extends StatelessWidget {
  const _AllVocabularyQuizBanner({
    required this.totalWords,
    required this.onTap,
  });

  final int totalWords;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                VocabloomColors.royalBlue,
                VocabloomColors.primaryBlue,
                VocabloomColors.skyBlue,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: VocabloomColors.primaryBlue.withValues(alpha: 0.24),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CAMPURAN SEMUA KELAS KATA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: VocabloomColors.onGradientMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Semua Kosakata',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$totalWords kosakata · Flashcard & Pilihan Ganda',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.86),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: VocabloomColors.mintGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: VocabloomColors.inkNavy,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizCategoryCard extends StatelessWidget {
  const _QuizCategoryCard({
    required this.meta,
    required this.totalWords,
    required this.onTap,
  });

  final PartOfSpeechMeta meta;
  final int totalWords;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return ElevatedSurface(
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: meta.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.title,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta.indonesian,
                  style: TextStyle(fontSize: 13, color: palette.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            '$totalWords kata',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: totalWords > 0 ? meta.accent : palette.textSecondary,
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: palette.textSecondary,
          ),
        ],
      ),
    );
  }
}
