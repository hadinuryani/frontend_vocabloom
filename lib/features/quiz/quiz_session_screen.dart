import 'dart:async' show unawaited;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/models/vocabloom_models.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/utils/local_srs_scheduler.dart';
import '../../core/utils/pronunciation_speaker.dart';
import '../../core/widgets/session_widgets.dart';
import '../../core/widgets/tactile_components.dart';
import 'quiz_result_screen.dart';

enum QuizPracticeMode { multipleChoice, audioChoice, typing }

/// Interactive Quiz supporting 4-option Pilihan Ganda, Audio Dengan Suara,
/// and active-recall Isian (Typing) with realtime Benar/Salah score.
class QuizSessionScreen extends StatefulWidget {
  const QuizSessionScreen({
    super.key,
    required this.controller,
    this.partOfSpeech,
    this.quizTitle,
    this.direction = 'en_to_id',
    this.mode = QuizPracticeMode.multipleChoice,
    this.questionLimit = 15,
  });

  final VocabloomController controller;
  final String? partOfSpeech;
  final String? quizTitle;
  final String direction;
  final QuizPracticeMode mode;
  final int questionLimit;

  @override
  State<QuizSessionScreen> createState() => _QuizSessionScreenState();
}

class _QuizSessionScreenState extends State<QuizSessionScreen> {
  final FocusNode _keyboardFocusNode = FocusNode();
  final TextEditingController _typingCtrl = TextEditingController();
  final FocusNode _typingFocusNode = FocusNode();

  bool _loading = true;
  List<QuizQuestion> _questions = const [];
  final List<QuizAnswerRecord> _records = [];

  int _index = 0;
  int? _selectedOption;
  bool _typingSubmitted = false;
  bool _typingIsCorrect = false;
  String _typingSubmittedText = '';
  int _correctCount = 0;
  int _wrongCount = 0;
  int _earnedPoints = 0;
  bool _hasSubmittedReview = false;
  DateTime _questionShownAt = DateTime.now();

  bool get _isAudioMode => widget.mode == QuizPracticeMode.audioChoice;
  bool get _isTypingMode => widget.mode == QuizPracticeMode.typing;
  bool get _answered =>
      _isTypingMode ? _typingSubmitted : _selectedOption != null;

  @override
  void initState() {
    super.initState();
    _buildQuiz();
  }

  @override
  void dispose() {
    PronunciationSpeaker.stop();
    _keyboardFocusNode.dispose();
    _typingCtrl.dispose();
    _typingFocusNode.dispose();
    if (_hasSubmittedReview && !widget.controller.isOfflineDemo) {
      unawaited(widget.controller.refreshAll());
    }
    super.dispose();
  }

  Future<void> _buildQuiz() async {
    setState(() {
      _loading = true;
      _index = 0;
      _selectedOption = null;
      _typingSubmitted = false;
      _typingIsCorrect = false;
      _typingSubmittedText = '';
      _typingCtrl.clear();
      _correctCount = 0;
      _wrongCount = 0;
      _earnedPoints = 0;
      _records.clear();
    });

    final built = await widget.controller.fetchQuizQuestions(
      partOfSpeech: widget.partOfSpeech,
      direction: _isAudioMode ? 'en_to_id' : widget.direction,
      limit: widget.questionLimit,
    );

    if (!mounted) return;
    setState(() {
      _questions = built;
      _loading = false;
      _questionShownAt = DateTime.now();
    });
    _speakCurrentAudioIfNeeded();
  }

  void _speakCurrentAudioIfNeeded() {
    if (_isAudioMode && _questions.isNotEmpty && _index < _questions.length) {
      PronunciationSpeaker.speakEnglish(_questions[_index].card.englishTerm);
    }
  }

