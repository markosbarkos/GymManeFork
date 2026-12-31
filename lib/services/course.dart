import 'dart:math' as math;

import '../catalog/course_moves.dart';
import '../catalog/exercise_catalog.dart';
import '../models/day_clock.dart';
import '../models/live_session.dart';

const kPartSteps = 20;
const kJustRight = 0.78;
const kCourseLimit = 1.04;
const kCourseRest = 75;
const kCourseShortRest = 60;
const kCourseLongRest = 120;
const kCourseCutRest = 30;
const kRestShift = 45;
const kRestChange = 10;
const kCourseMostRest = [90, 105, 120];
const kCourseShortSet = 10;
const kCourseEasySet = 15;
const kCourseLongSet = 60;
const kCourseGoodWorkouts = [6, 4, 3];
const kCourseStartWorkouts = [4, 3, 2];
const kEaseStep = 1.046;
const kEaseReach = 4;
const kEaseRest = 10;
const kBackWorkouts = 4;
const kLightDays = 7;
const kStallDays = 21;
const kEaseMost = 8.0;
const kFarStep = 2;
const kFarSets = 8;
const kLastEasy = 7.0;
const kDoneWhole = 0.99;
const kDoneLittle = 0.6;
const kDownWorkouts = 8;
const kDownSeconds = 40;
const kLessRest = 5;
const _moreSeconds = 3;
const _slowTo = [20, 30, 40, 50];
const _easeStays = 0.9;
const _easeLeast = 0.25;
const _leastSkill = 0.7;
const _softMost = 20;
const _ownedMost = 60;
const _ownedReps = 30;
const _softFor = Duration(hours: 12);
const kCourseLongSide = 45;
const kUnderweight = 18.5;
const kUnderweightYoung = 15.0;
const kObese = 30.0;
const kCourseMid = 40;
const kCourseOld = 65;
const kNextMost = 9;
const kOwnedDays = 84;
const _logMost = 400;
const _stepMost = 100000;
const _workoutNotes = {'step', 'stay', 'good', 'balance'};

enum CourseKind { learn, second, longer, shorter, sets, move, again, fresh, all }

enum CourseSay { easy, normal, hard }

enum CourseWait { later, tired, busy }

class CourseStep {
  const CourseStep(this.at, this.part, this.kind, this.rungs, this.laps, this.ages, this.sets, this.rest, this.fresh,
      {required this.longer, this.more = 0, this.extra = const {}, this.down = const {}});

  final int at;
  final int part;
  final CourseKind kind;
  final List<int> rungs;
  final List<int> laps;
  final List<int> ages;
  final int sets;
  final int rest;
  final CourseSlot? fresh;
  final List<int> longer;
  final int more;
  final Set<CourseSlot> extra;
  final Set<CourseSlot> down;

  int get far => math.max(0, part - kCourseRungs + 1);

  int get inPart => (at - 1) % kPartSteps;

  CourseSlot? get first => part < kCourseRungs - 1 ? fresh : null;

  CourseSlot get focus => CourseSlot.values[inPart ~/ 4];

  int rungOf(CourseSlot slot) => rungs[slot.index];

  int lapOf(CourseSlot slot) => laps[slot.index];

  int secondsOf(CourseSlot slot) => down.contains(slot)
      ? kDownSeconds
      : math.min(kCourseLongSet, 20 + 5 * longer[slot.index] + kFarStep * far + more);

  int setsOf(CourseSlot slot, int most) {
    final third = part == kCourseRungs && slot.index < (inPart + 1) ~/ 4 ? 1 : 0;
    final usual = sets + third + (far >= kFarSets && slot != CourseSlot.core ? 1 : 0);
    final here = (part >= 3 && slot == focus ? 1 : 0) + (extra.contains(slot) ? 1 : 0);
    return math.min(most, math.max(1, math.min(most - 1, usual)) + here);
  }

  CourseStep _as(CourseKind kind, {int? more, Set<CourseSlot>? extra}) =>
      CourseStep(at, part, kind, rungs, laps, ages, sets, rest, null,
          longer: longer, more: more ?? this.more, extra: extra ?? this.extra, down: down);

  CourseStep get same => _as(CourseKind.again);

  CourseStep called(CourseKind kind) => kind == this.kind
      ? this
      : switch (kind) {
          CourseKind.longer => _as(kind, more: _moreSeconds, extra: const {}),
          CourseKind.sets => _as(kind, more: 0, extra: _pair(part, focus.index + 1 + inPart % 4)),
          _ => this,
        };

