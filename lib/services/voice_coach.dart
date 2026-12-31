import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'host.dart';

class VoiceCoach {
  VoiceCoach._();

  static const _channel = MethodChannel('gymmane/voice');
  static bool enabled = true;
  @visibleForTesting
  static List<String>? heard;

  static Future<void> say(String text, String lang) async {
    if (enabled) heard?.add(text);
    if (!enabled || !onMobile || text.trim().isEmpty) return;
    try {
      await _channel.invokeMethod('say', {'text': text, 'lang': lang});
    } catch (_) {}
  }

  static Future<void> sayAndWait(String text, String lang) async {
    if (!onMobile || text.trim().isEmpty) return;
    try {
      await _channel.invokeMethod('sayWait', {'text': text, 'lang': lang});
    } catch (_) {}
  }

  static Future<void> stop() async {
    if (!enabled || !onMobile) return;
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }

  static Future<String> check(String lang) async {
    if (!onMobile) return 'noEngine';
    try {
      return await _channel.invokeMethod<String>('check', {'lang': lang}) ?? 'noEngine';
    } catch (_) {
      return 'noEngine';
    }
  }

  static Future<void> openSettings() async {
    if (!onMobile) return;
    try {
      await _channel.invokeMethod('settings');
    } catch (_) {}
  }
}
