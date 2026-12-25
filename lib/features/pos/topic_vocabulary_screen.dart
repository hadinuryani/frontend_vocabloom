import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/models/vocabloom_models.dart';
import '../../core/models/vocabulary_topic.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/utils/pronunciation_speaker.dart';
import '../../core/widgets/direction_picker_sheet.dart';
import '../../core/widgets/tactile_components.dart';
import '../study/study_session_screen.dart';

/// Displays all vocabulary entries inside a selected thematic or grammar topic,
/// complete with sequential Auto Play (adjustable ms delay), search, audio, and Flashcard launch.
class TopicVocabularyScreen extends StatefulWidget {
  const TopicVocabularyScreen({
    super.key,
    required this.controller,
    required this.topic,
  });

  final VocabloomController controller;
  final VocabularyTopic topic;

  @override
  State<TopicVocabularyScreen> createState() => _TopicVocabularyScreenState();
}

class _TopicVocabularyScreenState extends State<TopicVocabularyScreen> {
  static const Duration _normalAutoPlayPause = Duration(milliseconds: 1350);

  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  bool _loading = true;
  List<VocabCard> _cards = const [];
  String _query = '';

  bool _isAutoPlaying = false;
  int? _activePlayIndex;
  int _autoPlayToken = 0;

  @override
  void initState() {
    super.initState();
    _loadTopicCards();
  }