  CourseStep lower(Map<CourseSlot, int> to) => CourseStep(
        at,
        part,
        to.containsKey(fresh) ? CourseKind.again : kind,
        [for (final slot in CourseSlot.values) math.min(rungOf(slot), to[slot] ?? kCourseRungs)],
        [for (final slot in CourseSlot.values) to.containsKey(slot) ? 0 : lapOf(slot)],
        ages,
        sets,
        rest,
        to.containsKey(fresh) ? null : fresh,
        longer: longer,
        more: more,
        extra: extra,
        down: to.keys.toSet(),
      );
}

Set<CourseSlot> _pair(int part, int at) {
  final from = part < 3 ? at : at + 1;
  return {for (final i in [from, from + 2]) CourseSlot.values[i % CourseSlot.values.length]};
}

int _rung(int level) => math.min(level, kCourseRungs - 1);

int _lap(int level) => math.max(0, level - kCourseRungs + 1);

int _longerSteps(CourseSlot slot, int part, int s, bool moved) => moved
    ? math.max(0, s ~/ 4 - slot.index - 1)
    : s ~/ 4 + (part == 0 ? 0 : CourseSlot.values.length - 1 - slot.index);

CourseStep courseStep(int at) {
  final part = (at - 1) ~/ kPartSteps, s = (at - 1) % kPartSteps, turn = s % 4;
  final moved = (s + 1) ~/ 4;
  final kind = at == 1
      ? CourseKind.learn
      : s == 0
          ? (part < kCourseRungs ? CourseKind.all : CourseKind.fresh)
          : at == 3
              ? CourseKind.second
              : const [CourseKind.longer, CourseKind.shorter, CourseKind.sets, CourseKind.move][turn];
  return CourseStep(
    at,
    part,
    kind,
    [for (final slot in CourseSlot.values) _rung(slot.index < moved ? part + 1 : part)],
    [for (final slot in CourseSlot.values) _lap(slot.index < moved ? part + 1 : part)],
    [
      for (final slot in CourseSlot.values)
        slot.index < moved
            ? s - (4 * slot.index + 3)
            : part == 0
                ? s
                : s + kPartSteps - (4 * slot.index + 3),
    ],
    (at < 3 ? 1 : 2) + (part > kCourseRungs ? 1 : 0),
    turn == 1 ? kCourseShortRest : math.max(kCourseShortRest, kCourseRest - math.max(0, part - kCourseRungs + 1)),
    turn == 3 ? CourseSlot.values[moved - 1] : null,
    longer: [for (final slot in CourseSlot.values) _longerSteps(slot, part, s, slot.index < moved)],
    extra: kind == CourseKind.sets ? _pair(part, s ~/ 4) : const {},
  );
}

int courseGentle({required int age, required double bmi}) => math.min(
    2,
    (age >= kCourseOld ? 2 : (age >= kCourseMid ? 1 : 0)) +
        (bmi >= kObese || bmi > 0 && bmi < (age < 18 ? kUnderweightYoung : kUnderweight) ? 1 : 0));

int courseTop(int gentle) => const [kCourseRungs - 1, 3, 2][gentle];

int courseMost({required int age, required int gentle}) => age < 18 || gentle > 1 ? 3 : 5 - gentle;

int courseDays(CourseStep step, int free, {int gentle = 0}) {
  final late = step.inPart >= kPartSteps ~/ 2;
  final want = switch (step.part) { 0 => 2, 1 => late || gentle < 1 ? 3 : 2, 2 => late ? 4 : 3, _ => 4 };
  return math.min(want, math.max(1, free));
}

int longestSet(double? own, {required bool hold, required bool sided}) {
  final long = sided ? kCourseLongSide : kCourseLongSet;
  if (own == null || own <= kLastEasy) return long;
  final most = kCourseLongSet * math.pow(kLastEasy / own, 2);
  return math.min(long, (hold ? most / 2 : most).round());
}

double hardnessToday({required double own, required num seconds, required int sets, required int rest}) =>
    own * math.sqrt(seconds / 20) * math.pow(sets / 2, 0.3) * math.pow(75 / math.max(15, rest), 0.2);

double _nine(double v) => (v * 1e9).roundToDouble() / 1e9;

typedef CourseOwned = ({double kg, int reps, DateTime at, String spot});

class CourseEase {
  const CourseEase(this.from, this.by, {this.steps});

  final int from;
  final double by;
  final int? steps;

  bool covers(int step) => step >= from && (steps == null || step < from + steps!);

  double at(int step) => !covers(step) ? 0 : (steps == kEaseReach ? by * (1 - (step - from) / kEaseReach) : by);
}

class CourseShift {
  const CourseShift(this.after, this.by);

  final int after;
  final int by;
}

typedef CourseCheck = bool Function(int n, CourseStep step, CourseStep was);

typedef CourseResult = ({
  int? answer,
  bool early,
  bool badNight,
  bool hungry,
  Map<String, double> did,
});

