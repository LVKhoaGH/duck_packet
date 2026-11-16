// eisenhower.dart  (FILE MỚI)  Ghi chú phân loại theo ma trận Eisenhower + đồng bộ sang widget Android.
// Dữ liệu: box 'stats', khóa x_eis (JSON list) -> Backup/Restore tự gom.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as w show Text; // Text gốc (KHÔNG dịch) cho chữ do người dùng gõ
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'i18n.dart';
import 'theme.dart';
import 'widgets.dart';

const MethodChannel _ch = MethodChannel('duckpacket/widget');

class EisQ {
  final String name;
  final String hint;
  final Color color;
  const EisQ(this.name, this.hint, this.color);
}

// 0 = trái-trên, 1 = phải-trên, 2 = trái-dưới, 3 = phải-dưới (màu hằng cố định)
const List<EisQ> kEis = [
  EisQ('Do first', 'Urgent + Important', Color(0xFFFB4B53)),
  EisQ('Schedule', 'Not urgent + Important', Color(0xFF00BCEB)),
  EisQ('Delegate', 'Urgent + Not important', Color(0xFFFFAE00)),
  EisQ('Eliminate', 'Not urgent + Not important', Color(0xFF9AA5B1)),
];

class EisItem {
  final String id;
  final int q;
  final String text;
  final bool done;
  const EisItem(this.id, this.q, this.text, this.done);

  EisItem copy({int? q, bool? done}) => EisItem(id, q ?? this.q, text, done ?? this.done);

  Map<String, dynamic> toJson() => {'i': id, 'q': q, 't': text, 'd': done ? 1 : 0};

  static EisItem? from(dynamic m) {
    if (m is! Map) return null;
    final t = '${m['t'] ?? ''}';
    if (t.isEmpty) return null;
    final q = ((m['q'] as num?) ?? 0).toInt().clamp(0, 3).toInt();
    return EisItem('${m['i'] ?? t.hashCode}', q, t, m['d'] == 1);
  }
}

Future<void> pushEisWidget(List<EisItem> v) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _ch.invokeMethod('update', {
      'eis': jsonEncode([for (final e in v) if (!e.done) e.toJson()]),
    });
  } catch (_) {}
}

class EisNotifier extends Notifier<List<EisItem>> {
  @override
  List<EisItem> build() {
    final out = <EisItem>[];
    try {
      final raw = Hive.box('stats').get('x_eis');
      if (raw is String && raw.isNotEmpty) {
        final l = jsonDecode(raw);
        if (l is List) {
          for (final e in l) {
            final it = EisItem.from(e);
            if (it != null) out.add(it);
          }
        }
      }
    } catch (_) {}
    return out;
  }

  void _save(List<EisItem> v) {
    state = v;
    Hive.box('stats').put('x_eis', jsonEncode([for (final e in v) e.toJson()]));
    pushEisWidget(v);
  }

  void add(int q, String text) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    _save([EisItem(id, q, text, false), ...state]);
  }

  void toggle(String id) => _save([for (final e in state) e.id == id ? e.copy(done: !e.done) : e]);
  void move(String id, int q) => _save([for (final e in state) e.id == id ? e.copy(q: q) : e]);
  void remove(String id) => _save([for (final e in state) if (e.id != id) e]);
  void clearDone() => _save([for (final e in state) if (!e.done) e]);
}

final eisProvider = NotifierProvider<EisNotifier, List<EisItem>>(EisNotifier.new);

