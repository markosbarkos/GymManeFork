import 'dart:convert';

import 'package:flutter/services.dart';

import 'host.dart';
import 'xiaomi_cloud.dart';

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

  static Future<XiaomiKeys?> load() async {
    final text = await _ask<String>('load');
    if (text == null) return null;
    try {
      return XiaomiKeys.fromJson(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }

  static Future<void> save(XiaomiKeys keys) => _ask<bool>('save', {'keys': jsonEncode(keys.toJson())});

  static Future<void> forget() => _ask<bool>('forget');

  static Future<void> front() => _ask<bool>('front');
}