class Course {
  Course({required this.made}) : exact = made;

  final DateTime made;
  int step = 1;
  int good = 0;
  int cut = 0;
  int best = 1;
  int parts = 0;
  int quick = 0;
  int count = 0;
  int last = 0;
  int same = 0;
  double size = 0;
  double once = 0;
  int restBy = 0;
  final Map<BreakKind, int> cutBy = {};
  int back = 0;
  int goal = 0;
  int rowsFrom = 1;
  bool off = false;
  bool brisk = false;
  bool waited = false;
  bool fits = true;
  CourseCheck? comesTrue;
  final List<CourseEase> eases = [];
  final List<CourseShift> shifts = [];
  final Map<String, double> skill = {};
  final Map<String, int> skips = {};
  final Map<int, CourseKind> names = {};
  final Map<String, String> liked = {};
  final Map<String, int> likedAt = {};
  final Set<String> learned = {};
  final Map<String, (DateTime, int)> short = {};
  final Map<CourseSlot, (int, int)> down = {};
  final Map<String, CourseOwned> owned = {};
  final List<int> felts = [];
  final List<DateTime> soft = [];
  DateTime? exact;
  List<String> left = [];
  String spot = '';
  DateTime? due;
  DateTime? lightUntil;
  DateTime? easyWeek;
  DateTime? up;
  DateTime? sick;
  DateTime? askAt;
  CourseWait? wait;
  CourseSay? say;
  DateTime? saidOn;
  WorkoutSession? open;
  final List<List<Object?>> log = [];

  void startSlow(int gentle) {
    if (gentle < 1) return;
    eases.addAll([for (final to in _slowTo) CourseEase(1, -gentle / _slowTo.length, steps: to)]);
  }

  void note(DateTime now, String what, [Object? value, List<int> more = const []]) {
    log.add([now.millisecondsSinceEpoch ~/ 1000, what, ?value, ...more]);
    if (log.length > _logMost) log.removeRange(0, log.length - _logMost);
  }

  void nameStep() {
    names.removeWhere((n, kind) => n != step && kind == _stepAt(n).kind);
    names[step] ??= _namedAt(step).kind;
  }

  CourseStep _namedAt(int n) {
    final own = _stepAt(n);
    return n < 2 || own.kind == CourseKind.again ? own : _named(n, own, _stepAt(n - 1));
  }

  CourseStep stepAt(int n) {
    final step = _namedAt(n);
    final to = n == this.step && down.isNotEmpty ? _lowerNow : const <CourseSlot, int>{};
    return to.isEmpty ? step : step.lower(to);
  }

  Map<CourseSlot, int> get _lowerNow =>
      {for (final MapEntry(key: slot, value: (until, rung)) in down.entries) if (count < until) slot: rung};

  CourseStep _named(int n, CourseStep step, CourseStep was) {
    if (names[n] case final kind?) return step.called(kind);
    final ease = _easeAt(n);
    bool holds(CourseStep s) => n < this.step || (comesTrue?.call(n, s, was) ?? true);
    var out = step.fresh == null || holds(step) ? step : step.called(CourseKind.longer);
    if (out.kind == CourseKind.shorter && (_restOf(out, ease) > _restOf(was, ease) - kLessRest || !holds(out))) {
      out = step.called(CourseKind.longer);
    }
    if (out.kind == CourseKind.longer &&
        !CourseSlot.values.any((slot) => _easedSeconds(out, slot, ease) > _easedSeconds(was, slot, ease) + 1)) {
      out = step.called(CourseKind.sets);
    }
    final adds = out.kind == CourseKind.sets || out.kind == CourseKind.second;
    return adds && !holds(out) ? step.called(CourseKind.longer) : out;
  }

  double _easedSeconds(CourseStep step, CourseSlot slot, double ease) =>
      math.min(kCourseLongSet, step.secondsOf(slot) * math.pow(kEaseStep, 2 * ease)).toDouble();

  int _restOf(CourseStep step, double ease, {BreakKind? kind}) {
    final lifts = kind == BreakKind.lift || kind == BreakKind.bigLift;
    final own = lifts && step.inPart % 4 != 1 ? kCourseRest : step.rest;
    final usual = own - kEaseRest * ease;
    return ((lifts ? math.max(kCourseShortRest, usual) : usual) + _restShift(kind))
        .round()
        .clamp(kCourseCutRest, restMost(step));
  }

  int _restShared(BreakKind? kind) => kind == BreakKind.bigLift ? math.max(0, restBy) : restBy;

  int _restShift(BreakKind? kind) => (_restShared(kind) + (cutBy[kind] ?? 0)).clamp(-kRestShift, kRestShift);

