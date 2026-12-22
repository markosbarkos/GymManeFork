import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';

import 'host.dart';
import 'xiaomi_cloud.dart';
import 'xiaomi_entry.dart';

class XiaomiAccount {
  const XiaomiAccount._();

  static const _channel = MethodChannel('gymmane/xiaomi');

  static Future<T?> _ask<T>(String method, [Object? arguments]) async {
    if (!onAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<({XiaomiKeys? keys, bool read})> load() async {
    final text = await _ask<String>('load');
    if (text == null || text.isEmpty) return (keys: null, read: text != null);
    try {
      return (keys: XiaomiKeys.fromJson(jsonDecode(text)), read: true);
    } on FormatException {
      return (keys: null, read: true);
    }
  }

  static Future<void> save(XiaomiKeys keys) => _ask<bool>('save', {'keys': jsonEncode(keys.toJson())});

  static Future<void> forget() => _ask<bool>('forget');

  static Future<void> front() => _ask<bool>('front');

  static Future<void> wake() => _ask<void>('wake');

  static Future<bool?> unrestricted() => _ask<bool>('unrestricted');
}

class XiaomiWindow implements XiaomiPage {
  XiaomiWindow({required this.look, required this.browser});

  final Map<String, Object?> look;
  final Future<bool> Function(Uri address) browser;
  final _events = StreamController<XiaomiPageEvent>.broadcast();

  @override
  Stream<XiaomiPageEvent> get events => _events.stream;

  @override
  Future<bool> open(Uri address) async {
    XiaomiAccount._channel.setMethodCallHandler(_heard);
    return await XiaomiAccount._ask<bool>('open', {...look, 'page': '$address'}) ?? false;
  }

  @override
  Future<bool> browse(Uri address) => browser(address);

  @override
  Future<void> turn(Uri address) => XiaomiAccount._ask<void>('turn', {'page': '$address'});

  @override
  Future<void> cover(bool on) => XiaomiAccount._ask<void>('cover', {'on': on});

  @override
  Future<void> close() async {
    await XiaomiAccount._ask<void>('close');
    await _events.close();
  }

  Future<void> _heard(MethodCall call) async {
    final about = call.arguments;
    if (call.method != 'page' || about is! Map || _events.isClosed) return;
    if (eventOf(about) case final event?) _events.add(event);
  }

  static XiaomiPageEvent? eventOf(Map<dynamic, dynamic> about) {
    String of(String key) => about[key] is String ? about[key] as String : '';
    return switch (about['event']) {
      'signed' when of('user').isNotEmpty && of('pass').isNotEmpty =>
        XiaomiSigned(user: of('user'), pass: of('pass'), cUser: of('cUser'), device: of('device')),
      'closed' => const XiaomiClosed(),
      'outside' => const XiaomiOutside(),
      'failed' => XiaomiPageFailed(offline: about['offline'] == true),
      _ => null,
    };
  }
}
