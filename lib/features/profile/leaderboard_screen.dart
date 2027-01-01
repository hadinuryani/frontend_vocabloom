import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/models/vocabloom_models.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/tactile_components.dart';

/// Displays quiz point rankings comparing the learner with community peers.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key, required this.controller});

  final VocabloomController controller;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  late Future<LeaderboardResult> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.controller.fetchLeaderboard();
  }

  Future<void> _reload() async {
    final next = widget.controller.fetchLeaderboard();
    setState(() {
      _future = next;
    });
    await next;
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Peringkat')),
      body: SafeArea(
        child: FutureBuilder<LeaderboardResult>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final data = snapshot.data;
            if (data == null || data.entries.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Belum ada data peringkat.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _reload,
                        child: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final topThree = data.entries.take(3).toList();

            return RefreshIndicator(
              onRefresh: _reload,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ResponsiveCenter(
                  maxWidth: 600,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (topThree.length >= 3) ...[
                        _PodiumRow(topThree: topThree),
                        const SizedBox(height: 16),
                      ],
                      ElevatedSurface(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Papan Peringkat',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  if (!data.isFromServer) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Mode offline · data komunitas lokal (tarik untuk sinkron)',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: palette.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            for (var i = 0; i < data.entries.length; i++) ...[
                              _LeaderboardRow(entry: data.entries[i]),
                              if (i < data.entries.length - 1)
                                Divider(height: 1, color: palette.border),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PodiumRow extends StatelessWidget {
  const _PodiumRow({required this.topThree});

  final List<LeaderboardEntry> topThree;

  @override
  Widget build(BuildContext context) {
    // Visual olympic podium order: #2 left, #1 center (tallest), #3 right.
    final second = topThree[1];
    final first = topThree[0];
    final third = topThree[2];

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            flex: 10,
            child: _PodiumCard(entry: second, tier: _PodiumTier.silver),
          ),
          const SizedBox(width: 9),
          Expanded(
            flex: 11,
            child: _PodiumCard(entry: first, tier: _PodiumTier.gold),
          ),
          const SizedBox(width: 9),
          Expanded(
            flex: 10,
            child: _PodiumCard(entry: third, tier: _PodiumTier.bronze),
          ),
        ],
      ),
    );
  }
}

enum _PodiumTier { gold, silver, bronze }

class _PodiumPalette {
  const _PodiumPalette({
    required this.cardGradient,
    required this.borderColor,
    required this.glowColor,
    required this.badgeGradient,
    required this.accentText,
    required this.haloColor,
    required this.pedestalTint,
  });

  final List<Color> cardGradient;
  final Color borderColor;
  final Color glowColor;
  final List<Color> badgeGradient;
  final Color accentText;
  final Color haloColor;
  final Color pedestalTint;

  factory _PodiumPalette.forTier(_PodiumTier tier, bool isDark) {
    switch (tier) {
      case _PodiumTier.gold:
        return _PodiumPalette(
          cardGradient: isDark
              ? const [Color(0xFF332610), Color(0xFF231A0B), Color(0xFF1A140A)]
              : const [Color(0xFFFFFDF4), Color(0xFFFEF3C7), Color(0xFFFDE68A)],
          borderColor: isDark
              ? const Color(0xFFD99B26)
              : const Color(0xFFF59E0B),
          glowColor: const Color(0xFFF59E0B),
          badgeGradient: const [Color(0xFFFBBF24), Color(0xFFD97706)],
          accentText: isDark
              ? const Color(0xFFFCD34D)
              : const Color(0xFFB45309),
          haloColor: const Color(0xFFF59E0B)
              .withValues(alpha: isDark ? 0.22 : 0.18),
          pedestalTint: const Color(0xFFD97706)
              .withValues(alpha: isDark ? 0.24 : 0.14),
        );
      case _PodiumTier.silver:
        return _PodiumPalette(
          cardGradient: isDark
              ? const [Color(0xFF252E3C), Color(0xFF1B222D), Color(0xFF151B24)]
              : const [Color(0xFFFFFFFF), Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
          borderColor: isDark
              ? const Color(0xFF94A3B8)
              : const Color(0xFFCBD5E1),
          glowColor: const Color(0xFF64748B),
          badgeGradient: const [Color(0xFF94A3B8), Color(0xFF64748B)],
          accentText: isDark
              ? const Color(0xFFCBD5E1)
              : const Color(0xFF475569),
          haloColor: const Color(0xFF94A3B8)
              .withValues(alpha: isDark ? 0.22 : 0.2),
          pedestalTint: const Color(0xFF64748B)
              .withValues(alpha: isDark ? 0.22 : 0.12),
        );
      case _PodiumTier.bronze:
        return _PodiumPalette(
          cardGradient: isDark
              ? const [Color(0xFF312015), Color(0xFF24170F), Color(0xFF1B120C)]
              : const [Color(0xFFFFFBF7), Color(0xFFFFEDD5), Color(0xFFFED7AA)],
          borderColor: isDark
              ? const Color(0xFFC87D4B)
              : const Color(0xFFEA8C4E),
          glowColor: const Color(0xFFC26A2E),
          badgeGradient: const [Color(0xFFDD874E), Color(0xFF9A4E22)],
          accentText: isDark
              ? const Color(0xFFFDBA74)
              : const Color(0xFF9A3412),
          haloColor: const Color(0xFFDD874E)
              .withValues(alpha: isDark ? 0.22 : 0.18),
          pedestalTint: const Color(0xFFC26A2E)
              .withValues(alpha: isDark ? 0.22 : 0.13),
        );
    }
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({required this.entry, required this.tier});

  final LeaderboardEntry entry;
  final _PodiumTier tier;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final style = _PodiumPalette.forTier(tier, palette.isDark);
    final isChampion = tier == _PodiumTier.gold;
    final isSilver = tier == _PodiumTier.silver;
    final topPad = isChampion ? 16.0 : (isSilver ? 13.0 : 11.0);
    final bottomPad = isChampion ? 16.0 : (isSilver ? 13.0 : 10.0);
    final emblemSize = isChampion ? 54.0 : 44.0;
    final borderRadius = BorderRadius.circular(isChampion ? 22 : 18);

    return Container(
      key: Key('leaderboard_podium_rank_${entry.rank}'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: style.cardGradient,
        ),
        borderRadius: borderRadius,
        border: Border.all(
          color: entry.isMe ? VocabloomColors.primaryBlue : style.borderColor,
          width: isChampion || entry.isMe ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: style.glowColor.withValues(
              alpha: palette.isDark
                  ? (isChampion ? 0.24 : 0.12)
                  : (isChampion ? 0.26 : 0.14),
            ),
            blurRadius: isChampion ? 20 : 12,
            offset: Offset(0, isChampion ? 8 : 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            // Subtle top metallic gleam highlight
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                height: isChampion ? 4 : 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: style.badgeGradient),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(9, topPad, 9, bottomPad),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Sculpted Luxury Trophy (#1) or Ribbon Medal (#2 & #3)
                  Container(
                    width: emblemSize + 10,
                    height: emblemSize + 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: style.haloColor,
                    ),
                    alignment: Alignment.center,
                    child: CustomPaint(
                      size: Size(emblemSize, emblemSize),
                      painter: isChampion
                          ? const _LuxuryTrophyPainter()
                          : _LuxuryMedalPainter(isSilver: isSilver),
                    ),
                  ),
                  SizedBox(height: isChampion ? 8 : 6),
                  // Metallic Rank Pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: style.badgeGradient),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#${entry.rank}',
                      style: TextStyle(
                        fontSize: isChampion ? 11.5 : 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: isChampion ? 8 : 6),
                  Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isChampion ? 13.5 : 12.5,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  // Points Pedestal Pill
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: style.pedestalTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${entry.quizPoints} poin',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isChampion ? 12.5 : 11.5,
                            fontWeight: FontWeight.w900,
                            color: style.accentText,
                          ),
                        ),
                        if (isChampion) ...[
                          const SizedBox(height: 1),
                          Text(
                            'Juara 1',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: style.accentText.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vector golden championship trophy with handles, specular gleam, and center star.
class _LuxuryTrophyPainter extends CustomPainter {
  const _LuxuryTrophyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFEF08A), Color(0xFFF59E0B), Color(0xFFB45309)],
      stops: [0.0, 0.52, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final darkGoldPaint = Paint()
      ..color = const Color(0xFFB45309)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeCap = StrokeCap.round;

    // Left & right sculpted trophy handles
    final leftHandle = Path()
      ..moveTo(w * 0.28, h * 0.24)
      ..cubicTo(w * 0.06, h * 0.24, w * 0.08, h * 0.52, w * 0.30, h * 0.50);
    final rightHandle = Path()
      ..moveTo(w * 0.72, h * 0.24)
      ..cubicTo(w * 0.94, h * 0.24, w * 0.92, h * 0.52, w * 0.70, h * 0.50);

    final handlePaint = Paint()
      ..shader = goldGradient
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(leftHandle, darkGoldPaint);
    canvas.drawPath(rightHandle, darkGoldPaint);
    canvas.drawPath(leftHandle, handlePaint);
    canvas.drawPath(rightHandle, handlePaint);

    // Stem & tiered base pedestal
    final stemPaint = Paint()..shader = goldGradient;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.44, h * 0.62, w * 0.12, h * 0.16),
        Radius.circular(w * 0.04),
      ),
      stemPaint,
    );

    final baseUpper = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.30, h * 0.75, w * 0.40, h * 0.08),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(baseUpper, stemPaint);

    final baseLower = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.22, h * 0.82, w * 0.56, h * 0.10),
      Radius.circular(w * 0.045),
    );
    canvas.drawRRect(baseLower, Paint()..color = const Color(0xFF92400E));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.835, w * 0.50, h * 0.03),
        Radius.circular(w * 0.02),
      ),
      Paint()..color = const Color(0xFFFDE68A).withValues(alpha: 0.7),
    );

    // Main chalice cup
    final cup = Path()
      ..moveTo(w * 0.25, h * 0.16)
      ..lineTo(w * 0.75, h * 0.16)
      ..lineTo(w * 0.70, h * 0.48)
      ..quadraticBezierTo(w * 0.50, h * 0.68, w * 0.30, h * 0.48)
      ..close();
    canvas.drawPath(cup, Paint()..shader = goldGradient);

    // Top rim shine
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.22, h * 0.13, w * 0.56, h * 0.07),
        Radius.circular(w * 0.035),
      ),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFEF9C3), Color(0xFFFBBF24), Color(0xFFD97706)],
        ).createShader(Rect.fromLTWH(w * 0.22, h * 0.13, w * 0.56, h * 0.07)),
    );

    // Specular gleam highlight on left curve of cup
    final shine = Path()
      ..moveTo(w * 0.33, h * 0.24)
      ..quadraticBezierTo(w * 0.34, h * 0.41, w * 0.40, h * 0.49);
    canvas.drawPath(
      shine,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.045
        ..strokeCap = StrokeCap.round,
    );

    // Center 5-point champion star
    _drawStar(
      canvas,
      Offset(w * 0.50, h * 0.38),
      w * 0.115,
      w * 0.052,
      Paint()..color = const Color(0xFFFFFBEB),
    );
  }

  @override
  bool shouldRepaint(covariant _LuxuryTrophyPainter oldDelegate) => false;
}

