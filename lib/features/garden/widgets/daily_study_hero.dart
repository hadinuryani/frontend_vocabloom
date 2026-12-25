import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/models/vocabloom_models.dart';
import '../../../core/theme/vocabloom_theme.dart';
import '../../../core/widgets/tactile_components.dart';
import '../../../core/widgets/vocabloom_tree.dart';

/// Primary blue gradient hero card showing today's review progress ring
/// and the "Mulai Sesi Hafalan" call-to-action button.
class DailyStudyHero extends StatelessWidget {
  const DailyStudyHero({
    super.key,
    required this.garden,
    required this.user,
    required this.onStartStudy,
  });

  final GardenOverview garden;
  final VocabUser user;
  final void Function(String direction) onStartStudy;

  @override
  Widget build(BuildContext context) {
    final target = math.max(5, user.dailyNewLimit);
    final done = garden.reviewedToday;
    final ratio = (done / target).clamp(0.0, 1.0);
    final due = garden.dueNowCount;
    final seeds = garden.counts.seed;
    final treeStage = VocabloomTreeStages.byLevel(garden.treeGrowth.level);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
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
            color: VocabloomColors.primaryBlue.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 78,
                height: 78,
                child: CustomPaint(
                  painter: _WateringRingPainter(progress: ratio),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(11),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$done/$target',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const Text(
                              'hari ini',
                              style: TextStyle(
                                color: VocabloomColors.onGradientMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SESI HARIAN',
                      style: TextStyle(
                        color: VocabloomColors.onGradientMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      due > 0
                          ? '$due kartu siap diulang & $seeds benih baru'
                          : '$seeds benih kosakata baru siap dipelajari',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.24,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      treeStage.cheerLine,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VocabloomColors.onGradientMuted,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TactileButton(
            color: VocabloomColors.mintGreen,
            ledgeColor: VocabloomColors.bloomGreen,
            foregroundColor: VocabloomColors.inkNavy,
            onPressed: () => onStartStudy(user.studyDirection),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_arrow_rounded, size: 22),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Mulai Sesi Hafalan',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WateringRingPainter extends CustomPainter {
  const _WateringRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 4.5;

    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = math.max(0.06, progress) * 2 * math.pi;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final progressPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 1.5 * math.pi,
        colors: [
          VocabloomColors.mintGreen,
          VocabloomColors.sunlightYellow,
          VocabloomColors.mintGreen,
        ],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6.5;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _WateringRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
