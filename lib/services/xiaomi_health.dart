import 'dart:math' as math;

import '../models/sleep_night.dart';
import 'health_metrics.dart';
import 'xiaomi_cloud.dart';

class XiaomiHealth {
  final Map<HealthMetric, Map<String, List<double>>> days = {};
  final Map<HealthMetric, List<VitalReading>> readings = {};
  final Map<String, SleepNight> nights = {};
  final Map<String, int> steps = {};
  final Map<String, DateTime> last = {};
  final Map<String, DateTime> done = {};
  DateTime? at;
  String owner = '';

  static const keptDays = 30;
  static const heavyDays = 7;

  static const groups = <String, List<String>>{
    'sleep': ['sleep'],
    'resting': ['resting_heart_rate'],
    'stress': ['stress', 'single_stress'],
    'steps': ['steps'],
    'heart': ['heart_rate', 'single_heart_rate'],
    'oxygen': ['spo2', 'single_spo2'],
    'energy': ['calories'],
  };

  static const _heavy = {'heart', 'oxygen', 'energy'};

  static String? groupOf(HealthMetric m) => switch (m) {
        HealthMetric.heartRate => 'heart',
        HealthMetric.spo2 => 'oxygen',
        HealthMetric.stress => 'stress',
        _ => null,
      };

  static List<VitalReading> spots(String group, List<XiaomiRow> rows, DateTime now) => switch (group) {
        'heart' => points(rows, const ['bpm', 'hr'], 25, 240, now),
        'oxygen' => points(rows, const ['spo2'], 50, 100, now),
        'stress' => points(rows, const ['stress'], 1, 100, now),
        _ => const [],
      };

  bool get isEmpty => days.isEmpty && nights.isEmpty && steps.isEmpty;

  void clear() {
    days.clear();
    readings.clear();
    nights.clear();
    steps.clear();
    last.clear();
    done.clear();
    at = null;
    owner = '';
  }

  DateTime since(String group, DateTime now) {
    DateTime back(int n) => DateTime(now.year, now.month, now.day - n);
    final most = back((_heavy.contains(group) ? heavyDays : keptDays) - 1);
    final before = done[group];
    if (before == null) return most;
    final from = DateTime(before.year, before.month, before.day - 1);
    final recent = back(group == 'sleep' ? 2 : 1);
    if (from.isAfter(recent)) return recent;
    return from.isBefore(most) ? most : from;
  }

  static int _epoch(Object? raw) {
    final n = switch (raw) { final num v => v.toInt(), final String s => int.tryParse(s) ?? 0, _ => 0 };
    return n > 4102444800 ? n ~/ 1000 : n;
  }

  static double? _number(Map<String, dynamic> value, List<String> names) {
    for (final n in names) {
      final v = switch (value[n]) { final num v => v.toDouble(), final String s => double.tryParse(s), _ => null };
      if (v != null && v.isFinite) return v;
    }
    return null;
  }

