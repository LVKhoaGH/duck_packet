import 'duck_league.dart' show clearLeague;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'backup_service.dart';
import 'bag.dart';
import 'duck.dart';
import 'extras.dart';
import 'history.dart';
import 'i18n.dart';
import 'import_service.dart';
import 'library.dart';
import 'models.dart';
import 'providers.dart';
import 'quests.dart';
import 'sample_course.dart';
import 'session_save.dart';
import 'sfx.dart';
import 'study.dart';
import 'theme.dart';
import 'tracks.dart';
import 'widgets.dart';

/// One screen for everything about courses: pick the course, see and manage the JSON files of EVERY course
/// (ENCOR / CCBA files are added on top of the built-in lessons), create / rename / delete custom courses,
/// and the data tools (backup, restore, reset).
class CoursesScreen extends ConsumerWidget {
  const CoursesScreen({super.key});

  void _snack(BuildContext c, String t) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));

  // ───────────────────────── actions ─────────────────────────
  Future<void> _add(BuildContext context, WidgetRef ref, String courseId) async {
    ImportReport? rep;
    try {
      rep = await ref.read(importServiceProvider).importFiles(courseId: courseId);
    } catch (e) {
      if (context.mounted) _snack(context, 'Import failed: $e');
      return;
    }
    if (rep == null || !context.mounted) return;
    final r = rep;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(r.failed.isEmpty ? 'Imported ${r.ok.length} file(s)' : 'Import result'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final f in r.ok)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 18),
                    const SizedBox(width: 6),
                    Expanded(child: Text(f, style: const TextStyle(fontWeight: FontWeight.w700))),
                  ]),
                ),
              for (final f in r.failed)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0x14FB4B53), borderRadius: BorderRadius.circular(10)),
                  child: SelectableText(f, style: const TextStyle(color: AppColors.error, fontSize: 13, height: 1.35)),
                ),
              if (r.ok.isEmpty && r.failed.isEmpty) const Text('Nothing was imported.'),
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _deleteFile(BuildContext context, WidgetRef ref, Pack p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Remove "${p.name}"?'),
        content: const Text('Your progress is kept. Add the file again to bring the chapters back. To hide it only for a while, use the switch instead.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('REMOVE', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (ok == true) {
      Sfx.play('tap');
      ref.read(packsProvider.notifier).remove(p.id);
    }
  }

  Future<String?> _askName(BuildContext context, String title, String initial) async {
    final ctrl = TextEditingController(text: initial);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(hintText: 'Course name'),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('OK')),
        ],
      ),
    );
    if (res == null || res.isEmpty) return null;
    return res;
  }

  Future<void> _newCourse(BuildContext context, WidgetRef ref) async {
    final n = ref.read(userCoursesProvider).length + 1;
    final name = await _askName(context, 'New custom course', 'Custom $n');
    if (name == null) return;
    Sfx.play('tap');
    ref.read(userCoursesProvider.notifier).create(name);
  }

  Future<void> _deleteCourse(BuildContext context, WidgetRef ref, UserCourse c) async {
    final count = ref.read(packsProvider).where((p) => p.courseId == c.id).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete "${c.name}"?'),
        content: Text(count == 0
            ? 'This course has no files.'
            : 'Its $count JSON file(s) will be removed from the app. Your XP, streak and duck are not touched.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('DELETE', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (ok != true) return;
    Sfx.play('tap');
    final others = ref.read(userCoursesProvider).where((x) => x.id != c.id).toList();
    if (ref.read(trackProvider) == c.id && others.isNotEmpty) {
      ref.read(trackProvider.notifier).choose(others.first.id);
    }
    ref.read(packsProvider.notifier).removeInCourse(c.id);
    ref.read(userCoursesProvider.notifier).remove(c.id);
  }

  void _sample(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.85),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Sample JSON', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 4),
              Text(
                'One file = one or more chapters. IDs (chapter_id, node_id) must be unique inside a course. '
                '"lesson" and "glossary" are optional.',
                style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.mid, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(color: AppColors.terminalBg, borderRadius: BorderRadius.circular(14)),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(kSampleJson, style: codeStyle.copyWith(fontSize: 11.5, height: 1.45)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Button3D(
                label: 'Copy sample JSON',
                onPressed: () async {
                  await Clipboard.setData(const ClipboardData(text: kSampleJson));
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Copied. Paste it into a .json file')));
                  }
                },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  // data tools (moved here from the Profile tab)
  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    try {
      final msg = await ref.read(backupServiceProvider).export();
      if (msg != null && context.mounted) _snack(context, msg);
    } catch (e) {
      if (context.mounted) _snack(context, 'Backup failed: $e');
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Restore backup?'),
        content: const Text('Current progress will be replaced by the backup file.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('CHOOSE FILE')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final msg = await ref.read(backupServiceProvider).restore();
      if (msg != null && context.mounted) _snack(context, msg);
    } catch (e) {
      if (context.mounted) _snack(context, 'Restore failed: $e');
    }
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset progress?'),
        content: const Text('XP, streak, cleared stages, mistakes, history and bag items will be cleared.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('RESET', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (ok == true) {
      Sfx.play('tap');
      ref.read(statsProvider.notifier).reset();
      ref.read(extrasProvider.notifier).reset();
      ref.read(studyProvider.notifier).reset();
      ref.read(historyProvider.notifier).reset();
      ref.read(bagProvider.notifier).reset();
      ref.read(metaProvider.notifier).reset();
      clearSessionSaves();
      clearLeague();
      ref.read(duckProvider.notifier).reset();
      ref.read(duckMuscleProvider.notifier).reset();
    }
  }

  // ───────────────────────── pieces ─────────────────────────
  Widget _builtInRow(Course? base) {
    final q = base == null ? 0 : base.allNodes.fold<int>(0, (a, n) => a + n.questions.length);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: duoCard(border: AppColors.line, fill: AppColors.soft, shadow: AppColors.line, radius: 14),
      child: Row(children: [
        Icon(Icons.lock_rounded, color: AppColors.locked),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Built-in lessons', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
            Text(base == null ? 'None bundled yet' : '${base.chapters.length} chapters · $q questions',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.faint)),
          ]),
        ),
      ]),
    );
  }

  Widget _fileRow(BuildContext context, WidgetRef ref, Pack p, int i, int n) {
    final c = p.course;
    final on = p.enabled;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 2),
      decoration: on
          ? duoCard(border: AppColors.line, radius: 14)
          : duoCard(border: AppColors.line, fill: AppColors.soft, shadow: AppColors.line, radius: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.description_rounded, color: on ? AppColors.primary : AppColors.locked),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: on ? AppColors.ink : AppColors.lockedShadow)),
              Text('${c.chapters.length} chapters · ${p.nodeCount} nodes · ${p.questionCount} questions',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.faint)),
            ]),
          ),
          Switch(
            value: on,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.success,
            onChanged: (_) {
              Sfx.play('tap');
              ref.read(packsProvider.notifier).toggle(p.id);
            },
          ),
        ]),
        Row(children: [
          IconButton(
            tooltip: 'Move up',
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
            onPressed: i == 0 ? null : () => ref.read(packsProvider.notifier).move(p.id, -1),
          ),
          IconButton(
            tooltip: 'Move down',
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            onPressed: i == n - 1 ? null : () => ref.read(packsProvider.notifier).move(p.id, 1),
          ),
          const Spacer(),
          if (!on) Text('Hidden', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.faint)),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            onPressed: () => _deleteFile(context, ref, p),
          ),
        ]),
      ]),
    );
  }

  Widget _courseCard(
    BuildContext context,
    WidgetRef ref, {
    required String id,
    required String title,
    required String sub,
    required IconData icon,
    required Color color,
    required Color shadow,
    required bool builtIn,
    UserCourse? user,
    bool canDelete = false,
  }) {
    final cur = ref.watch(trackProvider) == id;
    final files = <Pack>[for (final p in ref.watch(packsProvider)) if (p.courseId == id) p];
    final base = builtIn ? Bundled.byTrack[id] : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      decoration: cur ? duoCard(border: color, fill: AppColors.tint, shadow: shadow) : duoCard(border: AppColors.line),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            Sfx.play('tap');
            ref.read(trackProvider.notifier).choose(id);
            Navigator.pop(context);
          },
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                Text(sub, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.sub)),
              ]),
            ),
            if (cur) const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 26),
            if (user != null)
              PopupMenuButton<String>(
                tooltip: 'Course menu',
                icon: Icon(Icons.more_vert_rounded, color: AppColors.sub),
                onSelected: (v) async {
                  if (v == 'rename') {
                    final name = await _askName(context, 'Rename course', user.name);
                    if (name != null) ref.read(userCoursesProvider.notifier).rename(user.id, name);
                  } else if (v == 'delete') {
                    _deleteCourse(context, ref, user);
                  }
                },
                itemBuilder: (_) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(value: 'rename', child: Text('Rename')),
                  if (canDelete) const PopupMenuItem<String>(value: 'delete', child: Text('Delete course')),
                ],
              ),
          ]),
        ),
        const SizedBox(height: 10),
        if (builtIn) _builtInRow(base),
        for (var i = 0; i < files.length; i++) _fileRow(context, ref, files[i], i, files.length),
        if (!builtIn && files.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
            child: Text('No files yet. Add a JSON file to start this course.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.faint)),
          ),
        PressScale(
          scale: 0.98,
          onTap: () {
            Sfx.play('tap');
            _add(context, ref, id);
          },
          child: Container(
            height: 46,
            margin: const EdgeInsets.only(bottom: 8),
            alignment: Alignment.center,
            decoration: duoCard(border: color, shadow: shadow, radius: 14),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.add_rounded, color: color),
              const SizedBox(width: 6),
              Text('ADD JSON FILES', style: TextStyle(color: color, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
            ]),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(userCoursesProvider);
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 4),
            child: Row(children: [
              IconButton(icon: Icon(Icons.arrow_back_rounded, size: 28, color: AppColors.icon), onPressed: () => Navigator.pop(context)),
              Expanded(child: Text('Courses', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink))),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                    'Tap a course to study it. Files you add to ENCOR or CCBA are added after the built-in lessons '
                    '(use "extends": true to continue a built-in chapter).',
                    style: TextStyle(fontSize: 12, height: 1.35, fontWeight: FontWeight.w700, color: AppColors.faint)),
              ),
              for (final t in kTracks)
                if (t.bundled)
                  _courseCard(context, ref, id: t.id, title: t.title, sub: t.sub, icon: t.icon, color: t.color, shadow: t.shadow, builtIn: true),
              for (final c in users)
                _courseCard(context, ref,
                    id: c.id,
                    title: c.name,
                    sub: 'Your own JSON files',
                    icon: Icons.edit_note_rounded,
                    color: AppColors.streak,
                    shadow: AppColors.streakShadow,
                    builtIn: false,
                    user: c,
                    canDelete: users.length > 1),
              Button3D(label: 'New custom course', color: AppColors.streak, shadow: AppColors.streakShadow, onPressed: () => _newCourse(context, ref)),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _sample(context),
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: duoCard(border: AppColors.secondary, shadow: AppColors.primaryShadow),
                  child: const Text('SAMPLE JSON',
                      style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                ),
              ),
              const SizedBox(height: 24),
              Text('Data', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 10),
              Button3D(label: 'Backup progress', color: AppColors.success, shadow: AppColors.successShadow, onPressed: () => _backup(context, ref)),
              const SizedBox(height: 10),
              Button3D(label: 'Restore backup', color: AppColors.secondary, shadow: AppColors.primaryShadow, onPressed: () => _restore(context, ref)),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () => _reset(context, ref),
                child: Container(
                  height: 54,
                  alignment: Alignment.center,
                  decoration: duoCard(border: AppColors.error, shadow: AppColors.errorShadow),
                  child: const Text('RESET PROGRESS', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
