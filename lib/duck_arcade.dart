// duck_arcade.dart  Duck Dash, Duckling Line, Reed Maze. Mỗi lượt 1 năng lượng, lưu kỷ lục.
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'duck_art.dart';
import 'duck_league.dart';
import 'i18n.dart' show AppLang;
import 'models.dart';
import 'sfx.dart';
import 'study.dart';
import 'theme.dart';

String _t(String en, String vi) => AppLang.vi ? vi : en;

int arcadeBest(String id) => ((Hive.box('stats').get('x_league') as Map?)?['best:$id'] as num?)?.toInt() ?? 0;

void _saveBest(String id, int score) {
  if (score > arcadeBest(id)) bumpLeague('best:$id', score - arcadeBest(id));
}

TextStyle get _style => TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink);

Widget _end(BuildContext context, int score) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LiveDuck(size: 140, act: score > 0 ? 'cheer' : 'cry'),
          Text(_t('Score $score', 'Điểm $score'), style: _style.copyWith(fontSize: 22)),
          const SizedBox(height: 16),
          Button3D(label: _t('Done', 'Xong'), onPressed: () => Navigator.pop(context)),
        ]),
      ),
    );

// ───────────────────────── Duck Dash ─────────────────────────
/// Chạy vô tận. Đụng cỏ thì trả lời đúng để hồi sinh, sai là hết lượt.
class DashScreen extends StatefulWidget {
  final List<Question> questions;
  const DashScreen({super.key, required this.questions});
  @override
  State<DashScreen> createState() => _DashState();
}

class _DashState extends State<DashScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final List<Question> qs = [...widget.questions]..shuffle();
  Duration _last = Duration.zero;
  double y = 0, vy = 0, x = 500, width = 400;
  int score = 0, revives = 0;
  bool started = false, asking = false, over = false;

  @override
  void initState() {
    super.initState();
    bumpLeague('energy', -1);
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = min(0.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (!started || asking || over) return;
    setState(() {
      vy -= 1500 * dt;
      y = max(0.0, y + vy * dt);
      x -= (220 + min(score, 40) * 6) * dt;
      if (x < 84 && x + 24 > 52 && y < 30) {
        asking = true;
        Sfx.play('wrong');
      } else if (x < -24) {
        score++;
        x = width + Random().nextInt(160);
      }
    });
  }

  void _jump() {
    if (asking || over) return;
    started = true;
    if (y == 0) {
      vy = 520;
      Sfx.play('tap');
    }
  }

  void _answered(bool ok) => setState(() {
        asking = false;
        revives++;
        y = 0;
        vy = 0;
        x = width + 100;
        started = false;
        if (!ok) {
          over = true;
          _saveBest('dash', score);
        }
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Duck Dash · $score')),
        body: Focus(
          autofocus: true,
          onKeyEvent: (_, e) {
            if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.space) _jump();
            return KeyEventResult.ignored;
          },
          child: asking
              ? LeagueQuiz(qs[revives % qs.length], _answered, key: ValueKey(revives))
              : over
                  ? _end(context, score)
                  : LayoutBuilder(builder: (context, c) {
                      width = c.maxWidth;
                      final ground = c.maxHeight * 0.3;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (_) => _jump(),
                        child: Stack(children: [
                          Positioned(left: 0, right: 0, top: 0, bottom: ground, child: Scene('hills', offset: -x * 0.2 + score * 100)),
                          Positioned(left: 0, right: 0, bottom: 0, height: ground, child: strip('ground', -x)),
                          Positioned(left: 40, bottom: ground + y, child: LiveDuck(act: !started ? (revives == 0 ? 'sleep' : 'idle') : y == 0 ? 'run' : vy > 0 ? 'jump' : 'fall')),
                          Positioned(left: x, bottom: ground, child: gameImg('cactus', w: 44, h: 44)),
                          if (!started) Center(child: Text(_t('Tap to jump', 'Chạm để nhảy'), style: _style)),
                        ]),
                      );
                    }),
        ),
      );
}

