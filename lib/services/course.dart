import 'dart:math' as math;

import '../catalog/course_moves.dart';
import '../models/day_clock.dart';
import '../models/live_session.dart';

const kPartSteps = 20;
const kJustRight = 0.78;
const kCourseLimit = 1.04;
const kCourseRest = 75;
const kCourseShortRest = 60;
const kCourseLongRest = 120;
const kCourseShortSet = 10;
const kCourseLongSet = 60;
const kCourseGoodWorkouts = [6, 4, 3];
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
const kCourseLongSide = 45;
const kUnderweight = 18.5;
const kObese = 30.0;
const kNextMost = 9;
const _logMost = 400;
const _stepMost = 100000;
const _workoutNotes = {'step', 'stay', 'good', 'balance'};

enum CourseKind { learn, second, longer, shorter, sets, move, again, fresh, all }

enum CourseSay { easy, normal, hard }

enum CourseWait { later, tired, busy }

class CourseStep {
  const CourseStep(this.at, this.part, this.kind, this.rungs, this.laps, this.ages, this.sets, this.rest, this.fresh);

  final int at;
  final int part;
  final CourseKind kind;
  final List<int> rungs;
  final List<int> laps;
  final List<int> ages;
  final int sets;
  final int rest;
  final CourseSlot? fresh;

  int get far => math.max(0, part - kCourseRungs + 1);

  int get inPart => (at - 1) % kPartSteps;

  CourseSlot? get first => part < kCourseRungs - 1 ? fresh : null;

  CourseSlot get focus => CourseSlot.values[inPart ~/ 4];

  int rungOf(CourseSlot slot) => rungs[slot.index];

  int lapOf(CourseSlot slot) => laps[slot.index];

  int secondsOf(CourseSlot slot) => math.min(kCourseLongSet, 20 + 5 * (ages[slot.index] ~/ 4) + kFarStep * far);

  CourseStep get same => CourseStep(at, part, CourseKind.again, rungs, laps, ages, sets, rest, null);
}

int _rung(int level) => math.min(level, kCourseRungs - 1);

int _lap(int level) => math.max(0, level - kCourseRungs + 1);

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
    (at < 3 ? 1 : (turn == 2 && at > 3 ? 3 : 2)) + (part >= kCourseRungs ? 1 : 0),
    turn == 1 ? kCourseShortRest : math.max(kCourseShortRest, kCourseRest - math.max(0, part - kCourseRungs + 1)),
    turn == 3 ? CourseSlot.values[moved - 1] : null,
  );
}

int courseGentle({required int age, required double bmi}) => math.min(
    2, (age >= 65 ? 2 : (age >= 40 ? 1 : 0)) + (bmi >= kObese || bmi > 0 && bmi < kUnderweight ? 1 : 0));

int courseMost({required int age, required int gentle}) => age < 18 || gentle > 1 ? 3 : 5 - gentle;

