// course_image.dart (FILE MỚI): ảnh trong thẻ lesson và câu hỏi.
// JSON: "image": "ten_anh.png"  (ảnh kèm trong .zip / chọn cùng lúc khi import, hoặc asset của ENCOR/CCBA)
//       "image": "https://..."  (ảnh trên mạng, cần Internet)
// Thứ tự tìm ảnh: URL -> ảnh đã import của khóa đang học -> asset assets/courses/<khóa>/images/<tên> (ENCOR/CCBA).
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'theme.dart';
import 'tracks.dart' show trackProvider;

const List<String> kImageExts = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'svg'];

/// Dung lượng tối đa mỗi ảnh khi import.
const int kMaxImageBytes = 1500 * 1024;

/// Đọc field "image" của một map JSON (câu hỏi hoặc thẻ lesson).
String imageOf(Map<String, dynamic> m) => '${m['image'] ?? ''}'.trim();

bool isRemoteImage(String s) => s.startsWith('http://') || s.startsWith('https://');

String imageExt(String name) {
  final i = name.lastIndexOf('.');
  return i < 0 ? '' : name.substring(i + 1).toLowerCase();
}

/// Tên file không kèm thư mục.
String imageBase(String s) => s.trim().replaceAll('\\', '/').split('/').last;

/// Ảnh import vào máy, lưu riêng theo từng khóa học (Hive lazy box "images", không nằm trong Backup).
class ImageStore {
  static LazyBox? _box;

  static Future<LazyBox> _open() async => _box ??= await Hive.openLazyBox('images');

  static String _key(String course, String name) => '$course|${imageBase(name).toLowerCase()}';

  static Future<void> put(String course, String name, Uint8List bytes) async {
    final b = await _open();
    await b.put(_key(course, name), bytes);
  }

  /// Tìm trong khóa [course]; không thấy thì tìm cùng tên ở khóa khác (tên ảnh thường đã duy nhất).
  static Future<Uint8List?> get(String course, String name) async {
    final b = await _open();
    var v = await b.get(_key(course, name));
    if (v == null) {
      final tail = '|${imageBase(name).toLowerCase()}';
      for (final k in b.keys) {
        if ('$k'.endsWith(tail)) {
          v = await b.get(k);
          break;
        }
      }
    }
    if (v is Uint8List) return v;
    if (v is List) return Uint8List.fromList(List<int>.from(v));
    return null;
  }

  static Future<void> clearCourse(String course) async {
    final b = await _open();
    final ks = b.keys.where((k) => '$k'.startsWith('$course|')).toList();
    if (ks.isNotEmpty) await b.deleteAll(ks);
  }
}

class CourseImage extends ConsumerStatefulWidget {
  final String src;
  final double maxHeight;
  const CourseImage({super.key, required this.src, this.maxHeight = 300});
  @override
  ConsumerState<CourseImage> createState() => _CourseImageState();
}

class _CourseImageState extends ConsumerState<CourseImage> {
  Future<Uint8List?>? _f;
  String _fKey = '';

  Widget _missing(String why) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line, width: 2),
        ),
        child: Row(children: [
          Icon(Icons.image_not_supported_rounded, color: AppColors.faint),
          const SizedBox(width: 10),
          Expanded(
            child: Text(why, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.faint)),
          ),
        ]),
      );

  /// Khung trắng (sơ đồ nền trong suốt vẫn đọc được ở giao diện tối) + chạm để phóng to.
  Widget _frame(Widget Function() mk, String name) => GestureDetector(
        onTap: () => showDialog(
          context: context,
          builder: (ctx) => Dialog.fullscreen(
            backgroundColor: Colors.black,
            child: Stack(children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 6,
                  child: Center(child: Container(color: Colors.white, child: mk())),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: SafeArea(
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
              ),
            ]),
          ),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line, width: 2),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxHeight),
            child: Stack(alignment: Alignment.bottomRight, children: [
              Center(child: mk()),
              const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(Icons.zoom_out_map_rounded, size: 18, color: Colors.black38),
              ),
            ]),
          ),
        ),
      );

  Widget _net(String url) => Image.network(
        url,
        fit: BoxFit.contain,
        loadingBuilder: (c, child, p) => p == null
            ? child
            : const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
        errorBuilder: (c, e, s) => _missing('Could not load the image from the internet:\n$url'),
      );

  Widget _mem(Uint8List b, String name) => imageExt(name) == 'svg'
      ? SvgPicture.memory(b, fit: BoxFit.contain)
      : Image.memory(b, fit: BoxFit.contain, errorBuilder: (c, e, s) => _missing('Broken image file: $name'));

  Widget _asset(String course, String name) {
    final path = 'assets/courses/$course/images/${imageBase(name)}';
    return imageExt(name) == 'svg'
        ? SvgPicture.asset(path, fit: BoxFit.contain)
        : Image.asset(path, fit: BoxFit.contain, errorBuilder: (c, e, s) => _missing('Image not found: $name'));
  }

  @override
  Widget build(BuildContext context) {
    final src = widget.src.trim();
    if (src.isEmpty) return const SizedBox.shrink();
    if (isRemoteImage(src)) return _frame(() => _net(src), src);
    final t = ref.watch(trackProvider);
    final id = t.isEmpty ? 'custom' : t;
    final key = '$id|$src';
    if (_f == null || _fKey != key) {
      _fKey = key;
      _f = ImageStore.get(id, src);
    }
    return FutureBuilder<Uint8List?>(
      future: _f,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
        }
        final b = s.data;
        if (b != null) return _frame(() => _mem(b, src), src);
        if (id == 'encor' || id == 'ccba' || id == 'dccor') return _frame(() => _asset(id, src), src);
        return _missing('Image not found: $src (course: $id)\nImport the .zip (JSON + images) again, or the image files together with the JSON.');
      },
    );
  }
}
