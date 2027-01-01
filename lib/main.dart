import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/api/vocabloom_controller.dart';
import 'core/theme/vocabloom_theme.dart';
import 'core/widgets/theme_transition_scope.dart';
import 'core/widgets/tree_level_up_dialog.dart';
import 'core/widgets/vocabloom_brand.dart';
import 'core/widgets/vocabloom_tree.dart';
import 'features/garden/garden_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/pos/part_of_speech_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/quiz/quiz_hub_screen.dart';
import 'features/splash/splash_screen.dart';

void main() {
  runApp(const VocabloomApp());
}

class VocabloomApp extends StatefulWidget {
  const VocabloomApp({
    super.key,
    this.controller,
    this.skipSplash = false,
    this.skipOnboarding = false,
  });

  final VocabloomController? controller;
  final bool skipSplash;
  final bool skipOnboarding;

  @override
  State<VocabloomApp> createState() => _VocabloomAppState();
}

class _VocabloomAppState extends State<VocabloomApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final VocabloomController _controller;
  late final bool _ownsController;
  late bool _showSplash;
  Timer? _levelUpTimer;
  bool _showingLevelUpDialog = false;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? VocabloomController();
    _controller.addListener(_scheduleLevelUpCheck);
    unawaited(_controller.bootstrapLocalFirst());
  }

  @override
  void dispose() {
    _levelUpTimer?.cancel();
    _controller.removeListener(_scheduleLevelUpCheck);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _scheduleLevelUpCheck() {
    if (!mounted ||
        _showSplash ||
        (!widget.skipOnboarding && _controller.shouldShowOnboarding) ||
        _showingLevelUpDialog ||
        _controller.pendingLevelUp == null) {
      return;
    }
    if (_levelUpTimer?.isActive ?? false) return;

    _levelUpTimer = Timer(const Duration(milliseconds: 260), () {
      unawaited(_presentPendingLevelUp());
    });
  }

  Future<void> _presentPendingLevelUp() async {
    if (!mounted || _showSplash || _showingLevelUpDialog) return;
    final navContext = _navigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;

    final event = _controller.takePendingLevelUp();
    if (event == null) return;

    _showingLevelUpDialog = true;
    try {
      await showTreeLevelUpDialog(
        navContext,
        event: event,
        onInspectStages: () {
          final ctx = _navigatorKey.currentContext;
          if (ctx != null && ctx.mounted) {
            unawaited(showTreeGrowthSheet(ctx, tree: event.tree));
          }
        },
      );
    } finally {
      _showingLevelUpDialog = false;
      if (mounted && _controller.pendingLevelUp != null) {
        _scheduleLevelUpCheck();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ThemeTransitionScope(
      builder: (context, isCircularRevealing) {
        return ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final showOnboarding =
                !widget.skipOnboarding && _controller.shouldShowOnboarding;
            final reduceMotion =
                MediaQuery.maybeDisableAnimationsOf(context) ?? false;

            final Widget activeHome;
            if (_showSplash) {
              activeHome = SplashScreen(
                key: const ValueKey<String>('splash'),
                onFinished: () {
                  if (mounted) {
                    setState(() => _showSplash = false);
                    _scheduleLevelUpCheck();
                  }
                },
              );
            } else if (showOnboarding) {
              activeHome = OnboardingScreen(
                key: const ValueKey<String>('onboarding'),
                onComplete: ({String? displayName, bool skipName = false}) {
                  unawaited(
                    _controller.completeOnboarding(
                      displayName: displayName,
                      skipName: skipName,
                    ),
                  );
                },
              );
            } else {
              activeHome = _AdaptiveMainShell(
                key: const ValueKey<String>('main_shell'),
                controller: _controller,
              );
            }

            return MaterialApp(
              navigatorKey: _navigatorKey,
              title: 'Vocabloom',
              debugShowCheckedModeBanner: false,
              themeMode: _controller.themeMode,
              theme: VocabloomTheme.light(),
              darkTheme: VocabloomTheme.dark(),
              themeAnimationDuration: (isCircularRevealing || reduceMotion)
                  ? Duration.zero
                  : const Duration(milliseconds: 360),
              themeAnimationCurve: Curves.easeInOutCubic,
              home: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                child: activeHome,
              ),
            );
          },
        );
      },
    );
  }
}

class _AdaptiveMainShell extends StatefulWidget {
  const _AdaptiveMainShell({super.key, required this.controller});

  final VocabloomController controller;

  @override
  State<_AdaptiveMainShell> createState() => _AdaptiveMainShellState();
}

class _AdaptiveMainShellState extends State<_AdaptiveMainShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final pages = [
      GardenScreen(
        controller: widget.controller,
        onBrowsePartOfSpeech: () => setState(() => _tabIndex = 1),
        onBrowseQuiz: () => setState(() => _tabIndex = 2),
      ),
      PartOfSpeechScreen(controller: widget.controller),
      QuizHubScreen(controller: widget.controller),
      ProfileScreen(controller: widget.controller),
    ];

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 96,
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(right: BorderSide(color: palette.border)),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    const VocabloomIcon(size: 44, showGlow: false),
                    const SizedBox(height: 22),
                    Expanded(
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        selectedIndex: _tabIndex,
                        labelType: NavigationRailLabelType.all,
                        indicatorColor: VocabloomColors.primaryBlue.withValues(
                          alpha: 0.14,
                        ),
                        onDestinationSelected: (idx) =>
                            setState(() => _tabIndex = idx),
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.yard_outlined),
                            selectedIcon: Icon(
                              Icons.yard_rounded,
                              color: VocabloomColors.primaryBlue,
                            ),
                            label: Text('Kebun'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.category_outlined),
                            selectedIcon: Icon(
                              Icons.category_rounded,
                              color: VocabloomColors.primaryBlue,
                            ),
                            label: Text('Kelas Kata'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.quiz_outlined),
                            selectedIcon: Icon(
                              Icons.quiz_rounded,
                              color: VocabloomColors.primaryBlue,
                            ),
                            label: Text('Kuis'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.tune_outlined),
                            selectedIcon: Icon(
                              Icons.tune_rounded,
                              color: VocabloomColors.primaryBlue,
                            ),
                            label: Text('Profil'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: SafeArea(child: pages[_tabIndex])),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(child: pages[_tabIndex]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: Colors.transparent,
          elevation: 0,
          indicatorColor: VocabloomColors.primaryBlue.withValues(alpha: 0.14),
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.yard_outlined),
              selectedIcon: Icon(
                Icons.yard_rounded,
                color: VocabloomColors.primaryBlue,
              ),
              label: 'Kebun',
            ),
            NavigationDestination(
              icon: Icon(Icons.category_outlined),
              selectedIcon: Icon(
                Icons.category_rounded,
                color: VocabloomColors.primaryBlue,
              ),
              label: 'Kelas Kata',
            ),
            NavigationDestination(
              icon: Icon(Icons.quiz_outlined),
              selectedIcon: Icon(
                Icons.quiz_rounded,
                color: VocabloomColors.primaryBlue,
              ),
              label: 'Kuis',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(
                Icons.tune_rounded,
                color: VocabloomColors.primaryBlue,
              ),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