  static DateTime _time(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

  static String _dateOf(int seconds) {
    if (seconds % 86400 != 0) return HealthMetrics.dayKey(_time(seconds));
    final utc = DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
    return HealthMetrics.dayKey(DateTime(utc.year, utc.month, utc.day));
  }

  static int _when(XiaomiRow r) {
    final own = _epoch(r.value['time']);
    return own > 0 ? own : _epoch(r.time);
  }

  static List<VitalReading> points(
      List<XiaomiRow> rows, List<String> names, double low, double high, DateTime now) {
    final most = now.millisecondsSinceEpoch ~/ 1000 + 600;
    final byMinute = <int, VitalReading>{};
    for (final r in [...rows.where((r) => !r.phone), ...rows.where((r) => r.phone)]) {
      final at = _when(r);
      final v = _number(r.value, names);
      if (v == null || v < low || v > high || at <= 0 || at > most) continue;
      byMinute.putIfAbsent(at ~/ 60, () => (at: _time(at), value: v));
    }
    return byMinute.values.toList()..sort((a, b) => a.at.compareTo(b.at));
  }

  static Map<String, List<double>> daily(
      List<XiaomiRow> rows, String name, double low, double high, DateTime now) {
    final today = HealthMetrics.dayKey(now);
    final out = <String, List<double>>{};
    for (final r in rows) {
      final mean = _number(r.value, ['avg_$name']);
      final at = _epoch(r.time);
      if (mean == null || mean < low || mean > high || at <= 0) continue;
      final key = _dateOf(at);
      if (key.compareTo(today) > 0) continue;
      final least = _number(r.value, ['min_$name']) ?? mean, most = _number(r.value, ['max_$name']) ?? mean;
      final fits = least >= low && least <= mean && most >= mean && most <= high;
      out[key] = fits ? [mean, least, most] : [mean, mean, mean];
    }
    return out;
  }

  static Map<String, List<double>> averages(List<VitalReading> all) {
    final byDay = <String, List<double>>{};
    for (final r in all) {
      (byDay[HealthMetrics.dayKey(r.at)] ??= []).add(r.value);
    }
    return {
      for (final e in byDay.entries)
        e.key: [
          e.value.reduce((a, b) => a + b) / e.value.length,
          e.value.reduce(math.min),
          e.value.reduce(math.max),
        ],
    };
  }

  static Map<String, double> totals(List<XiaomiRow> rows, String name, DateTime now) {
    final most = now.millisecondsSinceEpoch ~/ 1000 + 600;
    final kept = <(int, double, bool)>[
      for (final r in rows)
        if (_number(r.value, [name]) case final v? when v > 0)
          if (_when(r) case final at when at > 0 && at <= most) (at, v, r.phone),
    ];
    final worn = {for (final (at, _, phone) in kept) if (!phone) HealthMetrics.dayKey(_time(at))};
    final byMinute = <int, double>{};
    for (final (at, v, phone) in kept) {
      if (phone && worn.contains(HealthMetrics.dayKey(_time(at)))) continue;
      byMinute[at] = math.max(byMinute[at] ?? 0, v);
    }
    final out = <String, double>{};
    for (final e in byMinute.entries) {
      final key = HealthMetrics.dayKey(_time(e.key));
      out[key] = (out[key] ?? 0) + e.value;
    }
    return out;
  }

  static ({
    Map<String, SleepNight> nights,
    Map<String, List<double>> hrv,
    Map<String, List<double>> breaths,
    Map<String, DateTime> woke,
  }) sleep(List<XiaomiRow> rows) {
    final byTimes = <(int, int), ({bool phone, Map<String, dynamic> value})>{};
    for (final r in rows) {
      final parts = r.value['segment_details'];
      final segments = parts is List && parts.isNotEmpty ? parts : [r.value];
      for (final s in segments) {
        if (s is! Map) continue;
        final value = s.cast<String, dynamic>();
        final bed = _epoch(value['bedtime']);
        final wake = [
          for (final k in const ['wake_up_time', 'wakeup_time', 'device_wake_up_time'])
            if (_epoch(value[k]) case final v when v > 0) v,
        ].firstOrNull;
        if (bed <= 0 || wake == null || wake <= bed || wake - bed > 86400) continue;
        final phone = r.phone || '${value['sid'] ?? ''}'.startsWith('hlth.gen_');
        final old = byTimes[(bed, wake)];
        byTimes[(bed, wake)] =
            old == null ? (phone: phone, value: value) : (phone: old.phone || phone, value: _joined(old.value, value));
      }
    }
    final found = [
      for (final e in byTimes.entries) (bed: e.key.$1, wake: e.key.$2, phone: e.value.phone, value: e.value.value),
    ];
    final worn = found.any((s) => !s.phone);
    final used = [for (final s in found) if (!worn || !s.phone) s]
      ..sort((a, b) => (b.wake - b.bed).compareTo(a.wake - a.bed));
    final hrv = <String, List<double>>{}, breaths = <String, List<double>>{}, woke = <String, DateTime>{};
    final sessions = <List<double>>[];
    for (final s in used) {
      final key = HealthMetrics.dayKey(_time(s.wake));
      sessions.addAll(_stages(s.bed, s.wake, s.value['items']));
      final ms = _number(s.value, const ['avg_hrv', 'avgHrv']);
      if (ms != null && ms >= 5 && ms <= 300 && !hrv.containsKey(key)) {
        final low = _number(s.value, const ['min_hrv', 'minHrv']);
        final high = _number(s.value, const ['max_hrv', 'maxHrv']);
        hrv[key] = [ms, if (low != null && high != null && low > 0 && low <= ms && high >= ms) ...[low, high]];
        woke[key] = _time(s.wake);
      }
      final rate = _number(s.value, const ['avg_breath', 'avgBreath']);
      if (rate != null && rate >= 4 && rate <= 60 && !breaths.containsKey(key)) {
        breaths[key] = [rate];
        woke.putIfAbsent(key, () => _time(s.wake));
      }
    }
    return (nights: SleepNight.fromRows(sessions, HealthMetrics.dayKey), hrv: hrv, breaths: breaths, woke: woke);
  }

  static bool _staged(Map<String, dynamic> value) => value['items'] is List && (value['items'] as List).isNotEmpty;

  static Map<String, dynamic> _joined(Map<String, dynamic> a, Map<String, dynamic> b) {
    final (main, extra) = _staged(b) && !_staged(a) ? (b, a) : (a, b);
    return {
      ...extra,
      for (final e in main.entries)
        if (e.value != null) e.key: e.value,
    };
  }

  static SleepStage _stage(int state) => switch (state) {
        0 || 5 => SleepStage.awake,
        2 => SleepStage.deep,
        3 => SleepStage.light,
        4 => SleepStage.rem,
        _ => SleepStage.asleep,
      };

  static List<List<double>> _stages(int bed, int wake, Object? items) {
    List<double> row(int from, int to, SleepStage stage) =>
        [bed * 1000, wake * 1000, from * 1000, to * 1000, stage.index.toDouble()];
    final parts = <(int, int, int)>[
      if (items is List)
        for (final i in items)
          if (i is Map)
            (
              math.max(bed, _epoch(i['start_time'] ?? i['start'])),
              math.min(wake, _epoch(i['end_time'] ?? i['end'])),
              _epoch(i['state'] ?? i['sleep_state']),
            ),
    ].where((p) => p.$2 > p.$1).toList()
      ..sort((a, b) => a.$1.compareTo(b.$1));
    if (parts.isEmpty) return [row(bed, wake, SleepStage.asleep)];
    return [
      for (final (i, p) in parts.indexed) ...[
        if (i > 0 && p.$1 - parts[i - 1].$2 >= 60) row(parts[i - 1].$2, p.$1, SleepStage.awake),
        row(p.$1, p.$2, _stage(p.$3)),
      ],
    ];
  }

  void _put(HealthMetric m, Map<String, List<double>> found) {
    if (found.isNotEmpty) (days[m] ??= {}).addAll(found);
  }

  void _read(HealthMetric m, List<VitalReading> all, DateTime now) {
    if (all.isEmpty) return;
    final from = DateTime(now.year, now.month, now.day - 1);
    final byMinute = {
      for (final r in [...?readings[m], ...all]) r.at.millisecondsSinceEpoch ~/ 60000: r,
    };
    final sorted = byMinute.values.toList()..sort((a, b) => a.at.compareTo(b.at));
    final recent = [for (final r in sorted) if (!r.at.isBefore(from)) r];
    readings[m] = recent.isEmpty ? [sorted.last] : recent;
    _seen(m.name, sorted.last.at);
  }

  void _seen(String key, DateTime at) {
    final old = last[key];
    if (old == null || at.isAfter(old)) last[key] = at;
  }

  void add(String group, List<XiaomiRow> rows, DateTime now, {DateTime? from}) {
    switch (group) {
      case 'sleep':
        final got = sleep(rows);
        if (from != null) {
          final edge = HealthMetrics.dayKey(from);
          for (final all in [got.nights, got.hrv, got.breaths]) {
            all.removeWhere((k, _) => k.compareTo(edge) < 0);
          }
        }
        nights.addAll(got.nights);
        _put(HealthMetric.sleep, {
          for (final e in got.nights.entries)
            if (e.value.totalMinutes > 0) e.key: [e.value.totalMinutes.toDouble()],
        });
        for (final n in got.nights.values) {
          _seen(HealthMetric.sleep.name, n.end);
        }
        _put(HealthMetric.hrv, got.hrv);
        _put(HealthMetric.respiration, got.breaths);
        for (final (m, all) in [(HealthMetric.hrv, got.hrv), (HealthMetric.respiration, got.breaths)]) {
          _read(m, [for (final e in all.entries) (at: got.woke[e.key]!, value: e.value.first)], now);
        }
      case 'resting':
        final newest = <String, (int, double)>{};
        for (final r in rows) {
          final anchor = _epoch(r.value['date_time'] ?? r.value['time'] ?? r.time);
          final bpm = _number(r.value, const ['bpm']);
          if (bpm == null || bpm < 25 || bpm > 150 || anchor <= 0) continue;
          final key = _dateOf(anchor);
          final stamp = math.max(anchor, _epoch(r.time));
          if (stamp >= (newest[key]?.$1 ?? 0)) newest[key] = (stamp, bpm);
        }
        _put(HealthMetric.restingHr, {for (final e in newest.entries) e.key: [e.value.$2]});
        for (final key in newest.keys) {
          _seen(HealthMetric.restingHr.name, DateTime.parse(key));
        }
      case 'stress':
        final whole = daily(rows, 'stress', 1, 100, now);
        if (from != null) whole.removeWhere((k, _) => k.compareTo(HealthMetrics.dayKey(from)) < 0);
        _put(HealthMetric.stress, whole);
        for (final key in whole.keys) {
          _seen(HealthMetric.stress.name, DateTime.parse(key));
        }
        _vital(HealthMetric.stress, spots(group, rows, now), now);
      case 'heart':
        _vital(HealthMetric.heartRate, spots(group, rows, now), now);
      case 'oxygen':
        _vital(HealthMetric.spo2, spots(group, rows, now), now);
      case 'steps':
        for (final e in totals(rows, 'steps', now).entries) {
          steps[e.key] = e.value.round();
        }
        _put(HealthMetric.distance, {for (final e in totals(rows, 'distance', now).entries) e.key: [e.value]});
        _stamp('steps', rows, 'steps', now);
        _stamp(HealthMetric.distance.name, rows, 'distance', now);
      case 'energy':
        _put(HealthMetric.activeKcal, {for (final e in totals(rows, 'calories', now).entries) e.key: [e.value]});
        _stamp(HealthMetric.activeKcal.name, rows, 'calories', now);
    }
    _trim(now);
  }

  void _vital(HealthMetric m, List<VitalReading> all, DateTime now) {
    _put(m, averages(all));
    _read(m, all, now);
  }

  void _stamp(String key, List<XiaomiRow> rows, String name, DateTime now) {
    final most = now.millisecondsSinceEpoch ~/ 1000 + 600;
    final newest = [
      for (final r in rows)
        if ((_number(r.value, [name]) ?? 0) > 0 && _when(r) <= most) _when(r),
    ].fold(0, math.max);
    if (newest > 0) _seen(key, _time(newest));
  }

  void _trim(DateTime now) {
    final edge = HealthMetrics.dayKey(DateTime(now.year, now.month, now.day - keptDays));
    for (final all in days.values) {
      all.removeWhere((k, _) => k.compareTo(edge) < 0);
    }
    nights.removeWhere((k, _) => k.compareTo(edge) < 0);
    steps.removeWhere((k, _) => k.compareTo(edge) < 0);
  }

  bool takeNewer(Object? raw) {
    final other = XiaomiHealth()..load(raw);
    final fresh = other.at, held = at;
    if (fresh == null || other.owner != owner || (held != null && !fresh.isAfter(held))) return false;
    load(raw);
    return true;
  }

  Map<String, dynamic> toJson({bool recent = false}) => {
        if (at != null) 'at': at!.millisecondsSinceEpoch,
        if (owner.isNotEmpty) 'owner': owner,
        if (days.isNotEmpty) 'days': {for (final e in days.entries) e.key.name: e.value},
        if (nights.isNotEmpty) 'nights': {for (final e in nights.entries) e.key: e.value.toJson()},
        if (steps.isNotEmpty) 'steps': steps,
        for (final (k, all) in [('last', last), ('done', done)])
          if (all.isNotEmpty) k: {for (final e in all.entries) e.key: e.value.millisecondsSinceEpoch},
        if (recent && readings.isNotEmpty)
          'recent': {
            for (final e in readings.entries)
              e.key.name: [for (final r in e.value) [r.at.millisecondsSinceEpoch, r.value]],
          },
      };

  void load(Object? raw) {
    clear();
    if (raw is! Map) return;
    DateTime? time(Object? v) => v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;
    final byName = HealthMetric.values.asNameMap();
    at = time(raw['at']);
    if (raw['owner'] case final String who) owner = who;
    if (raw['days'] case final Map<dynamic, dynamic> all) {
      for (final e in all.entries) {
        if (byName[e.key] case final m? when e.value is Map) {
          days[m] = {
            for (final d in (e.value as Map).entries)
              if (d.value is List) '${d.key}': [for (final v in d.value as List) if (v is num) v.toDouble()],
          }..removeWhere((_, v) => v.isEmpty);
        }
      }
    }
    if (raw['nights'] case final Map<dynamic, dynamic> all) {
      for (final e in all.entries) {
        if (SleepNight.fromJson(e.value) case final n?) nights['${e.key}'] = n;
      }
    }
    if (raw['steps'] case final Map<dynamic, dynamic> all) {
      for (final e in all.entries) {
        if (e.value is num) steps['${e.key}'] = (e.value as num).toInt();
      }
    }
    if (raw['recent'] case final Map<dynamic, dynamic> all) {
      for (final e in all.entries) {
        final m = byName[e.key];
        final found = <VitalReading>[
          if (e.value is List)
            for (final r in e.value as List)
              if (r case [final num ms, final num value])
                (at: DateTime.fromMillisecondsSinceEpoch(ms.toInt()), value: value.toDouble()),
        ];
        if (m != null && found.isNotEmpty) readings[m] = found;
      }
    }
    for (final (k, into) in [('last', last), ('done', done)]) {
      if (raw[k] case final Map<dynamic, dynamic> all) {
        for (final e in all.entries) {
          if (time(e.value) case final t?) into['${e.key}'] = t;
        }
      }
    }
  }
}

class XiaomiSync {
  XiaomiSync(this.cloud, this.health, {this.pause = const Duration(seconds: 1)});

