// game_tab.dart  Tab "Game": Duck League.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'duck.dart';
import 'duck_arcade.dart';
import 'duck_cups.dart';
import 'duck_drills.dart';
import 'duck_league.dart';
import 'i18n.dart' show AppLang;
import 'library.dart';
import 'models.dart';
import 'providers.dart';
import 'theme.dart';
import 'tracks.dart';
import 'widgets.dart';

class GameTab extends ConsumerStatefulWidget {
  const GameTab({super.key});
  @override
  ConsumerState<GameTab> createState() => _GameTabState();
}

class _GameTabState extends ConsumerState<GameTab> {
  String _t(String en, String vi) => AppLang.vi ? vi : en;

  Future<void> _open(Widget page) async {
    await Navigator.push(context, slideUpRoute(page));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final lg = loadLeague(ref.watch(statsProvider).xp);
    final course = ref.watch(courseProvider).asData?.value;
    final qs = course == null ? <Question>[] : leagueQuestions(course);
    final ready = qs.isNotEmpty;
    final track = ref.watch(trackProvider);
    final cups = lg.keys.where((k) => k.startsWith('cup:$track:')).length;
    final title = TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink);
    final body = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sub);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
      Text('Duck League', style: title),
      const SizedBox(height: 12),
      const Center(child: DuckView(size: 130, mood: DuckMood.determined)),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: duoCard(border: AppColors.line),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_t('Energy ${lg['energy']}/$kMaxEnergy', 'Năng lượng ${lg['energy']}/$kMaxEnergy'), style: body),
          Text(_t('Every 10 XP from studying gives 3 energy.', 'Mỗi 10 XP học bài được 3 năng lượng.'), style: body),
          const SizedBox(height: 8),
          Text(_t('Running ${lg['run']}', 'Chỉ số chạy ${lg['run']}'), style: body),
          Text(_t('Cups won $cups', 'Cúp đã thắng $cups'), style: body),
          if (!ready) Text(_t('This course has no multiple choice questions.', 'Khóa này chưa có câu trắc nghiệm.'), style: body),
        ]),
      ),
      const SizedBox(height: 20),
      Button3D(
        label: _t('Train running (1 energy)', 'Luyện chạy (1 năng lượng)'),
        onPressed: ready && lg['energy']! > 0 ? () => _open(RunScreen(questions: qs)) : null,
      ),
      const SizedBox(height: 12),
      Button3D(
        label: _t('Race', 'Đua giải'),
        color: AppColors.success,
        shadow: AppColors.successShadow,
        onPressed: ready && course != null ? () => _open(CupsScreen(course: course, track: track)) : null,
      ),
      const SizedBox(height: 16),
      for (final (id, name) in const [('dash', 'Duck Dash'), ('line', 'Duckling Line'), ('maze', 'Reed Maze')])
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Button3D(
            label: '$name · ${_t('best', 'kỷ lục')} ${arcadeBest(id)}',
            color: AppColors.secondary,
            onPressed: ready && lg['energy']! > 0
                ? () => _open(id == 'dash' ? DashScreen(questions: qs) : GridGameScreen(maze: id == 'maze', questions: qs))
                : null,
          ),
        ),
      for (final d in Drill.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Button3D(
            label: '${drillName(d)} ${lg[d.name]} (${_t('1 energy', '1 năng lượng')})',
            onPressed: course != null && (ready || course.glossary.length >= 3) && lg['energy']! > 0
                ? () => _open(DrillScreen(drill: d, course: course))
                : null,
          ),
        ),
    ]);
  }
}
