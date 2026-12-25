import 'package:material_ui/material_ui.dart';

import '../theme/vocabloom_theme.dart';

/// Pure standalone app icon (`vocabloom_icon.png`), separated from the wordmark.
class VocabloomIcon extends StatelessWidget {
  const VocabloomIcon({super.key, this.size = 84, this.showGlow = true});

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: showGlow
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(size * 0.26),
              boxShadow: [
                BoxShadow(
                  color: VocabloomColors.primaryBlue.withValues(alpha: 0.24),
                  blurRadius: size * 0.34,
                  spreadRadius: -size * 0.04,
                  offset: Offset(0, size * 0.12),
                ),
              ],
            )
          : null,
      child: Image.asset(
        'assets/images/vocabloom_icon.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.25),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF38BDF8),
                VocabloomColors.primaryBlue,
                VocabloomColors.royalBlue,
              ],
            ),
          ),
          child: Icon(
            Icons.menu_book_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
        ),
      ),
    );
  }
}

class _WordmarkGlyph {
  const _WordmarkGlyph(
    this.asset,
    this.left,
    this.top,
    this.width,
    this.height, {
    this.isLeaf = false,
  });

  final String asset;
  final double left;
  final double top;
  final double width;
  final double height;
  final bool isLeaf;
}

/// Exact per-letter animated Vocabloom wordmark (`V -> o -> c -> a -> b -> l -> o -> o -> m`),
/// capped by the signature green leaf sprouting out of the `V`.
class AnimatedVocabloomWordmark extends StatelessWidget {
  const AnimatedVocabloomWordmark({
    super.key,
    required this.animation,
    this.maxWidth = 320,
  });

  final Animation<double> animation;
  final double maxWidth;

  static const double _aspectRatio = 5.05435;

  static const List<_WordmarkGlyph> _glyphs = [
    _WordmarkGlyph(
      'assets/images/wordmark/v.png',
      0.00215,
      0.21739,
      0.15914,
      0.77174,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/o1.png',
      0.15161,
      0.41304,
      0.11075,
      0.56522,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/c.png',
      0.26237,
      0.41304,
      0.09247,
      0.55978,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/a.png',
      0.35269,
      0.42391,
      0.11075,
      0.54891,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/b.png',
      0.47097,
      0.25000,
      0.10860,
      0.72826,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/l.png',
      0.58495,
      0.25000,
      0.03441,
      0.72283,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/o2.png',
      0.62151,
      0.41304,
      0.10968,
      0.57065,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/o3.png',
      0.73118,
      0.41304,
      0.11075,
      0.56522,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/m.png',
      0.84301,
      0.41848,
      0.15484,
      0.55435,
    ),
    _WordmarkGlyph(
      'assets/images/wordmark/leaf.png',
      0.10860,
      0.01087,
      0.10323,
      0.45652,
      isLeaf: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AspectRatio(
        aspectRatio: _aspectRatio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final canvasW = constraints.maxWidth;
            final canvasH = constraints.maxHeight;

            return AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                return Stack(
                  clipBehavior: Clip.none,
                  children: List.generate(_glyphs.length, (i) {
                    final g = _glyphs[i];
                    final rect = Rect.fromLTWH(
                      g.left * canvasW,
                      g.top * canvasH,
                      g.width * canvasW,
                      g.height * canvasH,
                    );

                    return g.isLeaf
                        ? _buildLeaf(g, rect)
                        : _buildLetter(g, rect, i, canvasH);
                  }),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildLeaf(_WordmarkGlyph g, Rect rect) {
    final t = const Interval(
      0.64,
      0.96,
      curve: Curves.elasticOut,
    ).transform(animation.value);
    final opacity = const Interval(
      0.62,
      0.76,
      curve: Curves.easeOut,
    ).transform(animation.value);
    final scale = (0.1 + 0.9 * t).clamp(0.01, 1.3);

    return Positioned.fromRect(
      rect: rect,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.bottomLeft,
          transform: Matrix4.identity()
            ..rotateZ(-0.48 * (1.0 - t))
            ..scaleByDouble(scale, scale, 1.0, 1.0),
          child: Image.asset(
            g.asset,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }

  Widget _buildLetter(_WordmarkGlyph g, Rect rect, int index, double canvasH) {
    final start = index * 0.062;
    final end = (start + 0.28).clamp(0.0, 0.92);

    final slideT = Interval(
      start,
      end,
      curve: Curves.easeOutCubic,
    ).transform(animation.value);
    final scaleT = Interval(
      start,
      end,
      curve: Curves.easeOutBack,
    ).transform(animation.value);
    final fadeT = Interval(
      start,
      (start + 0.14).clamp(0.0, 1.0),
      curve: Curves.easeOut,
    ).transform(animation.value);

    final dy = (1.0 - slideT) * (canvasH * 0.42);
    final rot = (1.0 - slideT) * -0.10;
    final scale = 0.55 + (0.45 * scaleT);

    return Positioned.fromRect(
      rect: rect,
      child: Opacity(
        opacity: fadeT.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, dy),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..rotateZ(rot)
              ..scaleByDouble(scale, scale, 1.0, 1.0),
            child: Image.asset(
              g.asset,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      ),
    );
  }
}
