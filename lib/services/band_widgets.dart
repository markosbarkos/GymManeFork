import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../l10n/l10n.dart';
import '../models/sleep_night.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../widgets/sleep_sheet.dart' show kSleepOrder, sleepStageColor, sleepTime;
import '../widgets/steps_card.dart' show stepsSource;

class BandWidgets {
  BandWidgets._();

  static const steps = 'StepsWidgetProvider';
  static const sleep = 'SleepWidgetProvider';
  static const providers = [steps, sleep];
  static const _pkg = 'com.gymmane.app';
  static const _stages = [...kSleepOrder, SleepStage.asleep];
  static const _job = MethodChannel('gymmane/band_job');
  static String _signature = '';
  static Timer? _debounce;

  static bool get _android => !kIsWeb && Platform.isAndroid;

  static String signature() {
    final last = fit.lastNight;
    return [
      todayDate().millisecondsSinceEpoch,
      fit.stepsToday,
      fit.stepsGoal,
      stepsSource(),
      last?.day.millisecondsSinceEpoch,
      last?.night.totalMinutes,
      last?.night.parts.length,
    ].join('|');
  }

  static void watch() {
    if (!_android) return;
    _job.setMethodCallHandler(_onJob);
    _signature = signature();
    fit.addListener(() {
      final next = signature();
      if (next == _signature) return;
      _signature = next;
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 1500), refresh);
    });
  }

  static Future<void> _onJob(MethodCall call) async {
    if (call.method != 'refresh') return;
    try {
      await fit.refreshXiaomi().timeout(const Duration(seconds: 70));
    } catch (e) {
      debugPrint('Band widget refresh could not reach Xiaomi: $e');
    }
    fit.persistNow();
    await refresh();
  }

  static Future<void> refresh() async {
    try {
      final placed = {for (final w in await HomeWidget.getInstalledWidgets()) w.androidClassName?.split('.').last};
      if (!providers.any(placed.contains)) return;
      await saveValues();
      await reload();
    } catch (e) {
      debugPrint('BandWidgets.refresh failed: $e');
    }
  }

  static Future<void> saveLook(GymColors day, GymColors night) async {
    if (!_android) return;
    final colors = <String, Color Function(GymColors)>{
      'band_text': (c) => c.text,
      'band_dim': (c) => c.textSecondary,
      'band_track': (c) => c.bgRaised2,
      'band_steps': (c) => c.sage,
      'band_moon': (c) => c.warn,
      for (final s in _stages) 'band_${s.name}': (c) => sleepStageColor(c, s),
    };
    for (final e in colors.entries) {
      await HomeWidget.saveWidgetData<String>(e.key, _hex(e.value(day)));
      await HomeWidget.saveWidgetData<String>('${e.key}_night', _hex(e.value(night)));
    }
  }

  static Future<void> saveValues() async {
    if (!_android) return;
    final last = fit.lastNight;
    final values = <String, String>{
      'band_today': _stamp(todayDate()),
      'steps_value': '${fit.stepsToday}',
      'steps_goal': '${fit.stepsGoal}',
      'steps_label': stepsSource(),
      'sleep_day': last == null ? '' : _stamp(last.day),
      'sleep_hours': last == null ? '' : sleepTime(last.night.totalMinutes),
      'sleep_unit': t.unitHours,
      'sleep_today': t.widgetLastNight,
      'sleep_yesterday': t.noteYesterday,
      'sleep_parts': last == null ? '' : [for (final s in _stages) '${s.name}:${last.night.minutesOf(s)}'].join(','),
    };
    for (final e in values.entries) {
      await HomeWidget.saveWidgetData<String>(e.key, e.value);
    }
  }

  static Future<void> reload() async {
    if (!_android) return;
    for (final p in providers) {
      await HomeWidget.updateWidget(qualifiedAndroidName: '$_pkg.$p');
    }
  }

  static String _stamp(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}
