import 'package:flutter/material.dart' hide Text;
import 'i18n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'duck.dart';
import 'course_image.dart';
import 'image_gallery.dart';
import 'game_session_screen.dart';
import 'lesson_check.dart';
import 'lesson_diagram.dart';
import 'models.dart';
import 'providers.dart';
import 'sfx.dart';
import 'study.dart';
import 'theme.dart';
import 'widgets.dart';

// ───────────────────────── Learn tab: continue card + collapsible chapters ─────────────────────────
class LearnTab extends ConsumerStatefulWidget {
  final Course? course;
  final VoidCallback? onGoMap;
  const LearnTab({super.key, required this.course, this.onGoMap});
  @override
  ConsumerState<LearnTab> createState() => _LearnTabState();
}

class _LearnTabState extends ConsumerState<LearnTab> {
  final Set<String> _expanded = {};
  String? _lastCh;

  void _openLesson(Course c, CourseNode n) {
    Sfx.play('tap');
    Navigator.push(context, slideUpRoute(LessonScreen(course: c, node: n)));
  }

  Widget _continueCard(Course c, CourseNode? next, int total) {
    if (total == 0) return const SizedBox.shrink();
    final done = next == null;
    final col = done ? AppColors.success : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: duoCard(
        border: col,
        fill: done ? AppColors.successTint : AppColors.tint,
        shadow: done ? AppColors.successShadow : AppColors.primaryShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const DuckView(size: 48, mood: DuckMood.happy),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(done ? 'All lessons read!' : 'Continue learning',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: col)),
              const SizedBox(height: 2),
              Text(done ? 'Time to fight the monsters' : next.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
              if (!done)
                Text('${next.lesson.length} cards',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.faint)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Button3D(
          label: done ? 'Open map' : 'Continue',
          color: col,
          shadow: done ? AppColors.successShadow : AppColors.primaryShadow,
          onPressed: done
              ? widget.onGoMap
              : () {
                  _openLesson(c, next);
                },
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.course;
    if (c == null) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Import a course to start learning.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.mid, fontWeight: FontWeight.w700, fontSize: 16)),
        ),
      );
    }
    final seen = ref.watch(studyProvider).seen;
    final withLesson = c.allNodes.where((n) => n.lesson.isNotEmpty).length;
    final read = c.allNodes.where((n) => n.lesson.isNotEmpty && seen.contains(n.id)).length;

    // first lesson not read yet (in course order)
    CourseNode? next;
    Chapter? nextCh;
    for (final ch in c.chapters) {
      for (final n in ch.nodes) {
        if (n.lesson.isNotEmpty && !seen.contains(n.id)) {
          next = n;
          nextCh = ch;
          break;
        }
      }
      if (next != null) break;
    }
    // auto-open the chapter we are studying
    final focus = nextCh ?? (c.chapters.isEmpty ? null : c.chapters.first);
    if (focus != null && focus.id != _lastCh) {
      _expanded.add(focus.id);
      _lastCh = focus.id;
    }

    final children = <Widget>[
      Row(children: [
        Text('Learn', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const Spacer(),
        Text('$read / $withLesson lessons read',
            style: TextStyle(color: AppColors.sub, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 12),
      _continueCard(c, next, withLesson),
    ];

    for (final ch in c.chapters) {
      if (ch.nodes.isEmpty) continue;
      final open = _expanded.contains(ch.id);
      final tot = ch.nodes.where((n) => n.lesson.isNotEmpty).length;
      final rd = ch.nodes.where((n) => n.lesson.isNotEmpty && seen.contains(n.id)).length;
      children.add(Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: PressScale(
          scale: 0.99,
          onTap: () {
            Sfx.play('tap');
            setState(() {
              if (open) {
                _expanded.remove(ch.id);
              } else {
                _expanded.add(ch.id);
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: duoCard(border: AppColors.line),
            child: Row(children: [
              Expanded(
                child: Text(ch.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.secondary)),
              ),
              const SizedBox(width: 8),
              Text('$rd/$tot', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.faint)),
              const SizedBox(width: 4),
              Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppColors.locked),
            ]),
          ),
        ),
      ));
      if (!open) continue;
      for (final n in ch.nodes) {
        final has = n.lesson.isNotEmpty;
        final isSeen = seen.contains(n.id);
        final isNext = next != null && n.id == next.id;
        children.add(Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: PressScale(
            scale: 0.98,
            onTap: () {
              if (!has) {
                Sfx.play('tap');
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lesson coming soon')));
                return;
              }
              _openLesson(c, n);
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: has
                  ? duoCard(border: isSeen ? AppColors.success : (isNext ? AppColors.primary : AppColors.line))
                  : duoCard(border: AppColors.line, fill: AppColors.soft, shadow: AppColors.line),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: !has ? AppColors.line : (isSeen ? AppColors.success : AppColors.primary),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(!has ? Icons.hourglass_empty_rounded : (isSeen ? Icons.check_rounded : Icons.menu_book_rounded),
                      color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(n.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: has ? AppColors.ink : AppColors.lockedShadow)),
                    Text(has ? '${n.lesson.length} cards' : 'Coming soon',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.faint)),
                  ]),
                ),
                if (has) Icon(Icons.chevron_right_rounded, color: AppColors.locked),
              ]),
            ),
          ),
        ));
      }
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 32), children: children);
  }
}

