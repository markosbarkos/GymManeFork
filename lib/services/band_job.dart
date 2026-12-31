import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../state/fit_state.dart';
import 'local_store.dart';
import 'progress_reminder.dart';
import 'train_reminder.dart';

class BandJob {
  BandJob._();

  static const _channel = MethodChannel('gymmane/band_job');
  static const _limit = Duration(seconds: 70);

  static void listen() {
    if (kIsWeb || !Platform.isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'refresh') return;
      try {
        await fit.refreshXiaomi().timeout(_limit);
      } catch (e) {
        debugPrint('Background sync could not reach Xiaomi: ${e.runtimeType}');
      }
      fit.persistNow();
    });
  }

  static Future<void> run() async {
    try {
      await Store.instance.init();
      fit.readOnly = true;
      ProgressReminder.instance.enabled = false;
      TrainReminder.instance.enabled = false;
      fit.openStore();
      final before = fit.xiaomi.at;
      await fit.startXiaomi().timeout(_limit);
      await fit.leaveXiaomiInbox(before);
    } catch (e) {
      debugPrint('Background sync failed: ${e.runtimeType}');
    } finally {
      try {
        await _channel.invokeMethod<void>('done');
      } catch (_) {}
    }
  }
}
