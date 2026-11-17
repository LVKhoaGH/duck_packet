// outline.dart  (FILE MỚI)  Đề cương khóa học: import file .txt / .md rồi xem trong app.
// Lưu trong box 'stats', khóa x_outline_<khóa> (Backup/Restore tự gom). Mở bằng biểu tượng ở thanh trên cùng.
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/widgets.dart' as w show Text; // Text gốc (KHÔNG dịch) cho nội dung do người dùng viết
import 'package:hive_flutter/hive_flutter.dart';

import 'i18n.dart';
import 'theme.dart';

class OutlineScreen extends StatefulWidget {
  const OutlineScreen({super.key});
  @override
  State<OutlineScreen> createState() => _OutlineScreenState();
}

class _OutlineScreenState extends State<OutlineScreen> {
  String _text = '';

  String get _key => 'x_outline_${Hive.box('stats').get('x_track', defaultValue: '')}';

  @override
  void initState() {
    super.initState();
    _text = '${Hive.box('stats').get(_key, defaultValue: '')}';
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _import() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'md'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return;
      final bytes = res.files.first.bytes;
      if (bytes == null) {
        _snack('Could not read the file');
        return;
      }
      var t = utf8.decode(bytes, allowMalformed: true);
      if (t.startsWith('\uFEFF')) t = t.substring(1);
      t = t.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
      if (t.length > 300000) t = t.substring(0, 300000);
      await Hive.box('stats').put(_key, t);
      if (mounted) setState(() => _text = t);
    } catch (e) {
      _snack('Import failed: $e');
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Remove outline?', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('REMOVE')),
        ],
      ),
    );
    if (ok != true) return;
    await Hive.box('stats').delete(_key);
    if (mounted) setState(() => _text = '');
  }

  Widget _line(String raw) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) return const SizedBox(height: 10);
    final lead = RegExp(r'^[ \t]*').firstMatch(line)!.group(0)!;
    final indent = lead.replaceAll('\t', '    ').length;
    var body = line.trim();

    final h = RegExp(r'^(#{1,4})\s*(.*)$').firstMatch(body);
    if (h != null) {
      final lv = h.group(1)!.length;
      const sizes = [22.0, 19.0, 17.0, 16.0];
      return Padding(
        padding: EdgeInsets.only(top: lv == 1 ? 16 : 10, bottom: 4),
        child: w.Text(h.group(2)!,
            style: TextStyle(
                fontSize: sizes[lv - 1],
                fontWeight: FontWeight.w700,
                color: lv <= 2 ? AppColors.secondary : AppColors.ink)),
      );
    }

    final sec = indent == 0 && RegExp(r'^\d+\.0\b').hasMatch(body); // "1.0 Architecture"
    final bullet = RegExp(r'^[-*•]\s+').firstMatch(body);
    if (bullet != null) body = body.substring(bullet.end);
    return Padding(
      padding: EdgeInsets.only(left: (indent ~/ 2) * 12.0, top: sec ? 12 : 3, bottom: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (bullet != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: w.Text('•', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.secondary)),
          ),
        Expanded(
          child: w.Text(body,
              style: TextStyle(
                  fontSize: sec ? 17 : 15,
                  height: 1.35,
                  fontWeight: sec ? FontWeight.w700 : FontWeight.w600,
                  color: AppColors.ink)),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lines = _text.split('\n');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        title: Text('Course outline', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
        actions: [
          IconButton(
            tooltip: tr('Import outline (.txt)'),
            icon: Icon(Icons.upload_file_rounded, color: AppColors.icon),
            onPressed: _import,
          ),
          if (_text.isNotEmpty)
            IconButton(
              tooltip: tr('Remove'),
              icon: Icon(Icons.delete_outline_rounded, color: AppColors.icon),
              onPressed: _remove,
            ),
        ],
      ),
      body: SafeArea(
        child: _text.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.notes_rounded, size: 56, color: AppColors.locked),
                    const SizedBox(height: 12),
                    Text('No outline yet. Import a .txt or .md file with your course notes.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.mid)),
                    const SizedBox(height: 20),
                    Button3D(label: 'Import outline (.txt)', onPressed: _import),
                  ]),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
                itemCount: lines.length,
                itemBuilder: (_, i) => _line(lines[i]),
              ),
      ),
    );
  }
}
