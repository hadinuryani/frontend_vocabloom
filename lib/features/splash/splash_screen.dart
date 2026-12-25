import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/vocabloom_brand.dart';

/// Animated Splash Screen featuring the exact Vocabloom wordmark artwork
/// entering smoothly letter-by-letter (V -> o -> c -> a -> b -> l -> o -> o -> m),
/// capped by the signature green leaf sprouting out of the 'V'.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );

    _taglineOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.74, 1.0, curve: Curves.easeOut),
    );

    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.74, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();
    _timer = Timer(const Duration(milliseconds: 2650), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if ((MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
        _controller.value < 1.0) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Scaffold(
      body: Stack(
        children: [
          // Clean minimalist ambient backdrop so the per-letter wordmark takes center stage
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: palette.isDark
                      ? const [
                          Color(0xFF0B1220),
                          Color(0xFF0F1D36),
                          Color(0xFF0B1F1C),
                        ]
                      : const [
                          Color(0xFFF8FAFF),
                          Color(0xFFFFFFFF),
                          Color(0xFFF3FDF7),
                        ],
                ),
              ),
            ),
          ),
          Positioned(
            top: -90,
            right: -70,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VocabloomColors.skyBright.withValues(
                  alpha: palette.isDark ? 0.09 : 0.13,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -100,
            left: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VocabloomColors.mintGreen.withValues(
                  alpha: palette.isDark ? 0.08 : 0.14,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(),
                    AnimatedVocabloomWordmark(
                      animation: _controller,
                      maxWidth: 330,
                    ),
                    const SizedBox(height: 18),
                    FadeTransition(
                      opacity: _taglineOpacity,
                      child: SlideTransition(
                        position: _taglineSlide,
                        child: Text(
                          'Tumbuhkan Kosakata Inggris ↔ Indonesia',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: palette.textSecondary,
                            letterSpacing: 0.15,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    FadeTransition(
                      opacity: _taglineOpacity,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 36),
                        child: SizedBox(
                          width: 48,
                          height: 4.5,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              backgroundColor: palette.border,
                              color: VocabloomColors.bloomGreen,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