int courseDays(CourseStep step, int free) {
  final late = step.inPart >= kPartSteps ~/ 2;
  final want = switch (step.part) { 0 => 2, 1 => 3, 2 => late ? 4 : 3, _ => 4 };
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

class CourseEase {
  const CourseEase(this.from, this.by, {this.steps});

  final int from;
  final double by;
  final int? steps;

  bool covers(int step) => step >= from && (steps == null || step < from + steps!);
}

class CourseShift {
  const CourseShift(this.after, this.by);

  final int after;
  final int by;
}

typedef CourseResult = ({
  int? answer,
  double share,
  bool early,
  bool badNight,
  bool hungry,
  Map<String, double> did,
});

class Course {
  Course({required this.made});

  final DateTime made;
  int step = 1;
  int good = 0;
  int cut = 0;
  int best = 1;
  int quick = 0;
  int count = 0;
  int last = 0;
  int same = 0;
  double size = 0;
  double once = 0;
  int restBy = 0;
  int back = 0;
  int goal = 0;
  bool off = false;
  bool brisk = false;
  final List<CourseEase> eases = [];
  final List<CourseShift> shifts = [];
  final Map<String, double> skill = {};
  final Map<String, int> skips = {};
  final Map<String, String> liked = {};
  final Set<String> learned = {};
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
    if (gentle > 0) eases.add(CourseEase(1, -gentle.toDouble(), steps: kPartSteps));
  }

  void note(DateTime now, String what, [Object? value, List<int> more = const []]) {
    log.add([now.millisecondsSinceEpoch ~/ 1000, what, ?value, ...more]);
    if (log.length > _logMost) log.removeRange(0, log.length - _logMost);
  }

  CourseStep stepAt(int n) {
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

  double easeAt(int n) =>
      eases.where((e) => e.covers(n)).fold(0.0, (a, e) => a + e.by) + (n == step ? once : 0);

  int restAt(int n) =>
      (stepAt(n).rest + restBy - kEaseRest * easeAt(n)).round().clamp(kCourseShortRest, kCourseLongRest);

  double secondsAt(int n, CourseSlot slot, {double? own, double? mainOwn, String? id, int? base}) {
    final other = own == null || mainOwn == null || own <= 0 ? 1.0 : (mainOwn / own) * (mainOwn / own);
    final mine = skill[id] ?? 1;
    return ((base ?? stepAt(n).secondsOf(slot)) * other * math.pow(kEaseStep, 2 * easeAt(n)) * mine * mine)
        .clamp(kCourseShortSet, kCourseLongSet)
        .toDouble();
  }

  double levelAt(int n, CourseSlot slot, double mainOwn) {
    final s = stepAt(n);
    return hardnessToday(own: mainOwn, seconds: s.secondsOf(slot), sets: math.max(2, s.sets), rest: s.rest) /
        kJustRight *
        math.pow(kEaseStep, easeAt(n));
  }

  int needed(int pace) => step < quick ? 1 : math.max(1, kCourseGoodWorkouts[pace.clamp(0, 2)] - cut);

  void finish(CourseResult r, {required int pace, required DateTime now}) {
    count++;
    once = 0;
    if (back > 0) back--;
    _learn(r);
    if (r.answer case final f?) _balance(f, r.badNight, now);
    if (r.early || r.share < 0.8 || (r.answer ?? 0) < 0) {
      note(now, 'stay', step);
      return;
    }
    good++;
    if ((r.answer ?? 0) > 0) cut++;
    if (good < needed(pace) + (r.hungry && step >= quick ? 1 : 0)) {
      note(now, 'good', good);
      return;
    }
    step++;
    up = now;
    good = cut = 0;
    if (step >= quick) quick = 0;
    best = math.max(best, step);
    note(now, 'step', step);
  }

  void _learn(CourseResult r) {
    for (final MapEntry(key: id, value: did) in r.did.entries) {
      final was = skill[id] ?? 1;
      final felt = kJustRight + 0.35 * (1 - did.clamp(0.0, 1.0));
      final now = did < 0.98
          ? was * math.pow(kJustRight / felt, 0.27)
          : was * switch (r.answer ?? 0) { > 0 => 1.015, 0 => 1.005, _ => 1 };
      skill[id] = _nine(now.clamp(0.7, 1.4).toDouble());
    }
  }

  void lift(String id) => skill[id] = _nine(math.min(1.4, (skill[id] ?? 1) * 1.01));

  void feel(int answer, {required bool badNight, required DateTime now}) => _balance(answer, badNight, now);

  void _balance(int f, bool badNight, DateTime now) {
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
    final by = _nine(f * size * (f < 0 && badNight ? 0.5 : 1));
    if (turned) {
      once = by;
    } else {
      if (same == 1) eases.removeWhere((e) => e.steps == kEaseReach && e.from == step);
      eases.add(CourseEase(step, by, steps: same > 1 ? null : kEaseReach));
      _settleEases();
    }
    note(now, 'balance', by);
    if (same < 3) return;
    same = 0;
    if (f < 0 && stepAt(step + 1).kind == CourseKind.again) {
      step = math.max(1, step - 1);
      good = cut = 0;
      note(now, 'step back', step);
      return;
    }
    var after = step;
    if (f > 0) {
      while (stepAt(after + 1).fresh != null) {
        after++;
      }
    }
    shifts.add(CourseShift(after, -f));
    note(now, f > 0 ? 'step out' : 'step in', after);
  }

  void _settleEases() {
    final lasting = eases.where((e) => e.steps == null).fold(0.0, (a, e) => a + e.by);
    eases.removeWhere((e) => e.steps == null || e.from + e.steps! <= step);
    if (lasting != 0) eases.insert(0, CourseEase(1, _nine(lasting.clamp(-kEaseMost, kEaseMost).toDouble())));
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
  }

  void _undoAhead(DateTime soon) {
    final most = soon.millisecondsSinceEpoch ~/ 1000;
    for (var i = log.length - 1; i >= 0 && _secondOf(log[i]) > most && !_workoutNotes.contains(log[i].elementAtOrNull(1)); i--) {
      if (log[i] case [_, 'missed', _, final num at, final num was, final num less, final num fast]) {
        step = math.max(1, at.toInt());
        good = was.toInt();
        cut = less.toInt();
        quick = fast.toInt();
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
        if (back > 0) 'back': back,
        if (goal > 0) 'goal': goal,
        if (off) 'off': true,
        if (brisk) 'brisk': true,
        if (eases.isNotEmpty) 'ease': [for (final e in eases) [e.from, e.by, ?e.steps]],
        if (shifts.isNotEmpty) 'shift': [for (final s in shifts) [s.after, s.by]],
        if (skill.isNotEmpty) 'skill': skill,
        if (skips.isNotEmpty) 'skips': skips,
        if (liked.isNotEmpty) 'liked': liked,
        if (learned.isNotEmpty) 'known': [...learned],
        if (left.isNotEmpty) 'left': left,
        if (spot.isNotEmpty) 'spot': spot,
        for (final (k, d) in [('due', due), ('light', lightUntil), ('easy', easyWeek), ('up', up), ('sick', sick), ('ask', askAt), ('said', saidOn)])
          if (d != null) k: d.toIso8601String(),
        if (wait case final w?) 'wait': w.index,
        if (say case final s?) 'say': s.index,
        if (open case final s? when s.complete) 'open': s.toJson(),
        if (log.isNotEmpty) 'log': log,
      };

  static int? _whole(Object? raw) => raw is num && raw.isFinite ? raw.toInt() : null;

  static T? _pick<T>(List<T> all, Object? raw) =>
      switch (_whole(raw)) { final i? when i >= 0 && i < all.length => all[i], _ => null };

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
    int n(String k, [int or = 0]) => _whole(raw[k]) ?? or;
    double x(String k) => raw[k] is num ? (raw[k] as num).toDouble() : 0;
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
      ..restBy = n('rest').clamp(-15, 45)
      ..back = n('back').clamp(0, kBackWorkouts)
      ..goal = math.max(0, n('goal'))
      ..off = raw['off'] == true
      ..brisk = raw['brisk'] == true
      ..left = [...list('left').whereType<String>()]
      ..spot = raw['spot'] is String ? raw['spot'] as String : ''
      ..due = near('due')
      ..lightUntil = near('light')
      ..easyWeek = near('easy')
      ..up = near('up')
      ..sick = near('sick')
      ..askAt = near('ask')
      ..saidOn = near('said')
      ..open = _open(raw['open'])
      ..wait = _pick(CourseWait.values, raw['wait'])
      ..say = _pick(CourseSay.values, raw['say']);
    course.best = n('best', 1).clamp(course.step, _stepMost);
    for (final e in list('ease')) {
      if (e case [final from, final num by, ...final more] when _whole(from) != null) {
        course.eases.add(CourseEase(_whole(from)!, by.toDouble().clamp(-kEaseMost, kEaseMost).toDouble(),
            steps: _whole(more.firstOrNull)));
      }
    }
    course._settleEases();
    for (final s in list('shift')) {
      if (s case [final after, 1 || -1] when _whole(after) != null) {
        course.shifts.add(CourseShift(_whole(after)!.clamp(1, _stepMost), _whole(s[1])!));
      }
    }
    for (final MapEntry(:key, :value) in map('skill').entries) {
      if (key is String && value is num) course.skill[key] = value.toDouble().clamp(0.7, 1.4).toDouble();
    }
    for (final MapEntry(:key, :value) in map('skips').entries) {
      if (key is String) {
        if (_whole(value) case final n?) course.skips[key] = n;
      }
    }
    for (final MapEntry(:key, :value) in map('liked').entries) {
      if (key is String && value is String) course.liked[key] = value;
    }
    course.learned.addAll(list('known').whereType<String>());
    for (final l in list('log')) {
      if (l is List) course.log.add([...l]);
    }
    return course;
  }
}