// ───────────────────────── Lesson: swipe left/right ─────────────────────────
class LessonScreen extends ConsumerStatefulWidget {
  final Course course;
  final CourseNode node;

  /// Thẻ mở đầu tiên (0-based) và chế độ "xem lại" (mở từ câu sai: không có cổng kiểm tra, không vào bài).
  final int startCard;
  final bool review;
  const LessonScreen({super.key, required this.course, required this.node, this.startCard = 0, this.review = false});
  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  late final Chapter? _chap = _findChapter();

  Chapter? _findChapter() {
    for (final ch in widget.course.chapters) {
      if (ch.nodes.any((x) => x.id == widget.node.id)) return ch;
    }
    return null;
  }

  late int _page = widget.startCard.clamp(0, widget.node.lesson.isEmpty ? 0 : widget.node.lesson.length - 1).toInt();
  late final PageController _pc = PageController(initialPage: _page);
  String? _tapMsg;
  int _pokeI = 0;

  static const _cheers = ['Keep going!', 'You got this!', 'Quack! Nice pace.'];
  static const _pokes = ['Quack!', 'Hey, that tickles!', 'Back to studying!', 'Quack quack!'];

  String _duckMsg(bool canFight) {
    if (_tapMsg != null) return _tapMsg!;
    if (_page == 0) return "Ready? Let's learn!";
    if (_last) return canFight ? 'Last card! Now go fight!' : 'Nice work, all done!';
    switch (_cards[_page].type) {
      case 'tip':
        return 'Exam tip! Remember this one.';
      case 'warn':
        return 'Careful, this is a common trap!';
      case 'flow':
        return 'Follow the flow step by step.';
      case 'code':
        return 'Try it in a lab later.';
      case 'compare':
        return 'Spot the differences.';
      default:
        return _cheers[_page % _cheers.length];
    }
  }

  DuckMood _duckMood() {
    if (_tapMsg != null || _last) return DuckMood.happy;
    final ty = _cards[_page].type;
    if (ty == 'tip') return DuckMood.happy;
    if (ty == 'warn') return DuckMood.confused;
    return DuckMood.idle;
  }

