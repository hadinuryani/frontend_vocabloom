import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/data/thematic_catalog.dart';
import '../../core/models/vocabloom_models.dart';
import '../../core/models/vocabulary_topic.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/utils/pronunciation_speaker.dart';
import '../../core/widgets/tactile_components.dart';
import 'topic_vocabulary_screen.dart';

/// Tab 2: 4-tier thematic & grammar vocabulary browser inspired by structured
/// daily-life learning categories (Basic, Daily, Advanced, Grammar Vocabulary).
class PartOfSpeechScreen extends StatefulWidget {
  const PartOfSpeechScreen({super.key, required this.controller});

  final VocabloomController controller;

  @override
  State<PartOfSpeechScreen> createState() => _PartOfSpeechScreenState();
}

class _PartOfSpeechScreenState extends State<PartOfSpeechScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openTopic(VocabularyTopic topic) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            TopicVocabularyScreen(controller: widget.controller, topic: topic),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final q = _query.trim().toLowerCase();

    final visibleSections = <VocabularySection>[];
    for (final sec in ThematicCatalog.sections) {
      if (q.isEmpty) {
        visibleSections.add(sec);
        continue;
      }
      final matchingTopics = sec.topics
          .where(
            (t) =>
                t.title.toLowerCase().contains(q) ||
                t.subtitle.toLowerCase().contains(q),
          )
          .toList();
      if (matchingTopics.isNotEmpty) {
        visibleSections.add(
          VocabularySection(
            id: sec.id,
            heading: sec.heading,
            description: sec.description,
            accent: sec.accent,
            topics: matchingTopics,
          ),
        );
      }
    }

    final matchingWords = q.isEmpty
        ? const <VocabCard>[]
        : widget.controller.searchLocalVocabulary(q, limit: 30);

    return RefreshIndicator(
      onRefresh: widget.controller.refreshAll,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveCenter(
          maxWidth: 840,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _VocabularyHeaderBanner(),
              const SizedBox(height: 14),
              TextField(
                key: const Key('global_vocab_search_input'),
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText:
                      'Cari topik atau kosakata (mis. Buah, durian, thrive...)',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (visibleSections.isEmpty && matchingWords.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'Topik atau kosakata "$_query" tidak ditemukan.',
                      style: TextStyle(
                        fontSize: 14,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                )
              else ...[
                ...List.generate(visibleSections.length, (idx) {
                  final hasMoreBelow =
                      idx < visibleSections.length - 1 ||
                      matchingWords.isNotEmpty;
                  return Padding(
                    padding: EdgeInsets.only(bottom: hasMoreBelow ? 18 : 0),
                    child: _CurriculumSectionCard(
                      section: visibleSections[idx],
                      onTapTopic: _openTopic,
                    ),
                  );
                }),
                if (matchingWords.isNotEmpty)
                  _GlobalWordSearchCard(words: matchingWords),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _VocabularyHeaderBanner extends StatelessWidget {
  const _VocabularyHeaderBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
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
            color: VocabloomColors.primaryBlue.withValues(alpha: 0.24),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '51 TOPIK · 4 LEVEL KURIKULUM',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: VocabloomColors.onGradientMuted,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Kelas Kata & Topik',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Perkaya kosakata dari dasar hingga mahir',
            style: TextStyle(
              fontSize: 13,
              color: VocabloomColors.onGradientMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurriculumSectionCard extends StatelessWidget {
  const _CurriculumSectionCard({
    required this.section,
    required this.onTapTopic,
  });

  final VocabularySection section;
  final ValueChanged<VocabularyTopic> onTapTopic;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                color: section.accent.withValues(
                  alpha: palette.isDark ? 0.14 : 0.07,
                ),
                border: Border(bottom: BorderSide(color: palette.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    section.heading,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: section.accent,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    section.description,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 600 ? 4 : 3;
                  const gap = 8.0;
                  final tileWidth =
                      (constraints.maxWidth - (gap * (cols - 1))) / cols;

                  return Wrap(
                    spacing: gap,
                    runSpacing: 16,
                    children: section.topics.map((topic) {
                      return SizedBox(
                        width: tileWidth,
                        child: _TopicGridTile(
                          topic: topic,
                          onTap: () => onTapTopic(topic),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlobalWordSearchCard extends StatelessWidget {
  const _GlobalWordSearchCard({required this.words});

  final List<VocabCard> words;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return ElevatedSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Kosakata Ditemukan (${words.length})',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(words.length, (i) {
            final card = words[i];
            return Padding(
              padding: EdgeInsets.only(bottom: i == words.length - 1 ? 0 : 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: palette.surfaceSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 24),
                      child: Text(
                        '${i + 1}.',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.englishTerm,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            '${card.indonesianMeaning} · ${card.partOfSpeech}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onLongPress: () => PronunciationSpeaker.speakEnglish(
                        card.englishTerm,
                        slow: true,
                      ),
                      child: IconButton(
                        tooltip: 'Dengar pelafalan (tekan lama untuk lambat)',
                        onPressed: () =>
                            PronunciationSpeaker.speakEnglish(card.englishTerm),
                        icon: const Icon(
                          Icons.volume_up_rounded,
                          color: VocabloomColors.primaryBlue,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TopicGridTile extends StatelessWidget {
  const _TopicGridTile({required this.topic, required this.onTap});

  final VocabularyTopic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('topic_tile_${topic.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(topic.icon, size: 34, color: topic.accent),
              const SizedBox(height: 8),
              Text(
                topic.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                topic.subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.25,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
