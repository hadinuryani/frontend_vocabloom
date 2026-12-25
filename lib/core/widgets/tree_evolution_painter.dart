import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom vector painter rendering all 10 circular Vocabloom Tree Evolution levels
/// from Level 1 (Tunas Awal) through Level 10 (Pohon Vocabloom Agung).
class TreeEvolutionPainter extends CustomPainter {
  const TreeEvolutionPainter({required this.level});

  final int level;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;
    canvas.save();
    canvas.scale(s, s);

    const fullRect = Rect.fromLTWH(0, 0, 100, 100);
    final isMax = level >= 10;

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isMax
            ? const [Color(0xFF38BDF8), Color(0xFF1D4ED8), Color(0xFF312E81)]
            : const [Color(0xFF38BDF8), Color(0xFF2563EB), Color(0xFF3730A3)],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(fullRect);
    canvas.drawCircle(const Offset(50, 50), 50, bgPaint);

    canvas.save();
    canvas.clipPath(Path()..addOval(const Rect.fromLTWH(1, 1, 98, 98)));

    final glossPath = Path()
      ..moveTo(18, 18)
      ..cubicTo(36, 9, 64, 9, 82, 18)
      ..cubicTo(64, 26, 36, 26, 18, 18)
      ..close();
    canvas.drawPath(
      glossPath,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );

    switch (level.clamp(1, 10)) {
      case 1:
        _paintLevel1TunasAwal(canvas);
      case 2:
        _paintLevel2TunasTumbuh(canvas);
      case 3:
        _paintLevel3TunasMuda(canvas);
      case 4:
        _paintLevel4BibitBerdaun(canvas);
      case 5:
        _paintLevel5TanamanRanting(canvas);
      case 6:
        _paintLevel6PohonMuda(canvas);
      case 7:
        _paintLevel7PohonRimba(canvas);
      case 8:
        _paintLevel8PohonRindang(canvas);
      case 9:
        _paintLevel9PohonBerbunga(canvas);
      default:
        _paintLevel10PohonVocabloomAgung(canvas);
    }

    canvas.restore();

    canvas.drawCircle(
      const Offset(50, 50),
      48.6,
      Paint()
        ..color = (isMax ? const Color(0xFFFDE047) : Colors.white).withValues(
          alpha: isMax ? 0.55 : 0.25,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    canvas.restore();
  }

  Paint _leafGradientPaint(Rect bounds, {bool bright = false}) {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: bright
            ? const [Color(0xFFECFCCB), Color(0xFF4ADE80), Color(0xFF16A34A)]
            : const [Color(0xFFBEF264), Color(0xFF22C55E), Color(0xFF15803D)],
      ).createShader(bounds);
  }

