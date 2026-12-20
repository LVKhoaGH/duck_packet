// lesson_check.dart (FILE MỚI): cổng "hiểu rồi mới qua" sau khi đọc hết thẻ lesson.
// Lấy tối đa kGateCount câu multiple_choice của chính node; đạt thì vào bài, chưa đạt thì đọc lại.
// Trả về qua Navigator.pop: true = qua (đạt hoặc bỏ qua), false = muốn đọc lại bài, null = đóng.
import 'dart:math';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'duck.dart';
import 'game_session_screen.dart' show MultipleChoiceQuestion;
import 'i18n.dart';
import 'learn_tab.dart' show LessonScreen;
import 'models.dart';
import 'sfx.dart';
import 'study.dart';
import 'theme.dart';
import 'widgets.dart';

/// Số câu kiểm tra nhanh mỗi lần.
const int kGateCount = 3;

/// Cho phép bấm "Skip" (tắt = bắt buộc đạt mới đi tiếp từ màn lesson).
const bool kGateAllowSkip = true;

String _t(String en, String vi) => AppLang.vi ? vi : en;

/// Chọn câu cho cổng. Ít hơn 2 câu trắc nghiệm trong node thì không có cổng.
List<Question> pickCheckQuestions(CourseNode n) {
  final mc = n.questions.where((q) => q.type == 'multiple_choice' && q.options.length >= 2).toList();
  if (mc.length < 2) return const [];
  mc.shuffle(Random());
  return mc.take(kGateCount).toList();
}

class LessonCheckScreen extends ConsumerStatefulWidget {
  final Course course;
  final CourseNode node;
  final List<Question> questions;
  const LessonCheckScreen({super.key, required this.course, required this.node, required this.questions});
  @override
  ConsumerState<LessonCheckScreen> createState() => _LessonCheckScreenState();
}

class _LessonCheckScreenState extends ConsumerState<LessonCheckScreen> {
  late List<Question> _qs = widget.questions;
  int _i = 0, _right = 0, _round = 0;
  bool _ready = false, _ok = false, _checked = false, _done = false;

  /// Đạt: đúng hết, hoặc sai tối đa 1 câu khi có 3 câu trở lên.
  int get _need => _qs.length >= 3 ? _qs.length - 1 : _qs.length;

  void _check() {
    final q = _qs[_i];
    setState(() => _checked = true);
    if (_ok) {
      _right++;
      Sfx.play('correct');
    } else {
      Sfx.play('wrong');
      // Câu sai vào danh sách ôn lại (1 → 3 → 7 ngày). Câu đúng không tính, để không làm đẹp thống kê.
      ref.read(studyProvider.notifier).record(qidOf(q), false);
    }
  }

  void _next() {
    Sfx.play('tap');
    if (_i + 1 >= _qs.length) {
      setState(() => _done = true);
    } else {
      setState(() {
        _i++;
        _ready = false;
        _ok = false;
        _checked = false;
      });
    }
  }

  void _retry() {
    final qs = pickCheckQuestions(widget.node);
    setState(() {
      _qs = qs.isEmpty ? widget.questions : qs;
      _i = 0;
      _right = 0;
      _round++;
      _ready = false;
      _ok = false;
      _checked = false;
      _done = false;
    });
  }

  void _reviewCard(Question q) {
    final n = widget.node.lesson.length;
    if (n == 0) return;
    final int idx = ((q.lessonRef ?? 1) - 1).clamp(0, n - 1).toInt();
    Navigator.push(
        context,
        slideUpRoute(LessonScreen(course: widget.course, node: widget.node, startCard: idx, review: true)));
  }