/// Vector metallic ribbon medal for #2 (Silver) and #3 (Bronze).
class _LuxuryMedalPainter extends CustomPainter {
  const _LuxuryMedalPainter({required this.isSilver});

  final bool isSilver;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Dual V-shaped award ribbons at top
    final ribbonMain = isSilver
        ? const Color(0xFF2563EB)
        : const Color(0xFFB45309);
    final ribbonAccent = isSilver
        ? const Color(0xFF60A5FA)
        : const Color(0xFFF59E0B);

    final leftRibbon = Path()
      ..moveTo(w * 0.22, h * 0.08)
      ..lineTo(w * 0.42, h * 0.08)
      ..lineTo(w * 0.52, h * 0.42)
      ..lineTo(w * 0.36, h * 0.44)
      ..close();
    final rightRibbon = Path()
      ..moveTo(w * 0.78, h * 0.08)
      ..lineTo(w * 0.58, h * 0.08)
      ..lineTo(w * 0.48, h * 0.42)
      ..lineTo(w * 0.64, h * 0.44)
      ..close();

    canvas.drawPath(leftRibbon, Paint()..color = ribbonMain);
    canvas.drawPath(rightRibbon, Paint()..color = ribbonAccent);

    // Metallic medallion disc
    final center = Offset(w * 0.50, h * 0.62);
    final radius = w * 0.31;
    final discRect = Rect.fromCircle(center: center, radius: radius);

