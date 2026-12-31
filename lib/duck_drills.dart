// duck_drills.dart  Ba môn Bơi, Bay, Leo (chung một bộ máy).
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'duck_art.dart';
import 'duck_league.dart';
import 'i18n.dart' show AppLang;
import 'models.dart';
import 'sfx.dart';
import 'study.dart';
import 'theme.dart';

enum Drill { swim, fly, climb }

String _t(String en, String vi) => AppLang.vi ? vi : en;

String drillName(Drill d) => switch (d) {
      Drill.swim => _t('Swimming', 'Bơi'),
      Drill.fly => _t('Flying', 'Bay'),
      Drill.climb => _t('Climbing', 'Leo'),
    };

class _Round {
  final String head;
  final List<String> choices;
  final int right;
  final Question? q; // chỉ có khi lấy từ câu trắc nghiệm
  _Round(this.head, this.choices, this.right, [this.q]);
}

_Round _build(Drill d, String head, String answer, List<String> wrongs, Random rnd, [Question? q]) {
  wrongs.shuffle(rnd);
  if (d == Drill.fly) {
    final truth = wrongs.isEmpty || rnd.nextBool();
    return _Round('$head\n\n${truth ? answer : wrongs.first}', [_t('True', 'Đúng'), _t('False', 'Sai')], truth ? 0 : 1, q);
  }
  final c = [answer, ...wrongs.take(d == Drill.swim ? 2 : 1)]..shuffle(rnd);
  return _Round(head, c, c.indexOf(answer), q);
}

/// Ưu tiên glossary; khóa có dưới 3 thuật ngữ thì dùng câu trắc nghiệm.
List<_Round> _rounds(Drill d, Course course) {
  final rnd = Random();
  final g = [...course.glossary]..shuffle(rnd);
  if (g.length >= 3) {
    final byDef = d == Drill.climb;
    return [
      for (final x in g.take(8))
        _build(d, byDef ? x.def : x.term, byDef ? x.term : x.def,
            [for (final o in g) if (o.term != x.term) byDef ? o.term : o.def], rnd)
    ];
  }
  final qs = leagueQuestions(course)..shuffle(rnd);
  return [
    for (final q in qs.take(8))
      () {
        final v = !AppLang.vi && q.hasEn ? q.toEn() : q;
        return _build(d, v.prompt, v.correctAnswer, [for (final o in v.options) if (o != v.correctAnswer) o], rnd, q);
      }()
  ];
}

class DrillScreen extends ConsumerStatefulWidget {
  final Drill drill;
  final Course course;
  const DrillScreen({super.key, required this.drill, required this.course});
  @override
  ConsumerState<DrillScreen> createState() => _DrillState();
}

class _DrillState extends ConsumerState<DrillScreen> with SingleTickerProviderStateMixin {
  late final List<_Round> rounds = _rounds(widget.drill, widget.course);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  int i = 0, lives = 3, correct = 0, pick = 1;
  double p = 0, y = 0.5, vy = 0;
  bool moving = false, shown = false, over = false;

