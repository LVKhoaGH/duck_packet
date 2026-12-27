// image_gallery.dart (FILE MỚI): "Thư viện hình ảnh" của một chương, mở được ngay khi đang làm bài / đọc lesson.
// Gom mọi ảnh ("image") trong thẻ lesson và câu hỏi của chương; ảnh được nhắc trong đề ("hình 1.1.1",
// "Figure 1.1.1" -> fig_1_1_1.png) được đưa lên đầu.
import 'package:flutter/material.dart';

import 'course_image.dart';
import 'i18n.dart' show AppLang;
import 'models.dart';
import 'theme.dart';

/// Nút nhỏ "IMG" (icon + chữ) mở thư viện hình ảnh; đặt cạnh nút EN/VI.
class GalleryChip extends StatelessWidget {
  final VoidCallback onTap;
  const GalleryChip({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.tint,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary, width: 2),
          ),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.image_rounded, size: 16, color: AppColors.primaryShadow),
            SizedBox(width: 4),
            Text('IMG', style: TextStyle(color: AppColors.primaryShadow, fontWeight: FontWeight.w700, fontSize: 13)),
          ]),
        ),
      );
}

class GalleryImage {
  final String src, title, where;
  final String fig; // "1.1.1" nếu tên file dạng fig_1_1_1.png, ngược lại ''
  const GalleryImage(this.src, this.title, this.where, this.fig);
}

final RegExp _figName = RegExp(r'^fig_(\d+(?:_\d+)*)$', caseSensitive: false);
final RegExp _figMention = RegExp(r'(?:hình|hinh|figure|fig\.?)\s*(\d+(?:\.\d+)+)', caseSensitive: false);

String _stem(String src) {
  final b = imageBase(src);
  final i = b.lastIndexOf('.');
  return i < 0 ? b : b.substring(0, i);
}

GalleryImage _make(String src, String where) {
  final m = isRemoteImage(src) ? null : _figName.firstMatch(_stem(src));
  final fig = m == null ? '' : m.group(1)!.replaceAll('_', '.');
  final title = fig.isNotEmpty
      ? '${AppLang.vi ? 'Hình' : 'Figure'} $fig'
      : (isRemoteImage(src) ? src : _stem(src).replaceAll('_', ' '));
  return GalleryImage(src, title, where, fig);
}

/// Mọi ảnh của chương (mỗi ảnh một lần), theo thứ tự xuất hiện.
List<GalleryImage> chapterImages(Chapter ch) {
  final seen = <String>{};
  final out = <GalleryImage>[];
  void add(String src, String where) {
    if (src.isEmpty) return;
    final k = isRemoteImage(src) ? src : imageBase(src).toLowerCase();
    if (seen.add(k)) out.add(_make(src, where));
  }

  for (final n in ch.nodes) {
    for (final c in n.lesson) {
      add(imageOf(c.m), n.title);
    }
    for (final q in n.questions) {
      add(imageOf(q.raw), n.title);
    }
  }
  return out;
}

Future<void> showImageGallery(BuildContext context, Chapter chapter, {String hint = ''}) {
  final all = chapterImages(chapter);
  final wanted = <String>{for (final m in _figMention.allMatches(hint)) m.group(1)!};
  final hit = all.where((g) => g.fig.isNotEmpty && wanted.contains(g.fig)).toList();
  final rest = all.where((g) => !hit.contains(g)).toList();
  Widget card(GalleryImage g, bool mentioned) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(
              child: Text(g.title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
            if (mentioned) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(10)),
                child: Text(AppLang.vi ? 'Được nhắc trong câu hỏi' : 'Mentioned in this question',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ],
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 8),
            child: Text(g.where, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.faint)),
          ),
          CourseImage(src: g.src, maxHeight: 360),
        ]),
      );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (c, ctl) => Column(children: [
        const SizedBox(height: 8),
        Container(
          width: 44,
          height: 5,
          decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(3)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 8, 6),
          child: Row(children: [
            Icon(Icons.photo_library_rounded, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${AppLang.vi ? 'Thư viện hình ảnh' : 'Image library'}\n${chapter.title}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
            IconButton(icon: Icon(Icons.close_rounded, color: AppColors.icon), onPressed: () => Navigator.pop(ctx)),
          ]),
        ),
        Expanded(
          child: ListView(
            controller: ctl,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              for (final g in hit) card(g, true),
              for (final g in rest) card(g, false),
            ],
          ),
        ),
      ]),
    ),
  );
}