  final XiaomiCloud cloud;
  final XiaomiHealth health;
  final Duration pause;
  bool stopped = false;

  static const _together = 3;
  static const _again = Duration(minutes: 10);

  Future<bool> pull(DateTime now, {bool force = false, void Function()? landed}) async {
    await cloud.renew();
    if (cloud.keys.checked < XiaomiCloud.regionCheck) {
      final before = cloud.keys.region;
      final region = await cloud.findRegion();
      if (stopped) return false;
      if (region != before) health.done.clear();
    }
    final waiting = [
      for (final g in XiaomiHealth.groups.keys)
        if (force || health.done[g] == null || now.difference(health.done[g]!) >= _again) g,
    ];
    if (waiting.isEmpty) return false;
    final since = {for (final g in waiting) g: health.since(g, now)};
    XiaomiException? trouble;
    var any = false;
    var fine = false;
    Future<void> worker() async {
      while (waiting.isNotEmpty && trouble == null && !stopped) {
        final group = waiting.removeAt(0);
        try {
          final rows = await _rows(group, since[group]!, now);
          if (stopped) return;
          health
            ..add(group, rows, now, from: since[group])
            ..done[group] = now;
          fine = true;
          any |= rows.isNotEmpty;
          if (rows.isNotEmpty) landed?.call();
        } on XiaomiException catch (e) {
          if (e.trouble != XiaomiTrouble.failed) trouble = e;
        } catch (_) {
          continue;
        }
      }
    }

    await Future.wait([for (var i = 0; i < _together; i++) worker()]);
    if (stopped) return false;
    if (trouble case final t?) throw t;
    if (!fine) throw const XiaomiException(XiaomiTrouble.failed);
    health.at = now;
    return any;
  }

