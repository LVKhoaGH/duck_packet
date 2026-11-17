// session_save.dart  (FILE MỚI)  Dọn các bài làm dở đã lưu (khóa x_sess_* trong box 'stats').
import 'package:hive_flutter/hive_flutter.dart';

void clearSessionSaves() {
  final box = Hive.box('stats');
  for (final k in box.keys.where((k) => '$k'.startsWith('x_sess_')).toList()) {
    box.delete(k);
  }
}