NavigatorState? _findNav() {
  NavigatorState? found;
  void visit(Element e) {
    if (found != null) return;
    if (e is StatefulElement && e.state is NavigatorState) {
      found = e.state as NavigatorState;
      return;
    }
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return found;
}

/// Mở màn Eisenhower từ nơi không có BuildContext (chạm widget màn hình). [q] != null => mở sẵn hộp thêm ghi chú.
bool openEisenhower(int? q) {
  final nav = _findNav();
  if (nav == null) return false;
  nav.push(slideUpRoute(EisenhowerScreen(quickQ: q)));
  return true;
}

Future<void> showEisAdd(BuildContext context, WidgetRef ref, int q, {bool quick = false}) async {
  final ctl = TextEditingController();
  var sel = q;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      void save() {
        final t = ctl.text.trim();
        if (t.isEmpty) return;
        ref.read(eisProvider.notifier).add(sel, t);
        Navigator.pop(ctx, true);
      }

      return AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('New note', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: ctl,
            autofocus: true,
            maxLength: 120,
            maxLines: 1,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => save(),
            style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
            decoration: InputDecoration(hintText: tr('Write a note…')),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < 4; i++)
              GestureDetector(
                onTap: () => setS(() => sel = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel == i ? kEis[i].color : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kEis[i].color, width: 2),
                  ),
                  child: Text(kEis[i].name,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: sel == i ? Colors.white : kEis[i].color)),
                ),
              ),
          ]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('CANCEL')),
          TextButton(onPressed: save, child: Text('SAVE')),
        ],
      );
    }),
  );
  if (ok == true && quick) SystemNavigator.pop(); // mở từ widget: lưu xong thoát về màn hình chính
}

class EisenhowerScreen extends ConsumerStatefulWidget {
  final int? quickQ;
  const EisenhowerScreen({super.key, this.quickQ});
  @override
  ConsumerState<EisenhowerScreen> createState() => _EisState();
}

class _EisState extends ConsumerState<EisenhowerScreen> {
  @override
  void initState() {
    super.initState();
    final q = widget.quickQ;
    if (q != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showEisAdd(context, ref, q, quick: true);
      });
    }
  }

  void _menu(EisItem e) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: w.Text(e.text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
          ),
          for (var i = 0; i < 4; i++)
            if (i != e.q)
              ListTile(
                leading: Icon(Icons.arrow_forward_rounded, color: kEis[i].color),
                title: Row(children: [
                  Text('Move to  ', style: TextStyle(color: AppColors.sub, fontWeight: FontWeight.w700)),
                  Text(kEis[i].name, style: TextStyle(color: kEis[i].color, fontWeight: FontWeight.w700)),
                ]),
                onTap: () {
                  Navigator.pop(ctx);
                  ref.read(eisProvider.notifier).move(e.id, i);
                },
              ),
          ListTile(
            leading: const Icon(Icons.delete_rounded, color: AppColors.error),
            title: Text('Delete', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
            onTap: () {
              Navigator.pop(ctx);
              ref.read(eisProvider.notifier).remove(e.id);
            },
          ),
        ]),
      ),
    );
  }

  Widget _row(EisItem e, Color color) => InkWell(
        onTap: () => ref.read(eisProvider.notifier).toggle(e.id),
        onLongPress: () => _menu(e),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(e.done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                size: 20, color: e.done ? AppColors.success : color),
            const SizedBox(width: 6),
            Expanded(
              child: w.Text(e.text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: e.done ? AppColors.faint : AppColors.ink,
                    decoration: e.done ? TextDecoration.lineThrough : null,
                  )),
            ),
          ]),
        ),
      );

  Widget _quad(int qi, List<EisItem> all) {
    final d = kEis[qi];
    final list = all.where((e) => e.q == qi).toList();
    list.sort((a, b) => a.done == b.done ? 0 : (a.done ? 1 : -1));
    final open = list.where((e) => !e.done).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 6),
      decoration: duoCard(border: d.color, radius: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(open > 0 ? '${d.name} · $open' : d.name,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: d.color)),
              Text(d.hint, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.faint)),
            ]),
          ),
          InkWell(
            onTap: () => showEisAdd(context, ref, qi),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.add_circle_rounded, color: d.color, size: 30),
            ),
          ),
        ]),
        const SizedBox(height: 4),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text('Tap + to add', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.ghost)))
              : ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: list.length,
                  itemBuilder: (_, k) => _row(list[k], d.color),
                ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(eisProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        elevation: 0,
        title: Text('Eisenhower matrix', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
        actions: [
          IconButton(
            tooltip: tr('Clear completed'),
            icon: Icon(Icons.cleaning_services_rounded, color: AppColors.icon),
            onPressed: () => ref.read(eisProvider.notifier).clearDone(),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(children: [
            Expanded(
              child: Row(children: [
                Expanded(child: _quad(0, items)),
                const SizedBox(width: 8),
                Expanded(child: _quad(1, items)),
              ]),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(children: [
                Expanded(child: _quad(2, items)),
                const SizedBox(width: 8),
                Expanded(child: _quad(3, items)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
