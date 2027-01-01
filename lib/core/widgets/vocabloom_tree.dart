import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/vocabloom_models.dart';
import '../theme/vocabloom_theme.dart';
import 'tree_evolution_painter.dart';

@immutable
class TreeStageMeta {
  const TreeStageMeta({
    required this.level,
    required this.name,
    required this.rangeLabel,
    required this.minPercent,
    required this.cheerLine,
  });

  final int level;
  final String name;
  final String rangeLabel;
  final int minPercent;
  final String cheerLine;
}

abstract final class VocabloomTreeStages {
  static const int maxLevel = 10;

  static const List<TreeStageMeta> all = [
    TreeStageMeta(
      level: 1,
      name: 'Tunas Awal',
      rangeLabel: '0–9%',
      minPercent: 0,
      cheerLine: 'Siram kosakatamu agar tunas mulai tumbuh besar!',
    ),
    TreeStageMeta(
      level: 2,
      name: 'Tunas Tumbuh',
      rangeLabel: '10–19%',
      minPercent: 10,
      cheerLine: 'Batang tunasmu makin tinggi, lanjutkan hafalan hari ini!',
    ),
    TreeStageMeta(
      level: 3,
      name: 'Tunas Muda',
      rangeLabel: '20–29%',
      minPercent: 20,
      cheerLine: 'Kuncup barumu siap mekar, jaga ritme belajarmu!',
    ),
    TreeStageMeta(
      level: 4,
      name: 'Bibit Berdaun',
      rangeLabel: '30–39%',
      minPercent: 30,
      cheerLine: 'Daun-daun segar mulai bermunculan, keren!',
    ),
    TreeStageMeta(
      level: 5,
      name: 'Tanaman Ranting',
      rangeLabel: '40–49%',
      minPercent: 40,
      cheerLine: 'Rantingmu makin kuat menopang kosakata baru!',
    ),
    TreeStageMeta(
      level: 6,
      name: 'Pohon Muda',
      rangeLabel: '50–59%',
      minPercent: 50,
      cheerLine: 'Separuh perjalanan! Pohon kosakatamu mulai terbentuk!',
    ),
    TreeStageMeta(
      level: 7,
      name: 'Pohon Rimba',
      rangeLabel: '60–69%',
      minPercent: 60,
      cheerLine: 'Kanopimu makin lebar dan teduh, terus bertumbuh!',
    ),
    TreeStageMeta(
      level: 8,
      name: 'Pohon Rindang',
      rangeLabel: '70–79%',
      minPercent: 70,
      cheerLine: 'Kuncup bunga emas mulai terlihat di pohon rindangmu!',
    ),
    TreeStageMeta(
      level: 9,
      name: 'Pohon Berbunga',
      rangeLabel: '80–89%',
      minPercent: 80,
      cheerLine: 'Selangkah lagi menuju puncak! Bunga emasmu bermekaran!',
    ),
    TreeStageMeta(
      level: 10,
      name: 'Pohon Vocabloom Agung',
      rangeLabel: '90–100%',
      minPercent: 90,
      cheerLine: 'Pohon kosakatamu rindang & agung penuh cahaya! Pertahankan!',
    ),
  ];

  static TreeStageMeta byLevel(int level) => all[level.clamp(1, maxLevel) - 1];

  /// Returns how many additional memorized words are needed to reach the next tree level.
  static int wordsUntilNextLevel(TreeGrowth tree) {
    if (tree.level >= maxLevel || tree.totalCount <= 0) return 0;
    final nextMinPercent = all[tree.level].minPercent;
    final requiredLearned = ((nextMinPercent * tree.totalCount) / 100).ceil();
    final remaining = requiredLearned - tree.learnedCount;
    return remaining > 0 ? remaining : 1;
  }
}

/// Circular Vocabloom Tree Evolution Avatar (Level 1 -> Level 10).
/// Automatically transitions smoothly whenever the user's memorization % levels up.
class VocabloomTreeAvatar extends StatefulWidget {
  const VocabloomTreeAvatar({
    super.key,
    required this.level,
    this.size = 52,
    this.animate = true,
  });

  final int level;
  final double size;
  final bool animate;

  @override
  State<VocabloomTreeAvatar> createState() => _VocabloomTreeAvatarState();
}