  List<LessonCard> get _cards => widget.node.lesson;
  bool get _last => _page >= _cards.length - 1;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int p) => _pc.animateToPage(p, duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic);

  Future<void> _next() async {
    Sfx.play('tap');
    if (!_last) {
      _go(_page + 1);
      return;
    }
    if (widget.review) {
      Navigator.pop(context);
      return;
    }
    // Cổng "hiểu rồi mới qua": vài câu trắc nghiệm nhanh từ chính bài này.
    final qs = pickCheckQuestions(widget.node);
    if (qs.isNotEmpty) {
      final pass = await Navigator.push<bool>(
          context, slideUpRoute(LessonCheckScreen(course: widget.course, node: widget.node, questions: qs)));
      if (!mounted) return;
      if (pass != true) {
        if (pass == false) _go(0); // chọn "đọc lại bài"
        return;
      }
    }
    ref.read(studyProvider.notifier).markSeen(widget.node.id);
    final canFight = widget.node.questions.isNotEmpty &&
        stageUnlocked(widget.course, ref.read(statsProvider).completed, widget.node.id);
    if (canFight) {
      Navigator.pushReplacement(context, slideUpRoute(GameSessionScreen(node: widget.node)));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _cards.length;
    final canFight = !widget.review &&
        widget.node.questions.isNotEmpty &&
        stageUnlocked(widget.course, ref.watch(statsProvider).completed, widget.node.id);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 4),
            child: Row(children: [
              IconButton(icon: Icon(Icons.close_rounded, size: 30, color: AppColors.icon), onPressed: () => Navigator.pop(context)),
              Expanded(child: ProgressBar3D((_page + 1) / n, track: AppColors.line)),
              const SizedBox(width: 12),
              Text('${_page + 1}/$n', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.sub)),
              if (_chap != null && chapterImages(_chap!).isNotEmpty)
                IconButton(
                  tooltip: AppLang.vi ? 'Thư viện hình ảnh' : 'Image library',
                  icon: Icon(Icons.photo_library_rounded, color: AppColors.primary),
                  onPressed: () => showImageGallery(context, _chap!),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.node.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.sub)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              DuckView(
                size: 60,
                mood: _duckMood(),
                onTap: () => setState(() => _tapMsg = _pokes[_pokeI++ % _pokes.length]),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: duoCard(border: AppColors.line, radius: 14),
                  child: Text(_duckMsg(true),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ),
              ),
            ]),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (ctx, bc) => GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapUp: (d) {
                  if (d.localPosition.dx < bc.maxWidth / 2) {
                    if (_page > 0) {
                      Sfx.play('tap');
                      _go(_page - 1);
                    }
                  } else if (!_last) {
                    Sfx.play('tap');
                    _go(_page + 1);
                  }
                },
                child: PageView.builder(
                  controller: _pc,
                  itemCount: n,
                  onPageChanged: (i) {
                    setState(() {
                      _page = i;
                      _tapMsg = null;
                    });
                    if (i == n - 1 && !widget.review) ref.read(studyProvider.notifier).markSeen(widget.node.id);
                  },
                  itemBuilder: (_, i) => _CardView(card: _cards[i]),
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line, width: 2))),
            child: Row(children: [
              if (_page > 0) ...[
                SizedBox(
                  width: 110,
                  child: Button3D(
                    label: 'Back',
                    color: AppColors.surface,
                    shadow: AppColors.locked,
                    textColor: AppColors.ink,
                    onPressed: () {
                      Sfx.play('tap');
                      _go(_page - 1);
                    },
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Button3D(
                  label: !_last ? 'Next' : (widget.review ? (AppLang.vi ? 'Quay lại câu hỏi' : 'Back to question') : (canFight ? 'Go fight!' : 'Done')),
                  color: _last && canFight ? AppColors.error : AppColors.primary,
                  shadow: _last && canFight ? AppColors.errorShadow : AppColors.primaryShadow,
                  onPressed: _next,
                ),
              ),
            ]),
          ),
        ]))),
      ),
    );
  }
}

// ───────────────────────── Card rendering ─────────────────────────
const _purple = Color(0xFF9B6BFF);
const _flowPalette = [AppColors.primary, AppColors.streak, AppColors.success, _purple, AppColors.error, Color(0xFFFF7BAC)];

class _CardView extends StatelessWidget {
  final LessonCard card;
  const _CardView({required this.card});

  Color get _color {
    switch (card.type) {
      case 'flow':
        return AppColors.secondary;
      case 'code':
        return AppColors.terminalBg;
      case 'compare':
        return _purple;
      case 'tip':
        return AppColors.streak;
      case 'warn':
        return AppColors.error;
      case 'diagram':
        return AppColors.success;
      default:
        return AppColors.primary;
    }
  }

  String get _label {
    switch (card.type) {
      case 'flow':
        return 'HOW IT FLOWS';
      case 'code':
        return 'CLI';
      case 'compare':
        return 'COMPARE';
      case 'tip':
        return 'EXAM TIP';
      case 'warn':
        return 'WATCH OUT';
      case 'diagram':
        return 'DIAGRAM';
      default:
        return 'KEY IDEAS';
    }
  }