  bool cutsShort(BreakKind kind) => _restShift(kind) < 0;

  int restMost(CourseStep step) => kCourseMostRest[math.min(step.part, kCourseMostRest.length - 1)];

  bool cutBreaks(BreakKind kind) {
    if (_restShift(kind) <= -kRestShift) return false;
    cutBy[kind] = math.max(-kRestShift - _restShared(kind), (cutBy[kind] ?? 0) - kRestChange);
    return true;
  }

  bool easeBreaks(BreakKind kind, int by) {
    final cut = cutBy[kind] ?? 0;
    if (cut >= 0) return false;
    cut + by < 0 ? cutBy[kind] = cut + by : cutBy.remove(kind);
    return true;
  }

  void waitLonger() => restBy = math.min(kRestShift, restBy + kRestChange);

  CourseStep _stepAt(int n) {
    var m = n;
    var again = false;
    for (final s in shifts.reversed) {
      if (m <= s.after) continue;
      if (s.by > 0 && m <= s.after + s.by) {
        m = s.after;
        again = true;
      } else {
        m -= s.by;
      }
    }
    final step = courseStep(math.max(1, m));
    return again ? step.same : step;
  }

  CourseStep get now => stepAt(step);

  int get part => _stepAt(step).part;

  int get partsDone => math.max(parts, stepAt(best).part);

  int partStart(int part) {
    var n = part * kPartSteps + 1;
    while (n > 1 && stepAt(n - 1).part >= part) {
      n--;
    }
    while (stepAt(n).part < part) {
      n++;
    }
    return n;
  }

  int levelOf(int n, CourseSlot slot) => switch (_stepAt(n)) { final s => s.rungOf(slot) + s.lapOf(slot) };

  double _easeAt(int n) => eases.fold(0.0, (a, e) => a + e.at(n));

  double easeAt(int n) => _easeAt(n) + (n == step ? once : 0);

  int restAt(int n) => restOf(stepAt(n), n);

  int restOf(CourseStep step, int n, {BreakKind? kind}) => _restOf(step, easeAt(n), kind: kind);

  double secondsAt(int n, CourseSlot slot, {double? own, double? mainOwn, String? id, int? base, bool known = true}) {
    final other = own == null || mainOwn == null || own <= 0 ? 1.0 : (mainOwn / own) * (mainOwn / own);
    final mine = skill[id] ?? 1, ease = known ? easeAt(n) : math.min(0.0, easeAt(n));
    return ((base ?? stepAt(n).secondsOf(slot)) * other * math.pow(kEaseStep, 2 * ease) * mine * mine)
        .clamp(kCourseShortSet, kCourseLongSet)
        .toDouble();
  }

  double levelAt(int n, CourseSlot slot, double mainOwn) {
    final s = stepAt(n);
    return hardnessToday(own: mainOwn, seconds: s.secondsOf(slot), sets: math.max(2, s.sets), rest: s.rest) /
        kJustRight *
        math.pow(kEaseStep, easeAt(n));
  }

  int needed(int pace) => neededAt(step, pace);

  int neededAt(int n, int pace) {
    if (n < quick) return 1;
    final all = stepAt(n).part == 0 ? kCourseStartWorkouts : kCourseGoodWorkouts;
    return math.max(1, all[pace.clamp(0, 2)] - (n == step ? cut : 0));
  }

  bool get _strained => felts.where((f) => f < 0).length > 1;

  void finish(CourseResult r, {required int pace, required DateTime now, bool longest = false}) {
    count++;
    exact ??= now;
    once = 0;
    if (say == CourseSay.easy || back > kBackWorkouts ~/ 2) _markSoft(now);
    if (back > 0) back--;
    _learn(r);
    _stumble(r.did, now, hard: (r.answer ?? 0) < 0);
    if (r.answer != null || !r.early) felts.add(r.answer ?? 0);
    if (felts.length > 3) felts.removeAt(0);
    if (r.answer case final f?) {
      _balance(f, _halved(f, r.badNight), now, did: r.did);
    }
    if (r.early || (r.answer ?? 0) < 0) {
      note(now, 'stay', step);
      return;
    }
    good++;
    if ((r.answer ?? 0) > 0) cut++;
    if (longest && r.answer == 0 && cut == 0 && needed(pace) > 2) cut = 1;
    if (good < needed(pace)) {
      note(now, 'good', good);
      return;
    }
    if (r.hungry && step >= quick && !waited || _strained && stepAt(step + 1).fresh != null) {
      good = math.max(0, needed(pace) - 1);
      waited = true;
      note(now, 'wait', step);
      return;
    }
    final part = stepAt(step).part;
    step++;
    if (stepAt(step).part > part) brisk = true;
    up = now;
    good = cut = 0;
    waited = false;
    if (step >= quick) quick = 0;
    best = math.max(best, step);
    _settleEases(fades: true);
    names.remove(step);
    nameStep();
    note(now, 'step', step);
  }

