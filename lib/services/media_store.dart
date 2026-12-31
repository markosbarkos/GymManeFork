import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'local_store.dart';
import 'server/server_link.dart';

class MediaStore {
  MediaStore._();

  static String? _dir;

  static Future<void> init() async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/exercise_media');
      if (!await dir.exists()) await dir.create(recursive: true);
      _dir = dir.path;
    } catch (_) {
      _dir = null;
    }
  }

  static bool get remote => kIsWeb && ServerLink.instance.available;

  static bool get ready => _dir != null || remote;

  @visibleForTesting
  static set directory(String? path) => _dir = path;

  static String? get directory => _dir;

  static bool _inside(String basename) =>
      basename.isNotEmpty && basename != '.' && basename != '..' && !basename.contains(RegExp(r'[/\\]'));

  static String? pathFor(String basename) {
    if (!_inside(basename)) return null;
    if (remote) return ServerLink.instance.mediaUrl(basename);
    return _dir == null ? null : '$_dir/$basename';
  }

  static Future<String?> importFor(String exerciseId, String srcPath) async {
    if (remote) {
      final bytes = await ServerLink.instance.fetchBytes(srcPath);
      return bytes == null ? null : saveBytes(exerciseId, extOf(srcPath), bytes);
    }
    return _keep(_newName(exerciseId, extOf(srcPath)), (to) => File(srcPath).copy(to.path));
  }

  static const _part = '.part';

  static Future<String?> _keep(String base, Future<void> Function(File to) write) async {
    if (_dir == null) return null;
    final part = File('$_dir/$base$_part');
    try {
      await write(part);
      await part.rename('$_dir/$base');
      return base;
    } catch (_) {
      await _erase(part);
      return null;
    }
  }

  static Future<void> _erase(File f) => f.delete().then<void>((_) {}, onError: (_) {});

  static Future<String?> saveBytes(String exerciseId, String ext, Uint8List bytes) async {
    if (remote) {
      final base = _newName(exerciseId, ext);
      return await ServerLink.instance.putMedia(base, bytes) ? base : null;
    }
    return _keep(_newName(exerciseId, ext), (to) => to.writeAsBytes(bytes, flush: true));
  }

  static final RegExp _plainName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,160}$');

  static Future<String?> saveNamed(String base, Uint8List bytes) async {
    if (!_plainName.hasMatch(base) || base.contains('..')) return null;
    if (remote) return await ServerLink.instance.putMedia(base, bytes) ? base : null;
    if (_dir == null || File('$_dir/$base').existsSync()) return null;
    return _keep(base, (to) => to.writeAsBytes(bytes, flush: true));
  }

  static Future<Uint8List?> readBytes(String basename) async {
    if (remote) return basename.isEmpty ? null : ServerLink.instance.getMedia(basename);
    final p = pathFor(basename);
    if (p == null) return null;
    try {
      final f = File(p);
      return await f.exists() ? await f.readAsBytes() : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> delete(String basename) async {
    if (remote && basename.isNotEmpty) return ServerLink.instance.deleteMedia(basename);
    if (_dir == null || !_inside(basename)) return;
    final f = File('$_dir/$basename');
    await Store.instance.release(basename, () => _erase(f));
  }

  static Future<void> deleteAll(Iterable<String> names) => Future.wait([for (final name in names) delete(name)]);

  static Set<String> _all() {
    if (_dir == null) return {};
    try {
      return {
        for (final f in Directory(_dir!).listSync())
          if (f is File) f.uri.pathSegments.last,
      };
    } catch (_) {
      return {};
    }
  }

  static Set<String> names() => {
        for (final name in _all())
          if (!name.endsWith(_part)) name,
      };

  static Future<void> dropStray({Duration older = const Duration(days: 1), Duration wait = Duration.zero}) async {
    final before = Store.instance.saved;
    if (before.isEmpty) return;
    await Future<void>.delayed(wait);
    final edge = DateTime.now().subtract(older);
    for (final name in Store.instance.unnamed(_all(), also: before)) {
      final f = File('$_dir/$name');
      try {
        if ((await f.lastModified()).isBefore(edge)) await _erase(f);
      } catch (_) {}
    }
  }

  static Future<void> clearAll() => deleteAll(_all());

  static int _seq = 0;

  static String _newName(String exerciseId, String ext) {
    final stem = exerciseId.replaceAll(RegExp('[^A-Za-z0-9_-]+'), '-').replaceFirst(RegExp('^[-_]+'), '');
    final kind = ext.replaceAll(RegExp('[^a-z0-9]+'), '');
    final short = stem.isEmpty ? 'file' : stem.substring(0, math.min(stem.length, 80));
    return '$short-${DateTime.now().microsecondsSinceEpoch}-${_seq++}.${kind.isEmpty ? 'dat' : kind}';
  }

  static String extOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return 'dat';
    return path.substring(dot + 1).toLowerCase();
  }

  static const videoExtensions = {'mp4', 'mov', 'm4v', 'webm', 'mkv', '3gp', 'avi'};

  static bool isVideo(String basename) => videoExtensions.contains(extOf(basename));
}