  static const _bucket = Duration(hours: 3);

  Future<bool> moved(DateTime now) async {
    for (final (key, name) in const [('heart_rate', 'heartRate'), ('steps', 'steps')]) {
      final seen = health.last[name];
      if (seen == null) continue;
      final rows = await cloud.between(key, seen.subtract(_bucket), now.add(const Duration(minutes: 1)));
      return rows.any((r) => !r.phone && XiaomiHealth._time(XiaomiHealth._when(r)).isAfter(seen));
    }
    return true;
  }

  Future<List<VitalReading>> readings(HealthMetric m, DateTime from, DateTime to) async {
    final group = XiaomiHealth.groupOf(m);
    if (group == null) return const [];
    await cloud.renew();
    final rows = <XiaomiRow>[];
    for (final (i, key) in XiaomiHealth.groups[group]!.indexed) {
      try {
        rows.addAll(await _twice(() => cloud.between(key, from.subtract(const Duration(days: 1)), to)));
      } on XiaomiException catch (e) {
        if (i == 0 || e.trouble != XiaomiTrouble.failed) rethrow;
      }
    }
    return [
      for (final r in XiaomiHealth.spots(group, rows, DateTime.now()))
        if (!r.at.isBefore(from) && r.at.isBefore(to)) r,
    ];
  }

