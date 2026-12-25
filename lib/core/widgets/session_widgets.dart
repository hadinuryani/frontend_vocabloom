import 'package:material_ui/material_ui.dart';

import '../theme/vocabloom_theme.dart';
import 'tactile_components.dart';

/// Shared top progress bar for Flashcard and Multiple-Choice Quiz sessions.
class SessionTopBar extends StatelessWidget {
  const SessionTopBar({
    super.key,
    required this.current,
    required this.total,
    required this.progressColor,
    required this.closeTooltip,
    required this.onClose,
    this.trailing,
  });

  final int current;
  final int total;
  final Color progressColor;
  final String closeTooltip;
  final VoidCallback onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final progress = total <= 0 ? 0.05 : (current / total).clamp(0.05, 1.0);

    return Row(
      children: [
        IconButton(
          tooltip: closeTooltip,
          onPressed: onClose,
          icon: Icon(Icons.close_rounded, color: palette.textSecondary),
        ),
        Expanded(
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0, end: progress),
            builder: (context, val, _) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: val,
                  minHeight: 7,
                  backgroundColor: palette.surfaceSoft,
                  color: progressColor,
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$current/$total',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: palette.textSecondary,
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 2), trailing!],
      ],
    );
  }
}

/// Shared realtime two-column score bar (wrong/unmemorized vs correct/memorized)
/// used across both Flashcard and Quiz screens.
class LiveScoreBar extends StatelessWidget {
  const LiveScoreBar({
    super.key,
    required this.leftLabel,
    required this.leftCount,
    required this.rightLabel,
    required this.rightCount,
    this.pointsEarned,
  });

  final String leftLabel;
  final int leftCount;
  final String rightLabel;
  final int rightCount;
  final int? pointsEarned;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ScoreMetricColumn(
              icon: Icons.close_rounded,
              color: VocabloomColors.coralRose,
              text: '$leftLabel: $leftCount',
            ),
          ),
          Container(width: 1, height: 20, color: palette.border),
          Expanded(
            child: _ScoreMetricColumn(
              icon: Icons.check_rounded,
              color: VocabloomColors.bloomGreen,
              text: '$rightLabel: $rightCount',
            ),
          ),
          if (pointsEarned != null) ...[
            Container(width: 1, height: 20, color: palette.border),
            Expanded(
              child: _ScoreMetricColumn(
                icon: Icons.stars_rounded,
                color: VocabloomColors.primaryBlue,
                text: '+$pointsEarned poin',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScoreMetricColumn extends StatelessWidget {
  const _ScoreMetricColumn({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared two-column final session summary card for Flashcard and Quiz completion views.
class ScoreSummaryCard extends StatelessWidget {
  const ScoreSummaryCard({
    super.key,
    required this.leftCount,
    required this.leftLabel,
    required this.rightCount,
    required this.rightLabel,
    this.earnedPoints,
  });

  final int leftCount;
  final String leftLabel;
  final int rightCount;
  final String rightLabel;
  final int? earnedPoints;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return ElevatedSurface(
      padding: const EdgeInsets.symmetric(vertical: 16),
      borderRadius: 18,
      child: Row(
        children: [
          Expanded(
            child: _SummaryStat(
              value: '$leftCount',
              label: leftLabel,
              color: VocabloomColors.coralRose,
              labelColor: palette.textSecondary,
            ),
          ),
          Container(width: 1, height: 34, color: palette.border),
          Expanded(
            child: _SummaryStat(
              value: '$rightCount',
              label: rightLabel,
              color: VocabloomColors.bloomGreen,
              labelColor: palette.textSecondary,
            ),
          ),
          if (earnedPoints != null) ...[
            Container(width: 1, height: 34, color: palette.border),
            Expanded(
              child: _SummaryStat(
                value: '+$earnedPoints',
                label: 'Poin Kuis',
                color: VocabloomColors.primaryBlue,
                labelColor: palette.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.value,
    required this.label,
    required this.color,
    required this.labelColor,
  });

  final String value;
  final String label;
  final Color color;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12.5, color: labelColor)),
      ],
    );
  }
}

/// Clean card banner with a crisp flush left accent stripe.
class LeftAccentBanner extends StatelessWidget {
  const LeftAccentBanner({
    super.key,
    required this.accentColor,
    required this.child,
    this.borderRadius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.onTap,
  });

  final Color accentColor;
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedSurface(
      padding: EdgeInsets.zero,
      borderRadius: borderRadius,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4.5, color: accentColor),
              Expanded(
                child: Padding(padding: padding, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Calm mid-session exit confirmation protecting completed quiz/flashcard context.
Future<bool> confirmSessionExit(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Akhiri sesi sekarang?'),
      content: const Text(
        'Progres kata yang sudah kamu jawab tetap tersimpan.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Keluar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Lanjutkan'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
