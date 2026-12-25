import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/direction_picker_sheet.dart';
import '../../core/widgets/tactile_components.dart';
import '../study/study_session_screen.dart';
import 'quiz_session_screen.dart';

/// Mode picker shown after selecting a vocabulary category on the Kuis tab.
/// Offers Flashcard, Pilihan Ganda, Dengan Suara (Audio), and Isian (Typing).
class QuizModeScreen extends StatelessWidget {
  const QuizModeScreen({
    super.key,
    required this.controller,
    required this.categoryTitle,
    required this.categorySubtitle,
    required this.totalWords,
    this.partOfSpeech,
  });

  final VocabloomController controller;
  final String categoryTitle;
  final String categorySubtitle;
  final int totalWords;
  final String? partOfSpeech;

  Future<void> _launchFlashcard(BuildContext context) async {
    final choice = await showSessionSetupSheet(
      context,
      title: 'Flashcard · $categoryTitle',
      currentDefault: controller.user?.studyDirection ?? 'mixed',
      maxAvailable: totalWords,
    );
    if (choice == null || !context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudySessionScreen(
          controller: controller,
          partOfSpeech: partOfSpeech,
          sessionTitle: 'Flashcard $categoryTitle',
          directionOverride: choice.direction,
          questionLimit: choice.questionCount,
        ),
      ),
    );
  }

  Future<void> _launchMultipleChoice(BuildContext context) async {
    final choice = await showSessionSetupSheet(
      context,
      title: 'Pilihan Ganda · $categoryTitle',
      currentDefault: controller.user?.studyDirection ?? 'en_to_id',
      maxAvailable: totalWords,
    );
    if (choice == null || !context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizSessionScreen(
          controller: controller,
          partOfSpeech: partOfSpeech,
          quizTitle: 'Kuis $categoryTitle',
          direction: choice.direction,
          questionLimit: choice.questionCount,
        ),
      ),
    );
  }

  Future<void> _launchAudioQuiz(BuildContext context) async {
    final choice = await showSessionSetupSheet(
      context,
      title: 'Dengan Suara · $categoryTitle',
      includeDirection: false,
      maxAvailable: totalWords,
    );
    if (choice == null || !context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizSessionScreen(
          controller: controller,
          partOfSpeech: partOfSpeech,
          quizTitle: 'Kuis Suara $categoryTitle',
          direction: 'en_to_id',
          mode: QuizPracticeMode.audioChoice,
          questionLimit: choice.questionCount,
        ),
      ),
    );
  }

  Future<void> _launchTypingQuiz(BuildContext context) async {
    final choice = await showSessionSetupSheet(
      context,
      title: 'Isian · $categoryTitle',
      currentDefault: controller.user?.studyDirection ?? 'id_to_en',
      maxAvailable: totalWords,
    );
    if (choice == null || !context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizSessionScreen(
          controller: controller,
          partOfSpeech: partOfSpeech,
          quizTitle: 'Kuis Isian $categoryTitle',
          direction: choice.direction,
          mode: QuizPracticeMode.typing,
          questionLimit: choice.questionCount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    final modes = [
      _ModeCardSpec(
        cardKey: const Key('quiz_mode_flashcard'),
        title: 'Flashcard',
        description: 'Balik kartu 3D untuk menguji ingatan kosakata dan artinya secara cepat.',
        icon: Icons.style_rounded,
        accent: VocabloomColors.primaryBlue,
        enabled: totalWords > 0,
        onTap: totalWords > 0 ? () => _launchFlashcard(context) : null,
      ),
      _ModeCardSpec(
        cardKey: const Key('quiz_mode_multiple_choice'),
        title: 'Pilihan Ganda',
        description: 'Tebak arti yang tepat dari 4 opsi jawaban A–D dengan skor langsung.',
        icon: Icons.checklist_rounded,
        accent: VocabloomColors.sproutGreen,
        enabled: totalWords > 0,
        onTap: totalWords > 0 ? () => _launchMultipleChoice(context) : null,
      ),
      _ModeCardSpec(
        cardKey: const Key('quiz_mode_audio'),
        title: 'Dengan Suara',
        description: 'Dengarkan pelafalan bahasa Inggris lalu pilih arti Indonesianya tanpa melihat teks.',
        icon: Icons.graphic_eq_rounded,
        accent: VocabloomColors.skyBlue,
        enabled: totalWords > 0,
        onTap: totalWords > 0 ? () => _launchAudioQuiz(context) : null,
      ),
      _ModeCardSpec(
        cardKey: const Key('quiz_mode_typing'),
        title: 'Isian',
        description: 'Ketik langsung kata bahasa Inggris atau arti Indonesianya untuk daya ingat aktif.',
        icon: Icons.keyboard_alt_outlined,
        accent: VocabloomColors.bloomGreen,
        enabled: totalWords > 0,
        onTap: totalWords > 0 ? () => _launchTypingQuiz(context) : null,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 820,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            categoryTitle,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            '$categorySubtitle · $totalWords kosakata',
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(
                  'Pilih Mode Latihan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tentukan cara berlatih yang ingin kamu gunakan untuk kategori ini',
                  style: TextStyle(fontSize: 13, color: palette.textSecondary),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 600 ? 2 : 1;
                    const gap = 14.0;
                    final width =
                        (constraints.maxWidth - (gap * (cols - 1))) / cols;

                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: modes.map((mode) {
                        return SizedBox(
                          width: width,
                          child: _QuizModeCard(spec: mode),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCardSpec {
  const _ModeCardSpec({
    required this.cardKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.enabled,
    this.onTap,
  });

  final Key cardKey;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final bool enabled;
  final VoidCallback? onTap;
}

class _QuizModeCard extends StatelessWidget {
  const _QuizModeCard({required this.spec});

  final _ModeCardSpec spec;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final active = spec.enabled && spec.onTap != null;

    return Opacity(
      key: spec.cardKey,
      opacity: active ? 1.0 : 0.62,
      child: ElevatedSurface(
        padding: const EdgeInsets.all(20),
        color: active ? palette.surface : palette.surfaceSoft,
        borderColor: active
            ? spec.accent.withValues(alpha: palette.isDark ? 0.35 : 0.24)
            : palette.border,
        onTap: active ? spec.onTap : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  spec.icon,
                  size: 26,
                  color: active ? spec.accent : palette.textSecondary,
                ),
                const Spacer(),
                Icon(Icons.arrow_forward_rounded, size: 19, color: spec.accent),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              spec.title,
              style: TextStyle(
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              spec.description,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