  Widget _para(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: TextStyle(fontSize: 16, height: 1.45, color: AppColors.ink)),
      );

  Widget _bullet(String t, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, right: 10),
            child: Container(width: 7, height: 7, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          ),
          Expanded(child: Text(t, style: TextStyle(fontSize: 16, height: 1.4, color: AppColors.ink))),
        ]),
      );

  Widget _flow(List<MapEntry<String, String>> steps) {
    final colors = <String, Color>{};
    for (final s in steps) {
      if (s.key.isNotEmpty && !colors.containsKey(s.key)) colors[s.key] = _flowPalette[colors.length % _flowPalette.length];
    }
    return Column(children: [
      for (var i = 0; i < steps.length; i++) ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: colors[steps[i].key] ?? AppColors.secondary, shape: BoxShape.circle),
            child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (steps[i].key.isNotEmpty)
                Text(steps[i].key,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: colors[steps[i].key] ?? AppColors.secondary)),
              Text(steps[i].value, style: TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink)),
            ]),
          ),
        ]),
        if (i < steps.length - 1)
          Padding(
            padding: EdgeInsets.only(left: 6, top: 2, bottom: 2),
            child: Icon(Icons.arrow_downward_rounded, size: 16, color: AppColors.locked),
          ),
      ],
    ]);
  }

  Widget _table(List<String> headers, List<List<String>> rows, Color color) {
    var cols = headers.length;
    for (final r in rows) {
      if (r.length > cols) cols = r.length;
    }
    if (cols == 0) return const SizedBox.shrink();
    List<String> pad(List<String> r) => [...r, for (var i = r.length; i < cols; i++) ''];
    Widget cell(String t, {bool bold = false}) => Padding(
          padding: const EdgeInsets.all(9),
          child: Text(t, style: TextStyle(fontSize: 14, height: 1.3, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, color: AppColors.ink)),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: AppColors.line, width: 2), borderRadius: BorderRadius.circular(14)),
        child: Table(
          border: TableBorder.symmetric(inside: BorderSide(color: AppColors.line, width: 2)),
          defaultColumnWidth: const FlexColumnWidth(1.3),
          columnWidths: const {0: FlexColumnWidth(1.0)},
          children: [
            if (headers.isNotEmpty)
              TableRow(
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14)),
                children: [for (final h in pad(headers)) cell(h, bold: true)],
              ),
            for (final r in rows)
              TableRow(children: [
                for (var i = 0; i < cols; i++) cell(pad(r)[i], bold: i == 0),
              ]),
          ],
        ),
      ),
    );
  }

  List<Widget> _content() {
    final c = _color;
    final out = <Widget>[];
    final body = card.body;
    final isNote = card.type == 'tip' || card.type == 'warn';

    final img = imageOf(card.m);
    if (img.isNotEmpty) {
      out.add(Padding(padding: const EdgeInsets.only(bottom: 12), child: CourseImage(src: img)));
    }

    if (isNote) {
      if (body.isNotEmpty) {
        out.add(Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(card.type == 'tip' ? Icons.lightbulb_rounded : Icons.warning_amber_rounded, color: c),
            const SizedBox(width: 10),
            Expanded(child: Text(body, style: TextStyle(fontSize: 16, height: 1.45, color: AppColors.ink))),
          ]),
        ));
      }
    } else if (body.isNotEmpty) {
      out.add(_para(body));
    }

    switch (card.type) {
      case 'flow':
        out.add(_flow(card.steps));
        break;
      case 'code':
        out.add(Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.terminalBg, borderRadius: BorderRadius.circular(14)),
          child: Text(card.code, style: codeStyle.copyWith(fontSize: 14)),
        ));
        break;
      case 'compare':
        out.add(_table(card.headers, card.rows, c));
        break;
      case 'diagram':
        out.add(Padding(padding: const EdgeInsets.only(bottom: 12), child: DiagramView(d: card.m['diagram'])));
        break;
      default:
        break;
    }
    for (final b in card.bullets) {
      out.add(_bullet(b, c));
    }
    if (card.note.isNotEmpty) {
      out.add(const SizedBox(height: 10));
      out.add(Text(card.note, style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.mid, fontWeight: FontWeight.w700)));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final c = _color;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Container(
        width: double.infinity,
        decoration: duoCard(border: c, radius: 20),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20)),
              child: Text(_label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 0.8)),
            ),
            const SizedBox(height: 12),
            if (card.title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(card.title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.2)),
              ),
            ..._content(),
          ]),
        ),
      ),
    );
  }
}
