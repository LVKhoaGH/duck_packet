// duck_league.dart  Duck League: dữ liệu, môn Chạy, đua giải. Lưu ở box 'stats', khóa 'x_league'.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'bag.dart';
import 'duck_art.dart';
import 'i18n.dart' show AppLang;
import 'models.dart';
import 'sfx.dart';
import 'study.dart';
import 'theme.dart';

const kMaxEnergy = 15;

String _t(String en, String vi) => AppLang.vi ? vi : en;

/// energy, xp (mốc XP đã quy đổi), run, level.
Map<String, int> loadLeague(int xp) {
  final raw = Hive.box('stats').get('x_league');
  final m = <String, int>{'energy': 3, 'xp': xp, 'run': 0, 'swim': 0, 'fly': 0, 'climb': 0};
  if (raw is Map) raw.forEach((k, v) => m['$k'] = (v as num).toInt());
  if (xp < m['xp']!) m['xp'] = xp;
  final gained = (xp - m['xp']!) ~/ 10;
  m['energy'] = min(kMaxEnergy, m['energy']! + gained * 3);
  m['xp'] = m['xp']! + gained * 10;
  _save(m);
  return m;
}

void _save(Map<String, int> m) => Hive.box('stats').put('x_league', m);
void bumpLeague(String key, int by) {
  final raw = Hive.box('stats').get('x_league');
  if (raw is! Map) return;
  final m = <String, int>{for (final e in raw.entries) '${e.key}': (e.value as num).toInt()};
  m[key] = (m[key] ?? 0) + by;
  _save(m);
}

void clearLeague() => Hive.box('stats').delete('x_league');

List<Question> leagueQuestions(Course c) => [
      for (final n in c.allNodes)
        for (final q in n.questions)
          if (q.type == 'multiple_choice' && q.options.length >= 2) q
    ];

/// Đề + các đáp án. Câu sai được ghi vào Mistakes.
class LeagueQuiz extends ConsumerStatefulWidget {
  final Question q;
  final void Function(bool ok) onDone;
  const LeagueQuiz(this.q, this.onDone, {super.key});
  @override
  ConsumerState<LeagueQuiz> createState() => LeagueQuizState();
}

class LeagueQuizState extends ConsumerState<LeagueQuiz> {
  late final Question v = !AppLang.vi && widget.q.hasEn ? widget.q.toEn() : widget.q;
  late final List<String> opts = [...v.options]..shuffle();
  String? picked;

  void _pick(String o) {
    if (picked != null) return;
    setState(() => picked = o);
    Sfx.play(o == v.correctAnswer ? 'correct' : 'wrong');
    if (o != v.correctAnswer) ref.read(studyProvider.notifier).record(qidOf(widget.q), false);
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(v.prompt, style: style.copyWith(fontSize: 17)),
      const SizedBox(height: 10),
      for (final o in opts)
        GestureDetector(
          onTap: () => _pick(o),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: duoCard(
              border: picked != null && o == v.correctAnswer
                  ? AppColors.success
                  : (o == picked ? AppColors.error : AppColors.line),
            ),
            child: Text(o, style: style),
          ),
        ),
      if (picked != null) ...[
        Text(v.explanation, style: style.copyWith(color: AppColors.sub)),
        const SizedBox(height: 12),
        Button3D(label: _t('Continue', 'Tiếp tục'), onPressed: () => widget.onDone(picked == v.correctAnswer)),
      ],
    ]);
  }
}