  Drill get d => widget.drill;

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
    if (!moving) return;
    setState(() {
      if (d == Drill.fly) {
        vy += 1.6 * dt; // y: 0 = trên cùng, 1 = đáy
        y = (y + vy * dt).clamp(0.0, 1.0).toDouble();
      }
      p += dt / (d == Drill.climb ? 5 : 6);
      if (p >= 1) _judge();
    });
  }

  void _judge() {
    moving = false;
    shown = true;
    if (d == Drill.fly) pick = y < 0.5 ? 0 : 1;
    final r = rounds[i];
    Sfx.play(pick == r.right ? 'correct' : 'wrong');
    if (pick == r.right) {
      correct++;
    } else {
      lives--;
      if (r.q != null) ref.read(studyProvider.notifier).record(qidOf(r.q!), false);
    }
  }

  void _next() => setState(() {
        if (lives <= 0 || i + 1 >= rounds.length) {
          over = true;
          bumpLeague(d.name, correct);
          return;
        }
        i++;
        p = 0;
        y = 0.5;
        vy = 0;
        pick = 1;
        shown = false;
      });

  void _act(int k) {
    if (shown) return;
    setState(() {
      moving = true;
      if (d == Drill.fly) {
        vy = -0.55;
      } else {
        pick = k;
        if (d == Drill.climb) _judge();
      }
    });
  }

  Widget _choice(int k, String text) {
    final r = rounds[i];
    final border = shown && k == r.right
        ? AppColors.success
        : (shown && k == pick ? AppColors.error : (k == pick && moving ? AppColors.primary : AppColors.line));
    return GestureDetector(
      onTap: () => _act(k),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: duoCard(border: border),
        child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink);
    if (over || rounds.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(drillName(d))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              LiveDuck(size: 140, act: correct > 0 ? 'cheer' : 'cry'),
              const SizedBox(height: 12),
              Text('${drillName(d)} +$correct', style: style),
              const SizedBox(height: 16),
              Button3D(label: _t('Done', 'Xong'), onPressed: () => Navigator.pop(context)),
            ]),
          ),
        ),
      );
    }
    final r = rounds[i];
    final duck = LiveDuck(
        size: 56,
        act: shown ? (pick == r.right ? 'cheer' : 'cry') : d.name == 'swim' ? 'swim' : d.name == 'fly' ? 'fly' : 'climb',
        left: d == Drill.climb && pick == 0);
    final Widget stage = switch (d) {
      Drill.swim => Stack(children: [
          Positioned.fill(child: Container(color: const Color(0xFF7FD0FF))),
          Positioned(left: 0, right: 0, top: 0, height: 49, child: strip('water', p * 200)),
          Align(alignment: const Alignment(0.95, 0.8), child: gameImg('flag', w: 56, h: 56)),
          Align(alignment: Alignment(0.6 - p, 0.9), child: gameImg('fish', w: 40, h: 40)),
          Align(alignment: Alignment(p * 2 - 1, (pick - 1) * 0.7), child: duck),
        ]),
      Drill.fly => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _act(0),
          child: Stack(children: [
            Positioned.fill(child: Scene('trees', offset: p * 150)),
            // tường gỗ chừa hai cửa: trên = Đúng, dưới = Sai
            for (final a in const [-1.0, 0.0, 1.0])
              Align(alignment: Alignment(1 - p * 1.6, a), child: gameImg('plank', w: 36, h: 36)),
            Align(alignment: Alignment(-0.6, y * 2 - 1), child: duck),
            for (var k = 0; k < 2; k++)
              Align(
                alignment: k == 0 ? const Alignment(1, -0.5) : const Alignment(1, 0.5),
                child: Chip(label: Text(r.choices[k])),
              ),
            if (!moving && !shown) Align(alignment: Alignment.topCenter, child: Chip(label: Text(_t('Tap to flap', 'Chạm để vỗ cánh')))),
          ]),
        ),
      Drill.climb => Stack(children: [
          Positioned.fill(child: Scene('hills')),
          for (var k = 0; k < 6; k++)
            Align(alignment: Alignment(k.isEven ? -0.5 : 0.5, 1 - k * 0.4), child: gameImg('plank', w: 44, h: 22)),
          AnimatedAlign(
              duration: const Duration(milliseconds: 350),
              alignment: Alignment(shown ? (pick == 0 ? -0.5 : 0.5) : 0, 1 - correct / 4),
              child: duck),
        ]),
    };
    return Scaffold(
      appBar: AppBar(title: Text('${drillName(d)} ${i + 1}/${rounds.length}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Text(_t('Lives $lives', 'Mạng $lives'), style: style),
            Expanded(flex: 3, child: SingleChildScrollView(child: Text(r.head, style: style))),
            Expanded(flex: 3, child: stage),
            const SizedBox(height: 10),
            if (d != Drill.fly)
              Expanded(flex: 4, child: ListView(children: [for (var k = 0; k < r.choices.length; k++) _choice(k, r.choices[k])])),
            if (shown) Button3D(label: _t('Continue', 'Tiếp tục'), onPressed: _next),
          ]),
        ),
      ),
    );
  }
}