  void _markSoft(DateTime now) {
    soft.add(now);
    if (soft.length > _softMost) soft.removeAt(0);
  }

  bool wasSoft(DateTime at) => soft.any((t) => !at.isAfter(t) && t.difference(at) < _softFor);

  bool _halved(int f, bool badNight) => f < 0 ? badNight || say == CourseSay.hard : say == CourseSay.easy;

  void _stumble(Map<String, double> did, DateTime now, {required bool hard}) {
    down.removeWhere((_, d) => count >= d.$1);
    for (final MapEntry(key: id, value: part) in did.entries) {
      final weak = part < kDoneLittle || hard && _onlyFew(id);
      if (part >= kDoneWhole && !weak) {
        final missed = soft.lastOrNull == now ? short.remove(id) : null;
        missed == null ? short.remove(id) : short[id] = (missed.$1, 0);
        continue;
      }
      final times = weak ? (short[id]?.$2 ?? 0) + 1 : 0;
      short[id] = (now, times > 1 ? 0 : times);
      if (times > 1) _goDown(id, now);
    }
  }

  bool _onlyFew(String id) {
    final all = [...?open?.exercises.where((e) => e.id == id)];
    final sets = [for (final e in all) for (final st in e.sets) if (st.counts && st.done) st];
    final few = kSlowReps.contains(id) ? 2 : 4;
    return sets.isNotEmpty && sets.every((st) => st.sec == null ? st.weakReps < few : st.sec! < kCourseEasySet);
  }

  void _goDown(String id, DateTime now) {
    final step = this.now;
    final base = open?.course?.bases[id] ?? liked.entries.where((e) => e.value == id).firstOrNull?.key ?? id;
    for (final slot in CourseSlot.values) {
      final rungs = kCourseLadder[slot]!, lap = step.lapOf(slot);
      final later = lap > 0 && {...?kCourseWeights[slot], ...kCourseLater[slot]!}.contains(base);
      final own = rungs.take(step.rungOf(slot) + 1).toList().lastIndexWhere((r) => r.contains(base));
      final at = own < 0 && later ? kCourseRungs - 1 : own;
      if (at < 1) continue;
      down[slot] = (count + kDownWorkouts, at - 1);
      learned.remove(id);
      skips.remove(base);
      note(now, 'down', base);
      return;
    }
  }

  void _learn(CourseResult r) {
    for (final MapEntry(key: id, value: did) in r.did.entries) {
      final was = skill[id] ?? 1;
      final felt = kJustRight + 0.35 * (1 - did.clamp(0.0, 1.0));
      final now = did < kDoneWhole
          ? was * math.pow(kJustRight / felt, 0.27)
          : was * switch (r.answer ?? 0) { > 0 => 1.015, 0 => 1.005, _ => 1 };
      skill[id] = _nine(now.clamp(_leastSkill, 1.4).toDouble());
    }
  }

  void lift(String id) => skill[id] = _nine(math.min(1.4, (skill[id] ?? 1) * 1.01));

  void feel(int answer, {required bool badNight, required DateTime now}) =>
      _balance(answer, _halved(answer, badNight), now);

  void _balance(int f, bool half, DateTime now, {Map<String, double> did = const {}}) {
    if (f == 0) {
      last = same = 0;
      size = 0;
      return;
    }
    final turned = last != 0 && f != last;
    same = f == last ? same + 1 : 1;
    size = last == 0
        ? 1
        : turned
            ? math.max(0.5, size / 2)
            : math.min(2.0, size * 1.5);
    last = f;
    final weak = [if (f < 0 && !half) for (final MapEntry(:key, :value) in did.entries) if (value < kDoneWhole) key];
    final some = weak.isNotEmpty && weak.length < did.length;
    final by = _nine(f * size * (half || some ? 0.5 : 1));
    if (some) {
      for (final id in weak) {
        skill[id] = _nine(math.max(_leastSkill, (skill[id] ?? 1) * math.pow(kEaseStep, by)));
      }
    }
    if (turned) {
      once = by;
    } else {
      final before = [if (same == 1) for (final e in eases) if (e.steps == kEaseReach && e.from == step) e];
      eases.removeWhere(before.contains);
      final more = before.fold(0.0, (n, e) => e.by * by > 0 ? n + e.by : n);
      eases.add(CourseEase(step, _nine((by + more).clamp(-2.0, 2.0)), steps: same > 1 ? null : kEaseReach));
      _settleEases();
    }
    note(now, 'balance', by);
    if (same < 3) return;
    same = 0;
    if (f < 0 && stepAt(step + 1).kind == CourseKind.again) {
      step = math.max(1, step - 1);
      good = cut = 0;
      nameStep();
      note(now, 'step back', step);
      return;
    }
    var after = step;
    if (f > 0) {
      while (after < 3 || stepAt(after + 1).fresh != null) {
        after++;
      }
    }
    shifts.add(CourseShift(after, -f));
    _settleShifts();
    note(now, f > 0 ? 'step out' : 'step in', after);
  }