  void _selectOption(int optionIndex) {
    if (_isTypingMode ||
        _selectedOption != null ||
        _index >= _questions.length) {
      return;
    }

    final q = _questions[_index];
    final isCorrect = optionIndex == q.correctIndex;
    final elapsedMs = DateTime.now()
        .difference(_questionShownAt)
        .inMilliseconds;

    HapticFeedback.lightImpact();

    final gained = LocalSrsScheduler.pointsForReview(
      rating: isCorrect ? 3 : 1,
      reviewMode: 'quiz',
    );

    setState(() {
      _selectedOption = optionIndex;
      if (isCorrect) {
        _correctCount++;
      } else {
        _wrongCount++;
      }
      _earnedPoints += gained;
      _records.add(
        QuizAnswerRecord(
          question: q,
          selectedIndex: optionIndex,
          isCorrect: isCorrect,
        ),
      );
    });

    _hasSubmittedReview = true;
    widget.controller.submitReview(
      cardId: q.card.id,
      englishTerm: q.card.englishTerm,
      rating: isCorrect ? 3 : 1,
      direction: q.direction,
      reviewMode: 'quiz',
      durationMs: elapsedMs,
    );
  }

  void _submitTypingAnswer() {
    if (!_isTypingMode || _typingSubmitted || _index >= _questions.length) {
      return;
    }

    final raw = _typingCtrl.text.trim();
    if (raw.isEmpty) return;

    final q = _questions[_index];
    final isCorrect = LocalSrsScheduler.matchesTypedAnswer(raw, q);
    final elapsedMs = DateTime.now()
        .difference(_questionShownAt)
        .inMilliseconds;

    HapticFeedback.lightImpact();

    final gained = LocalSrsScheduler.pointsForReview(
      rating: isCorrect ? 3 : 1,
      reviewMode: 'typing',
    );

    setState(() {
      _typingSubmitted = true;
      _typingIsCorrect = isCorrect;
      _typingSubmittedText = raw;
      if (isCorrect) {
        _correctCount++;
      } else {
        _wrongCount++;
      }
      _earnedPoints += gained;
      _records.add(
        QuizAnswerRecord(
          question: q,
          selectedIndex: 0,
          isCorrect: isCorrect,
          typedAnswer: raw,
        ),
      );
    });

    _hasSubmittedReview = true;
    widget.controller.submitReview(
      cardId: q.card.id,
      englishTerm: q.card.englishTerm,
      rating: isCorrect ? 3 : 1,
      direction: q.direction,
      reviewMode: 'typing',
      durationMs: elapsedMs,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboardFocusNode.requestFocus();
    });
  }

  void _nextQuestion() {
    if (!_answered) return;
    PronunciationSpeaker.stop();
    setState(() {
      _index++;
      _selectedOption = null;
      _typingSubmitted = false;
      _typingIsCorrect = false;
      _typingSubmittedText = '';
      _typingCtrl.clear();
      _questionShownAt = DateTime.now();
    });
    _speakCurrentAudioIfNeeded();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    if (_loading || _questions.isEmpty || _index >= _questions.length) return;
    if (_isTypingMode) {
      if (_answered && event.logicalKey == LogicalKeyboardKey.enter) {
        _nextQuestion();
      }
      return;
    }

    final key = event.logicalKey;
    final count = _questions[_index].options.length;

    if (!_answered) {
      final keyMap = <LogicalKeyboardKey, int>{
        LogicalKeyboardKey.keyA: 0,
        LogicalKeyboardKey.digit1: 0,
        LogicalKeyboardKey.keyB: 1,
        LogicalKeyboardKey.digit2: 1,
        LogicalKeyboardKey.keyC: 2,
        LogicalKeyboardKey.digit3: 2,
        LogicalKeyboardKey.keyD: 3,
        LogicalKeyboardKey.digit4: 3,
      };
      final idx = keyMap[key];
      if (idx != null && idx < count) {
        _selectOption(idx);
      }
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowRight) {
      _nextQuestion();
    }
  }

  bool get _shouldConfirmExit =>
      !_loading &&
      _questions.isNotEmpty &&
      _index < _questions.length &&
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
                : _questions.isEmpty
                ? _EmptyQuizState(onBack: () => Navigator.pop(context))
                : _index >= _questions.length
                ? QuizResultScreen(
                    treeLevel: widget.controller.treeGrowth.level,
                    quizTitle: widget.quizTitle ?? 'Kuis Pilihan Ganda',
                    correctCount: _correctCount,
                    wrongCount: _wrongCount,
                    earnedPoints: _earnedPoints,
                    totalPoints:
                        widget.controller.user?.quizPoints ?? _earnedPoints,
                    records: _records,
                    onRetry: _buildQuiz,
                    onDone: () => Navigator.pop(context),
                  )
                : _buildQuestionWorkspace(context, palette, _questions[_index]),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionWorkspace(
    BuildContext context,
    VocabloomPalette palette,
    QuizQuestion q,
  ) {
    final isEnToId = q.direction == 'en_to_id';
    final answered = _answered;
    final isLast = _index == _questions.length - 1;
    const labels = ['A', 'B', 'C', 'D'];

    return ResponsiveCenter(
      maxWidth: 540,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SessionTopBar(
            current: _index + 1,
            total: _questions.length,
            progressColor: VocabloomColors.primaryBlue,
            closeTooltip: 'Keluar Kuis',
            onClose: _requestExit,
          ),
          const SizedBox(height: 10),
          LiveScoreBar(
            leftLabel: 'Salah',
            leftCount: _wrongCount,
            rightLabel: 'Benar',
            rightCount: _correctCount,
            pointsEarned: _earnedPoints,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _QuizPromptCard(
                    question: q,
                    isEnToId: isEnToId,
                    isAudioMode: _isAudioMode,
                    answered: answered,
                    showSpeaker: _isAudioMode || isEnToId || answered,
                  ),
                  const SizedBox(height: 18),
                  if (_isTypingMode) ...[
                    _TypingAnswerSection(
                      controller: _typingCtrl,
                      focusNode: _typingFocusNode,
                      isEnToId: isEnToId,
                      submitted: _typingSubmitted,
                      isCorrect: _typingIsCorrect,
                      submittedText: _typingSubmittedText,
                      correctAnswer: q.correctAnswer,
                      onSubmit: _submitTypingAnswer,
                    ),
                  ] else ...[
                    ...List.generate(q.options.length, (i) {
                      return _QuizOptionTile(
                        optionKey: Key('quiz_option_${labels[i]}'),
                        label: labels[i],
                        text: q.options[i],
                        answered: answered,
                        isSelected: _selectedOption == i,
                        isCorrectOption: i == q.correctIndex,
                        onTap: () => _selectOption(i),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_isTypingMode && !answered)
            TactileButton(
              key: const Key('quiz_typing_submit'),
              color: VocabloomColors.primaryBlue,
              ledgeColor: VocabloomColors.primaryBlueShadow,
              foregroundColor: Colors.white,
              onPressed: _submitTypingAnswer,
              child: const Text(
                'Cek Jawaban',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            )
          else
            TactileButton(
              key: const Key('quiz_next_btn'),
              color: answered
                  ? VocabloomColors.primaryBlue
                  : palette.surfaceSoft,
              ledgeColor: answered
                  ? VocabloomColors.primaryBlueShadow
                  : palette.border,
              foregroundColor: answered ? Colors.white : palette.textSecondary,
              onPressed: answered ? _nextQuestion : null,
              child: Text(
                !answered
                    ? 'Pilih salah satu jawaban (A–D)'
                    : isLast
                    ? 'Lihat Hasil & Jawaban Benar'
                    : 'Soal Berikutnya',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuizPromptCard extends StatelessWidget {
  const _QuizPromptCard({
    required this.question,
    required this.isEnToId,
    required this.isAudioMode,
    required this.answered,
    required this.showSpeaker,
  });

  final QuizQuestion question;
  final bool isEnToId;
  final bool isAudioMode;
  final bool answered;
  final bool showSpeaker;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final hideWordText = isAudioMode && !answered;

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: palette.border),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: VocabloomColors.primaryBlue.withValues(alpha: 0.07),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isAudioMode
                      ? '${question.card.partOfSpeech.toUpperCase()}  ·  DENGARKAN & PILIH ARTI'
                      : '${question.card.partOfSpeech.toUpperCase()}  ·  ${isEnToId ? 'INGGRIS → INDONESIA' : 'INDONESIA → INGGRIS'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              if (showSpeaker && !hideWordText)
                GestureDetector(
                  onLongPress: () => PronunciationSpeaker.speakEnglish(
                    question.card.englishTerm,
                    slow: true,
                  ),
                  child: IconButton(
                    tooltip: 'Dengar pelafalan (tekan lama untuk lambat)',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => PronunciationSpeaker.speakEnglish(
                      question.card.englishTerm,
                    ),
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      color: VocabloomColors.primaryBlue,
                      size: 22,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (hideWordText) ...[
            GestureDetector(
              key: const Key('quiz_audio_replay_btn'),
              onTap: () =>
                  PronunciationSpeaker.speakEnglish(question.card.englishTerm),
              onLongPress: () => PronunciationSpeaker.speakEnglish(
                question.card.englishTerm,
                slow: true,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: VocabloomColors.primaryBlue.withValues(
                    alpha: palette.isDark ? 0.16 : 0.08,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.volume_up_rounded,
                  size: 40,
                  color: VocabloomColors.primaryBlue,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Ketuk untuk putar ulang · tahan untuk lebih lambat',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textSecondary,
              ),
            ),
          ] else ...[
            Text(
              question.prompt,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isEnToId ? 34 : 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1.2,
                color: palette.textPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypingAnswerSection extends StatelessWidget {
  const _TypingAnswerSection({
    required this.controller,
    required this.focusNode,
    required this.isEnToId,
    required this.submitted,
    required this.isCorrect,
    required this.submittedText,
    required this.correctAnswer,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isEnToId;
  final bool submitted;
  final bool isCorrect;
  final String submittedText;
  final String correctAnswer;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('quiz_typing_input'),
          controller: controller,
          focusNode: focusNode,
          enabled: !submitted,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: palette.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: isEnToId
                ? 'Ketik artinya dalam bahasa Indonesia...'
                : 'Ketik kata dalam bahasa Inggris...',
            prefixIcon: const Icon(Icons.edit_rounded, size: 20),
          ),
        ),
        if (submitted) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:
                  (isCorrect
                          ? VocabloomColors.bloomGreen
                          : VocabloomColors.coralRose)
                      .withValues(alpha: palette.isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCorrect
                    ? VocabloomColors.bloomGreen
                    : VocabloomColors.coralRose,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isCorrect
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      size: 20,
                      color: isCorrect
                          ? VocabloomColors.bloomGreen
                          : VocabloomColors.coralRose,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isCorrect ? 'Jawaban Tepat!' : 'Belum Tepat',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isCorrect
                            ? VocabloomColors.bloomGreen
                            : VocabloomColors.coralRose,
                      ),
                    ),
                  ],
                ),
                if (!isCorrect) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Jawabanmu: $submittedText',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Jawaban benar: $correctAnswer',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _QuizOptionTile extends StatelessWidget {
  const _QuizOptionTile({
    required this.optionKey,
    required this.label,
    required this.text,
    required this.answered,
    required this.isSelected,
    required this.isCorrectOption,
    required this.onTap,
  });

  final Key optionKey;
  final String label;
  final String text;
  final bool answered;
  final bool isSelected;
  final bool isCorrectOption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    var bg = palette.surface;
    var border = palette.border;
    var badgeBg = palette.surfaceSoft;
    var badgeFg = palette.textSecondary;
    IconData? trailingIcon;
    Color? trailingColor;

    if (answered) {
      if (isCorrectOption) {
        bg = VocabloomColors.sproutGreen.withValues(
          alpha: palette.isDark ? 0.2 : 0.12,
        );
        border = VocabloomColors.bloomGreen;
        badgeBg = VocabloomColors.bloomGreen;
        badgeFg = Colors.white;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = VocabloomColors.bloomGreen;
      } else if (isSelected) {
        bg = VocabloomColors.coralRose.withValues(
          alpha: palette.isDark ? 0.2 : 0.12,
        );
        border = VocabloomColors.coralRose;
        badgeBg = VocabloomColors.coralRose;
        badgeFg = Colors.white;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = VocabloomColors.coralRose;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: optionKey,
          borderRadius: BorderRadius.circular(18),
          onTap: answered ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: border,
                width: (answered && (isCorrectOption || isSelected))
                    ? 1.8
                    : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailingIcon, color: trailingColor, size: 22),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyQuizState extends StatelessWidget {
  const _EmptyQuizState({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Center(
      child: ResponsiveCenter(
        maxWidth: 400,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.quiz_outlined,
              size: 54,
              color: VocabloomColors.primaryBlue,
            ),
            const SizedBox(height: 16),
            Text(
              'Belum Ada Soal di Kategori Ini',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            TactileButton(onPressed: onBack, child: const Text('Kembali')),
          ],
        ),
      ),
    );
  }
}
