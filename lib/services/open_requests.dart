import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class OpenRequests {
  OpenRequests._();

  static const _channel = MethodChannel('gymmane/open');

  static bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static void listen(void Function(String route) onOpen) {
    if (!_supported) return;
    _channel.setMethodCallHandler((call) async {
      final route = call.arguments;
      if (call.method == 'open' && route is String) onOpen(route);
    });
  }

  static Future<String?> take() async {
    if (!_supported) return null;
    try {
      return await _channel.invokeMethod<String>('take');
    } catch (_) {
      return null;
    }
  }
}