  void _settleEases({bool fades = false}) {
    final all = eases.where((e) => e.steps == null).fold(0.0, (a, e) => a + e.by);
    final lasting = fades && all < 0 ? (all > -_easeLeast ? 0 : all * _easeStays) : all;
    eases.removeWhere((e) => e.steps == null || e.from > step || e.from + e.steps! <= step);
    if (lasting != 0) eases.insert(0, CourseEase(1, _nine(lasting.clamp(-kEaseMost, kEaseMost).toDouble())));
  }

  void _settleShifts() {
    final reached = math.max(step, quick);
    final waits = [for (final s in shifts) if (s.by > 0 && s.after >= reached) s];
    if (waits.length < 2) return;
    final next = waits.reduce((a, b) => b.after <= a.after ? b : a);
    shifts.removeWhere((s) => !identical(s, next) && waits.contains(s));
  }

  void owns(String id, CourseOwned most) {
    owned
      ..remove(id)
      ..[id] = most;
    if (owned.length > _ownedMost) owned.remove(owned.keys.first);
  }

  static int _farGone(int days) => days <= 7 ? 0 : (days <= 28 ? 1 : (days <= 90 ? 2 : 3));

  void missed(int days, DateTime now) {
    if (_farGone(days) == 0) return;
    note(now, 'missed', days, [step, good, cut, quick]);
    lightUntil = now.add(const Duration(days: kLightDays));
    if (_farGone(days) == 1) return;
    quick = math.max(quick, step);
    step = _farGone(days) == 2 ? math.max(1, step - kPartSteps) : 1;
    good = cut = 0;
    _settleEases();
  }

  bool missesMore(int days, DateTime since) {
    final from = since.millisecondsSinceEpoch ~/ 1000;
    var known = 0;
    for (final l in log.reversed) {
      if (_secondOf(l) <= from) break;
      if (l case [_, 'missed' || 'better', final num n, ...]) known = math.max(known, n.toInt());
    }
    return _farGone(days) > _farGone(known);
  }

  DateTime? get lastNoted => log.reversed
      .where((l) => _workoutNotes.contains(l.elementAtOrNull(1)))
      .map((l) => DateTime.fromMillisecondsSinceEpoch(_secondOf(l) * 1000))
      .firstOrNull;

  static int _secondOf(List<Object?> line) => switch (line.firstOrNull) { final num n => n.toInt(), _ => 0 };

  void setRight(DateTime now) {
    final today = dayOf(now), soon = now.add(const Duration(hours: 1));
    bool ahead(DateTime? d, [int days = 0]) =>
        d != null && dayOf(d).isAfter(DateTime(today.year, today.month, today.day + days));
    _undoAhead(soon);
    if (ahead(due, kNextMost)) due = today;
    if (ahead(lightUntil, kLightDays)) lightUntil = null;
    if (ahead(easyWeek)) easyWeek = null;
    if (ahead(saidOn)) saidOn = null;
    if (ahead(askAt)) askAt = null;
    if (up?.isAfter(soon) ?? false) up = now;
    if (sick?.isAfter(soon) ?? false) sick = now;
    owned.removeWhere((_, most) => most.at.isAfter(soon));
  }