// ───────────────────────── Duckling Line + Reed Maze ─────────────────────────
const _maze = [
  '...........',
  '.##.###.##.',
  '.#.......#.',
  '...##.##...',
  '.#.......#.',
  '.#.##.##.#.',
  '...........',
  '.##.#.#.##.',
  '....#.#....',
  '.#.......#.',
  '...........',
];
const _n = 11;

class GridGameScreen extends ConsumerStatefulWidget {
  final bool maze;
  final List<Question> questions;
  const GridGameScreen({super.key, required this.maze, required this.questions});
  @override
  ConsumerState<GridGameScreen> createState() => _GridState();
}

class _GridState extends ConsumerState<GridGameScreen> {
  final _rnd = Random();
  late final List<Question> qs = [for (final q in widget.questions) if (q.options.length <= 4) q]..shuffle();
  late Timer timer;
  List<Point<int>> body = [const Point(5, 6)];
  Point<int> dir = const Point(0, 0), fox = const Point(5, 0);
  final eggs = <Point<int>, int>{};
  List<String> opts = [];
  late Question v;
  int i = 0, score = 0, lives = 3, stun = 0, ticks = 0;
  bool over = false;

  String get id => widget.maze ? 'maze' : 'line';

  @override
  void initState() {
    super.initState();
    bumpLeague('energy', -1);
    if (qs.isEmpty) {
      over = true;
    } else {
      _ask();
    }
    timer = Timer.periodic(const Duration(milliseconds: 320), (_) => _step());
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  bool _wall(Point<int> p) => p.x < 0 || p.y < 0 || p.x >= _n || p.y >= _n || (widget.maze && _maze[p.y][p.x] == '#');

  /// Câu mới: đặt trứng A-D, đứng yên tới khi người chơi chọn hướng.
  void _ask() {
    final q = qs[i % qs.length];
    v = !AppLang.vi && q.hasEn ? q.toEn() : q;
    opts = [...v.options]..shuffle();
    dir = const Point(0, 0);
    eggs.clear();
    const corners = [Point(0, 0), Point(10, 0), Point(0, 10), Point(10, 10)];
    for (var k = 0; k < opts.length; k++) {
      var p = corners[k];
      if (!widget.maze || body.contains(p)) {
        do {
          p = Point(_rnd.nextInt(_n), _rnd.nextInt(_n));
        } while (_wall(p) || body.contains(p) || eggs.containsKey(p));
      }
      eggs[p] = k;
    }
    if (widget.maze) fox = const Point(5, 0);
  }

  void _lose() {
    Sfx.play('wrong');
    lives--;
    if (lives <= 0) {
      over = true;
      _saveBest(id, score);
    }
  }

  void _step() {
    if (over || dir == const Point(0, 0)) return;
    setState(() {
      ticks++;
      final head = body.first + dir;
      if (!widget.maze && (_wall(head) || body.contains(head))) {
        over = true;
        _saveBest(id, score);
        return;
      }
      if (!_wall(head)) {
        final egg = eggs[head];
        var keep = widget.maze ? 1 : body.length;
        body = [head, ...body];
        if (egg != null) {
          if (opts[egg] == v.correctAnswer) {
            score++;
            Sfx.play('correct');
            if (!widget.maze) keep++;
            stun = 10;
          } else {
            ref.read(studyProvider.notifier).record(qidOf(qs[i % qs.length]), false);
            if (!widget.maze) keep = max(1, keep - 1);
            _lose();
          }
          body = body.take(keep).toList();
          i++;
          _ask();
          return;
        }
        body = body.take(keep).toList();
      }
      if (widget.maze) _moveFox();
    });
  }

  /// Cáo đi chậm hơn vịt; phần lớn đuổi theo, đôi khi đi bừa.
  void _moveFox() {
    if (stun > 0) {
      stun--;
      return;
    }
    if (fox != body.first && ticks % 3 != 0) {
      final next = [const Point(1, 0), const Point(-1, 0), const Point(0, 1), const Point(0, -1)]
          .map((d) => fox + d)
          .where((p) => !_wall(p))
          .toList()
        ..shuffle(_rnd);
      if (_rnd.nextInt(10) < 7) next.sort((a, b) => a.squaredDistanceTo(body.first).compareTo(b.squaredDistanceTo(body.first)));
      fox = next.first;
    }
    if (fox == body.first) {
      body = [const Point(5, 6)];
      fox = const Point(5, 0);
      dir = const Point(0, 0);
      _lose();
    }
  }

  void _turn(int dx, int dy) {
    if (!widget.maze && body.length > 1 && body.first + Point(dx, dy) == body[1]) return;
    dir = Point(dx, dy);
  }

  Widget _cell(double s, Point<int> p, Widget child) => Positioned(left: p.x * s, top: p.y * s, width: s, height: s, child: child);

  @override
  Widget build(BuildContext context) {
    final title = widget.maze ? 'Reed Maze' : 'Duckling Line';
    return Scaffold(
      appBar: AppBar(title: Text('$title · $score')),
      body: over
          ? _end(context, score)
          : Focus(
              autofocus: true,
              onKeyEvent: (_, e) {
                if (e is! KeyDownEvent) return KeyEventResult.ignored;
                final k = e.logicalKey;
                if (k == LogicalKeyboardKey.arrowLeft) {
                  _turn(-1, 0);
                } else if (k == LogicalKeyboardKey.arrowRight) {
                  _turn(1, 0);
                } else if (k == LogicalKeyboardKey.arrowUp) {
                  _turn(0, -1);
                } else if (k == LogicalKeyboardKey.arrowDown) {
                  _turn(0, 1);
                } else {
                  return KeyEventResult.ignored;
                }
                return KeyEventResult.handled;
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (d) {
                  final o = d.delta;
                  if (o.distance < 2) return;
                  if (o.dx.abs() > o.dy.abs()) {
                    _turn(o.dx > 0 ? 1 : -1, 0);
                  } else {
                    _turn(0, o.dy > 0 ? 1 : -1);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    Text(_t('Lives $lives · swipe or arrow keys', 'Mạng $lives · vuốt hoặc phím mũi tên'), style: _style),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 170),
                      child: ListView(shrinkWrap: true, children: [
                        Text(v.prompt, style: _style),
                        for (var k = 0; k < opts.length; k++) Text('${'ABCD'[k]}. ${opts[k]}', style: _style.copyWith(color: AppColors.sub)),
                      ]),
                    ),
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: LayoutBuilder(builder: (context, c) {
                            final s = c.maxWidth / _n;
                            return Container(
                              color: const Color(0xFFBDE8A0),
                              child: Stack(children: [
                                if (widget.maze)
                                  for (var y = 0; y < _n; y++)
                                    for (var x = 0; x < _n; x++)
                                      if (_maze[y][x] == '#') _cell(s, Point(x, y), gameImg('bush')),
                                for (final e in eggs.entries)
                                  _cell(
                                      s,
                                      e.key,
                                      Stack(alignment: Alignment.center, children: [
                                        Positioned.fill(child: gameImg('coin')),
                                        Text('ABCD'[e.value], style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black)),
                                      ])),
                                for (var k = body.length - 1; k >= 0; k--)
                                  AnimatedPositioned(
                                    key: ValueKey('d$k'),
                                    duration: const Duration(milliseconds: 300),
                                    left: body[k].x * s,
                                    top: body[k].y * s,
                                    width: s,
                                    height: s,
                                    child: Center(child: LiveDuck(size: k == 0 ? s : s * 0.7, left: dir.x < 0, act: dir == const Point(0, 0) ? 'idle' : 'run')),
                                  ),
                                if (widget.maze)
                                  AnimatedPositioned(
                                    duration: const Duration(milliseconds: 300),
                                    left: fox.x * s,
                                    top: fox.y * s,
                                    width: s,
                                    height: s,
                                    child: Opacity(opacity: stun > 0 ? 0.4 : 1, child: gameImg(ticks.isEven ? 'foe' : 'foe2')),
                                  ),
                              ]),
                            );
                          }),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
    );
  }
}
