import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/models/vocabloom_models.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/utils/pronunciation_speaker.dart';
import '../../core/widgets/session_widgets.dart';
import '../../core/widgets/tactile_components.dart';
import 'widgets/flashcard_views.dart';

class _UndoSnapshot {
  const _UndoSnapshot({
    required this.index,
    required this.wasKnown,
    required this.requeuedCardId,
  });

  final int index;
  final bool wasKnown;
  final int? requeuedCardId;
}

/// Interactive 3D Flashcard study session focusing strictly on word <-> meaning recall.
class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({
    super.key,
    required this.controller,
    this.sessionTitle,
    this.directionOverride,
    this.partOfSpeech,
    this.topic,
    this.customCards,
    this.questionLimit = 20,
  });

  final VocabloomController controller;
  final String? sessionTitle;
  final String? directionOverride;
  final String? partOfSpeech;
  final String? topic;
  final List<VocabCard>? customCards;
  final int questionLimit;

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen>
    with TickerProviderStateMixin {
  List<StudyQueueItem> _queue = [];
  int _index = 0;
  bool _loading = true;
  bool _flipped = false;
  bool _isAnimatingExit = false;
  String? _sessionDirectionOverride;
  DateTime _cardStartedAt = DateTime.now();

  double _dragOffsetX = 0;
  double _exitSign = 1;

  int _correctCount = 0;
  int _wrongCount = 0;
  bool _hasSubmittedReview = false;
  final Set<int> _requeuedOnce = {};
  final List<_UndoSnapshot> _undoStack = [];

  final _keyboardFocusNode = FocusNode();
  late final AnimationController _flipCtrl;
  late final AnimationController _exitCtrl;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 210),
    );
    _loadQueue();
  }

  @override
  void dispose() {
    PronunciationSpeaker.stop();
    _keyboardFocusNode.dispose();
    _flipCtrl.dispose();
    _exitCtrl.dispose();
    if (_hasSubmittedReview && !widget.controller.isOfflineDemo) {
      unawaited(widget.controller.refreshAll());
    }
    super.dispose();
  }

  Future<void> _loadQueue() async {
    setState(() => _loading = true);
    final items = widget.customCards != null
        ? widget.controller.buildCustomQueue(
            widget.customCards!,
            direction: widget.directionOverride,
            limit: widget.questionLimit,
          )
        : await widget.controller.fetchStudyQueue(
            direction: widget.directionOverride,
            partOfSpeech: widget.partOfSpeech,
            topic: widget.topic,
            limit: widget.questionLimit,
          );
    if (!mounted) return;
    setState(() {
      _queue = List<StudyQueueItem>.from(items);
      _index = 0;
      _correctCount = 0;
      _wrongCount = 0;
      _loading = false;
      _undoStack.clear();
      _requeuedOnce.clear();
      if (_queue.isNotEmpty) {
        _prepareCard();
      }
    });
  }

  void _prepareCard() {
    _flipped = false;
    _dragOffsetX = 0;
    _flipCtrl.value = 0;
    _exitCtrl.value = 0;
    _isAnimatingExit = false;
    _sessionDirectionOverride = null;
    _cardStartedAt = DateTime.now();
  }

  String _effectiveDirection(StudyQueueItem item) =>
      _sessionDirectionOverride ?? item.direction;

  void _swapDirection(StudyQueueItem item) {
    HapticFeedback.selectionClick();
    final cur = _effectiveDirection(item);
    setState(() {
      _sessionDirectionOverride = cur == 'en_to_id' ? 'id_to_en' : 'en_to_id';
    });
  }

  void _toggleFlip() {
    if (_isAnimatingExit) return;
    HapticFeedback.lightImpact();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_flipped) {
      setState(() {
        _flipped = false;
        _dragOffsetX = 0;
      });
      if (reduceMotion) {
        _flipCtrl.value = 0;
      } else {
        _flipCtrl.reverse();
      }
    } else {
      setState(() => _flipped = true);
      if (reduceMotion) {
        _flipCtrl.value = 1;
      } else {
        _flipCtrl.forward();
      }
    }
  }

  void _playAudio(StudyQueueItem item, {bool slow = false}) {
    HapticFeedback.selectionClick();
    PronunciationSpeaker.speakEnglish(item.card.englishTerm, slow: slow);
  }

  Future<void> _answerCard({required bool known}) async {
    if (_isAnimatingExit || _index >= _queue.length) return;
    final current = _queue[_index];
    final direction = _effectiveDirection(current);
    final elapsedMs = DateTime.now().difference(_cardStartedAt).inMilliseconds;

    if (known) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.heavyImpact();
    }

    setState(() {
      _isAnimatingExit = true;
      _exitSign = known ? 1.0 : -1.0;
    });

    _hasSubmittedReview = true;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animFuture = reduceMotion
        ? Future<void>.value()
        : _exitCtrl.forward(from: 0);
    final submitFuture = widget.controller.submitReview(
      cardId: current.card.id,
      englishTerm: current.card.englishTerm,
      rating: known ? 3 : 1,
      direction: direction,
      reviewMode: 'flip',
      durationMs: elapsedMs,
    );

    await animFuture;
    await submitFuture;
    if (!mounted) return;

    int? requeuedId;
    if (known) {
      _correctCount++;
    } else {
      _wrongCount++;
      if (!_requeuedOnce.contains(current.card.id)) {
        _requeuedOnce.add(current.card.id);
        requeuedId = current.card.id;
        final insertAt = math.min(_queue.length, _index + 3);
        _queue.insert(insertAt, current);
      }
    }

    _undoStack.add(
      _UndoSnapshot(index: _index, wasKnown: known, requeuedCardId: requeuedId),
    );

    if (_index + 1 < _queue.length) {
      setState(() {
        _index++;
        _prepareCard();
      });
    } else {
      setState(() {
        _isAnimatingExit = false;
        _index = _queue.length;
      });
    }
  }

  void _undoLast() {
    if (_undoStack.isEmpty || _isAnimatingExit) return;
    HapticFeedback.selectionClick();
    final snap = _undoStack.removeLast();

    setState(() {
      if (snap.wasKnown && _correctCount > 0) _correctCount--;
      if (!snap.wasKnown && _wrongCount > 0) _wrongCount--;

      if (snap.requeuedCardId != null) {
        _requeuedOnce.remove(snap.requeuedCardId);
        for (var i = _queue.length - 1; i > snap.index; i--) {
          if (_queue[i].card.id == snap.requeuedCardId) {
            _queue.removeAt(i);
            break;
          }
        }
      }

      _index = snap.index;
      _prepareCard();
    });
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    if (_loading || _queue.isEmpty || _index >= _queue.length) return;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.space) {
      _toggleFlip();
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.enter) {
      _answerCard(known: true);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _answerCard(known: false);
    } else if (key == LogicalKeyboardKey.keyP) {
      _playAudio(_queue[_index]);
    } else if (key == LogicalKeyboardKey.keyZ && _undoStack.isNotEmpty) {
      _undoLast();
    }
  }

  bool get _shouldConfirmExit =>
      !_loading &&
      _queue.isNotEmpty &&
      _index < _queue.length &&
      (_correctCount + _wrongCount) > 0;

  Future<void> _requestExit() async {
    if (!_shouldConfirmExit) {
      if (mounted) Navigator.pop(context);
      return;
    }
    final ok = await confirmSessionExit(context);
    if (ok && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return PopScope(
      canPop: !_shouldConfirmExit,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await confirmSessionExit(context);
        if (ok && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: KeyboardListener(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          body: SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _queue.isEmpty
                ? StudyEmptyView(onBack: () => Navigator.pop(context))
                : _index >= _queue.length
                ? StudyCompletedView(
                    treeLevel: widget.controller.treeGrowth.level,
                    correctCount: _correctCount,
                    wrongCount: _wrongCount,
                    onRetry: _loadQueue,
                    onDone: () => Navigator.pop(context),
                  )
                : _buildFlashcardWorkspace(context, palette, _queue[_index]),
          ),
        ),
      ),
    );
  }

  Widget _buildFlashcardWorkspace(
    BuildContext context,
    VocabloomPalette palette,
    StudyQueueItem item,
  ) {
    final direction = _effectiveDirection(item);

    return ResponsiveCenter(
      maxWidth: 520,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      child: Column(
        children: [
          SessionTopBar(
            current: _index + 1,
            total: _queue.length,
            progressColor: VocabloomColors.sproutGreen,
            closeTooltip: 'Keluar',
            onClose: _requestExit,
          ),
          const SizedBox(height: 12),
          LiveScoreBar(
            leftLabel: 'Belum Hafal',
            leftCount: _wrongCount,
            rightLabel: 'Hafal',
            rightCount: _correctCount,
          ),
          const SizedBox(height: 20),
          Expanded(child: _buildStackedCard(palette, item, direction)),
          const SizedBox(height: 14),
          if (_undoStack.isNotEmpty) ...[
            _ThumbUndoPill(
              wasKnown: _undoStack.last.wasKnown,
              onUndo: _undoLast,
            ),
            const SizedBox(height: 10),
          ] else
            const SizedBox(height: 8),
          StudyBottomControls(
            dragOffsetX: _dragOffsetX,
            onForgot: () => _answerCard(known: false),
            onPlay: () => _playAudio(item),
            onPlaySlow: () => _playAudio(item, slow: true),
            onNext: () => _answerCard(known: true),
          ),
        ],
      ),
    );
  }

  Widget _buildStackedCard(
    VocabloomPalette palette,
    StudyQueueItem item,
    String direction,
  ) {
    final remainingBehind = (_queue.length - 1) - _index;

    return AnimatedBuilder(
      animation: _exitCtrl,
      builder: (context, _) {
        final exitT = Curves.easeInCubic.transform(_exitCtrl.value);
        final cardOffsetX = _dragOffsetX + (_exitSign * exitT * 420);
        final cardOpacity = (1.0 - (exitT * 1.15)).clamp(0.0, 1.0);
        final swipeRatio = (cardOffsetX / 120).clamp(-1.0, 1.0);

        final nextScale = 0.955 + (0.045 * exitT);
        final nextY = 10.0 * (1.0 - exitT);

        return Stack(
          alignment: Alignment.center,
          children: [
            if (remainingBehind >= 2)
              _CardBackLayer(
                offsetY: 19.0 - (9.0 * exitT),
                scale: 0.91 + (0.045 * exitT),
                alpha: 0.55,
              ),
            if (remainingBehind >= 1)
              _CardBackLayer(offsetY: nextY, scale: nextScale, alpha: 0.85),
            GestureDetector(
              onTap: _toggleFlip,
              onHorizontalDragUpdate: !_isAnimatingExit
                  ? (details) =>
                        setState(() => _dragOffsetX += details.delta.dx)
                  : null,
              onHorizontalDragEnd: !_isAnimatingExit
                  ? (_) {
                      if (_dragOffsetX > 90) {
                        _answerCard(known: true);
                      } else if (_dragOffsetX < -90) {
                        _answerCard(known: false);
                      } else {
                        setState(() => _dragOffsetX = 0);
                      }
                    }
                  : null,
              child: Opacity(
                opacity: cardOpacity,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..translateByDouble(cardOffsetX, exitT * -14, 0, 1)
                    ..rotateZ(swipeRatio * 0.08),
                  child: Stack(
                    children: [
                      AnimatedBuilder(
                        animation: _flipCtrl,
                        builder: (context, _) {
                          final angle = _flipCtrl.value * math.pi;
                          final showFront = angle <= (math.pi / 2);

                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..setEntry(3, 2, 0.001)
                              ..rotateY(angle),
                            child: showFront
                                ? FlashcardFront(
                                    item: item,
                                    direction: direction,
                                    focusPartOfSpeech: widget.partOfSpeech,
                                    onSwapDirection: () => _swapDirection(item),
                                  )
                                : Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..rotateY(math.pi),
                                    child: FlashcardBack(
                                      item: item,
                                      direction: direction,
                                    ),
                                  ),
                          );
                        },
                      ),
                      if (swipeRatio.abs() > 0.2 && !_isAnimatingExit)
                        Positioned(
                          top: 26,
                          left: swipeRatio > 0 ? 24 : null,
                          right: swipeRatio < 0 ? 24 : null,
                          child: Opacity(
                            opacity: swipeRatio.abs().clamp(0.0, 1.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: swipeRatio > 0
                                    ? VocabloomColors.sproutGreen
                                    : VocabloomColors.coralRose,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                swipeRatio > 0 ? 'HAFAL' : 'BELUM HAFAL',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  fontSize: 12,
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
        );
      },
    );
  }
}

class _CardBackLayer extends StatelessWidget {
  const _CardBackLayer({
    required this.offsetY,
    required this.scale,
    required this.alpha,
  });

  final double offsetY;
  final double scale;
  final double alpha;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.scale(
        scale: scale,
        child: Container(
          decoration: BoxDecoration(
            color: palette.surface.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: palette.border),
          ),
        ),
      ),
    );
  }
}

class _ThumbUndoPill extends StatelessWidget {
  const _ThumbUndoPill({required this.wasKnown, required this.onUndo});

  final bool wasKnown;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Semantics(
      button: true,
      label: 'Urungkan kartu terakhir',
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          key: const Key('flashcard_undo_btn'),
          onTap: onUndo,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    wasKnown ? 'Ditandai Hafal' : 'Ditandai Belum Hafal',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.undo_rounded,
                  size: 16,
                  color: VocabloomColors.primaryBlue,
                ),
                const SizedBox(width: 4),
                const Text(
                  'Urungkan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: VocabloomColors.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
