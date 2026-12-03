import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'i18n.dart';
import 'theme.dart';
import 'widgets.dart';

/// Số build nhúng lúc CI build (--dart-define=APP_BUILD=N). Build chạy tay = 0.
const int kBuild = int.fromEnvironment('APP_BUILD', defaultValue: 0);
const String kRepo = 'LVKhoaGH/duck_packet';

class UpdateInfo {
  final int build;
  final String url;
  final int size;
  const UpdateInfo(this.build, this.url, this.size);
}

class UpdateService {
  static const MethodChannel _ch = MethodChannel('duckpacket/update');
  static void Function(double)? _onProgress;
  static bool _wired = false;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void _wire() {
    if (_wired) return;
    _wired = true;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'progress') {
        _onProgress?.call((call.arguments as num).toDouble());
      }
      return null;
    });
  }

  /// null = đang dùng bản mới nhất.
  static Future<UpdateInfo?> check() async {
    final r = await http.get(
      Uri.parse('https://api.github.com/repos/$kRepo/releases/latest'),
      headers: {'Accept': 'application/vnd.github+json', 'User-Agent': 'DuckPacket'},
    ).timeout(const Duration(seconds: 15));
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw Exception('GitHub HTTP ${r.statusCode}');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final tag = (j['tag_name'] ?? '').toString();
    final build = int.tryParse(tag.replaceAll(RegExp(r'\D'), '')) ?? 0;
    if (build <= kBuild) return null;
    for (final a in (j['assets'] as List? ?? const [])) {
      final m = a as Map<String, dynamic>;
      if ((m['name'] ?? '').toString().endsWith('.apk')) {
        return UpdateInfo(build, m['browser_download_url'].toString(), (m['size'] as num?)?.toInt() ?? 0);
      }
    }
    return null;
  }

  static Future<void> download(UpdateInfo i, void Function(double) onProgress) async {
    _wire();
    _onProgress = onProgress;
    try {
      await _ch.invokeMethod('download', {'url': i.url});
    } finally {
      _onProgress = null;
    }
  }

  /// "ok" | "needPermission" | "missing"
  static Future<String> install() async => (await _ch.invokeMethod<String>('install')) ?? 'missing';
}

/// Hàng "App update" trong Settings (chỉ hiện trên Android).
class UpdateTile extends StatefulWidget {
  const UpdateTile({super.key});
  @override
  State<UpdateTile> createState() => _UpdateTileState();
}

class _UpdateTileState extends State<UpdateTile> {
  String _state = 'checking'; // checking | uptodate | avail | down | perm | error
  UpdateInfo? _info;
  double _p = 0;
  String _err = '';
  bool _downloaded = false;

  @override
  void initState() {
    super.initState();
    if (UpdateService.supported) _check();
  }

  Future<void> _check() async {
    setState(() => _state = 'checking');
    try {
      final i = await UpdateService.check();
      if (!mounted) return;
      setState(() {
        _info = i;
        _downloaded = false;
        _state = i == null ? 'uptodate' : 'avail';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.toString();
        _state = 'error';
      });
    }
  }

  Future<void> _install() async {
    try {
      if (!_downloaded) {
        setState(() {
          _state = 'down';
          _p = 0;
        });
        await UpdateService.download(_info!, (p) {
          if (mounted) setState(() => _p = p);
        });
        _downloaded = true;
      }
      final r = await UpdateService.install();
      if (!mounted) return;
      setState(() => _state = r == 'needPermission' ? 'perm' : 'avail');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _err = e.toString();
        _state = 'error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!UpdateService.supported) return const SizedBox.shrink();
    String title;
    String sub;
    VoidCallback? tap;
    switch (_state) {
      case 'uptodate':
        title = "You're up to date";
        sub = kBuild == 0 ? 'Dev build' : 'Build $kBuild';
        tap = _check;
        break;
      case 'avail':
        final mb = _info!.size > 0 ? ' · ${(_info!.size / 1048576).toStringAsFixed(1)} MB' : '';
        title = 'Update available';
        sub = 'Build ${_info!.build}$mb · tap to install';
        tap = _install;
        break;
      case 'down':
        title = 'Downloading...';
        sub = _p >= 0 ? '${(_p * 100).round()}%' : '';
        tap = null;
        break;
      case 'perm':
        title = 'Allow installs, then tap again';
        sub = 'Turn on "Allow from this source" for DuckPacket';
        tap = _install;
        break;
      case 'error':
        title = 'Update check failed';
        sub = _err;
        tap = _check;
        break;
      default:
        title = 'Checking for updates...';
        sub = '';
        tap = null;
    }
    return PressScale(
      onTap: tap ?? () {},
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        decoration: duoCard(border: AppColors.line),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(_state == 'avail' ? Icons.system_update_rounded : Icons.check_circle_outline_rounded,
                color: _state == 'avail' ? AppColors.success : AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                if (sub.isNotEmpty)
                  Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.faint)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.faint),
          ]),
          if (_state == 'down')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: LinearProgressIndicator(value: _p >= 0 ? _p : null, color: AppColors.primary, minHeight: 6),
            ),
        ]),
      ),
    );
  }
}
