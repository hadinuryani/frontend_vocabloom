import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/theme/vocabloom_theme.dart';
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
              if (controller.shouldPromptDisplayName) ...[
                const SizedBox(height: 16),
                _WelcomeNamePromptCard(
                  onSave: controller.setDisplayName,
                  onSkip: () => controller.setDisplayName(null, skip: true),
                ),
              ],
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

class _WelcomeNamePromptCard extends StatefulWidget {
  const _WelcomeNamePromptCard({required this.onSave, required this.onSkip});

  final ValueChanged<String> onSave;
  final VoidCallback onSkip;

  @override
  State<_WelcomeNamePromptCard> createState() => _WelcomeNamePromptCardState();
}

class _WelcomeNamePromptCardState extends State<_WelcomeNamePromptCard> {
  final TextEditingController _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _nameCtrl.text.trim();
    if (text.isEmpty) return;
    widget.onSave(text);
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return ElevatedSurface(
      key: const Key('welcome_name_prompt_card'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      borderColor: VocabloomColors.primaryBlue.withValues(
        alpha: palette.isDark ? 0.35 : 0.22,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.waving_hand_rounded,
                size: 18,
                color: VocabloomColors.primaryBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kenalan dulu, yuk',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Isi nama panggilanmu supaya sapaan lebih personal (tanpa login).',
            style: TextStyle(fontSize: 12.5, color: palette.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('welcome_name_input'),
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              hintText: 'Masukkan nama panggilanmu...',
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                key: const Key('welcome_name_skip_btn'),
                onPressed: widget.onSkip,
                child: Text(
                  'Lewati',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              FilledButton(
                key: const Key('welcome_name_save_btn'),
                style: FilledButton.styleFrom(
                  backgroundColor: VocabloomColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _submit,
                child: const Text(
                  'Simpan',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
