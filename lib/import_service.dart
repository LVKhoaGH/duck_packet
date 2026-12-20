import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'course_image.dart';
import 'library.dart';
import 'tracks.dart' show Bundled;

class ImportReport {
  final List<String> ok = [];
  final List<String> failed = [];
}

class ImportService {
  final Ref ref;
  ImportService(this.ref);

  /// Pick one or many .json / .zip / image files. Every JSON becomes one pack; images are stored for the course
  /// (a .zip can carry the JSON and its images together).
  /// Returns null if cancelled. A bad file is reported but does not stop the others.
  Future<ImportReport?> importFiles({String folder = '', String courseId = 'custom'}) async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json', 'zip', ...kImageExts],
      allowMultiple: true,
      withData: true,
    );
    if (res == null) return null;
    final rep = ImportReport();
    for (final f in res.files) {
      final bytes = f.bytes;
      if (bytes == null) {
        rep.failed.add('${f.name}: could not read the file');
        continue;
      }
      final ext = (f.extension ?? '').toLowerCase();
      if (kImageExts.contains(ext)) {
        if (await _addImage(rep, f.name, bytes, courseId)) rep.ok.add(f.name);
      } else if (ext == 'zip') {
        try {
          var any = false;
          var imgs = 0;
          for (final e in ZipDecoder().decodeBytes(bytes).files) {
            if (!e.isFile || e.name.contains('__MACOSX')) continue;
            final low = e.name.toLowerCase();
            if (low.endsWith('.json')) {
              any = true;
              _addOne(rep, e.name.split('/').last, e.content as List<int>, folder, courseId);
            } else if (kImageExts.contains(imageExt(low))) {
              if (await _addImage(rep, e.name, e.content as List<int>, courseId)) imgs++;
            }
          }
          if (imgs > 0) rep.ok.add('${f.name}: $imgs image${imgs == 1 ? '' : 's'}');
          if (!any && imgs == 0) rep.failed.add('${f.name}: no .json or image file inside the zip');
        } catch (e) {
          rep.failed.add('${f.name}: not a valid zip');
        }
      } else {
        _addOne(rep, f.name, bytes, folder, courseId);
      }
    }
    return rep;
  }

  Future<bool> _addImage(ImportReport rep, String name, List<int> bytes, String courseId) async {
    final base = imageBase(name);
    if (bytes.length > kMaxImageBytes) {
      rep.failed.add('$base: image is larger than ${kMaxImageBytes ~/ 1024} KB (shrink it first)');
      return false;
    }
    try {
      await ImageStore.put(courseId, base, Uint8List.fromList(bytes));
      return true;
    } catch (e) {
      rep.failed.add('$base: could not store the image ($e)');
      return false;
    }
  }

  void _addOne(ImportReport rep, String fileName, List<int> bytes, String folder, String courseId) {
    final name = fileName.replaceAll(RegExp(r'\.json$', caseSensitive: false), '');
    try {
      var text = utf8.decode(bytes, allowMalformed: true);
      if (text.startsWith('\uFEFF')) text = text.substring(1); // BOM from Windows editors
      final j = jsonDecode(text);
      if (j is! Map) {
        rep.failed.add('$fileName: the top level must be an object { ... }');
        return;
      }
      // Built-in courses (ENCOR / CCBA): ids already used by the built-in lessons are reserved.
      final resCh = <String>{}, resNodes = <String>{};
      final base = Bundled.byTrack[courseId];
      if (base != null) {
        for (final ch in base.chapters) {
          if (!ch.extend) resCh.add(ch.id);
          for (final n in ch.nodes) {
            if (!n.extend) resNodes.add(n.id);
          }
        }
      }
      final err = ref.read(packsProvider.notifier).add(name, Map<String, dynamic>.from(j),
          folder: folder, courseId: courseId, reservedChapters: resCh, reservedNodes: resNodes);
      if (err == null) {
        rep.ok.add(fileName);
      } else {
        rep.failed.add('$fileName:\n$err');
      }
    } on FormatException catch (e) {
      rep.failed.add('$fileName: invalid JSON (${e.message})');
    } catch (e) {
      rep.failed.add('$fileName: $e');
    }
  }
}

final importServiceProvider = Provider((ref) => ImportService(ref));