    final outerColors = isSilver
        ? const [Color(0xFFF8FAFC), Color(0xFFCBD5E1), Color(0xFF64748B)]
        : const [Color(0xFFFED7AA), Color(0xFFDD874E), Color(0xFF8A3E18)];
    final innerColors = isSilver
        ? const [Color(0xFFE2E8F0), Color(0xFF94A3B8)]
        : const [Color(0xFFFDBA74), Color(0xFFB45309)];

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: outerColors,
        ).createShader(discRect),
    );

    canvas.drawCircle(
      center,
      radius * 0.78,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: innerColors,
        ).createShader(Rect.fromCircle(center: center, radius: radius * 0.78)),
    );

    // Rim highlight arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.88),
      -math.pi * 0.85,
      math.pi * 0.55,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.04
        ..strokeCap = StrokeCap.round,
    );

    // Embossed star emblem
    _drawStar(
      canvas,
      center,
      radius * 0.46,
      radius * 0.21,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant _LuxuryMedalPainter oldDelegate) =>
      oldDelegate.isSilver != isSilver;
}

void _drawStar(
  Canvas canvas,
  Offset center,
  double outerRadius,
  double innerRadius,
  Paint paint,
) {
  final path = Path();
  const points = 5;
  const step = math.pi / points;
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outerRadius : innerRadius;
    final angle = -math.pi / 2 + i * step;
    final x = center.dx + r * math.cos(angle);
    final y = center.dy + r * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  canvas.drawPath(path, paint);
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final label = entry.isMe ? '${entry.name} (Kamu)' : entry.name;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: entry.isMe ? palette.blueTint : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '#${entry.rank}',
              key: entry.isMe ? const Key('leaderboard_my_rank') : null,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: entry.isMe
                    ? VocabloomColors.primaryBlue
                    : palette.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: entry.isMe ? FontWeight.w800 : FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  '${entry.currentStreak} hari streak',
                  style: TextStyle(fontSize: 12, color: palette.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${entry.quizPoints} poin',
            key: entry.isMe ? const Key('leaderboard_my_points') : null,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: entry.isMe
                  ? VocabloomColors.primaryBlue
                  : VocabloomColors.bloomGreen,
            ),
          ),
        ],
      ),
    );
  }
}
