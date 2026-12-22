
import 'package:flutter/services.dart';
import '../models/sleep_night.dart';
import 'host.dart';

enum HealthGroup { heart, vitals, sleep, activity }

enum BandShare { never, off, on }

enum HealthMetric {
  restingHr(HealthGroup.heart),
  heartRate(HealthGroup.heart),
  hrv(HealthGroup.heart),
  spo2(HealthGroup.vitals),
  respiration(HealthGroup.vitals),
  stress(HealthGroup.vitals),
  bloodPressure(HealthGroup.vitals),
  temperature(HealthGroup.vitals),
  sleep(HealthGroup.sleep),
  distance(HealthGroup.activity),
  floors(HealthGroup.activity),
  elevation(HealthGroup.activity),
  activeKcal(HealthGroup.activity);

  const HealthMetric(this.group);

  final HealthGroup group;

  bool get pointwise => switch (this) {
        restingHr || heartRate || hrv || spo2 || respiration || stress || temperature => true,
        _ => false,
      };

  bool get averaged => pointwise && this != restingHr;

  static const offered = [sleep, restingHr, heartRate, hrv, spo2, respiration, activeKcal, distance];

  static const listed = [...offered, stress];

  bool get onlyWithData => switch (this) {
        restingHr || hrv || respiration || stress => true,
        _ => false,
      };

  bool get daily => switch (this) {
        restingHr || heartRate || distance || floors || elevation || activeKcal => true,
        _ => false,
      };

  bool get summed => switch (this) {
        sleep || distance || floors || elevation || activeKcal => true,
        _ => false,
      };
}

enum NightLayer {
  deep(SleepStage.deep),
  light(SleepStage.light),
  rem(SleepStage.rem),
  awake(SleepStage.awake),
  heartRate(null, HealthMetric.heartRate),
  spo2(null, HealthMetric.spo2),
  stress(null, HealthMetric.stress);

  const NightLayer(this.stage, [this.metric]);

  final SleepStage? stage;
  final HealthMetric? metric;

  static const stages = [deep, light, rem, awake];
  static const lines = [heartRate, spo2, stress];
  static const usual = {deep, light, rem, awake, heartRate, spo2};
}

typedef BandSource = ({DateTime? at, String app, bool band});

typedef VitalReading = ({DateTime at, double value});

VitalReading? nearestReading(List<VitalReading> sorted, DateTime at, {Duration? within}) {
  if (sorted.isEmpty) return null;
  var lo = 0, hi = sorted.length - 1;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    sorted[mid].at.isBefore(at) ? lo = mid + 1 : hi = mid;
  }
  if (lo > 0 && at.difference(sorted[lo - 1].at).abs() <= sorted[lo].at.difference(at).abs()) lo--;
  final best = sorted[lo];
  return within != null && best.at.difference(at).abs() > within ? null : best;
}

List<List<VitalReading>> readingRuns(List<VitalReading> sorted, Duration gap) {
  final runs = <List<VitalReading>>[];
  for (final r in sorted) {
    if (runs.isEmpty || r.at.difference(runs.last.last.at) > gap) {
      runs.add([r]);
    } else {
      runs.last.add(r);
    }
  }
  return runs;
}

class HealthMetrics {
  const HealthMetrics._();

  static const _channel = MethodChannel('gymmane/health');

  static Future<Set<HealthMetric>> granted() async {
    if (!onMobile) return {};
    try {
      final keys = await _channel.invokeListMethod<String>('metricsGranted') ?? const [];
      final byName = HealthMetric.values.asNameMap();
      return {for (final k in keys) ?byName[k]};
    } on PlatformException {
      return {};
    } on MissingPluginException {
      return {};
    }
  }

