import 'dart:convert';
import 'dart:math' as math;

typedef FreeTime = ({int from, int to});

const kDayMinutes = 24 * 60;
const kWeekKeys = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const kFreeTimesTag = 'free-times';
const kFreeTimesVersion = 1;

class FreeWeek {
  const FreeWeek([this._days = const [[], [], [], [], [], [], []]]);

  final List<List<FreeTime>> _days;

  List<FreeTime> operator [](int day) => _days[day];

  bool get isEmpty => _days.every((d) => d.isEmpty);

  List<int> get days => [
        for (var d = 0; d < 7; d++)
          if (_days[d].isNotEmpty) d,
      ];

  FreeWeek withDay(int day, List<FreeTime> times) =>
      FreeWeek([for (var d = 0; d < 7; d++) d == day ? joined(times) : _days[d]]);

  FreeWeek put(int day, FreeTime time, {FreeTime? instead}) => withDay(day, [
        for (final t in _days[day])
          if (t != instead) t,
        time,
      ]);

  FreeWeek drop(int day, FreeTime time) => withDay(day, [
        for (final t in _days[day])
          if (t != time) t,
      ]);

  static List<FreeTime> joined(List<FreeTime> times) {
    final out = <FreeTime>[];
    for (final t in [...times]..sort((a, b) => a.from != b.from ? a.from - b.from : a.to - b.to)) {
      if (out.isNotEmpty && t.from <= out.last.to) {
        out.last = (from: out.last.from, to: math.max(out.last.to, t.to));
      } else {
        out.add(t);
      }
    }
    return List.unmodifiable(out);
  }

  FreeTime? best(int day, {int need = 0}) {
    FreeTime? top;
    for (final t in _days[day]) {
      if (t.to - t.from < need) continue;
      if (top == null || t.to - t.from >= top.to - top.from) top = t;
    }
    return top;
  }

  List<int> spread(int n, {bool Function(List<int> days)? fits}) {
    final free = days;
    if (n >= free.length) return fits == null || fits(free) ? free : const [];
    if (n < 2) return n <= 0 ? const [] : [_longest(free)];
    List<int>? best;
    var gap = 0, even = 0;
    void look(List<int> picked, int from) {
      if (picked.length == n) {
        if (fits != null && !fits(picked)) return;
        final gaps = [for (var i = 0; i < n; i++) (picked[(i + 1) % n] - picked[i] + 7) % 7];
        final least = gaps.reduce(math.min), rough = gaps.fold(0, (a, g) => a + g * g);
        if (best == null || least > gap || least == gap && rough < even) {
          best = [...picked];
          gap = least;
          even = rough;
        }
        return;
      }
      for (var i = from; i < free.length; i++) {
        look([...picked, free[i]], i + 1);
      }
    }

    look(const [], 0);
    return best ?? const [];
  }

  int _longest(List<int> free) => free.reduce((a, b) {
        int length(int d) => switch (best(d)) { final t? => t.to - t.from, _ => 0 };
        return length(b) > length(a) ? b : a;
      });

  Map<String, dynamic> toJson() => {
        for (final d in days) kWeekKeys[d]: [for (final t in _days[d]) [t.from, t.to]],
      };

  factory FreeWeek.fromJson(Object? raw) {
    if (raw is! Map) return const FreeWeek();
    return FreeWeek([
      for (final key in kWeekKeys)
        joined([
          for (final t in raw[key] is List ? raw[key] as List : const [])
            if (t is List && t.length == 2 && t[0] is int && t[1] is int)
              if (_fits(t[0] as int, t[1] as int)) (from: t[0] as int, to: t[1] as int),
        ]),
    ]);
  }

  static bool _fits(int from, int to) => from >= 0 && to > from && to <= kDayMinutes;

  static final _clock = RegExp(r'^(\d{1,2})(?::(\d{2}))?\s*(?:([ap])\.?m\.?)?$', caseSensitive: false);

  static int? _minutes(Object? raw, {bool ends = false}) {
    final m = raw is String ? _clock.firstMatch(raw.trim()) : null;
    if (m == null || m[2] == null && m[3] == null) return null;
    final half = m[3]?.toLowerCase(), minutes = int.parse(m[2] ?? '0');
    var hours = int.parse(m[1]!);
    if (minutes > 59 || half != null && (hours < 1 || hours > 12)) return null;
    if (half != null) hours = hours % 12 + (half == 'p' ? 12 : 0);
    final all = hours * 60 + minutes;
    if (ends && all == 0) return kDayMinutes;
    return all > kDayMinutes ? null : all;
  }

  static String _plain(String answer) => answer
      .replaceAll(RegExp('[\u201c\u201d\u201e\u201f\u00ab\u00bb]'), '"')
      .replaceAll(RegExp('[\u00a0\u202f\u200b\u2060\ufeff]'), ' ')
      .replaceAllMapped(RegExp(r',(\s*[}\]])'), (m) => m[1]!);

  static List<FreeTime>? _times(Object? list) {
    if (list == null) return const [];
    if (list is! List) return null;
    final times = <FreeTime>[];
    for (final t in list) {
      final a = t is Map ? _minutes(t['from']) : null, b = t is Map ? _minutes(t['to'], ends: true) : null;
      if (a == null || b == null || !_fits(a, b)) return null;
      times.add((from: a, to: b));
    }
    return joined(times);
  }

  static FreeWeek? read(String text) {
    final answer = _plain(text);
    final from = answer.indexOf('{'), to = answer.lastIndexOf('}');
    if (from < 0 || to <= from) return null;
    final Object? raw;
    try {
      raw = jsonDecode(answer.substring(from, to + 1));
    } on FormatException {
      return null;
    }
    if (raw is! Map || raw['gymmane'] != kFreeTimesTag || '${raw['version']}' != '$kFreeTimesVersion') return null;
    final given = raw['days'];
    if (given is! Map) return null;
    final out = <List<FreeTime>>[];
    for (final key in kWeekKeys) {
      final times = _times(given[key]);
      if (times == null) return null;
      out.add(times);
    }
    final week = FreeWeek(out);
    return week.isEmpty ? null : week;
  }
}

const freeTimesPrompt = '''I use a fitness app called GymMane. Help me list the times I'm free to exercise in a normal week.

Ask me one short question at a time, day by day, until you know. Ask about work, classes, travel, sleep and meals. A day can have several free times, or none. Never guess a time.

Then show me the week in plain words and let me fix it. When I say it's right, answer with only this JSON and nothing else, with my times in place of the examples:

{"gymmane":"free-times","version":1,"days":{"Mon":[{"from":"03:00","to":"04:00"},{"from":"20:00","to":"21:00"}],"Tue":[{"from":"17:00","to":"19:00"}],"Wed":[],"Thu":[],"Fri":[],"Sat":[],"Sun":[]}}

Rules:
- Keep all seven days, with these names. A day with no free time is [].
- Times are in 24-hour clock, like 03:00 or 20:00. The end of the day is 24:00.
- "to" is always later than "from". A free time that goes past midnight is split in two, one on each day.
- Times on the same day never overlap and go from early to late.''';
