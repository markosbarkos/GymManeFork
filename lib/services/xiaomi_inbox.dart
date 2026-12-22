import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'host.dart';

class XiaomiInbox {
  const XiaomiInbox._();

  static Future<File?> _file() async {
    if (!onAndroid) return null;
    return File('${(await getApplicationSupportDirectory()).path}/xiaomi_inbox.json');
  }

  static Future<void> put(Map<String, dynamic> data) async {
    try {
      final file = await _file();
      if (file == null) return;
      final fresh = await File('${file.path}.new').writeAsString(jsonEncode(data), flush: true);
      await fresh.rename(file.path);
    } catch (_) {
      return;
    }
  }

  static Future<Object?> read() async {
    try {
      final file = await _file();
      return file == null || !await file.exists() ? null : jsonDecode(await file.readAsString());
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      final file = await _file();
      if (file != null && await file.exists()) await file.delete();
    } catch (_) {
      return;
    }
  }
}
