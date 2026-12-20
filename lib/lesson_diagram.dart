// lesson_diagram.dart (FILE MỚI): thẻ lesson type "diagram" vẽ bằng code từ JSON.
// JSON: {"type":"diagram","title":"...","body":"...","diagram":{"kind":"layers|chain|topology", ...}, "bullets":[], "note":""}
//  layers  : "layers":[{"label","sub","color"}]            (xếp chồng từ trên xuống)
//  chain   : "boxes":[{"label","sub","color"}], "arrows":["nhãn mũi tên 1->2", ...]
//  topology: giống schema "topology" của câu hỏi (nodes, links; không cần slots)
// "color" (tùy chọn): primary | secondary | success | streak | error | purple | pink
// File này dùng Text gốc (nội dung do tác giả JSON viết, không dịch).
import 'package:flutter/material.dart';

import 'question_extras.dart' show TopologyCanvas;
import 'theme.dart';

const Color _purple = Color(0xFF9B6BFF);
const Color _pink = Color(0xFFFF7BAC);

Color _pick(dynamic name, int i) {
  switch ('$name') {
    case 'primary':
      return AppColors.primary;
    case 'secondary':
      return AppColors.secondary;
    case 'success':
      return AppColors.success;
    case 'streak':
      return AppColors.streak;
    case 'error':
      return AppColors.error;
    case 'purple':
      return _purple;
    case 'pink':
      return _pink;
  }
  const cycle = [AppColors.primary, AppColors.success, AppColors.streak, _purple, AppColors.error, _pink];
  return cycle[i % cycle.length];
}

Color _darker(Color c) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness - 0.15).clamp(0.0, 1.0)).toColor();
}

class DiagramView extends StatelessWidget {
  final dynamic d;
  const DiagramView({super.key, required this.d});

  Widget _block(Map b, int i) {
    final c = _pick(b['color'], i);
    final sub = '${b['sub'] ?? ''}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: _darker(c), offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${b['label'] ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        if (sub.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(sub, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3)),
          ),
      ]),
    );
  }

  List<Map> _maps(dynamic v) => (v is List ? v : const []).whereType<Map>().toList();

  @override
  Widget build(BuildContext context) {
    if (d is! Map) return const SizedBox.shrink();
    final m = Map<String, dynamic>.from(d as Map);
    final kind = '${m['kind'] ?? 'topology'}';
    Widget body;
    if (kind == 'layers') {
      final ls = _maps(m['layers']);
      body = Column(children: [
        for (var i = 0; i < ls.length; i++) Padding(padding: EdgeInsets.only(bottom: i == ls.length - 1 ? 0 : 8), child: _block(ls[i], i)),
      ]);
    } else if (kind == 'chain') {
      final bs = _maps(m['boxes']);
      final ar = (m['arrows'] is List ? m['arrows'] as List : const []).map((e) => '$e').toList();
      body = Column(children: [
        for (var i = 0; i < bs.length; i++) ...[
          _block(bs[i], i),
          if (i < bs.length - 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.arrow_downward_rounded, color: AppColors.secondary, size: 22),
                if (i < ar.length && ar[i].isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.tint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.line, width: 1.5),
                      ),
                      child: Text(ar[i],
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryShadow)),
                    ),
                  ),
                ],
              ]),
            ),
        ],
      ]);
    } else {
      body = TopologyCanvas(topo: m);
    }
    final cap = '${m['caption'] ?? ''}';
    return SizedBox(
      width: double.infinity,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        body,
        if (cap.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(cap, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.faint)),
          ),
      ]),
    );
  }
}
