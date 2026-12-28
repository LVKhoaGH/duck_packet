// duck_cups.dart  Cúp theo chương. Thắng cúp trước mới mở cúp sau.
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'duck_league.dart';
import 'i18n.dart' show AppLang;
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

String cupKey(String track, String chapterId) => 'cup:$track:$chapterId';

class CupsScreen extends StatefulWidget {
  final Course course;
  final String track;
  const CupsScreen({super.key, required this.course, required this.track});
  @override
  State<CupsScreen> createState() => _CupsState();
}

class _CupsState extends State<CupsScreen> {
  @override
  Widget build(BuildContext context) {
    final lg = Hive.box('stats').get('x_league') as Map? ?? {};
    final tiles = <Widget>[];
    var open = true, level = 0;
    for (final ch in widget.course.chapters) {
      final qs = leagueQuestions(Course(id: widget.course.id, title: '', chapters: [ch]));
      if (qs.isEmpty) continue;
      level++;
      final key = cupKey(widget.track, ch.id);
      final won = lg[key] != null;
      final canPlay = won || open;
      final lv = level;
      open = won;
      tiles.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), side: BorderSide(color: won ? AppColors.success : AppColors.line, width: 2)),
          tileColor: AppColors.surface,
          leading: Icon(
            won ? Icons.emoji_events_rounded : (canPlay ? Icons.flag_rounded : Icons.lock_rounded),
            color: won ? AppColors.streak : (canPlay ? AppColors.primary : AppColors.locked),
          ),
          title: Text(ch.title, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
          onTap: canPlay
              ? () async {
                  await Navigator.push(context, slideUpRoute(RaceScreen(questions: qs, level: lv, cup: key)));
                  if (mounted) setState(() {});
                }
              : null,
        ),
      ));
    }
    return Scaffold(
      appBar: AppBar(title: Text(AppLang.vi ? 'Cúp theo chương' : 'Chapter cups')),
      body: ListView(padding: const EdgeInsets.all(16), children: tiles),
    );
  }
}