  void _undoAhead(DateTime soon) {
    final most = soon.millisecondsSinceEpoch ~/ 1000;
    for (var i = log.length - 1; i >= 0 && _secondOf(log[i]) > most && !_workoutNotes.contains(log[i].elementAtOrNull(1)); i--) {
      if (log[i] case [_, 'missed', _, final num at, final num was, final num less, final num fast]) {
        step = at.toInt().clamp(1, _stepMost);
        good = was.toInt().clamp(0, _stepMost);
        cut = less.toInt().clamp(0, _stepMost);
        quick = fast.toInt().clamp(0, _stepMost);
        lightUntil = null;
        log.removeAt(i);
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'v': 1,
        'made': made.toIso8601String(),
        'at': step,
        if (good > 0) 'good': good,
        if (cut > 0) 'cut': cut,
        'best': best,
        if (quick > 0) 'quick': quick,
        'n': count,
        if (last != 0) 'last': last,
        if (same > 0) 'same': same,
        if (size > 0) 'size': size,
        if (once != 0) 'once': once,
        if (restBy != 0) 'rest': restBy,
        if (cutBy.isNotEmpty) 'cutBy': {for (final MapEntry(key: kind, value: by) in cutBy.entries) kind.name: by},
        if (back > 0) 'back': back,
        if (goal > 0) 'goal': goal,
        'row': rowsFrom,
        if (parts > 0) 'parts': parts,
        if (off) 'off': true,
        if (brisk) 'brisk': true,
        if (waited) 'waited': true,
        if (fits) 'fits': true,
        if (names.isNotEmpty) 'names': {for (final MapEntry(key: n, value: kind) in names.entries) '$n': kind.index},
        if (eases.isNotEmpty) 'ease': [for (final e in eases) [e.from, e.by, ?e.steps]],
        if (shifts.isNotEmpty) 'shift': [for (final s in shifts) [s.after, s.by]],
        if (skill.isNotEmpty) 'skill': skill,
        if (skips.isNotEmpty) 'skips': skips,
        if (liked.isNotEmpty) 'liked': liked,
        if (likedAt.isNotEmpty) 'likedAt': likedAt,
        if (learned.isNotEmpty) 'known': [...learned],
        if (short.isNotEmpty)
          'short': {for (final MapEntry(key: id, value: (at, times)) in short.entries) id: [at.toIso8601String(), times]},
        if (down.isNotEmpty) 'down': {for (final MapEntry(key: s, value: (n, rung)) in down.entries) s.name: [n, rung]},
        if (owned.isNotEmpty)
          'owned': {
            for (final MapEntry(key: id, value: o) in owned.entries) id: [o.kg, o.reps, o.at.toIso8601String(), o.spot],
          },
        if (felts.isNotEmpty) 'felt': felts,
        if (soft.isNotEmpty) 'soft': [for (final t in soft) t.toIso8601String()],
        if (left.isNotEmpty) 'left': left,
        if (spot.isNotEmpty) 'spot': spot,
        for (final (k, d) in [('due', due), ('light', lightUntil), ('easy', easyWeek), ('up', up), ('sick', sick), ('ask', askAt), ('said', saidOn), ('exact', exact)])
          if (d != null) k: d.toIso8601String(),
        if (wait case final w?) 'wait': w.index,
        if (say case final s?) 'say': s.index,
        if (open case final s? when s.complete) 'open': s.toJson(),
        if (log.isNotEmpty) 'log': log,
      };

  static List<CourseEase> _eases(Object? raw) {
    if (raw is! List || raw.length < 2 || raw.any((v) => v is! num || !v.isFinite)) return const [];
    final from = (raw[0] as num).toInt().clamp(1, _stepMost), by = (raw[1] as num).toDouble();
    if (raw.length < 3) return [CourseEase(from, by.clamp(-kEaseMost, kEaseMost).toDouble())];
    final steps = (raw[2] as num).toInt().clamp(1, _stepMost);
    if (from == 1 && steps == kPartSteps && (by == -1 || by == -2)) {
      return [for (final to in _slowTo) CourseEase(1, by / _slowTo.length, steps: to)];
    }
    return [CourseEase(from, by.clamp(-2, 2).toDouble(), steps: steps)];
  }

  static int _nextRow(CourseStep now) {
    final change = now.part * kPartSteps + CourseSlot.pull.index * 4 + 4;
    return now.at < change ? change : (now.part + 1) * kPartSteps + 1;
  }

  static WorkoutSession? _open(Object? raw) {
    if (raw is! Map) return null;
    try {
      final s = WorkoutSession.fromJson(raw.cast<String, dynamic>());
      return s.complete && s.course != null ? s : null;
    } catch (_) {
      return null;
    }
  }

  static Course? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final latest = DateTime.now().add(const Duration(days: 366));
    int whole(Object? v, [int or = 0]) => v is num && v.isFinite ? v.toInt().clamp(-_stepMost, _stepMost) : or;
    int n(String k, [int or = 0]) => whole(raw[k], or);
    double x(String k) => raw[k] is num && (raw[k] as num).isFinite ? (raw[k] as num).toDouble() : 0;
    T? oneOf<T>(List<T> all, String k) => raw[k] is num && n(k, -1) >= 0 ? all.elementAtOrNull(n(k)) : null;
    DateTime? d(String k) => DateTime.tryParse(raw[k] is String ? raw[k] as String : '');
    DateTime? near(String k) => switch (d(k)) { final at? when at.isBefore(latest) => at, _ => null };
    List<Object?> list(String k) => raw[k] is List ? raw[k] as List : const [];
    Map<Object?, Object?> map(String k) => raw[k] is Map ? raw[k] as Map : const {};
    final made = d('made');
    if (made == null) return null;
    final course = Course(made: made)
      ..step = n('at', 1).clamp(1, _stepMost)
      ..good = math.max(0, n('good'))
      ..cut = math.max(0, n('cut'))
      ..quick = n('quick').clamp(0, _stepMost)
      ..count = math.max(0, n('n'))
      ..last = n('last').clamp(-1, 1)
      ..same = math.max(0, n('same'))
      ..size = x('size').clamp(0, 2).toDouble()
      ..once = x('once').clamp(-2, 2).toDouble()
      ..restBy = n('rest').clamp(-15, kRestShift)
      ..back = n('back').clamp(0, kBackWorkouts)
      ..goal = math.max(0, n('goal'))
      ..parts = math.max(0, n('parts'))
      ..off = raw['off'] == true
      ..brisk = raw['brisk'] == true
      ..waited = raw['waited'] == true
      ..fits = raw['fits'] == true || n('n') == 0
      ..left = [...list('left').whereType<String>()]
      ..spot = raw['spot'] is String ? raw['spot'] as String : ''
      ..due = near('due')
      ..lightUntil = near('light')
      ..easyWeek = near('easy')
      ..up = near('up')
      ..sick = near('sick')
      ..askAt = near('ask')
      ..saidOn = near('said')
      ..exact = d('exact')
      ..open = _open(raw['open'])
      ..wait = oneOf(CourseWait.values, 'wait')
      ..say = oneOf(CourseSay.values, 'say');
    course.best = math.max(course.step, n('best', 1));
    for (final MapEntry(:key, :value) in map('names').entries) {
      final n = int.tryParse('$key'), kind = CourseKind.values.elementAtOrNull(math.max(0, whole(value, 1 << 20)));
      if (n != null && kind != null) course.names[n] = kind;
    }
    course.eases.addAll([for (final e in list('ease')) ..._eases(e)]);
    course._settleEases();
    for (final s in list('shift')) {
      if (s is List && s.length == 2 && s[0] is num && s[1] is num && (s[1] as num).abs() == 1) {
        course.shifts.add(CourseShift(math.max(1, whole(s[0])), whole(s[1])));
      }
    }
    course._settleShifts();
    course.rowsFrom = raw['row'] is num ? n('row') : _nextRow(course._stepAt(course.step));
    for (final MapEntry(:key, :value) in map('skill').entries) {
      if (key is String && value is num && value.isFinite) course.skill[key] = value.toDouble().clamp(0.7, 1.4).toDouble();
    }
    for (final MapEntry(:key, :value) in map('short').entries) {
      if (key is! String || value is! List || value.length != 2) continue;
      final at = DateTime.tryParse('${value[0]}');
      if (at != null) course.short[key] = (at, whole(value[1]).clamp(0, 1));
    }
    for (final MapEntry(:key, :value) in map('down').entries) {
      final slot = CourseSlot.values.where((s) => s.name == key).firstOrNull;
      if (slot == null || value is! List || value.length != 2) continue;
      course.down[slot] = (math.min(whole(value[0]), course.count + kDownWorkouts), whole(value[1]).clamp(0, kCourseRungs - 1));
    }
    for (final MapEntry(:key, :value) in map('owned').entries.take(_ownedMost)) {
      if (key is! String || value is! List || value.length != 4) continue;
      final [kg, reps, on, spot] = value;
      final at = DateTime.tryParse('$on');
      if (kg is! num || !kg.isFinite || kg <= 0 || at == null || !at.isBefore(latest) || spot is! String) continue;
      course.owned[key] = (kg: math.min(1000.0, kg.toDouble()), reps: whole(reps).clamp(0, _ownedReps), at: at, spot: spot);
    }
    course.soft.addAll([for (final t in list('soft')) ?DateTime.tryParse('$t')].take(_softMost));
    course.felts.addAll([for (final f in list('felt')) if (f is num && f.isFinite) f.toInt().clamp(-1, 1)].take(3));
    final cuts = map('cutBy');
    for (final kind in BreakKind.values) {
      if (cuts[kind.name] case final num by) course.cutBy[kind] = whole(by).clamp(-2 * kRestShift, 0);
    }
    for (final MapEntry(:key, :value) in map('skips').entries) {
      if (key is String && value is num) course.skips[key] = whole(value);
    }
    for (final MapEntry(:key, :value) in map('liked').entries) {
      if (key is String && value is String) course.liked[key] = value;
    }
    final since = map('likedAt');
    for (final id in course.liked.keys) {
      course.likedAt[id] = whole(since[id], -course.step);
    }
    course.learned.addAll(list('known').whereType<String>());
    for (final l in list('log')) {
      if (l is List && l.every((x) => x is! num || x.isFinite)) course.log.add([...l]);
    }
    return course;
  }
}
