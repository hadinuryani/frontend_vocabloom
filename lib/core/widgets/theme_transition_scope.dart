import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Wraps the root app to provide a butter-smooth circular reveal animation
/// radiating from the exact button where the user toggles Light/Dark mode.
/// Falls back cleanly to smooth cross-fade in headless tests or unsupported renderers.
class ThemeTransitionScope extends StatefulWidget {
  const ThemeTransitionScope({super.key, required this.builder});

  final Widget Function(BuildContext context, bool isCircularRevealing) builder;

  /// Triggers an animated circular theme transition radiating from [sourceContext]'s center.
  static Future<void> toggleFromContext(
    BuildContext sourceContext,
    VoidCallback applyThemeChange,
  ) async {
    final state = sourceContext
        .findAncestorStateOfType<_ThemeTransitionScopeState>();
    if (state == null) {
      applyThemeChange();
      return;
    }

    Offset? origin;
    final renderObj = sourceContext.findRenderObject();
    if (renderObj is RenderBox && renderObj.hasSize) {
      origin = renderObj.localToGlobal(renderObj.size.center(Offset.zero));
    }

    await state.triggerTransition(
      origin: origin,
      applyThemeChange: applyThemeChange,
    );
  }

  @override
  State<ThemeTransitionScope> createState() => _ThemeTransitionScopeState();
}

class _ThemeTransitionScopeState extends State<ThemeTransitionScope>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _animCtrl;

  ui.Image? _oldThemeSnapshot;
  Offset _origin = Offset.zero;
  double _maxRadius = 0;
  bool _switching = false;

  bool get _isCircularRevealing => _oldThemeSnapshot != null;

  static bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _animCtrl =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 500),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            _clearSnapshot();
          }
        });
  }

  @override
  void dispose() {
    _oldThemeSnapshot?.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  void _clearSnapshot() {
    final old = _oldThemeSnapshot;
    if (mounted) {
      setState(() {
        _oldThemeSnapshot = null;
        _switching = false;
      });
    } else {
      _oldThemeSnapshot = null;
      _switching = false;
    }
    old?.dispose();
  }

  double _computeMaxRadius(Offset origin, Size size) {
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    double maxDist = 0;
    for (final c in corners) {
      final d = (c - origin).distance;
      if (d > maxDist) maxDist = d;
    }
    return maxDist + 24;
  }

  Future<void> triggerTransition({
    Offset? origin,
    required VoidCallback applyThemeChange,
  }) async {
    if (_switching) return;

    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // In widget tests or reduced-motion mode, use instant/cross-fade theme switch cleanly
    if (_isTestBinding || reducedMotion) {
      applyThemeChange();
      return;
    }

    _switching = true;

    try {
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null || !boundary.hasSize) {
        _switching = false;
        applyThemeChange();
        return;
      }

      final size = boundary.size;
      final effectiveOrigin = origin ?? Offset(size.width - 36, 48);
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
      final captureRatio = dpr.clamp(1.0, 2.0);

      final snapshot = await boundary.toImage(pixelRatio: captureRatio);
      if (!mounted) {
        snapshot.dispose();
        return;
      }

      final previous = _oldThemeSnapshot;
      setState(() {
        _oldThemeSnapshot = snapshot;
        _origin = effectiveOrigin;
        _maxRadius = _computeMaxRadius(effectiveOrigin, size);
      });
      previous?.dispose();

      // Switch the live theme immediately underneath the frozen old-theme snapshot
      applyThemeChange();

      _animCtrl.forward(from: 0);
    } catch (_) {
      _clearSnapshot();
      applyThemeChange();
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _oldThemeSnapshot;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            key: _boundaryKey,
            child: widget.builder(context, _isCircularRevealing),
          ),
          if (snapshot != null)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _animCtrl,
                builder: (context, _) {
                  final t = Curves.easeInOutCubic.transform(_animCtrl.value);
                  final currentRadius = _maxRadius * t;

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipPath(
                        clipper: _InvertedCircleRevealClipper(
                          center: _origin,
                          radius: currentRadius,
                        ),
                        child: RawImage(image: snapshot, fit: BoxFit.fill),
                      ),
                      if (t > 0.02 && t < 0.96)
                        CustomPaint(
                          painter: _RevealEdgeRingPainter(
                            center: _origin,
                            radius: currentRadius,
                            opacity: (1.0 - t) * 0.35,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Clips out an expanding circle centered at [center] so the new theme underneath
/// radiates smoothly outward while the old theme remains outside the circle.
class _InvertedCircleRevealClipper extends CustomClipper<Path> {
  const _InvertedCircleRevealClipper({
    required this.center,
    required this.radius,
  });

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    if (radius > 0) {
      path.addOval(Rect.fromCircle(center: center, radius: radius));
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _InvertedCircleRevealClipper oldClipper) =>
      oldClipper.radius != radius || oldClipper.center != center;
}

class _RevealEdgeRingPainter extends CustomPainter {
  const _RevealEdgeRingPainter({
    required this.center,
    required this.radius,
    required this.opacity,
  });

  final Offset center;
  final double radius;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 0 || opacity <= 0) return;
    final paint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: math.max(0, opacity))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _RevealEdgeRingPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.opacity != opacity;
}
