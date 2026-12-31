import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ScreenAwake {
  ScreenAwake._();

  static const _channel = MethodChannel('gymmane/screen');
  static bool? _last;
  static bool _asked = false;
  static final _holders = <Object>{};
  static bool? _dimmed;

  static void onAmbient(void Function(bool on)? listener) {
    if (kIsWeb) return;
    _channel.setMethodCallHandler(listener == null
        ? null
        : (call) async {
            if (call.method == 'ambient') listener(call.arguments == true);
          });
  }

  static Future<void> dim(bool on) async {
    if (kIsWeb || _dimmed == on) return;
    _dimmed = on;
    try {
      await _channel.invokeMethod<void>('dim', {'on': on});
    } catch (e) {
      _dimmed = null;
      debugPrint('ScreenAwake unavailable: $e');
    }
  }

  static int _moving = 0;

  static Future<void> smooth(bool on) async {
    final was = _moving > 0;
    _moving = math.max(0, _moving + (on ? 1 : -1));
    if (kIsWeb || was == _moving > 0) return;
    try {
      await _channel.invokeMethod<void>('smooth', {'on': _moving > 0});
    } catch (e) {
      debugPrint('ScreenAwake unavailable: $e');
    }
  }

  static int _lit = 0;

  static Future<void> bright(bool on) async {
    final was = _lit > 0;
    _lit = math.max(0, _lit + (on ? 1 : -1));
    if (kIsWeb || was == _lit > 0) return;
    try {
      await _channel.invokeMethod<void>('bright', {'on': _lit > 0});
    } catch (e) {
      debugPrint('ScreenAwake unavailable: $e');
    }
  }

  static String? _ongoing;

  static Future<void> ongoing(String? title) async {
    if (kIsWeb || _ongoing == title) return;
    _ongoing = title;
    try {
      await _channel.invokeMethod<void>('ongoing', {'on': title != null, 'title': title});
    } catch (e) {
      _ongoing = null;
      debugPrint('ScreenAwake unavailable: $e');
    }
  }

  static Future<void> hold(Object who, bool on) {
    on ? _holders.add(who) : _holders.remove(who);
    return keepOn(_asked);
  }

  static Future<void> keepOn(bool asked) async {
    _asked = asked;
    final on = asked || _holders.isNotEmpty;
    if (kIsWeb || _last == on) return;
    _last = on;
    try {
      await _channel.invokeMethod<void>('keepOn', {'on': on});
    } catch (e) {
      _last = null;
      debugPrint('ScreenAwake unavailable: $e');
    }
  }
}