  Paint _canopyDarkPaint(Rect bounds) {
    return Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF16A34A), Color(0xFF14532D)],
      ).createShader(bounds);
  }

  Paint _soilPaint(Rect bounds) {
    return Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFA16207), Color(0xFF451A03)],
      ).createShader(bounds);
  }

  Paint _grassPaint(Rect bounds) {
    return Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF22C55E), Color(0xFF14532D)],
      ).createShader(bounds);
  }

  Paint _trunkPaint(Rect bounds) {
    return Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFFB45309), Color(0xFF92400E), Color(0xFF5C2808)],
      ).createShader(bounds);
  }

  Paint _goldPaint(Rect bounds) {
    return Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFEF08A), Color(0xFFF59E0B)],
      ).createShader(bounds);
  }

  void _drawRotatedOval(
    Canvas canvas,
    Offset center,
    double rx,
    double ry,
    double degrees,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(degrees * math.pi / 180.0);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
      paint,
    );
    canvas.restore();
  }

  void _drawBlossom(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius,
      _goldPaint(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(
      center,
      radius * 0.4,
      Paint()..color = const Color(0xFFFFFBEB),
    );
  }

  void _paintLevel1TunasAwal(Canvas canvas) {
    final soil = Path()
      ..moveTo(18, 82)
      ..quadraticBezierTo(50, 68, 82, 82)
      ..quadraticBezierTo(66, 92, 50, 92)
      ..quadraticBezierTo(34, 92, 18, 82)
      ..close();
    canvas.drawPath(soil, _soilPaint(const Rect.fromLTWH(18, 68, 64, 24)));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 77.5), width: 34, height: 6.4),
      Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.35),
    );

    canvas.drawLine(
      const Offset(50, 76),
      const Offset(50, 54),
      Paint()
        ..color = const Color(0xFF16A34A)
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round,
    );

    final leftLeaf = Path()
      ..moveTo(50, 57)
      ..cubicTo(41, 53, 33, 47, 34, 38)
      ..cubicTo(43, 38, 49, 45, 50, 55)
      ..close();
    final rightLeaf = Path()
      ..moveTo(50, 57)
      ..cubicTo(59, 53, 67, 47, 66, 38)
      ..cubicTo(57, 38, 51, 45, 50, 55)
      ..close();

    canvas.drawPath(
      leftLeaf,
      _leafGradientPaint(const Rect.fromLTWH(34, 38, 16, 19), bright: true),
    );
    canvas.drawPath(
      rightLeaf,
      _leafGradientPaint(const Rect.fromLTWH(50, 38, 16, 19)),
    );

    canvas.drawCircle(
      const Offset(40.5, 43.5),
      1.8,
      Paint()..color = Colors.white.withValues(alpha: 0.78),
    );
  }

  void _paintLevel2TunasTumbuh(Canvas canvas) {
    final soil = Path()
      ..moveTo(17, 83)
      ..quadraticBezierTo(50, 69, 83, 83)
      ..quadraticBezierTo(66, 93, 50, 93)
      ..quadraticBezierTo(34, 93, 17, 83)
      ..close();
    canvas.drawPath(soil, _soilPaint(const Rect.fromLTWH(17, 69, 66, 24)));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 78), width: 36, height: 6.8),
      Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.32),
    );

    canvas.drawLine(
      const Offset(50, 77),
      const Offset(50, 47),
      Paint()
        ..color = const Color(0xFF16A34A)
        ..strokeWidth = 4.9
        ..strokeCap = StrokeCap.round,
    );

    final leftLeaf = Path()
      ..moveTo(50, 57)
      ..cubicTo(38, 54, 26, 47, 26, 37)
      ..cubicTo(37, 35, 46, 42, 50, 54)
      ..close();
    final rightLeaf = Path()
      ..moveTo(50, 57)
      ..cubicTo(62, 54, 74, 47, 74, 37)
      ..cubicTo(63, 35, 54, 42, 50, 54)
      ..close();

    canvas.drawPath(
      leftLeaf,
      _leafGradientPaint(const Rect.fromLTWH(26, 35, 24, 22), bright: true),
    );
    canvas.drawPath(
      rightLeaf,
      _leafGradientPaint(const Rect.fromLTWH(50, 35, 24, 22)),
    );

    final veinPaint = Paint()
      ..color = const Color(0xFFECFCCB).withValues(alpha: 0.68)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(48, 54)
        ..quadraticBezierTo(39, 47, 32, 41),
      veinPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(52, 54)
        ..quadraticBezierTo(61, 47, 68, 41),
      veinPaint,
    );

    final tinyBud = Path()
      ..moveTo(50, 49)
      ..cubicTo(47, 44, 48, 39, 50, 35)
      ..cubicTo(52, 39, 53, 44, 50, 49)
      ..close();
    canvas.drawPath(tinyBud, Paint()..color = const Color(0xFFBEF264));
  }

  void _paintLevel3TunasMuda(Canvas canvas) {
    final soil = Path()
      ..moveTo(16, 83)
      ..quadraticBezierTo(50, 69, 84, 83)
      ..quadraticBezierTo(66, 93, 50, 93)
      ..quadraticBezierTo(34, 93, 16, 83)
      ..close();
    canvas.drawPath(soil, _soilPaint(const Rect.fromLTWH(16, 69, 68, 24)));

    canvas.drawLine(
      const Offset(50, 78),
      const Offset(50, 39),
      Paint()
        ..color = const Color(0xFF16A34A)
        ..strokeWidth = 5.3
        ..strokeCap = StrokeCap.round,
    );

    final leftLeaf = Path()
      ..moveTo(50, 59)
      ..cubicTo(35, 56, 21, 47, 21, 34)
      ..cubicTo(34, 31, 46, 39, 50, 55)
      ..close();
    final rightLeaf = Path()
      ..moveTo(50, 59)
      ..cubicTo(65, 56, 79, 47, 79, 34)
      ..cubicTo(66, 31, 54, 39, 50, 55)
      ..close();

    canvas.drawPath(
      leftLeaf,
      _leafGradientPaint(const Rect.fromLTWH(21, 31, 29, 28), bright: true),
    );
    canvas.drawPath(
      rightLeaf,
      _leafGradientPaint(const Rect.fromLTWH(50, 31, 29, 28)),
    );

    final veinPaint = Paint()
      ..color = const Color(0xFFECFCCB).withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(48, 55)
        ..quadraticBezierTo(37, 46, 28, 38),
      veinPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(52, 55)
        ..quadraticBezierTo(63, 46, 72, 38),
      veinPaint,
    );

    final centerBud = Path()
      ..moveTo(50, 45)
      ..cubicTo(44, 35, 45.5, 25, 50, 18)
      ..cubicTo(54.5, 25, 56, 35, 50, 45)
      ..close();
    canvas.drawPath(centerBud, Paint()..color = const Color(0xFFA3E635));
    canvas.drawLine(
      const Offset(50, 42),
      const Offset(50, 24),
      Paint()
        ..color = const Color(0xFFECFCCB).withValues(alpha: 0.7)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintLevel4BibitBerdaun(Canvas canvas) {
    final grass = Path()
      ..moveTo(14, 84)
      ..quadraticBezierTo(50, 71, 86, 84)
      ..quadraticBezierTo(68, 94, 50, 94)
      ..quadraticBezierTo(32, 94, 14, 84)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(14, 71, 72, 23)));
    final grassFront = Path()
      ..moveTo(24, 83)
      ..quadraticBezierTo(50, 75, 76, 83)
      ..quadraticBezierTo(63, 89, 50, 89)
      ..quadraticBezierTo(37, 89, 24, 83)
      ..close();
    canvas.drawPath(
      grassFront,
      Paint()..color = const Color(0xFF4ADE80).withValues(alpha: 0.4),
    );

    final trunk = Path()
      ..moveTo(47, 80)
      ..quadraticBezierTo(48, 61, 48.5, 42)
      ..lineTo(51.5, 42)
      ..quadraticBezierTo(52, 61, 53, 80)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(47, 42, 6, 38)));

    final branchPaint = Paint()
      ..color = const Color(0xFF92400E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(49, 60)
        ..quadraticBezierTo(40, 55, 34, 49),
      branchPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(51, 57)
        ..quadraticBezierTo(60, 52, 66, 46),
      branchPaint,
    );

    final leafPaint = _leafGradientPaint(const Rect.fromLTWH(20, 24, 60, 26));
    canvas.drawPath(
      Path()
        ..moveTo(35, 50)
        ..cubicTo(24, 50, 18, 44, 20, 36)
        ..cubicTo(28, 35, 36, 40, 37, 48)
        ..close(),
      leafPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(65, 47)
        ..cubicTo(76, 47, 82, 41, 80, 33)
        ..cubicTo(72, 32, 64, 37, 63, 45)
        ..close(),
      leafPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(49, 44)
        ..cubicTo(37, 42, 30, 34, 32, 25)
        ..cubicTo(41, 24, 48, 31, 50, 40)
        ..close(),
      _leafGradientPaint(const Rect.fromLTWH(32, 24, 18, 20), bright: true),
    );
    canvas.drawPath(
      Path()
        ..moveTo(51, 44)
        ..cubicTo(63, 42, 70, 34, 68, 25)
        ..cubicTo(59, 24, 52, 31, 50, 40)
        ..close(),
      leafPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(50, 38)
        ..cubicTo(44, 28, 45.5, 19, 50, 14)
        ..cubicTo(54.5, 19, 56, 28, 50, 38)
        ..close(),
      Paint()..color = const Color(0xFFA3E635),
    );
  }

  void _paintLevel5TanamanRanting(Canvas canvas) {
    final grass = Path()
      ..moveTo(13, 84)
      ..quadraticBezierTo(50, 72, 87, 84)
      ..quadraticBezierTo(68, 94, 50, 94)
      ..quadraticBezierTo(32, 94, 13, 84)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(13, 72, 74, 22)));

    final trunk = Path()
      ..moveTo(45.5, 81)
      ..quadraticBezierTo(47.2, 60, 47.8, 36)
      ..lineTo(52.2, 36)
      ..quadraticBezierTo(52.8, 60, 54.5, 81)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(45, 36, 10, 45)));

    final lowerBranch = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(48.5, 64)
        ..quadraticBezierTo(36, 58, 29, 50),
      lowerBranch,
    );
    canvas.drawPath(
      Path()
        ..moveTo(51.5, 60)
        ..quadraticBezierTo(64, 54, 71, 46),
      lowerBranch,
    );

    final upperBranch = Paint()
      ..color = const Color(0xFF92400E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(48.5, 47)
        ..quadraticBezierTo(39, 41, 34, 35),
      upperBranch,
    );
    canvas.drawPath(
      Path()
        ..moveTo(51.5, 45)
        ..quadraticBezierTo(61, 39, 66, 33),
      upperBranch,
    );

    final leafPaint = _leafGradientPaint(const Rect.fromLTWH(16, 16, 68, 40));
    final brightLeaf = _leafGradientPaint(
      const Rect.fromLTWH(20, 14, 52, 32),
      bright: true,
    );
    _drawRotatedOval(canvas, const Offset(26, 48), 10, 6.2, -22, leafPaint);
    _drawRotatedOval(canvas, const Offset(74, 44), 10, 6.2, 22, leafPaint);
    _drawRotatedOval(canvas, const Offset(32, 35), 10, 6.5, -28, brightLeaf);
    _drawRotatedOval(canvas, const Offset(68, 33), 10, 6.5, 28, leafPaint);
    _drawRotatedOval(canvas, const Offset(41, 24), 9, 6, -35, brightLeaf);
    _drawRotatedOval(canvas, const Offset(59, 24), 9, 6, 35, leafPaint);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 18), width: 13, height: 19),
      Paint()..color = const Color(0xFFA3E635),
    );
    canvas.drawCircle(
      const Offset(48, 15),
      2.0,
      Paint()..color = const Color(0xFFECFCCB).withValues(alpha: 0.8),
    );
  }

  void _paintLevel6PohonMuda(Canvas canvas) {
    final grass = Path()
      ..moveTo(12, 85)
      ..quadraticBezierTo(50, 73, 88, 85)
      ..quadraticBezierTo(69, 95, 50, 95)
      ..quadraticBezierTo(31, 95, 12, 85)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(12, 73, 76, 22)));

    final trunk = Path()
      ..moveTo(43, 82)
      ..quadraticBezierTo(45.5, 66, 46, 50)
      ..lineTo(54, 50)
      ..quadraticBezierTo(54.5, 66, 57, 82)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(43, 50, 14, 32)));

    final boughPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(48, 56)
        ..quadraticBezierTo(39, 50, 35, 45),
      boughPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(52, 55)
        ..quadraticBezierTo(61, 49, 65, 44),
      boughPaint,
    );

    final backPaint = _canopyDarkPaint(const Rect.fromLTWH(20, 22, 60, 38));
    canvas.drawCircle(const Offset(35, 45), 13, backPaint);
    canvas.drawCircle(const Offset(65, 45), 13, backPaint);
    canvas.drawCircle(const Offset(50, 39), 16, backPaint);

    final midPaint = _leafGradientPaint(const Rect.fromLTWH(24, 24, 52, 26));
    canvas.drawCircle(const Offset(39, 37), 12, midPaint);
    canvas.drawCircle(const Offset(61, 37), 12, midPaint);
    canvas.drawCircle(
      const Offset(50, 27),
      13,
      _leafGradientPaint(const Rect.fromLTWH(36, 14, 28, 26), bright: true),
    );
    canvas.drawCircle(
      const Offset(45, 23),
      3.5,
      Paint()..color = const Color(0xFFECFCCB).withValues(alpha: 0.6),
    );
  }

  void _paintLevel7PohonRimba(Canvas canvas) {
    final grass = Path()
      ..moveTo(10, 85)
      ..quadraticBezierTo(50, 73, 90, 85)
      ..quadraticBezierTo(70, 96, 50, 96)
      ..quadraticBezierTo(30, 96, 10, 85)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(10, 73, 80, 23)));

    final trunk = Path()
      ..moveTo(40.5, 83)
      ..quadraticBezierTo(44.5, 67, 45, 49)
      ..lineTo(55, 49)
      ..quadraticBezierTo(55.5, 67, 59.5, 83)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(40, 49, 20, 34)));

    final boughPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(47, 56)
        ..quadraticBezierTo(36, 49, 30, 43),
      boughPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(53, 55)
        ..quadraticBezierTo(64, 48, 70, 42),
      boughPaint,
    );

    final shadowPaint = Paint()..color = const Color(0xFF14532D);
    canvas.drawCircle(const Offset(28, 47), 14, shadowPaint);
    canvas.drawCircle(const Offset(72, 47), 14, shadowPaint);
    canvas.drawCircle(const Offset(50, 43), 19, shadowPaint);

    final midPaint = _leafGradientPaint(const Rect.fromLTWH(18, 19, 64, 38));
    canvas.drawCircle(const Offset(32, 41), 14, midPaint);
    canvas.drawCircle(const Offset(68, 41), 14, midPaint);
    canvas.drawCircle(const Offset(50, 36), 17, midPaint);

    final topPaint = _leafGradientPaint(
      const Rect.fromLTWH(26, 9, 48, 34),
      bright: true,
    );
    canvas.drawCircle(const Offset(39, 30), 12, topPaint);
    canvas.drawCircle(const Offset(61, 30), 12, topPaint);
    canvas.drawCircle(const Offset(50, 22), 13, topPaint);
    canvas.drawCircle(
      const Offset(44, 18),
      4.0,
      Paint()..color = const Color(0xFFECFCCB).withValues(alpha: 0.65),
    );
  }

  void _paintLevel8PohonRindang(Canvas canvas) {
    final grass = Path()
      ..moveTo(8, 85)
      ..quadraticBezierTo(50, 72, 92, 85)
      ..quadraticBezierTo(70, 97, 50, 97)
      ..quadraticBezierTo(30, 97, 8, 85)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(8, 72, 84, 25)));
    final grassHighlight = Path()
      ..moveTo(20, 84)
      ..quadraticBezierTo(50, 77, 80, 84)
      ..quadraticBezierTo(65, 90, 50, 90)
      ..quadraticBezierTo(35, 90, 20, 84)
      ..close();
    canvas.drawPath(
      grassHighlight,
      Paint()..color = const Color(0xFF4ADE80).withValues(alpha: 0.32),
    );

    final trunk = Path()
      ..moveTo(36, 84)
      ..quadraticBezierTo(42, 75, 44, 50)
      ..lineTo(56, 50)
      ..quadraticBezierTo(58, 75, 64, 84)
      ..quadraticBezierTo(55, 81, 50, 82)
      ..quadraticBezierTo(45, 81, 36, 84)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(36, 50, 28, 34)));

    final boughPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(46, 57)
        ..quadraticBezierTo(34, 49, 27, 44),
      boughPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(54, 57)
        ..quadraticBezierTo(66, 49, 73, 44),
      boughPaint,
    );

    final shadowPaint = Paint()..color = const Color(0xFF14532D);
    canvas.drawCircle(const Offset(24, 48), 15, shadowPaint);
    canvas.drawCircle(const Offset(76, 48), 15, shadowPaint);
    canvas.drawCircle(const Offset(50, 44), 22, shadowPaint);

    final midPaint = _leafGradientPaint(const Rect.fromLTWH(14, 17, 72, 42));
    canvas.drawCircle(const Offset(29, 42), 15, midPaint);
    canvas.drawCircle(const Offset(71, 42), 15, midPaint);
    canvas.drawCircle(const Offset(50, 36), 19, midPaint);

    final topPaint = _leafGradientPaint(
      const Rect.fromLTWH(24, 7, 52, 36),
      bright: true,
    );
    canvas.drawCircle(const Offset(37, 29), 13, topPaint);
    canvas.drawCircle(const Offset(63, 29), 13, topPaint);
    canvas.drawCircle(const Offset(50, 21), 14, topPaint);

    canvas.drawCircle(
      const Offset(33, 39),
      3.0,
      _goldPaint(const Rect.fromLTWH(30, 36, 6, 6)),
    );
    canvas.drawCircle(
      const Offset(66, 37),
      3.0,
      _goldPaint(const Rect.fromLTWH(63, 34, 6, 6)),
    );
    canvas.drawCircle(
      const Offset(50, 26),
      3.2,
      _goldPaint(const Rect.fromLTWH(47, 23, 6.4, 6.4)),
    );
    canvas.drawCircle(
      const Offset(42, 19),
      2.2,
      Paint()..color = const Color(0xFFFEF9C3),
    );
  }

  void _paintLevel9PohonBerbunga(Canvas canvas) {
    final sparkleGold = Paint()
      ..color = const Color(0xFFFEF08A).withValues(alpha: 0.85);
    final sparkleWhite = Paint()..color = Colors.white.withValues(alpha: 0.8);
    canvas.drawCircle(const Offset(17, 22), 2.0, sparkleGold);
    canvas.drawCircle(const Offset(83, 21), 2.2, sparkleGold);
    canvas.drawCircle(const Offset(24, 14), 1.4, sparkleWhite);
    canvas.drawCircle(const Offset(77, 13), 1.4, sparkleWhite);

    final grass = Path()
      ..moveTo(8, 85)
      ..quadraticBezierTo(50, 72, 92, 85)
      ..quadraticBezierTo(70, 97, 50, 97)
      ..quadraticBezierTo(30, 97, 8, 85)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(8, 72, 84, 25)));

    final trunk = Path()
      ..moveTo(35, 85)
      ..quadraticBezierTo(42, 75, 43.5, 50)
      ..lineTo(56.5, 50)
      ..quadraticBezierTo(58, 75, 65, 85)
      ..quadraticBezierTo(55, 81, 50, 83)
      ..quadraticBezierTo(45, 81, 35, 85)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(35, 50, 30, 35)));

    final boughPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(46, 57)
        ..quadraticBezierTo(33, 49, 25, 45),
      boughPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(54, 57)
        ..quadraticBezierTo(67, 49, 75, 45),
      boughPaint,
    );

    final shadowPaint = Paint()..color = const Color(0xFF14532D);
    canvas.drawCircle(const Offset(22, 48), 16, shadowPaint);
    canvas.drawCircle(const Offset(78, 48), 16, shadowPaint);
    canvas.drawCircle(const Offset(50, 45), 23, shadowPaint);

    final midPaint = _leafGradientPaint(const Rect.fromLTWH(11, 16, 78, 44));
    canvas.drawCircle(const Offset(27, 42), 16, midPaint);
    canvas.drawCircle(const Offset(73, 42), 16, midPaint);
    canvas.drawCircle(const Offset(50, 36), 20, midPaint);

    final topPaint = _leafGradientPaint(
      const Rect.fromLTWH(22, 6, 56, 36),
      bright: true,
    );
    canvas.drawCircle(const Offset(36, 28), 13.5, topPaint);
    canvas.drawCircle(const Offset(64, 28), 13.5, topPaint);
    canvas.drawCircle(const Offset(50, 20), 14.5, topPaint);

    _drawBlossom(canvas, const Offset(28, 42), 3.6);
    _drawBlossom(canvas, const Offset(39, 31), 3.8);
    _drawBlossom(canvas, const Offset(50, 23), 4.2);
    _drawBlossom(canvas, const Offset(62, 32), 3.8);
    _drawBlossom(canvas, const Offset(72, 42), 3.6);
    _drawBlossom(canvas, const Offset(49, 41), 3.5);
  }

  void _paintLevel10PohonVocabloomAgung(Canvas canvas) {
    // 3 iconic golden rays matching the Vocabloom app logo
    final rayPaint = _goldPaint(const Rect.fromLTWH(30, 3, 40, 16));
    canvas.drawPath(
      Path()
        ..moveTo(50, 3)
        ..cubicTo(47.5, 8, 47.5, 13, 50, 15)
        ..cubicTo(52.5, 13, 52.5, 8, 50, 3)
        ..close(),
      rayPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(32, 8)
        ..cubicTo(32.5, 13.5, 35, 17, 38, 17.5)
        ..cubicTo(38.5, 14, 36, 10, 32, 8)
        ..close(),
      rayPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(68, 8)
        ..cubicTo(67.5, 13.5, 65, 17, 62, 17.5)
        ..cubicTo(61.5, 14, 64, 10, 68, 8)
        ..close(),
      rayPaint,
    );

    canvas.drawCircle(
      const Offset(50, 38),
      32,
      Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.14),
    );

    final grass = Path()
      ..moveTo(6, 85)
      ..quadraticBezierTo(50, 71, 94, 85)
      ..quadraticBezierTo(72, 98, 50, 98)
      ..quadraticBezierTo(28, 98, 6, 85)
      ..close();
    canvas.drawPath(grass, _grassPaint(const Rect.fromLTWH(6, 71, 88, 27)));
    final grassHighlight = Path()
      ..moveTo(18, 85)
      ..quadraticBezierTo(50, 77, 82, 85)
      ..quadraticBezierTo(66, 91, 50, 91)
      ..quadraticBezierTo(34, 91, 18, 85)
      ..close();
    canvas.drawPath(
      grassHighlight,
      Paint()..color = const Color(0xFF4ADE80).withValues(alpha: 0.38),
    );

    final trunk = Path()
      ..moveTo(33, 86)
      ..quadraticBezierTo(41, 75, 43, 52)
      ..lineTo(57, 52)
      ..quadraticBezierTo(59, 75, 67, 86)
      ..quadraticBezierTo(56, 82, 50, 84)
      ..quadraticBezierTo(44, 82, 33, 86)
      ..close();
    canvas.drawPath(trunk, _trunkPaint(const Rect.fromLTWH(33, 52, 34, 34)));
    canvas.drawPath(
      Path()
        ..moveTo(48, 82)
        ..quadraticBezierTo(48.5, 68, 48.5, 55),
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    final boughPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(45, 59)
        ..quadraticBezierTo(32, 51, 24, 47),
      boughPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(55, 59)
        ..quadraticBezierTo(68, 51, 76, 47),
      boughPaint,
    );

    final shadowPaint = Paint()..color = const Color(0xFF14532D);
    canvas.drawCircle(const Offset(20, 51), 16, shadowPaint);
    canvas.drawCircle(const Offset(80, 51), 16, shadowPaint);
    canvas.drawCircle(const Offset(50, 48), 24, shadowPaint);

    final midPaint = _leafGradientPaint(const Rect.fromLTWH(8, 18, 84, 46));
    canvas.drawCircle(const Offset(25, 44), 16.5, midPaint);
    canvas.drawCircle(const Offset(75, 44), 16.5, midPaint);
    canvas.drawCircle(const Offset(50, 39), 21, midPaint);

    final topPaint = _leafGradientPaint(
      const Rect.fromLTWH(20, 10, 60, 38),
      bright: true,
    );
    canvas.drawCircle(const Offset(34, 32), 14, topPaint);
    canvas.drawCircle(const Offset(66, 32), 14, topPaint);
    canvas.drawCircle(const Offset(50, 25), 15, topPaint);

    _drawBlossom(canvas, const Offset(23, 46), 3.6);
    _drawBlossom(canvas, const Offset(35, 34), 4.0);
    _drawBlossom(canvas, const Offset(50, 26), 4.5);
    _drawBlossom(canvas, const Offset(65, 34), 4.0);
    _drawBlossom(canvas, const Offset(77, 46), 3.6);
    _drawBlossom(canvas, const Offset(42, 46), 3.7);
    _drawBlossom(canvas, const Offset(58, 46), 3.7);

    canvas.drawCircle(
      const Offset(15, 28),
      1.8,
      Paint()..color = const Color(0xFFFEF08A),
    );
    canvas.drawCircle(
      const Offset(85, 28),
      1.8,
      Paint()..color = const Color(0xFFFEF08A),
    );
    canvas.drawCircle(
      const Offset(20, 18),
      1.3,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      const Offset(80, 18),
      1.3,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant TreeEvolutionPainter oldDelegate) =>
      oldDelegate.level != level;
}