  static Future<bool> request(Iterable<HealthMetric> metrics) async {
    if (!onMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('requestMetrics', {
            'metrics': [for (final m in metrics) m.name],
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<Set<String>> grantedKeys() async {
    if (!onMobile) return {};
    try {
      return {...?await _channel.invokeListMethod<String>('metricsGranted')};
    } on PlatformException {
      return {};
    } on MissingPluginException {
      return {};
    }
  }

  static Future<bool> requestKeys(List<String> keys) async {
    if (!onMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('requestMetrics', {'metrics': keys}) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> writeWorkout({
    required String id,
    required DateTime start,
    required DateTime end,
    required String type,
    required String title,
    String notes = '',
    bool manual = false,
    List<Map<String, Object>> segments = const [],
  }) async {
    if (!onMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('writeWorkout', {
            'id': id,
            'start': start.millisecondsSinceEpoch,
            'end': end.millisecondsSinceEpoch,
            'type': type,
            'title': title,
            'notes': notes,
            'manual': manual,
            'segments': segments,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> writeFoods(List<Map<String, Object>> foods) async {
    if (!onMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('writeFoods', {'foods': foods}) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> deleteFoods(List<String> ids) async {
    if (!onMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('deleteFoods', {'ids': ids}) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<bool> deleteWorkout(String id) async {
    if (!onMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('deleteWorkout', {'id': id}) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static const bandKeys = ['steps', 'heartRate', 'restingHr', 'hrv', 'sleep', 'spo2', 'respiration', 'activeKcal', 'distance'];

  static Future<Map<String, BandSource>?> sources() async {
    if (!onAndroid) return null;
    try {
      final found = await _channel.invokeMapMethod<String, Object?>('sources', {'metrics': bandKeys});
      return found == null ? null : parseSources(found);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<({String token, bool changed})?> changes(String? token) async {
    if (!onAndroid) return null;
    try {
      final got = await _channel.invokeMapMethod<String, Object?>('changes', {'token': token});
      final next = got?['token'];
      return next is String ? (token: next, changed: got!['changed'] == true) : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<({String app, Map<String, BandShare> state})?> sharing() async {
    if (!onAndroid) return null;
    try {
      final got = await _channel.invokeMapMethod<String, Object?>('sharing');
      return got == null ? null : parseSharing(got);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static ({String app, Map<String, BandShare> state}) parseSharing(Map<String, Object?> got) {
    final byName = BandShare.values.asNameMap();
    return (
      app: got['app'] as String? ?? '',
      state: {
        if (got['state'] case final Map<Object?, Object?> all)
          for (final e in all.entries) '${e.key}': ?byName[e.value],
      },
    );
  }

  static List<VitalReading> readingsOf(List<List<double>> rows) => [
        for (final r in rows)
          if (r.length > 1 && r[1].isFinite && r[1] > 0)
            (at: DateTime.fromMillisecondsSinceEpoch(r[0].round()), value: r[1]),
      ]..sort((a, b) => a.at.compareTo(b.at));

  static Map<String, BandSource> parseSources(Map<String, Object?> found) => {
        for (final e in found.entries)
          if (e.value case final Map<Object?, Object?> v)
            e.key: (
              at: v['at'] is num ? DateTime.fromMillisecondsSinceEpoch((v['at'] as num).toInt()) : null,
              app: v['app'] as String? ?? '',
              band: v['band'] == true,
            ),
      };

  static Future<List<List<double>>?> read(HealthMetric metric, DateTime from, DateTime to) =>
      readKey(metric.name, from, to);

  static const _fromAnyApp = {'weight', 'workouts'};

  static Future<List<List<double>>?> readKey(String key, DateTime from, DateTime to) async {
    if (!onMobile) return null;
    if (onAndroid && !_fromAnyApp.contains(key)) {
      final band = await _rows(key, from, to, band: true);
      if (band != null && band.isNotEmpty) return band;
    }
    return _rows(key, from, to);
  }

  static Future<List<List<double>>?> _rows(String key, DateTime from, DateTime to, {bool band = false}) async {
    try {
      final rows = await _channel.invokeListMethod<Object?>('readMetric', {
        'metric': key,
        'from': from.millisecondsSinceEpoch,
        'to': to.millisecondsSinceEpoch,
        'band': band,
      });
      if (rows == null) return null;
      return [
        for (final r in rows)
          if (r is List && r.length >= 2) [for (final v in r) (v as num).toDouble()],
      ];
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<Map<String, SleepNight>?> readNights(DateTime from, DateTime to) async {
    final rows = await readKey('sleepStages', from, to);
    return rows == null ? null : SleepNight.fromRows(rows, dayKey);
  }

  static List<List<double>> mergeSleep(List<List<double>> rows) {
    final spans = [
      for (final r in rows)
        if (r[1] > 0) [r[0] - r[1] * 60000, r[0]],
    ]..sort((a, b) => a[0].compareTo(b[0]));
    final merged = <List<double>>[];
    for (final s in spans) {
      final last = merged.isEmpty ? null : merged.last;
      if (last != null && s[0] <= last[1]) {
        if (s[1] > last[1]) last[1] = s[1];
      } else {
        merged.add([...s]);
      }
    }
    return [for (final m in merged) [m[1], (m[1] - m[0]) / 60000]];
  }

  static Map<String, List<double>> byDay(HealthMetric metric, List<List<double>> rows) {
    if (metric == HealthMetric.sleep) rows = mergeSleep(rows);
    final sums = <String, List<double>>{};
    final counts = <String, int>{};
    final ends = <String, List<double>>{};
    for (final r in rows) {
      final t = DateTime.fromMillisecondsSinceEpoch(r[0].round());
      final key = dayKey(t);
      final values = r.sublist(1);
      final acc = sums[key];
      if (acc == null) {
        sums[key] = [...values];
      } else {
        for (var i = 0; i < acc.length && i < values.length; i++) {
          acc[i] += values[i];
        }
      }
      counts[key] = (counts[key] ?? 0) + 1;
      final end = ends[key] ??= [values.first, values.first];
      if (values.first < end[0]) end[0] = values.first;
      if (values.first > end[1]) end[1] = values.first;
    }
    if (metric.daily || metric.summed) return sums;
    return {
      for (final e in sums.entries)
        e.key: [
          for (final v in e.value) v / counts[e.key]!,
          if (metric.pointwise) ...ends[e.key]!,
        ],
    };
  }

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
