import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'local_store.dart';

class AlarmStore {
  AlarmStore._();

  static String? _dir;

  static const audioExtensions = <String>[
    'mp3', 'wav', 'ogg', 'm4a', 'aac', 'flac', 'opus', 'wma', 'caf', 'aiff',
  ];

  static const maxDuration = Duration(seconds: 15);

  static Future<void> init() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/alarm');
      if (!await dir.exists()) await dir.create(recursive: true);
      _dir = dir.path;
    } catch (_) {
      _dir = null;
    }
  }

  static bool get ready => _dir != null;

  static String? pathFor(String? basename) {
    if (_dir == null || basename == null || basename.isEmpty || basename.contains(RegExp(r'[/\\]'))) return null;
    final p = '$_dir/$basename';
    return File(p).existsSync() ? p : null;
  }

  static Future<String?> importSound(String srcPath) =>
      _keep(_ext(srcPath), (to) => File(srcPath).copy(to.path));

  static Future<String?> stage(String name, Uint8List bytes) =>
      _keep(_ext(name), (to) => to.writeAsBytes(bytes, flush: true), staged: true);

  static Future<String?> _keep(String ext, Future<void> Function(File to) write, {bool staged = false}) async {
    if (_dir == null) return null;
    final base = 'alarm-${DateTime.now().microsecondsSinceEpoch}.$ext';
    final to = File('$_dir/$base');
    try {
      await write(to);
    } catch (_) {
      if (to.existsSync()) await to.delete().catchError((_) => to);
      return null;
    }
    if (!staged) await clear(but: base);
    return base;
  }

  static Future<void> discard(String? staged) async {
    final path = pathFor(staged);
    if (path != null) await File(path).delete().catchError((_) => File(path));
  }

  static Future<void> clear({String? but}) async {
    if (_dir == null) return;
    try {
      final dir = Directory(_dir!);
      if (!await dir.exists()) return;
      await Future.wait([
        for (final f in dir.listSync())
          if (f is File && (but == null || !f.path.endsWith('/$but')))
            Store.instance.release(f.uri.pathSegments.last, () => f.delete().then<void>((_) {}, onError: (_) {})),
      ]);
    } catch (_) {}
  }

  static String _ext(String path) {
    final dot = path.lastIndexOf('.');
    final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '');
    return ext.isEmpty ? 'mp3' : ext;
  }
}
