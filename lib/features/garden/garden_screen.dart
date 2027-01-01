import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/widgets/tactile_components.dart';
import '../../core/widgets/vocabloom_tree.dart';
import '../quiz/quiz_session_screen.dart';
import '../study/study_session_screen.dart';
import 'widgets/daily_study_hero.dart';
import 'widgets/garden_header.dart';
import 'widgets/garden_sections.dart';

/// Tab 1: Home overview ("Kebun") with auto-evolving Tree Avatar, daily study hero,
/// per-POS progress strip, memory stage distribution, 7-day chart, and quick quizzes.
class GardenScreen extends StatelessWidget {
  const GardenScreen({
    super.key,
    required this.controller,
    required this.onBrowseQuiz,
    required this.onBrowsePartOfSpeech,
  });

  final VocabloomController controller;
  final VoidCallback onBrowseQuiz;
  final VoidCallback onBrowsePartOfSpeech;

  void _openStudySession(
    BuildContext context, {
    String? sessionTitle,
    String? direction,
    String? partOfSpeech,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudySessionScreen(
          controller: controller,
          sessionTitle: sessionTitle,
          directionOverride: direction,
          partOfSpeech: partOfSpeech,
        ),
      ),
    );
  }

  void _openQuizSession(
    BuildContext context, {
    String? partOfSpeech,
    required String title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizSessionScreen(
          controller: controller,
          partOfSpeech: partOfSpeech,
          quizTitle: title,
          direction: controller.user?.studyDirection ?? 'en_to_id',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final garden = controller.garden;
    final user = controller.user;

    if (garden == null || user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveCenter(
          maxWidth: 840,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GardenHeader(
                user: user,
                tree: garden.treeGrowth,
                isGuest: controller.isGuest,
                isDarkMode: controller.isDarkMode,
                onInspectTree: () =>
                    showTreeGrowthSheet(context, tree: garden.treeGrowth),
                onToggleTheme: controller.toggleDarkMode,
              ),
              const SizedBox(height: 20),
              DailyStudyHero(
                garden: garden,
                user: user,
                onStartStudy: (dir) =>
                    _openStudySession(context, direction: dir),
              ),
              const SizedBox(height: 18),
              PartOfSpeechStrip(
                counts: garden.partOfSpeechCounts,
                learnedCounts: garden.partOfSpeechLearnedCounts,
                onSeeAll: onBrowsePartOfSpeech,
                onSelect: (posKey, title) => _openStudySession(
                  context,
                  partOfSpeech: posKey,
                  sessionTitle: title,
                ),
              ),
              const SizedBox(height: 16),
              if (garden.counts.wilted > 0) ...[
                DueReminderBanner(
                  wiltedCount: garden.counts.wilted,
                  onTap: () => _openStudySession(context),
                ),
                const SizedBox(height: 16),
              ],
              MemoryGrowthCard(counts: garden.counts),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 680;
                  final chartCard = WeeklyActivityCard(
                    activities: garden.weeklyActivity,
                    accuracyPercent: garden.accuracyPercent,
                    reviewedToday: garden.reviewedToday,
                  );
                  final quickQuizCard = QuickQuizCard(
                    counts: garden.partOfSpeechCounts,
                    onBrowseAll: onBrowseQuiz,
                    onStartQuiz: (posKey, title) => _openQuizSession(
                      context,
                      partOfSpeech: posKey,
                      title: title,
                    ),
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 11, child: chartCard),
                        const SizedBox(width: 16),
                        Expanded(flex: 10, child: quickQuizCard),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      chartCard,
                      const SizedBox(height: 16),
                      quickQuizCard,
                    ],
                  );
                },
              ),
              if (garden.leeches.isNotEmpty) ...[
                const SizedBox(height: 16),
                LeechNoteBanner(leeches: garden.leeches),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