class RunScreen extends StatefulWidget {
  final List<Question> questions;
  const RunScreen({super.key, required this.questions});
  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> with SingleTickerProviderStateMixin {
  static const gates = 4, perGate = 5;
  late final Ticker _ticker = createTicker(_tick);
  late final List<Question> qs = [...widget.questions]..shuffle();
  final _rnd = Random();
  Duration _last = Duration.zero;
  double y = 0, vy = 0, next = 1, width = 400;
  final obstacles = <double>[];
  double run = 0, hurt = 0;
  int lives = 3, passed = 0, gate = 0, correct = 0, dodged = 0;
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
      next -= dt;
      if (next <= 0) {
        obstacles.add(width);
        next = 1.2 + _rnd.nextDouble() * 0.8;
      }
      final speed = 220.0 + gate * 30;
      run += speed * dt;
      hurt = max(0.0, hurt - dt);
      var hit = false;
      for (var i = 0; i < obstacles.length; i++) {
        obstacles[i] -= speed * dt;
        if (!hit && obstacles[i] < 84 && obstacles[i] + 24 > 52 && y < 30) {
          obstacles[i] = -100;
          hit = true;
          lives--;
          passed++;
          hurt = 0.5;
          Sfx.play('wrong');
        }
      }
      obstacles.removeWhere((x) {
        if (x > -30) return false;
        if (x > -100) {
          passed++;
          dodged++;
        }
        return true;
      });
      if (lives <= 0) {
        _finish();
      } else if (passed >= perGate) {
        asking = true;
        obstacles.clear();
        y = 0;
        vy = 0;
      }
    });
  }

  void _answered(bool ok) => setState(() {
        asking = false;
        passed = 0;
        gate++;
        if (ok) {
          correct++;
          lives = min(3, lives + 1);
        } else {
          lives--;
        }
        if (lives <= 0 || gate >= gates) _finish();
      });

  int get gain => dodged ~/ 4 + correct * 3;

  void _finish() {
    over = true;
    bumpLeague('run', gain);
  }

  void _jump() {
    if (over || asking) return;
    started = true;
    if (y == 0) {
      vy = 520;
      Sfx.play('tap');
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink);
    return Scaffold(
      appBar: AppBar(title: Text(_t('Running', 'Luyện chạy'))),
      body: SafeArea(
        child: asking
            ? LeagueQuiz(qs[gate % qs.length], _answered, key: ValueKey(gate))
            : over
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        LiveDuck(size: 140, act: gain > 0 ? 'cheer' : 'cry'),
                        const SizedBox(height: 12),
                        Text(_t('Running +$gain', 'Chỉ số chạy +$gain'), style: style),
                        const SizedBox(height: 16),
                        Button3D(label: _t('Done', 'Xong'), onPressed: () => Navigator.pop(context)),
                      ]),
                    ),
                  )
                : LayoutBuilder(builder: (context, c) {
                    width = c.maxWidth;
                    final ground = c.maxHeight * 0.3;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => _jump(),
                      child: Stack(children: [
                        Positioned(left: 0, right: 0, top: 0, bottom: ground, child: Scene('trees', offset: run * 0.3)),
                        Positioned(left: 0, right: 0, bottom: 0, height: ground, child: strip('ground', run)),
                        Positioned(left: 16, top: 16, child: Text(_t('Lives $lives', 'Mạng $lives'), style: style)),
                        Positioned(right: 16, top: 16, child: Text(_t('Gate ${gate + 1}/$gates', 'Cổng ${gate + 1}/$gates'), style: style)),
                        Positioned(left: 40, bottom: ground + y, child: LiveDuck(act: hurt > 0 ? 'hit' : !started ? 'idle' : y == 0 ? 'run' : vy > 0 ? 'jump' : 'fall')),
                        for (final x in obstacles) Positioned(left: x - 8, bottom: ground, child: gameImg('rock', w: 42, h: 42)),
                        if (!started) Center(child: Text(_t('Tap to jump', 'Chạm để nhảy'), style: style)),
                      ]),
                    );
                  }),
      ),
    );
  }
}

/// Đua thử: 3 chặng, mỗi chặng một câu nước rút. Chỉ số chạy cộng thêm tốc độ.
class RaceScreen extends ConsumerStatefulWidget {
  final List<Question> questions;
  final int level;
  final String cup;
  const RaceScreen({super.key, required this.questions, required this.level, required this.cup});
  @override
  ConsumerState<RaceScreen> createState() => _RaceScreenState();
}

class _RaceScreenState extends ConsumerState<RaceScreen> {
  String? reward;
  late final List<Question> qs = [...widget.questions]..shuffle();
  final Map<String, int> lg = {
    for (final e in (Hive.box('stats').get('x_league') as Map? ?? {}).entries) '${e.key}': (e.value as num).toInt()
  };
  int step = 0;
  double me = 0, rival = 0;
  late final int level = min(widget.level, 10);

  int get total => min(3, qs.length);

  void _answered(bool ok) => setState(() {
        me += 20 + min(['run', 'swim', 'fly', 'climb'].fold<int>(0, (a, k) => a + (lg[k] ?? 0)) / 4, 100.0) * 0.1 + (ok ? 15 : 0);
        rival += 30 + level;
        step++;
        if (step >= total && me > rival && lg[widget.cup] == null) {
          bumpLeague(widget.cup, 1);
          reward = ref.read(bagProvider.notifier).give(level.isEven ? 'freeze' : 'xp2');
        }
      });

  Widget _lane(String name, double v, Widget who) {
    final goal = total * 45.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(name, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
      AnimatedAlign(
        duration: const Duration(milliseconds: 500),
        alignment: Alignment(min(1.0, v / goal) * 2 - 1, 0),
        child: who,
      ),
      Container(height: 3, color: AppColors.line),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_t('Cup ${widget.level}', 'Cúp ${widget.level}'))),
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(children: [
                _lane(_t('You', 'Bạn'), me, LiveDuck(size: 48, act: step < total ? 'run' : me > rival ? 'cheer' : 'cry')),
                const SizedBox(height: 8),
                _lane(_t('Rival', 'Đối thủ'), rival, gameImg('rival', w: 48, h: 48)),
              ]),
            ),
            Expanded(
              child: step < total
                  ? LeagueQuiz(qs[step], _answered, key: ValueKey(step))
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(me > rival ? _t('You won!', 'Bạn thắng!') : _t('You lost. Train and answer better.', 'Thua rồi. Luyện thêm và trả lời đúng hơn.'),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink)),
                          if (reward != null)
                            Text(
                                reward == 'freeze'
                                    ? _t('Reward: 1 Streak Freeze', 'Thưởng: 1 Streak Freeze')
                                    : _t('Reward: 1 XP x2', 'Thưởng: 1 XP x2'),
                                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.streakShadow)),
                          const SizedBox(height: 16),
                          Button3D(label: _t('Done', 'Xong'), onPressed: () => Navigator.pop(context)),
                        ]),
                      ),
                    ),
            ),
          ]),
        ),
      );
}