  Widget _top() => Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
        child: Row(children: [
          IconButton(icon: Icon(Icons.close_rounded, size: 30, color: AppColors.icon), onPressed: () => Navigator.pop(context)),
          Expanded(child: ProgressBar3D(_done ? 1 : _i / _qs.length, track: AppColors.line)),
          if (kGateAllowSkip)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_t('SKIP', 'BỎ QUA'), style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.sub)),
            )
          else
            const SizedBox(width: 12),
        ]),
      );

  Widget _feedback(Question lq, Question orig) {
    final c = _ok ? AppColors.success : AppColors.error;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ok ? AppColors.successTint : AppColors.errorTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(_ok ? Icons.check_circle_rounded : Icons.cancel_rounded, color: c),
          const SizedBox(width: 8),
          Text(_ok ? _t('Correct!', 'Đúng rồi!') : _t('Not quite', 'Chưa đúng'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c)),
        ]),
        if (!_ok) ...[
          const SizedBox(height: 8),
          Text('${_t('Correct solution', 'Đáp án đúng')}: ${lq.correctAnswer}',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ],
        if (lq.explanation.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(lq.explanation, style: TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink)),
        ],
        if (!_ok && widget.node.lesson.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _reviewCard(orig),
              icon: Icon(Icons.menu_book_rounded, color: AppColors.primaryShadow, size: 18),
              label: Text(_t('Review the lesson card', 'Xem lại thẻ bài học'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryShadow)),
            ),
          ),
      ]),
    );
  }

  Widget _question() {
    final q = _qs[_i];
    final lq = AppLang.vi ? q : q.toEn();
    final last = _i + 1 >= _qs.length;
    return Column(children: [
      _top(),
      Expanded(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(20)),
                  child: Text('${_t('QUICK CHECK', 'KIỂM TRA NHANH')}  ${_i + 1}/${_qs.length}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 0.8)),
                ),
              ),
              const SizedBox(height: 14),
              Text(lq.prompt, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.3, color: AppColors.ink)),
              const SizedBox(height: 16),
              IgnorePointer(
                ignoring: _checked,
                child: MultipleChoiceQuestion(
                  key: ValueKey('$_round-$_i'),
                  q: lq,
                  onAnswer: (ready, ok) => setState(() {
                    _ready = ready;
                    _ok = ok;
                  }),
                ),
              ),
              if (_checked) _feedback(lq, q),
            ]),
          ),
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line, width: 2))),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Button3D(
              label: !_checked ? 'Check' : (last ? 'See result' : 'Continue'),
              color: !_checked ? AppColors.primary : (_ok ? AppColors.success : AppColors.error),
              shadow: !_checked ? AppColors.primaryShadow : (_ok ? AppColors.successShadow : AppColors.errorShadow),
              onPressed: !_checked ? (_ready ? _check : null) : _next,
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _result() {
    final pass = _right >= _need;
    return Column(children: [
      _top(),
      Expanded(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                DuckView(size: 120, mood: pass ? DuckMood.cheer : DuckMood.worried),
                const SizedBox(height: 16),
                Text(pass ? _t('You got it!', 'Bạn nắm được rồi!') : _t('Not quite yet', 'Chưa chắc lắm'),
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 8),
                Text('$_right / ${_qs.length}',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: pass ? AppColors.success : AppColors.error)),
                const SizedBox(height: 10),
                Text(
                    pass
                        ? _t('Ready for the real lesson test.', 'Sẵn sàng làm bài thật.')
                        : _t('Read the cards again, then try once more. Understanding first, speed later.',
                            'Đọc lại các thẻ rồi thử lại. Hiểu trước, nhanh sau.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, height: 1.4, color: AppColors.sub, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line, width: 2))),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: pass
                ? Button3D(
                    label: 'Continue',
                    color: AppColors.success,
                    shadow: AppColors.successShadow,
                    onPressed: () => Navigator.pop(context, true),
                  )
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Button3D(
                      label: _t('Read the lesson again', 'Đọc lại bài'),
                      color: AppColors.primary,
                      shadow: AppColors.primaryShadow,
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    const SizedBox(height: 10),
                    Button3D(
                      label: 'Try again',
                      color: AppColors.surface,
                      shadow: AppColors.locked,
                      textColor: AppColors.ink,
                      onPressed: _retry,
                    ),
                  ]),
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(child: _done ? _result() : _question()),
      );
}
