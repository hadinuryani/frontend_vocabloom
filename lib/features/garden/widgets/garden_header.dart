import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/models/vocabloom_models.dart';
import '../../../core/theme/vocabloom_theme.dart';
import '../../../core/widgets/theme_transition_scope.dart';
import '../../../core/widgets/vocabloom_tree.dart';

/// Top header of the Kebun screen displaying the circular evolving tree avatar,
/// personalized Welcome greeting, current tree level, and minimal theme toggle glyph.
class GardenHeader extends StatelessWidget {
  const GardenHeader({
    super.key,
    required this.user,
    required this.tree,
    required this.isGuest,
    required this.isDarkMode,
    required this.onInspectTree,
    required this.onToggleTheme,
  });

  final VocabUser user;
  final TreeGrowth tree;
  final bool isGuest;
  final bool isDarkMode;
  final VoidCallback onInspectTree;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final rawName = user.name.trim();
    final firstName = (rawName.isNotEmpty && rawName != 'Tamu')
        ? rawName.split(RegExp(r'\s+')).first
        : 'Learner';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          button: true,
          label: 'Lihat perkembangan pohon Level ${tree.level} ${tree.name}',
          child: GestureDetector(
            key: const Key('tree_avatar_trigger'),
            onTap: onInspectTree,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Tooltip(
                message:
                    'Level ${tree.level} · ${tree.name} (${tree.masteryPercent}%)',
                child: VocabloomTreeAvatar(level: tree.level, size: 50),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, $firstName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Lv. ${tree.level} ${tree.name} · ${tree.masteryPercent}% hafal',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: VocabloomColors.bloomGreen,
                ),
              ),
            ],
          ),
        ),
        Builder(
          builder: (toggleCtx) => _MinimalThemeToggle(
            isDark: isDarkMode,
            onTap: () => ThemeTransitionScope.toggleFromContext(
              toggleCtx,
              onToggleTheme,
            ),
          ),
        ),
      ],
    );
  }
}

class _MinimalThemeToggle extends StatelessWidget {
  const _MinimalThemeToggle({required this.isDark, required this.onTap});

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isDark ? 'Beralih ke mode terang' : 'Beralih ke mode gelap',
      child: Tooltip(
        message: isDark ? 'Mode Terang' : 'Mode Gelap',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('theme_toggle_btn'),
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(
                      begin: 0.85,
                      end: 1.0,
                    ).animate(animation),
                    child: FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.72,
                          end: 1.0,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                  ),
                  child: CustomPaint(
                    key: ValueKey<bool>(isDark),
                    size: const Size(22, 22),
                    painter: _ThemeGlyphPainter(
                      isDark: isDark,
                      color: isDark
                          ? VocabloomColors.sunlightYellow
                          : VocabloomColors.royalBlue,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeGlyphPainter extends CustomPainter {
  const _ThemeGlyphPainter({required this.isDark, required this.color});

  final bool isDark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    if (isDark) {
      final stroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9
        ..strokeCap = StrokeCap.round;

      final fill = Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(center, w * 0.22, fill);
      canvas.drawCircle(center, w * 0.22, stroke);

      for (var i = 0; i < 8; i++) {
        final angle = i * (math.pi / 4);
        final start = Offset(
          center.dx + math.cos(angle) * (w * 0.34),
          center.dy + math.sin(angle) * (w * 0.34),
        );
        final end = Offset(
          center.dx + math.cos(angle) * (w * 0.44),
          center.dy + math.sin(angle) * (w * 0.44),
        );
        canvas.drawLine(start, end, stroke);
      }
    } else {
      final outer = Path()
        ..addOval(
          Rect.fromCircle(center: Offset(w * 0.48, h * 0.52), radius: w * 0.38),
        );
      final cutout = Path()
        ..addOval(
          Rect.fromCircle(center: Offset(w * 0.68, h * 0.36), radius: w * 0.33),
        );
      final crescent = Path.combine(PathOperation.difference, outer, cutout);

      canvas.drawPath(
        crescent,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill,
      );

      canvas.drawCircle(
        Offset(w * 0.78, h * 0.24),
        1.45,
        Paint()..color = color.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ThemeGlyphPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.color != color;
}
