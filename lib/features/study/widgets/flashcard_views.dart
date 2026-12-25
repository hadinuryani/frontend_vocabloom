import 'package:material_ui/material_ui.dart';

import '../../../core/models/vocabloom_models.dart';
import '../../../core/theme/vocabloom_theme.dart';
import '../../../core/widgets/session_widgets.dart';
import '../../../core/widgets/tactile_components.dart';
import '../../../core/widgets/vocabloom_tree.dart';

/// Pure front face of the Flashcard: prompt word, POS, swap direction button.
class FlashcardFront extends StatelessWidget {
  const FlashcardFront({
    super.key,
    required this.item,
    required this.direction,
    this.focusPartOfSpeech,
    required this.onSwapDirection,
  });

  final StudyQueueItem item;
  final String direction;
  final String? focusPartOfSpeech;
  final VoidCallback onSwapDirection;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final isEnToId = direction == 'en_to_id';
    final prompt = isEnToId
        ? item.card.englishTerm
        : item.card.indonesianMeaning;
    final dirLabel = isEnToId ? 'INGGRIS → INDONESIA' : 'INDONESIA → INGGRIS';
    final kicker = (focusPartOfSpeech != null && focusPartOfSpeech!.isNotEmpty)
        ? '${focusPartOfSpeech!.toUpperCase()}  ·  $dirLabel'
        : dirLabel;

    return _FlashcardShell(
      borderColor: palette.border,
      shadowColor: VocabloomColors.primaryBlue.withValues(alpha: 0.09),
      accentGradient: const [
        VocabloomColors.primaryBlue,
        VocabloomColors.skyBright,
      ],
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'Tukar arah bahasa',
                  child: InkWell(
                    onTap: onSwapDirection,
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              kicker,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            Icons.swap_horiz_rounded,
                            size: 17,
                            color: palette.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StageDotLabel(stage: item.effectiveStage),
            ],
          ),
          const Spacer(),
          Text(
            prompt,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isEnToId ? 42 : 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              height: 1.15,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item.card.partOfSpeech,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: palette.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            'Ketuk kartu untuk melihat arti',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pure back face of the Flashcard: ONLY the meaning (`ARTI`) and reference word.
class FlashcardBack extends StatelessWidget {
  const FlashcardBack({super.key, required this.item, required this.direction});

  final StudyQueueItem item;
  final String direction;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final isEnToId = direction == 'en_to_id';
    final answerText = isEnToId
        ? item.card.indonesianMeaning
        : item.card.englishTerm;
    final subText = isEnToId
        ? item.card.englishTerm
        : item.card.indonesianMeaning;

    return _FlashcardShell(
      borderColor: VocabloomColors.sproutGreen.withValues(alpha: 0.55),
      borderWidth: 1.5,
      shadowColor: VocabloomColors.sproutGreen.withValues(alpha: 0.12),
      accentGradient: const [
        VocabloomColors.bloomGreen,
        VocabloomColors.mintGreen,
      ],
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'ARTI',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: VocabloomColors.bloomGreen.withValues(alpha: 0.92),
                ),
              ),
              const Spacer(),
              StageDotLabel(stage: item.effectiveStage),
            ],
          ),
          const Spacer(),
          Text(
            answerText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isEnToId ? 30 : 40,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.22,
              color: VocabloomColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            subText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.card.partOfSpeech,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5, color: palette.textSecondary),
          ),
          const Spacer(),
          Text(
            'Ketuk kartu untuk kembali',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlashcardShell extends StatelessWidget {
  const _FlashcardShell({
    required this.borderColor,
    required this.shadowColor,
    required this.accentGradient,
    required this.child,
    this.borderWidth = 1.0,
  });

  final Color borderColor;
  final Color shadowColor;
  final List<Color> accentGradient;
  final Widget child;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: Column(
          children: [
            Container(
              height: 5,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: accentGradient),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 20, 26, 24),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3 bottom thumb-zone buttons: Belum Hafal · Speaker · Selanjutnya (Hafal).
class StudyBottomControls extends StatelessWidget {
  const StudyBottomControls({
    super.key,
    required this.dragOffsetX,
    required this.onForgot,
    required this.onPlay,
    required this.onPlaySlow,
    required this.onNext,
  });

  final double dragOffsetX;
  final VoidCallback onForgot;
  final VoidCallback onPlay;
  final VoidCallback onPlaySlow;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final highlightLeft = dragOffsetX < -40;
    final highlightRight = dragOffsetX > 40;

    return Row(
      children: [
        Expanded(
          child: AnimatedScale(
            duration: const Duration(milliseconds: 120),
            scale: highlightLeft ? 1.05 : 1.0,
            child: TactileButton(
              key: const Key('flashcard_forgot_btn'),
              color: VocabloomColors.coralRose,
              ledgeColor: VocabloomColors.coralRoseShadow,
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              onPressed: onForgot,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.close_rounded, size: 17),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Belum Hafal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: 'Dengar pelafalan (tekan lama untuk lambat)',
          child: SizedBox(
            width: 58,
            child: TactileButton(
              key: const Key('flashcard_play_btn'),
              color: VocabloomColors.primaryBlue,
              ledgeColor: VocabloomColors.primaryBlueShadow,
              borderRadius: 18,
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: onPlay,
              onLongPress: onPlaySlow,
              child: const Icon(Icons.volume_up_rounded, size: 24),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedScale(
            duration: const Duration(milliseconds: 120),
            scale: highlightRight ? 1.05 : 1.0,
            child: TactileButton(
              key: const Key('flashcard_known_btn'),
              color: VocabloomColors.sproutGreen,
              ledgeColor: VocabloomColors.bloomGreenShadow,
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              onPressed: onNext,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_rounded, size: 17),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Hafal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class StudyEmptyView extends StatelessWidget {
  const StudyEmptyView({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Center(
      child: ResponsiveCenter(
        maxWidth: 400,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 56,
              color: VocabloomColors.bloomGreen,
            ),
            const SizedBox(height: 16),
            Text(
              'Semua Tunas Sudah Segar',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tidak ada kartu jatuh tempo tersisa untuk saat ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 24),
            TactileButton(
              onPressed: onBack,
              child: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }
}

class StudyCompletedView extends StatelessWidget {
  const StudyCompletedView({
    super.key,
    required this.treeLevel,
    required this.correctCount,
    required this.wrongCount,
    required this.onRetry,
    required this.onDone,
  });

  final int treeLevel;
  final int correctCount;
  final int wrongCount;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final total = correctCount + wrongCount;
    final accuracy = total == 0 ? 100 : ((correctCount * 100) / total).round();

    return Center(
      child: ResponsiveCenter(
        maxWidth: 420,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VocabloomTreeAvatar(level: treeLevel, size: 92),
            const SizedBox(height: 20),
            Text(
              'Sesi Selesai!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Akurasi hafalanmu $accuracy% dari $total percobaan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: palette.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 22),
            ScoreSummaryCard(
              leftCount: wrongCount,
              leftLabel: 'Belum Hafal',
              rightCount: correctCount,
              rightLabel: 'Hafal',
            ),
            const SizedBox(height: 24),
            TactileButton(
              color: VocabloomColors.sproutGreen,
              ledgeColor: VocabloomColors.bloomGreenShadow,
              onPressed: onDone,
              child: const Text('Kembali ke Beranda'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: onRetry,
              child: const Text(
                'Ulangi Sesi',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: VocabloomColors.primaryBlue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
