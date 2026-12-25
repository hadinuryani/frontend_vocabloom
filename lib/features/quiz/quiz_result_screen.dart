import 'package:material_ui/material_ui.dart';

import '../../core/models/vocabloom_models.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/utils/pronunciation_speaker.dart';
import '../../core/widgets/session_widgets.dart';
import '../../core/widgets/tactile_components.dart';
import '../../core/widgets/vocabloom_tree.dart';

@immutable
class QuizAnswerRecord {
  const QuizAnswerRecord({
    required this.question,
    required this.selectedIndex,
    required this.isCorrect,
    this.typedAnswer,
  });

  final QuizQuestion question;
  final int selectedIndex;
  final bool isCorrect;
  final String? typedAnswer;

  String get selectedText => typedAnswer ?? question.options[selectedIndex];
}

/// Post-quiz summary screen showing final Benar/Salah counts and a reviewable
/// list of every question's correct answer.
class QuizResultScreen extends StatefulWidget {
  const QuizResultScreen({
    super.key,
    required this.treeLevel,
    required this.quizTitle,
    required this.correctCount,
    required this.wrongCount,
    this.earnedPoints = 0,
    this.totalPoints = 0,
    required this.records,
    required this.onRetry,
    required this.onDone,
  });

  final int treeLevel;
  final String quizTitle;
  final int correctCount;
  final int wrongCount;
  final int earnedPoints;
  final int totalPoints;
  final List<QuizAnswerRecord> records;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  bool _onlyWrong = false;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final total = widget.correctCount + widget.wrongCount;
    final accuracy = total == 0
        ? 100
        : ((widget.correctCount * 100) / total).round();
    final visibleRecords = _onlyWrong
        ? widget.records.where((r) => !r.isCorrect).toList()
        : widget.records;

    return SingleChildScrollView(
      child: ResponsiveCenter(
        maxWidth: 600,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: VocabloomTreeAvatar(level: widget.treeLevel, size: 86),
            ),
            const SizedBox(height: 16),
            Text(
              'Kuis Selesai!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.quizTitle} · Akurasi $accuracy% ($total soal)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: palette.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              'Total poin kamu: ${widget.totalPoints} poin',
              key: const Key('quiz_result_total_points'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: VocabloomColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 18),
            ScoreSummaryCard(
              leftCount: widget.wrongCount,
              leftLabel: 'Salah',
              rightCount: widget.correctCount,
              rightLabel: 'Benar',
              earnedPoints: widget.earnedPoints,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      side: BorderSide(color: palette.border),
                    ),
                    onPressed: widget.onRetry,
                    child: Text(
                      'Ulangi Kuis',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TactileButton(
                    color: VocabloomColors.sproutGreen,
                    ledgeColor: VocabloomColors.bloomGreenShadow,
                    borderRadius: 16,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    onPressed: widget.onDone,
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pembahasan Jawaban Benar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (widget.wrongCount > 0)
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => setState(() => _onlyWrong = !_onlyWrong),
                    child: Text(
                      _onlyWrong
                          ? 'Lihat Semua'
                          : 'Salah Saja (${widget.wrongCount})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: VocabloomColors.primaryBlue,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            ...visibleRecords.map((rec) => _AnswerReviewTile(record: rec)),
          ],
        ),
      ),
    );
  }
}

class _AnswerReviewTile extends StatelessWidget {
  const _AnswerReviewTile({required this.record});

  final QuizAnswerRecord record;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final q = record.question;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ElevatedSurface(
        padding: const EdgeInsets.all(16),
        borderRadius: 18,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  record.isCorrect
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  size: 20,
                  color: record.isCorrect
                      ? VocabloomColors.bloomGreen
                      : VocabloomColors.coralRose,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    q.prompt,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dengar pelafalan',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      PronunciationSpeaker.speakEnglish(q.card.englishTerm),
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    size: 19,
                    color: VocabloomColors.primaryBlue,
                  ),
                ),
              ],
            ),
            if (!record.isCorrect) ...[
              const SizedBox(height: 6),
              Text(
                'Jawabanmu: ${record.selectedText}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: VocabloomColors.coralRose,
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Jawaban benar: ${q.correctAnswer}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: VocabloomColors.bloomGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