  Future<List<XiaomiRow>> _twice(Future<List<XiaomiRow>> Function() ask) async {
    try {
      return await ask();
    } on XiaomiException catch (e) {
      if (e.trouble != XiaomiTrouble.failed || stopped) rethrow;
    }
    await Future<void>.delayed(pause);
    return ask();
  }

  Future<List<XiaomiRow>> _rows(String group, DateTime from, DateTime now) async {
    final to = now.add(const Duration(minutes: 1));
    final early = from.subtract(const Duration(days: 1));
    final edge = from.millisecondsSinceEpoch ~/ 1000;
    final whole = group == 'sleep' || group == 'resting';
    final rows = <XiaomiRow>[];
    XiaomiException? lost;
    for (final (i, key) in XiaomiHealth.groups[group]!.indexed) {
      try {
        final got = await _twice(() => cloud.between(key, early, to));
        rows.addAll(whole ? got : [for (final r in got) if (XiaomiHealth._when(r) >= edge) r]);
      } on XiaomiException catch (e) {
        if (e.trouble != XiaomiTrouble.failed) rethrow;
        if (i == 0) lost = e;
      }
    }
    if (group == 'sleep' || group == 'stress') {
      try {
        rows.addAll(await _twice(() => cloud.daily(group, early, to)));
      } on XiaomiException catch (e) {
        if (e.trouble != XiaomiTrouble.failed) rethrow;
      }
    }
    if (lost != null && (group != 'stress' || rows.isEmpty)) throw lost;
    return rows;
  }
}
