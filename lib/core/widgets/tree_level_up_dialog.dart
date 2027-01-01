import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/vocabloom_models.dart';
import '../theme/vocabloom_theme.dart';
import 'tactile_components.dart';
import 'tree_evolution_painter.dart';
import 'vocabloom_tree.dart';

/// Displays an animated celebration popup whenever the user's Vocabloom tree
/// grows to a higher level (`fromLevel` -> `toLevel`).
Future<void> showTreeLevelUpDialog(
  BuildContext context, {
  required TreeLevelUpEvent event,
  VoidCallback? onInspectStages,
}) {
  final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup notifikasi pohon tumbuh',
    barrierColor: Colors.black.withValues(alpha: 0.56),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 300),
    pageBuilder: (dialogContext, _, _) {
      return _TreeLevelUpDialog(event: event, onInspectStages: onInspectStages);
    },
    transitionBuilder: (dialogContext, animation, _, child) {
      if (reduceMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _TreeLevelUpDialog extends StatefulWidget {
  const _TreeLevelUpDialog({required this.event, this.onInspectStages});

  final TreeLevelUpEvent event;
  final VoidCallback? onInspectStages;

  @override
  State<_TreeLevelUpDialog> createState() => _TreeLevelUpDialogState();
}

class _TreeLevelUpDialogState extends State<_TreeLevelUpDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _growthCtrl;
  bool _hapticFired = false;

  @override
  void initState() {
    super.initState();
    _growthCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..addListener(_handleGrowthTick);
  }

  void _handleGrowthTick() {
    if (!_hapticFired && _growthCtrl.value >= 0.42) {
      _hapticFired = true;
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _growthCtrl.value = 1.0;
    } else if (_growthCtrl.value == 0.0 && !_growthCtrl.isAnimating) {
      _growthCtrl.forward();
    }
  }

  @override
  void dispose() {
    _growthCtrl.removeListener(_handleGrowthTick);
    _growthCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final event = widget.event;
    final fromMeta = VocabloomTreeStages.byLevel(event.fromLevel);
    final toMeta = VocabloomTreeStages.byLevel(event.toLevel);
    final tree = event.tree;
    final isMax = event.toLevel >= VocabloomTreeStages.maxLevel;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            key: const Key('tree_level_up_dialog'),
            color: palette.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
              side: BorderSide(
                color:
                    (isMax
                            ? VocabloomColors.warmAmber
                            : VocabloomColors.sproutGreen)
                        .withValues(alpha: palette.isDark ? 0.55 : 0.42),
                width: 1.6,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top celebration stage with animated growth burst & morphing tree
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: palette.isDark
                            ? [
                                const Color(0xFF102A24),
                                const Color(0xFF12233B),
                                palette.surface,
                              ]
                            : [
                                const Color(0xFFECFDF5),
                                const Color(0xFFEFF6FF),
                                palette.surface,
                              ],
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isMax
                                  ? const [Color(0xFFF59E0B), Color(0xFF10B981)]
                                  : const [
                                      VocabloomColors.bloomGreen,
                                      VocabloomColors.skyBlue,
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isMax
                                    ? Icons.auto_awesome_rounded
                                    : Icons.park_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isMax ? 'LEVEL MAKSIMAL!' : 'POHON TUMBUH!',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: 196,
                          height: 158,
                          child: AnimatedBuilder(
                            animation: _growthCtrl,
                            builder: (context, _) {
                              final t = _growthCtrl.value;
                              final isNewTree = t >= 0.42;

                              double treeScale;
                              double treeDy;
                              if (!isNewTree) {
                                final p = (t / 0.42).clamp(0.0, 1.0);
                                treeScale =
                                    1.0 - 0.12 * Curves.easeInOut.transform(p);
                                treeDy = 4.0 * p;
                              } else {
                                final p = ((t - 0.42) / 0.58).clamp(0.0, 1.0);
                                final bounce = Curves.elasticOut.transform(p);
                                treeScale = 0.72 + (0.28 * bounce);
                                treeDy = (1.0 - bounce) * 10.0;
                              }

                              final activeLevel = isNewTree
                                  ? event.toLevel
                                  : event.fromLevel;

                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _GrowthCelebrationPainter(
                                        progress: t,
                                        isMax: isMax,
                                      ),
                                    ),
                                  ),
                                  Transform.translate(
                                    offset: Offset(0, treeDy),
                                    child: Transform.scale(
                                      scale: treeScale,
                                      child: Container(
                                        width: 112,
                                        height: 112,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  (isNewTree
                                                          ? VocabloomColors
                                                                .sproutGreen
                                                          : VocabloomColors
                                                                .primaryBlue)
                                                      .withValues(
                                                        alpha: isNewTree
                                                            ? 0.34
                                                            : 0.2,
                                                      ),
                                              blurRadius: isNewTree ? 28 : 16,
                                              spreadRadius: isNewTree ? 2 : 0,
                                            ),
                                          ],
                                        ),
                                        child: ClipOval(
                                          child: CustomPaint(
                                            key: ValueKey<int>(activeLevel),
                                            size: const Size.square(112),
                                            painter: TreeEvolutionPainter(
                                              level: activeLevel,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Level transition chip: Lv. X -> Lv. Y
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceSoft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lv. ${fromMeta.level}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.textSecondary,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: VocabloomColors.bloomGreen,
                                ),
                              ),
                              Text(
                                'Lv. ${toMeta.level}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: VocabloomColors.bloomGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Details, mastery progress bar, and action buttons
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          toMeta.name,
                          key: const Key('tree_level_up_stage_name'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          toMeta.cheerLine,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceSoft,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: palette.border),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${tree.learnedCount}/${tree.totalCount} kosakata hafal',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${tree.masteryPercent}%',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: VocabloomColors.bloomGreen,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              AnimatedBuilder(
                                animation: _growthCtrl,
                                builder: (context, _) {
                                  final fillT = const Interval(
                                    0.42,
                                    0.95,
                                    curve: Curves.easeOutCubic,
                                  ).transform(_growthCtrl.value);
                                  final target = (tree.masteryPercent / 100)
                                      .clamp(0.04, 1.0);
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: (target * fillT).clamp(0.02, 1.0),
                                      minHeight: 7,
                                      backgroundColor: palette.border,
                                      color: VocabloomColors.sproutGreen,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        TactileButton(
                          key: const Key('tree_level_up_continue_btn'),
                          color: VocabloomColors.sproutGreen,
                          ledgeColor: VocabloomColors.bloomGreenShadow,
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Lanjutkan Belajar'),
                        ),
                        if (widget.onInspectStages != null) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            key: const Key('tree_level_up_stages_btn'),
                            onPressed: () {
                              Navigator.of(context).pop();
                              widget.onInspectStages?.call();
                            },
                            child: const Text(
                              'Lihat 10 Tahap Pohon',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: VocabloomColors.primaryBlue,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders radial growth light rings, sprouting leaf droplets, and golden sparkles
/// around the evolving Vocabloom tree badge.
class _GrowthCelebrationPainter extends CustomPainter {
  const _GrowthCelebrationPainter({
    required this.progress,
    required this.isMax,
  });

  final double progress;
  final bool isMax;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Phase 1: Soft gathering aura before evolution
    if (progress < 0.45) {
      final p = (progress / 0.45).clamp(0.0, 1.0);
      final auraRadius = 56 + (12 * math.sin(p * math.pi));
      canvas.drawCircle(
        center,
        auraRadius,
        Paint()
          ..color = VocabloomColors.mintGreen.withValues(alpha: 0.22 * p)
          ..style = PaintingStyle.fill,
      );
    }

    // Phase 2+: Expanding shockwave rings & burst particles after t = 0.40
    if (progress >= 0.40) {
      final burstT = ((progress - 0.40) / 0.60).clamp(0.0, 1.0);
      final eased = Curves.easeOutCubic.transform(burstT);

      // Primary expanding ring
      final ringRadius = 54 + (38 * eased);
      final ringAlpha = (1.0 - eased).clamp(0.0, 1.0) * 0.55;
      if (ringAlpha > 0.01) {
        canvas.drawCircle(
          center,
          ringRadius,
          Paint()
            ..color =
                (isMax
                        ? VocabloomColors.sunlightYellow
                        : VocabloomColors.sproutGreen)
                    .withValues(alpha: ringAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2 * (1.0 - eased * 0.6),
        );
      }

      // Secondary inner ring
      if (burstT > 0.12) {
        final innerT = ((burstT - 0.12) / 0.88).clamp(0.0, 1.0);
        final innerEased = Curves.easeOutQuad.transform(innerT);
        final innerAlpha = (1.0 - innerEased).clamp(0.0, 1.0) * 0.35;
        canvas.drawCircle(
          center,
          52 + (26 * innerEased),
          Paint()
            ..color = VocabloomColors.skyBright.withValues(alpha: innerAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      // 12 radial sprouting particles (leaves + golden stars)
      const particleCount = 12;
      const colors = [
        VocabloomColors.sproutGreen,
        VocabloomColors.sunlightYellow,
        VocabloomColors.mintGreen,
        VocabloomColors.skyBright,
        VocabloomColors.warmAmber,
      ];

      for (var i = 0; i < particleCount; i++) {
        final angle = (i * (2 * math.pi / particleCount)) - math.pi / 2;
        final speed = (i.isEven ? 34.0 : 25.0);
        final dist = 54.0 + (speed * eased);
        final liftY = -8.0 * eased;
        final px = center.dx + math.cos(angle) * dist;
        final py = center.dy + math.sin(angle) * dist + liftY;
        final fade = (1.0 - math.pow(burstT, 1.8)).clamp(0.0, 1.0).toDouble();
        if (fade <= 0.02) continue;

        final color = colors[i % colors.length].withValues(alpha: fade * 0.92);
        final paint = Paint()..color = color;

        if (i.isEven) {
          // Small stylized sprouting leaf oval tilted along its trajectory
          canvas.save();
          canvas.translate(px, py);
          canvas.rotate(angle + math.pi / 2);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: 5.5 * (0.7 + 0.3 * fade),
              height: 9.5 * (0.7 + 0.3 * fade),
            ),
            paint,
          );
          canvas.restore();
        } else {
          // Sparkling golden/sky circle droplet
          canvas.drawCircle(
            Offset(px, py),
            (3.4 * (0.65 + 0.35 * fade)),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthCelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isMax != isMax;
}