  @override
  void dispose() {
    _autoPlayToken++;
    PronunciationSpeaker.stop();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<VocabCard> get _filteredCards {
    final rawQ = _query.trim().toLowerCase();
    if (rawQ.isEmpty) return _cards;
    final normQ = VocabloomController.normalizeVocabularySearch(rawQ);
    return _cards.where((c) {
      final en = c.englishTerm.toLowerCase();
      final id = c.indonesianMeaning.toLowerCase();
      final normId = VocabloomController.normalizeVocabularySearch(id);
      return en.contains(rawQ) || id.contains(rawQ) || normId.contains(normQ);
    }).toList();
  }

  Future<void> _loadTopicCards() async {
    setState(() => _loading = true);

    final posKey = widget.topic.partOfSpeechKey;
    final allRemoteOrLocal = await widget.controller.fetchCardsForTopic(
      widget.topic.id,
      partOfSpeechKey: widget.topic.partOfSpeechKey,
    );

    late final List<VocabCard> resolved;
    if (posKey != null && posKey.isNotEmpty) {
      final matchedPos = allRemoteOrLocal
          .where((c) => c.partOfSpeech.toLowerCase() == posKey)
          .toList();
      if (matchedPos.isNotEmpty) {
        resolved = matchedPos;
      } else {
        resolved = _buildCuratedCards(widget.topic.words, const {});
      }
    } else {
      final curatedKeys = {
        for (final entry in widget.topic.words)
          entry.english.trim().toLowerCase(),
      };
      final byTerm = <String, VocabCard>{
        for (final c in allRemoteOrLocal) c.englishTerm.trim().toLowerCase(): c,
      };
      final curated = _buildCuratedCards(widget.topic.words, byTerm);
      final extraRemote = allRemoteOrLocal
          .where(
            (c) =>
                (c.topic ?? '').trim().toLowerCase() == widget.topic.id &&
                !curatedKeys.contains(c.englishTerm.trim().toLowerCase()),
          )
          .toList();
      resolved = [...curated, ...extraRemote];
    }

    if (!mounted) return;
    setState(() {
      _cards = resolved;
      _loading = false;
    });
  }

  List<VocabCard> _buildCuratedCards(
    List<TopicWordEntry> entries,
    Map<String, VocabCard> existingByTerm,
  ) {
    return List<VocabCard>.generate(entries.length, (idx) {
      final entry = entries[idx];
      final existing = existingByTerm[entry.english.trim().toLowerCase()];
      if (existing != null) {
        return existing;
      }
      return VocabCard(
        id: -(idx + 1),
        englishTerm: entry.english,
        indonesianMeaning: entry.indonesian,
        phonetic: entry.phonetic,
        partOfSpeech: entry.partOfSpeech,
      );
    });
  }

  void _scrollToWord(int index) {
    if (!_scrollCtrl.hasClients) return;
    const estimatedRowExtent = 86.0;
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    final target = (index * estimatedRowExtent - 40.0).clamp(0.0, maxScroll);
    _scrollCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _stopAutoPlay({bool stopAudio = true}) {
    _autoPlayToken++;
    if (stopAudio) {
      PronunciationSpeaker.stop();
    }
    if (!mounted) return;
    if (_isAutoPlaying || _activePlayIndex != null) {
      setState(() {
        _isAutoPlaying = false;
        _activePlayIndex = null;
      });
    }
  }

  Future<void> _toggleAutoPlay(List<VocabCard> items) async {
    if (_isAutoPlaying) {
      _stopAutoPlay();
      return;
    }
    if (items.isEmpty) return;

    final token = ++_autoPlayToken;
    setState(() {
      _isAutoPlaying = true;
      _activePlayIndex = 0;
    });

    for (var i = 0; i < items.length; i++) {
      if (!mounted || token != _autoPlayToken) return;

      setState(() => _activePlayIndex = i);
      _scrollToWord(i);

      await PronunciationSpeaker.speakEnglishAndWait(items[i].englishTerm);
      if (!mounted || token != _autoPlayToken) return;

      if (i + 1 < items.length) {
        await Future<void>.delayed(_normalAutoPlayPause);
        if (!mounted || token != _autoPlayToken) return;
      }
    }

    if (!mounted || token != _autoPlayToken) return;
    setState(() {
      _isAutoPlaying = false;
      _activePlayIndex = null;
    });
  }

  void _playSingleWord(VocabCard card, {bool slow = false}) {
    _stopAutoPlay();
    PronunciationSpeaker.speakEnglish(card.englishTerm, slow: slow);
  }

  Future<void> _startFlashcard() async {
    if (_cards.isEmpty) return;
    _stopAutoPlay();

    final chosenDirection = await showDirectionPickerSheet(
      context,
      title: 'Flashcard · ${widget.topic.title}',
      currentDefault: widget.controller.user?.studyDirection ?? 'mixed',
    );
    if (chosenDirection == null || !mounted) return;

    final posKey = widget.topic.partOfSpeechKey;
    final useBackendQueue =
        posKey != null &&
        _cards.any((c) => c.id > 0) &&
        !widget.controller.isOfflineDemo;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudySessionScreen(
          controller: widget.controller,
          sessionTitle: widget.topic.title,
          directionOverride: chosenDirection,
          partOfSpeech: useBackendQueue ? posKey : null,
          customCards: useBackendQueue ? null : _cards,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final filtered = _filteredCards;
    final playingNow =
        _isAutoPlaying &&
        _activePlayIndex != null &&
        _activePlayIndex! < filtered.length;
    final subtitleText = '${widget.topic.subtitle} · ${_cards.length} kosakata';

    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 780,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed: () {
                      _stopAutoPlay();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                  Icon(widget.topic.icon, size: 24, color: widget.topic.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.topic.title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: palette.textPrimary,
                          ),
                        ),
                        Text(
                          subtitleText,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: _isAutoPlaying
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: _isAutoPlaying
                                ? VocabloomColors.primaryBlue
                                : palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: TactileButton(
                      key: const Key('topic_flashcard_btn'),
                      color: VocabloomColors.primaryBlue,
                      ledgeColor: VocabloomColors.primaryBlueShadow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      onPressed: _cards.isEmpty ? null : _startFlashcard,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.style_rounded, size: 18),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Flashcard',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 5,
                    child: TactileButton(
                      key: const Key('topic_autoplay_btn'),
                      color: _isAutoPlaying
                          ? VocabloomColors.coralRose
                          : VocabloomColors.sproutGreen,
                      ledgeColor: _isAutoPlaying
                          ? VocabloomColors.coralRoseShadow
                          : VocabloomColors.bloomGreenShadow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      onPressed: filtered.isEmpty
                          ? null
                          : () => _toggleAutoPlay(filtered),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isAutoPlaying
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _isAutoPlaying ? 'Berhenti' : 'Auto Play',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_cards.length > 6) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) {
                    _stopAutoPlay();
                    setState(() => _query = v);
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari di ${widget.topic.title}...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _stopAutoPlay();
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Kosakata tidak ditemukan.',
                          style: TextStyle(
                            fontSize: 14,
                            color: palette.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: _scrollCtrl,
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final card = filtered[index];
                          final active =
                              _isAutoPlaying && _activePlayIndex == index;
                          final minNumberWidth = filtered.length >= 1000
                              ? 38.0
                              : (filtered.length >= 100 ? 30.0 : 24.0);
                          return _TopicWordTile(
                            orderNumber: index + 1,
                            minNumberWidth: minNumberWidth,
                            card: card,
                            isPlaying: active,
                            onPlay: () => _playSingleWord(card),
                            onPlaySlow: () => _playSingleWord(card, slow: true),
                          );
                        },
                      ),
              ),
              if (playingNow) ...[
                const SizedBox(height: 12),
                _AutoPlayStickyBar(
                  current: _activePlayIndex! + 1,
                  total: filtered.length,
                  word: filtered[_activePlayIndex!].englishTerm,
                  onStop: _stopAutoPlay,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AutoPlayStickyBar extends StatelessWidget {
  const _AutoPlayStickyBar({
    required this.current,
    required this.total,
    required this.word,
    required this.onStop,
  });

  final int current;
  final int total;
  final String word;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.blueTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: VocabloomColors.primaryBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.graphic_eq_rounded,
            size: 20,
            color: VocabloomColors.primaryBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Memutar $current/$total · $word',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: 'Hentikan Auto Play',
            child: FilledButton.icon(
              key: const Key('topic_autoplay_stop_bar_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: VocabloomColors.coralRose,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: onStop,
              icon: const Icon(Icons.stop_rounded, size: 16),
              label: const Text(
                'Stop',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicWordTile extends StatelessWidget {
  const _TopicWordTile({
    required this.orderNumber,
    required this.minNumberWidth,
    required this.card,
    required this.isPlaying,
    required this.onPlay,
    required this.onPlaySlow,
  });

  final int orderNumber;
  final double minNumberWidth;
  final VocabCard card;
  final bool isPlaying;
  final VoidCallback onPlay;
  final VoidCallback onPlaySlow;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: isPlaying
            ? VocabloomColors.primaryBlue.withValues(
                alpha: palette.isDark ? 0.16 : 0.06,
              )
            : palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPlaying ? VocabloomColors.primaryBlue : palette.border,
          width: isPlaying ? 1.6 : 1.0,
        ),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: minNumberWidth),
            child: Text(
              '$orderNumber.',
              textAlign: TextAlign.right,
              softWrap: false,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isPlaying
                    ? VocabloomColors.primaryBlue
                    : palette.textSecondary,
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
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isPlaying
                        ? VocabloomColors.primaryBlue
                        : palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  card.indonesianMeaning,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: VocabloomColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onLongPress: onPlaySlow,
            child: IconButton(
              tooltip: 'Dengar pelafalan (tekan lama untuk lambat)',
              onPressed: onPlay,
              icon: Icon(
                isPlaying ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                color: isPlaying
                    ? VocabloomColors.sproutGreen
                    : VocabloomColors.primaryBlue,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