class _VocabloomTreeAvatarState extends State<VocabloomTreeAvatar>
    with SingleTickerProviderStateMixin {
  AnimationController? _bobCtrl;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _bobCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2600),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ctrl = _bobCtrl;
    if (ctrl == null) return;
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnim) {
      if (ctrl.isAnimating) ctrl.stop();
    } else if (!ctrl.isAnimating) {
      ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bobCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clampedLevel = widget.level.clamp(1, VocabloomTreeStages.maxLevel);

    final badge = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: VocabloomColors.primaryBlue.withValues(alpha: 0.22),
            blurRadius: widget.size * 0.24,
            offset: Offset(0, widget.size * 0.08),
          ),
        ],
      ),
      child: ClipOval(
        child: AnimatedSwitcher(
          duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              ? Duration.zero
              : const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.82, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: CustomPaint(
            key: ValueKey<int>(clampedLevel),
            size: Size.square(widget.size),
            painter: TreeEvolutionPainter(level: clampedLevel),
          ),
        ),
      ),
    );

    if (_bobCtrl == null || MediaQuery.disableAnimationsOf(context)) {
      return badge;
    }

    return AnimatedBuilder(
      animation: _bobCtrl!,
      builder: (context, child) {
        final dy = math.sin(_bobCtrl!.value * math.pi) * -2.2;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: badge,
    );
  }
}

/// Opens a bottom sheet showing the automatic 10-stage tree growth roadmap & current progress.
Future<void> showTreeGrowthSheet(
  BuildContext context, {
  required TreeGrowth tree,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: VocabloomPalette.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      final palette = VocabloomPalette.of(ctx);
      final currentMeta = VocabloomTreeStages.byLevel(tree.level);
      final toNext = VocabloomTreeStages.wordsUntilNextLevel(tree);

      return ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    VocabloomTreeAvatar(
                      level: tree.level,
                      size: 60,
                      animate: false,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Level ${tree.level} · ${currentMeta.name}',
                            style: TextStyle(
                              fontSize: 18.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${tree.learnedCount}/${tree.totalCount} kosakata hafal (${tree.masteryPercent}%)',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: VocabloomColors.bloomGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (tree.masteryPercent / 100).clamp(0.03, 1.0),
                    minHeight: 7,
                    backgroundColor: palette.surfaceSoft,
                    color: VocabloomColors.sproutGreen,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tree.level >= VocabloomTreeStages.maxLevel
                      ? 'Selamat! Pohon kosakatamu sudah mencapai level tertinggi.'
                      : 'Hafalkan $toNext kata lagi untuk naik ke Level ${tree.level + 1} (${VocabloomTreeStages.byLevel(tree.level + 1).name}).',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Perkembangan Pohon (10 Level)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...VocabloomTreeStages.all.map(
                  (stage) => _TreeStageRow(
                    stage: stage,
                    reached: tree.level >= stage.level,
                    isCurrent: tree.level == stage.level,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _TreeStageRow extends StatelessWidget {
  const _TreeStageRow({
    required this.stage,
    required this.reached,
    required this.isCurrent,
  });

  final TreeStageMeta stage;
  final bool reached;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isCurrent
              ? VocabloomColors.primaryBlue.withValues(
                  alpha: palette.isDark ? 0.16 : 0.06,
                )
              : palette.surfaceSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCurrent
                ? VocabloomColors.primaryBlue.withValues(alpha: 0.45)
                : palette.border,
            width: isCurrent ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Opacity(
              opacity: reached ? 1.0 : 0.45,
              child: VocabloomTreeAvatar(
                level: stage.level,
                size: 42,
                animate: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Level ${stage.level} · ${stage.name}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isCurrent
                          ? VocabloomColors.primaryBlue
                          : palette.textPrimary,
                    ),
                  ),
                  Text(
                    'Target hafalan ${stage.rangeLabel}',
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isCurrent)
              const Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: VocabloomColors.primaryBlue,
              )
            else if (reached)
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: VocabloomColors.bloomGreen,
              )
            else
              Icon(
                Icons.lock_outline_rounded,
                size: 17,
                color: palette.textSecondary.withValues(alpha: 0.7),
              ),
          ],
        ),
      ),
    );
  }
}
