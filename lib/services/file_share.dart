import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'host.dart';
import 'server/transport_stub.dart' if (dart.library.js_interop) 'server/transport_web.dart' as net;

class ShareItem {
  const ShareItem(this.name, this.bytes, {this.mime});

  final String name;
  final Uint8List bytes;
  final String? mime;
}

Future<void> shareFiles(List<ShareItem> items, {String? subject, String? text}) async {
  if (items.isEmpty) return;
  if (kIsWeb) {
    for (final f in items) {
      net.download(f.name, f.bytes, f.mime ?? 'application/octet-stream');
    }
    return;
  }
  final dir = await getTemporaryDirectory();
  final files = <XFile>[];
  for (final f in items) {
    final file = File('${dir.path}/${f.name}');
    await file.writeAsBytes(f.bytes, flush: true);
    files.add(XFile(file.path, mimeType: f.mime));
  }
  try {
    await SharePlus.instance.share(ShareParams(files: files, subject: subject, text: text));
  } finally {
    if (onAndroid) {
      for (final f in files) {
        await File(f.path).delete().then<void>((_) {}, onError: (_) {});
      }
    }
  }
}

final _handed = RegExp(r'^(share_plus|file_picker|[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}.*|scaled_.*)$');
final _written = RegExp(r'^(pull-)?gymmane[ -]', caseSensitive: false);

Future<void> clearHanded({Duration older = Duration.zero, Duration wait = Duration.zero}) async {
  if (!onAndroid) return;
  await Future<void>.delayed(wait);
  try {
    final now = DateTime.now();
    for (final f in (await getTemporaryDirectory()).listSync()) {
      final name = f.uri.pathSegments.lastWhere((s) => s.isNotEmpty), own = _written.hasMatch(name);
      if (!own && !_handed.hasMatch(name)) continue;
      final keep = own ? const Duration(minutes: 1) : name == 'share_plus' ? const Duration(hours: 1) : Duration.zero;
      if (now.difference(f.statSync().modified) < (older < keep ? keep : older)) continue;
      await f.delete(recursive: true).then<void>((_) {}, onError: (_) {});
    }
  } catch (e) {
    debugPrint('Could not clear handed files: ${e.runtimeType}');
  }
}

Future<void> shareFile(String name, Uint8List bytes, {String? mime, String? subject, String? text}) =>
    shareFiles([ShareItem(name, bytes, mime: mime)], subject: subject, text: text);

Uint8List utf8Bytes(String text) => Uint8List.fromList(utf8.encode(text));
