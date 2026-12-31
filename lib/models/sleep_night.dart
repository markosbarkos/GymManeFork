enum SleepStage {
  asleep,
  awake,
  light,
  deep,
  rem;

  static SleepStage of(num code) => values[code.toInt().clamp(0, values.length - 1)];
}

typedef SleepPart = ({DateTime start, DateTime end, SleepStage stage});

typedef SleepSpan = ({DateTime start, DateTime end});

class SleepNight {
  SleepNight({
    required this.start,
    required this.end,
    required this.parts,
    this.napMinutes = 0,
    this.naps = const [],
  });

  final DateTime start;
  final DateTime end;
  final List<SleepPart> parts;
  final int napMinutes;
  final List<SleepSpan> naps;

  bool get staged => parts.any((p) => p.stage.index >= SleepStage.light.index);

  int get inBed => end.difference(start).inMinutes;

  int minutesOf(SleepStage stage) => minutesIn({stage});

  int minutesIn(Set<SleepStage> stages) {
    var ms = 0;
    for (final p in parts) {
      if (stages.contains(p.stage)) ms += p.end.difference(p.start).inMilliseconds;
    }
    return (ms / 60000).round();
  }

  int get awakeMinutes => minutesOf(SleepStage.awake);

  int get asleepMinutes {
    var ms = 0;
    for (final p in parts) {
      if (p.stage != SleepStage.awake) ms += p.end.difference(p.start).inMilliseconds;
    }
    return (ms / 60000).round();
  }

  int get totalMinutes => asleepMinutes + napMinutes;

  int shareIn(Set<SleepStage> stages) {
    final whole = asleepMinutes + (stages.contains(SleepStage.awake) ? awakeMinutes : 0);
    return whole <= 0 ? 0 : (minutesIn(stages) / whole * 100).round();
  }

  SleepStage? stageAt(DateTime time) {
    if (time.isBefore(start) || time.isAfter(end)) return null;
    for (final p in parts) {
      if (time.isBefore(p.end)) return time.isBefore(p.start) ? null : p.stage;
    }
    return parts.lastOrNull?.stage;
  }

  Map<String, dynamic> toJson() => {
        's': start.millisecondsSinceEpoch,
        'e': end.millisecondsSinceEpoch,
        if (napMinutes > 0) 'n': napMinutes,
        if (naps.isNotEmpty)
          'p': [
            for (final n in naps) [n.start.millisecondsSinceEpoch, n.end.millisecondsSinceEpoch],
          ],
        'g': [
          for (final p in parts) [p.start.millisecondsSinceEpoch, p.end.millisecondsSinceEpoch, p.stage.index],
        ],
      };

  static SleepNight? fromJson(Object? raw) {
    if (raw is! Map || raw['s'] is! num || raw['e'] is! num) return null;
    DateTime at(Object? v) => DateTime.fromMillisecondsSinceEpoch((v as num).toInt());
    return SleepNight(
      start: at(raw['s']),
      end: at(raw['e']),
      napMinutes: (raw['n'] as num?)?.toInt() ?? 0,
      naps: [
        for (final n in (raw['p'] as List?) ?? const [])
          if (n is List && n.length == 2 && n.every((x) => x is num)) (start: at(n[0]), end: at(n[1])),
      ],
      parts: [
        for (final g in (raw['g'] as List?) ?? const [])
          if (g is List && g.length == 3 && g.every((x) => x is num))
            (start: at(g[0]), end: at(g[1]), stage: SleepStage.of(g[2] as num)),
      ],
    );
  }

  static Map<String, SleepNight> fromRows(List<List<double>> rows, String Function(DateTime) dayKey) {
    DateTime at(double ms) => DateTime.fromMillisecondsSinceEpoch(ms.round());
    final sessions = <(double, double), List<SleepPart>>{};
    for (final r in rows) {
      if (r.length < 5 || r[1] <= r[0]) continue;
      final from = r[2] < r[0] ? r[0] : r[2];
      final to = r[3] > r[1] ? r[1] : r[3];
      final parts = sessions[(r[0], r[1])] ??= [];
      if (to > from) parts.add((start: at(from), end: at(to), stage: SleepStage.of(r[4])));
    }
    final all = [
      for (final e in sessions.entries)
        if (_tidy(e.value) case final parts when parts.isNotEmpty)
          SleepNight(start: at(e.key.$1), end: at(e.key.$2), parts: parts),
    ]..sort((a, b) {
        if (a.staged != b.staged) return a.staged ? -1 : 1;
        return b.inBed.compareTo(a.inBed);
      });
    final kept = <SleepNight>[];
    for (final n in all) {
      if (kept.every((k) => !n.start.isBefore(k.end) || !n.end.isAfter(k.start))) kept.add(n);
    }
    final byDay = <String, List<SleepNight>>{};
    for (final n in _joined(kept)) {
      (byDay[dayKey(n.end)] ??= []).add(n);
    }
    return {for (final e in byDay.entries) e.key: _dayOf(e.value)};
  }

  bool _holds(SleepNight n) => !n.start.isBefore(start) && !n.end.isAfter(end);

  static Map<String, SleepNight> withoutPieces(Map<String, SleepNight> all, String Function(DateTime) dayKey) => {
        for (final MapEntry(key: day, value: n) in all.entries)
          if (all[dayKey(DateTime(n.end.year, n.end.month, n.end.day + 1))]?._holds(n) != true) day: n,
      };

  static List<SleepPart> _tidy(List<SleepPart> raw) {
    final parts = [...raw]..sort((a, b) => a.start.compareTo(b.start));
    final out = <SleepPart>[];
    for (final p in parts) {
      final last = out.lastOrNull;
      final start = last != null && p.start.isBefore(last.end) ? last.end : p.start;
      if (!p.end.isAfter(start)) continue;
      if (last != null && last.stage == p.stage && start.difference(last.end).inMinutes < 1) {
        out[out.length - 1] = (start: last.start, end: p.end, stage: p.stage);
      } else {
        out.add((start: start, end: p.end, stage: p.stage));
      }
    }
    return out;
  }

  static const _sameNight = Duration(minutes: 90);

  static List<SleepNight> _joined(List<SleepNight> nights) {
    final sorted = [...nights]..sort((a, b) => a.start.compareTo(b.start));
    final groups = <SleepNight>[];
    for (final n in sorted) {
      final last = groups.lastOrNull;
      if (last == null || n.start.difference(last.end) > _sameNight) {
        groups.add(n);
        continue;
      }
      groups[groups.length - 1] = SleepNight(
        start: last.start,
        end: n.end,
        parts: [
          ...last.parts,
          if (n.start.isAfter(last.end)) (start: last.end, end: n.start, stage: SleepStage.awake),
          ...n.parts,
        ],
      );
    }
    return groups;
  }

  static SleepNight _dayOf(List<SleepNight> groups) {
    final main = groups.reduce((a, b) => b.asleepMinutes > a.asleepMinutes ? b : a);
    final naps = [for (final g in groups) if (!identical(g, main)) g];
    return SleepNight(
      start: main.start,
      end: main.end,
      parts: main.parts,
      napMinutes: naps.fold(0, (n, g) => n + g.asleepMinutes),
      naps: [for (final g in naps) if (g.asleepMinutes > 0) (start: g.start, end: g.end)],
    );
  }
}
