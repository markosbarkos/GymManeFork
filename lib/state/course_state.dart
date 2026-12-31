part of 'fit_state.dart';

enum CourseDay { ask, ready, later, tired, moved, sick, rest, done, easy }

enum CourseSplit { whole, upper, lower }

class CourseMove {
  const CourseMove(this.ex, this.base, this.slot, {required this.sets, required this.seconds, required this.rest});

  final Exercise ex;
  final String base;
  final CourseSlot slot;
  final int sets;
  final int seconds;
  final int rest;
}

mixin CourseState on RestState, LevelState, WorkoutState, GuideState, CoachState {
  Course? course;

  static const _laterHours = 3;
  static const _extraSeconds = 40;
  static const _steadyWeeks = 5;
  static const _swapReach = 3.0;
  static const _sickMost = 400;
  static const _wellDone = 0.6;
  static const _heldLeast = 3;
  static const _shortRest = Duration(hours: 4);
  static const _waitMost = 3;

  static const _slots = {
    'chest': CourseSlot.push,
    'shoulders': CourseSlot.push,
    'triceps': CourseSlot.push,
    'back': CourseSlot.pull,
    'trapezius': CourseSlot.pull,
    'biceps': CourseSlot.pull,
    'forearm': CourseSlot.pull,
    'quads': CourseSlot.legs,
    'calves': CourseSlot.legs,
    'glutes': CourseSlot.hips,
    'hamstrings': CourseSlot.hips,
    'lowerback': CourseSlot.hips,
    'abdomen': CourseSlot.core,
    'obliques': CourseSlot.core,
  };

  static final List<String> _spares = {
    for (final rungs in kCourseLadder.values)
      for (final ids in rungs) ...ids,
    for (final ids in kCourseWeights.values) ...ids,
    for (final ids in kCourseSeconds.values) ...ids,
    for (final ids in kCourseExtras.values) ...ids,
    ...kCourseSpares,
  }.toList();

  static const _bigMuscles = {
    CourseSlot.push: {'chest'},
    CourseSlot.pull: {'back'},
    CourseSlot.legs: {'quads'},
    CourseSlot.hips: {'glutes', 'hamstrings'},
  };

  static const _smallMuscles = {
    CourseExtra.shoulders: 'shoulders',
    CourseExtra.calves: 'calves',
    CourseExtra.biceps: 'biceps',
    CourseExtra.lowerback: 'lowerback',
    CourseExtra.triceps: 'triceps',
    CourseExtra.upperback: 'trapezius',
    CourseExtra.sides: 'obliques',
  };

  bool get courseOn => course?.off == false;

  int get _gentle => courseGentle(age: profile.age, bmi: bodyMass);

  int get _courseMost => courseMost(age: profile.age, gentle: _gentle);

  void loadCourse(Object? raw) {
    final asked = course?.open, counted = course?.count ?? 0;
    course = Course.fromJson(raw);
    if (asked != null && asked.complete && identical(session, asked)) {
      if ((course?.count ?? 0) <= counted && sessions.any((s) => s.date == _filed?.date)) {
        course?.open ??= asked;
      } else {
        session = _filed = null;
        _elapsedBefore = 0;
        if (route == 'session') _stepBack();
      }
    }
    if (course?.open case final s? when !readOnly && (session?.complete ?? true)) {
      session = s;
      _elapsedBefore = s.summaryDuration ?? 0;
      _filed = sessions.where((x) => x.course == s.course!.step).lastOrNull;
      _filedAgain = false;
      _toSession();
    }
    if (!isSessionComplete || !_stillWarm) courseTidy();
  }

  void makeCourse() {
    if (course != null) return;
    course = Course(made: DateTime.now())
      ..due = todayDate()
      ..brisk = true
      ..startSlow(_gentle);
    _courseMoved();
  }

  @override
  void finishSetup() {
    super.finishSetup();
    makeCourse();
  }

  void openCourse() {
    if (course == null && setUp) makeCourse();
    pushRoute(course == null ? 'make-course' : 'course');
  }

  void restartCourse() {
    final spot = course?.spot ?? '', goal = course?.goal ?? 0;
    session?.course = null;
    course = Course(made: DateTime.now())
      ..due = todayDate()
      ..brisk = true
      ..spot = spot
      ..goal = goal
      ..startSlow(_gentle);
    _courseMoved();
  }

  void setCourseOff(bool off) {
    final c = course;
    if (c == null || c.off == off) return;
    c.off = off;
    c.note(DateTime.now(), off ? 'off' : 'on');
    if (!off) {
      c.due = todayDate();
      courseTidy();
    }
    _courseMoved();
  }

  void _courseMoved() {
    _courseGoal();
    _persist();
    syncTrainReminder();
    notifyListeners();
  }

  void _courseGoal() {
    final c = course;
    if (c == null || c.off || c.goal != 0 && profile.weeklyGoal != c.goal) return;
    profile.weeklyGoal = c.goal = courseDaysAWeek;
  }

  @override
  void setFreeWeek(FreeWeek week) {
    super.setFreeWeek(week);
    if (course != null) _courseMoved();
  }

  @override
  void setLevel(int to) {
    super.setLevel(to);
    if (course != null) _courseMoved();
  }

  String get courseSpot {
    final own = course?.spot ?? '';
    if (gear.containsKey(own)) return own;
    return spots.fold('', (a, b) => a.isEmpty || gear[b]!.length > gear[a]!.length ? b : a);
  }

  void setCourseSpot(String spot) {
    final c = course;
    if (c == null || !gear.containsKey(spot) || courseSpot == spot) return;
    c
      ..spot = spot
      ..note(DateTime.now(), 'spot', spot);
    final at = places.where((p) => p.kind == spot).firstOrNull;
    if (at != null) activePlaceId = at.id;
    _courseMoved();
  }

  bool _canHere(Exercise e) {
    final spot = courseSpot;
    return !isArchived(e.id) && canDoWith(e, gear[spot] ?? const {}, spot.isEmpty ? kSpots.first : spot);
  }

  bool _onBareGround(Exercise e) =>
      courseSpot == 'outdoors' && !gear['outdoors']!.contains('mat') && isOnFloor(e.id);

  Exercise? _firstHere(Iterable<String> ids) {
    for (final id in ids) {
      if (exerciseById(id) case final e? when _canHere(e)) return e;
    }
    return null;
  }

  List<Exercise> _here(Iterable<String> ids) => [for (final id in ids) ?_firstHere([id])];

  List<Exercise> _nearBest(List<Exercise> all) {
    final best = all.fold(0.0, (n, e) => math.max(n, hardnessOf(e) ?? 0));
    return [for (final e in all) if ((hardnessOf(e) ?? best) >= best * kNearBest) e];
  }

  double _reach(Exercise e) {
    final own = hardnessOf(e);
    return own == null ? 0 : own * math.sqrt(_longest(e) / 20);
  }

  int _longest(Exercise e) =>
      longestSet(hardnessOf(e), hold: isTimed(e.id), sided: isEachSide(e.id) || isSidedReps(e.id));

  Exercise? _mainOf(CourseStep s, CourseSlot slot) {
    final last = _firstHere(kCourseLadder[slot]![s.rungOf(slot)]), lap = s.lapOf(slot);
    if (lap == 0) return last;
    final weights = _here(kCourseWeights[slot] ?? const []);
    final top = math.max(_mainOwn(s, slot) * (1 + lap / 100), last == null ? 0 : hardnessOf(last) ?? 0);
    final hard = [for (final e in _here(kCourseLater[slot]!)) if ((hardnessOf(e) ?? 0) <= top) e];
    final least = hard.fold(0.0, (n, e) => math.max(n, _reach(e))) * kNearReach;
    final all = [...weights, if (weights.length < kLaterLeast) for (final e in hard) if (_reach(e) >= least) e];
    return all.isEmpty ? last : all[(lap - 1) % all.length];
  }

  double? hardnessOf(Exercise e) {
    final own = ownHardness(e.id);
    if (own != null || takesWeight(e.id)) return own;
    return switch (e.difficulty) { 'Beginner' => 3, 'Advanced' => 7.5, _ => 5 };
  }

  CourseSlot courseSlotOf(Exercise e) => _slots[e.primary] ?? CourseSlot.core;

  double _mainOwn(CourseStep s, CourseSlot slot) => ownHardness(kCourseLadder[slot]![s.rungOf(slot)].first)!;

  double _level(Exercise e) {
    final c = course!, slot = courseSlotOf(e);
    return c.levelAt(c.step, slot, _mainOwn(c.now, slot)) * (c.skill[e.id] ?? 1);
  }

  double hardnessFelt(LoggedSession s, LoggedExercise e) {
    final work = e.workingSets, ex = exerciseById(e.id);
    if (ex == null || work.isEmpty || course == null) return 0;
    final kind = _kindOf(e);
    if (kind == 'stretch') return 0;
    if (RestState._isCardio(kind)) return _tires(s, e) ? math.min(1.2, 0.5 * math.sqrt(_secondsOf(s, e) / 1800)) : 0;
    final many = work.length;
    final own = hardnessOf(ex);
    if (own == null) {
      final best = bestLift(e.id);
      final part = best <= 0
          ? kJustRight
          : work.fold(0.0, (n, x) => n + x.weight * (1 + x.reps / 30) / best) / many * 0.9;
      return (part * math.pow(many / 2, 0.3)).clamp(0, 2).toDouble();
    }
    final seconds = work.fold(0.0, (n, x) => n + (x.sec ?? x.reps * paceOf(e.id))) / many;
    return (hardnessToday(own: own, seconds: math.max(1, seconds), sets: many, rest: kCourseRest) / _level(ex))
        .clamp(0, 2)
        .toDouble();
  }

  Map<String, double> courseTired({DateTime? now}) {
    final at = now ?? DateTime.now();
    final out = <String, double>{};
    List<RestNight>? nights;
    List<RestDay>? days;
    for (final s in sessions) {
      if (s.date.isAfter(at) || at.difference(s.date).inHours >= kRestMost) continue;
      final rests = _restsOf(s, nights ??= _restNights, days ??= _restDays(at));
      for (final e in s.exercises) {
        final felt = hardnessFelt(s, e);
        if (felt <= 0) continue;
        for (final MapEntry(key: m, value: share) in muscleShares(exerciseById(e.id)!).entries) {
          final done = rests[m]?.done(at) ?? math.min(1.0, at.difference(s.date).inMinutes / 1440);
          if (done < 1) out[m] = (out[m] ?? 0) + felt * share * (1 - done);
        }
      }
    }
    return out;
  }

  Map<String, double> _tiredBy(DateTime at) => courseTired(now: at.add(_shortRest));

  bool _fresh(Exercise e, Map<String, double> tired) => muscleShares(e)
      .entries
      .every((m) => (tired[m.key] ?? 0) < 0.02 || tired[m.key]! + kJustRight * m.value <= kCourseLimit + 1e-9);

  Exercise? _spare(CourseStep s, Set<String> not, Map<String, double> tired,
      {String? muscle, Map<String, double> planned = const {}}) {
    Exercise? best;
    var least = double.infinity;
    for (final id in _spares) {
      final e = not.contains(id) ? null : exerciseById(id);
      if (e == null || muscle != null && e.primary != muscle || !_canHere(e)) continue;
      final top = _mainOwn(s, courseSlotOf(e)), own = hardnessOf(e) ?? top;
      if (own > top * 1.1 || own < top * kFarFromBest || s.part == 0 && takesWeight(e.id) || !_fresh(e, tired)) continue;
      if (muscle == null && (planned[e.primary] ?? 0) >= 1) continue;
      final load = muscle != null
          ? 0.0
          : muscleShares(e)
              .entries
              .fold(0.0, (n, m) => n + ((tired[m.key] ?? 0) + (planned[m.key] ?? 0)) * m.value);
      final score = load * 10 + (top - own).abs() - (favorites[id] == true ? 1 : 0) + (_onBareGround(e) ? 3 : 0);
      if (score < least) {
        least = score;
        best = e;
      }
    }
    return best;
  }

  Exercise _wanted(Exercise base, CourseStep s, Set<String> not) {
    final c = course!;
    if (exerciseById(c.liked[base.id] ?? '') case final e? when _canHere(e)) return e;
    if ((c.skips[base.id] ?? 0) < 2) return base;
    return _spare(s, {...not, base.id}, const {}, muscle: base.primary) ?? base;
  }

  static const _anyDay = FreeWeek([_noon, _noon, _noon, _noon, _noon, _noon, _noon]);
  static const _noon = [(from: 12 * 60, to: 13 * 60)];
  static const _briskStep = 5;
  static const _restedPart = 0.78;
  static const _workoutMinutes = 45;

  FreeWeek get _week => freeWeek.isEmpty ? _anyDay : freeWeek;

  int _daysWanted(CourseStep step) {
    final free = _week.days.length, quick = profile.age < 18 || level == 2 && _gentle == 0;
    final steady = course?.brisk == false && step.part <= course!.now.part;
    final want = math.min(courseDays(step, free), steady ? _splitDays - 1 : _courseMost);
    return !steady && quick && step.part == 0 && step.at >= _briskStep ? math.min(free, want + 1) : want;
  }

  bool _restsBetween(List<int> days, {required bool halves}) {
    final rest = MuscleRest(start: DateTime(2000), effort: 1, age: profile.age, bmi: bodyMass).hours;
    final short = days.length > 2 ? _shortRest : _shortRest * 2, apart = halves ? 2 : 1;
    final need = rest * 60 * _restedPart + _workoutMinutes - short.inMinutes;
    int at(int i) => (days[i % days.length] + 7 * (i ~/ days.length)) * kDayMinutes + _week.best(days[i % days.length])!.from;
    return [for (var i = 0; i < days.length; i++) at(i + apart) - at(i)].every((gap) => gap >= need);
  }

  List<int> _daysFor(CourseStep step) =>
      _remember(('courseDays', step.at), () => _restedDays(step), (freeWeek, profile.age, level, bodyMass, course?.brisk, course?.now.part));

  List<int> _restedDays(CourseStep step) {
    List<int> pick(int n) => _week.spread(n, fits: (days) => _restsBetween(days, halves: n >= _splitDays));
    final split = step.part > _splitPart || step.part == _splitPart && pick(_splitDays - 1).isNotEmpty;
    for (var n = _daysWanted(step); n > 1; n--) {
      if (n >= _splitDays && !split) continue;
      if (pick(n) case final days when days.isNotEmpty) return days;
    }
    return _week.spread(1);
  }

  @override
  List<int> pickDays(int n) {
    final own = freeWeek.isEmpty ? const <int>[] : _daysFor(course?.now ?? courseStep(1));
    return own.length == n ? own : super.pickDays(n);
  }

  int courseDaysIn(CourseStep step) => _daysFor(step).length;

  int courseSetsIn(CourseStep step) => math.min(_courseMost, step.sets);

  int get courseDaysAWeek => courseDaysIn(course!.now);

  @override
  int get trainDays => courseDaysIn(course?.now ?? courseStep(1));

  Exercise? courseMoveOf(CourseStep s, CourseSlot slot) => switch (_mainOf(s, slot)) {
        final base? => _wanted(base, s, const {}),
        null => null,
      };

  static const _splitPart = 2;
  static const _splitDays = 4;

  CourseSplit get courseSplit => _splitAfter(course!.count);

  CourseSplit _splitAfter(int count) => course!.now.part < _splitPart || courseDaysAWeek < _splitDays
      ? CourseSplit.whole
      : (count.isEven ? CourseSplit.upper : CourseSplit.lower);

  bool get _badNight => switch (sleptOn(todayDate())) {
        null => false,
        final slept => slept < ReadyScore.need(profile.age).low,
      };

  ReadyCall? get _readyForToday {
    final today = todayDate();
    return _remember('readyForToday', () => readyAt(_startOn(today))?.score?.call,
        (today, nightOn(today), healthNights.length, healthSyncedAt));
  }

  bool? _light;

  bool get courseLight => _light ?? _lightNow;

  bool get _lightNow {
    final c = course!, today = todayDate();
    if (c.lightUntil?.isAfter(DateTime.now()) ?? false) return true;
    if (c.easyWeek case final from? when daysBetween(from, today) < 7) return true;
    return switch (_readyForToday) { null || ReadyCall.hard => false, _ => true };
  }

  int _setsNow(int sets, {CourseSay? say}) {
    final c = course!;
    if (c.back > kBackWorkouts ~/ 2) return math.max(1, (sets / 2).ceil());
    final change = switch (say ?? c.say) {
      CourseSay.hard => 1,
      CourseSay.easy => -sets,
      _ => courseLight || c.back > 0 ? -1 : 0,
    };
    return (sets + change).clamp(1, _courseMost);
  }

  CourseMove _dose(Exercise e, String base, int n, {int? sets, int? seconds, int? rest, CourseSay? say, bool plain = false}) {
    final c = course!, s = c.stepAt(n), slot = courseSlotOf(e);
    final own = hardnessOf(e);
    var length = own == null
        ? _extraSeconds.toDouble()
        : math.min(_longest(e).toDouble(),
            c.secondsAt(n, slot, own: own, mainOwn: _mainOwn(s, slot), id: e.id, base: seconds));
    if (!plain && c.back > kBackWorkouts ~/ 2) length = math.max(kCourseShortSet.toDouble(), length * 0.75);
    final many = math.min(_courseMost,
        sets ?? s.sets + (s.part >= 3 && slot == s.focus ? 1 : 0) + (s.far >= kFarSets && slot != CourseSlot.core ? 1 : 0));
    return CourseMove(e, base, slot,
        sets: plain ? many : _setsNow(many, say: say), seconds: length.round(), rest: rest ?? c.restAt(n));
  }

  List<CourseMove> courseStepMoves(int n) {
    final s = course!.stepAt(n), taken = <String>{};
    return [
      for (final slot in CourseSlot.values)
        if (_mainOf(s, slot) case final base?)
          if (_wanted(base, s, taken) case final e when taken.add(e.id)) _dose(e, base.id, n, plain: true),
    ];
  }

  static int _smallMoves(CourseStep s) => s.part == 0 ? (s.inPart < kPartSteps ~/ 2 ? 0 : 1) : math.min(2, s.part);

  int courseExtras(int n) {
    final s = course!.stepAt(n);
    return s.part == 0 ? _smallMoves(s) : (courseSplit == CourseSplit.whole ? 1 : 2) + _smallMoves(s);
  }

  List<T> _leastFirst<T>(List<T> all, int turn, bool Function(T, Exercise) counts) {
    final from = shiftDays(todayDate(), -6), had = {for (final x in all) x: 0};
    for (final s in sessions) {
      if (s.dayKey.isBefore(from)) continue;
      for (final e in s.exercises) {
        final ex = exerciseById(e.id);
        if (ex == null) continue;
        for (final x in all) {
          if (counts(x, ex)) had[x] = had[x]! + e.workingSets.length;
        }
      }
    }
    final order = [for (var i = 0; i < all.length; i++) (i, all[(turn + i) % all.length])]
      ..sort((a, b) => had[a.$2] == had[b.$2] ? a.$1.compareTo(b.$1) : had[a.$2]!.compareTo(had[b.$2]!));
    return [for (final (_, x) in order) x];
  }

  Exercise? _turn(List<String> ids, int turn, CourseStep s, Set<String> not) {
    final here = [
      for (final e in _here(ids))
        if ((hardnessOf(e) ?? 0) <= _mainOwn(s, courseSlotOf(e)) * 1.1 && (s.part > 0 || !takesWeight(e.id))) e,
    ];
    final loved = [for (final e in here) if (favorites[e.id] == true) e];
    final standing = [for (final e in here) if (!_onBareGround(e)) e];
    final all = loved.isNotEmpty ? loved : (standing.isEmpty ? here : standing);
    final weights = [for (final e in all) if (takesWeight(e.id)) e];
    final fits = loved.isNotEmpty ? loved : (weights.length >= kWeightsLeast ? weights : _nearBest(all));
    for (var i = 0; i < fits.length; i++) {
      final e = fits[(turn + i) % fits.length];
      if (!not.contains(e.id)) return e;
    }
    return null;
  }

  List<CourseMove> courseMoves({CourseSay? say, Map<String, double>? tired}) {
    _light = _lightNow;
    try {
      return _movesOf(say: say, tired: tired);
    } finally {
      _light = null;
    }
  }

  List<CourseMove> _movesOf({CourseSay? say, Map<String, double>? tired}) {
    final c = course!, s = c.now, split = courseSplit;
    final left = tired ?? _tiredBy(DateTime.now());
    final block = s.at ~/ 4;
    final taken = <String>{};
    final planned = <String, double>{};
    final out = <CourseMove>[];

    void add(Exercise? base, {int? sets, int? seconds, int? rest}) {
      if (base == null) return;
      var e = _wanted(base, s, taken);
      if (taken.contains(e.id)) e = base;
      if (taken.contains(e.id)) return;
      var own = base.id;
      if (!_fresh(e, left)) {
        final other = _spare(s, taken, left, muscle: e.primary) ?? _spare(s, taken, left, planned: planned);
        if (other == null) return;
        e = other;
        own = other.id;
      }
      taken.add(e.id);
      for (final MapEntry(key: m, value: share) in muscleShares(e).entries) {
        planned[m] = (planned[m] ?? 0) + share;
      }
      out.add(_dose(e, own, c.step, sets: sets, seconds: seconds, rest: rest, say: say));
    }

    Exercise? main(CourseSlot slot) => _mainOf(s, slot);
    const big = [CourseSlot.push, CourseSlot.pull, CourseSlot.legs, CourseSlot.hips];
    final slots = switch (split) {
      CourseSplit.whole => big,
      CourseSplit.upper => big.sublist(0, 2),
      CourseSplit.lower => big.sublist(2),
    };
    for (final slot in slots) {
      add(main(slot));
    }
    final again = switch ((split, s.part)) {
      (CourseSplit.whole, 0) => const <CourseSlot>[],
      (CourseSplit.whole, _) =>
        _leastFirst(big, c.count, (slot, ex) => _bigMuscles[slot]!.contains(ex.primary)).take(1).toList(),
      _ => slots,
    };
    for (final slot in again) {
      add(_turn([...kCourseWeights[slot]!, ...kCourseSeconds[slot]!], block, s, taken), sets: math.min(3, s.sets));
    }
    final small = switch (split) {
      CourseSplit.whole => CourseExtra.values,
      CourseSplit.upper => kUpperExtras,
      CourseSplit.lower => kLowerExtras,
    };
    final many = _smallMoves(s);
    final next = _leastFirst(small, (split == CourseSplit.whole ? c.count : c.count ~/ 2) * many,
        (extra, ex) => ex.primary == _smallMuscles[extra] || kCourseExtras[extra]!.contains(ex.id));
    for (final extra in next.take(many)) {
      add(_turn(kCourseExtras[extra]!, block, s, taken),
          sets: math.min(2, s.sets), seconds: _extraSeconds, rest: kCourseShortRest);
    }
    add(main(CourseSlot.core));
    if (c.left.isNotEmpty) {
      final first = [for (final m in out) if (c.left.contains(m.ex.id)) m];
      out
        ..removeWhere(first.contains)
        ..insertAll(0, first);
    }
    return out;
  }

  SessionExercise courseExercise(CourseMove m) =>
      SessionExercise(m.ex.id, m.ex.name, m.ex.primary, _courseSets(m));

  WorkoutSession _courseSession(List<CourseMove> moves) => WorkoutSession()
    ..exercises = [for (final m in moves) courseExercise(m)]
    ..course = CourseRun(course!.step, moves.fold(0, (n, m) => n + m.sets), todayDate(),
        bases: {for (final m in moves) m.ex.id: m.base});

  static const _awayDays = 56;
  static const _repsLeast = 8;
  static const _repsMost = 20;

  double courseMostKg(Exercise e) => firstWeightKg(e) * (profile.age < 18 || _gentle > 0 ? 2.5 : 4);

  double _nextKg(Exercise e, double kg, int dir) {
    final small = const {'Dumbbell', 'Kettlebell'}.contains(e.equipment);
    if (!small || stackFor(e.id) != null || isLbFor(e.id) || kg + dir > 20) return steppedKg(e.id, kg, dir);
    if (kg + dir <= 10) return math.max(1, dir > 0 ? kg.floorToDouble() + 1 : kg.ceilToDouble() - 1);
    return dir > 0 ? (kg / 2).floorToDouble() * 2 + 2 : (kg / 2).ceilToDouble() * 2 - 2;
  }

  (double, int) _courseKg(Exercise e, int reps) {
    final id = e.id;
    if (nextKg[id] case final kg?) return (kg, reps);
    final last = [for (final l in lastSetsFor(id)) if (l.counts && l.reps > 0 && l.weight > 0) l];
    if (last.isEmpty) return (firstWeight(id), reps);
    if (isAssisted(id)) return (last.last.weight, reps);
    final top = last.map((l) => l.weight).reduce(math.max);
    final heavy = [for (final l in last) if (l.weight == top) l.reps];
    final did = heavy.reduce((a, b) => a + b) / heavy.length;
    final s = sessions.reversed.where((s) => s.exercises.any((x) => x.id == id)).firstOrNull;
    final away = s == null ? 0 : daysBetween(s.dayKey, todayDate());
    final more = away > _awayDays ? 0 : switch (s?.felt) { 1 => 2, -1 => -1, _ => 1 };
    final back = away > kLightDays * 4 && (course!.lightUntil?.isAfter(DateTime.now()) ?? false) ? 0.8 : 1.0;
    final most = top * (1 + (did + more) / 30) * back;
    int at(double kg) => (30 * (most / kg - 1) + 1e-6).floor();
    final up = _nextKg(e, top, 1);
    if (up > top && up <= math.max(top, courseMostKg(e)) && at(up) >= _repsLeast) return (up, math.min(at(up), _repsMost));
    var kg = top;
    while (at(kg) < _repsLeast) {
      final down = _nextKg(e, kg, -1);
      if (down <= 0 || down >= kg) break;
      kg = down;
    }
    return (kg, at(kg).clamp(1, _repsMost));
  }

  List<SessionSet> _courseSets(CourseMove m) {
    final id = m.ex.id, timed = modeOf(id).isNotEmpty, counted = goesBySets(id);
    final sets = _openingSets(id, count: m.sets, live: true, warm: false);
    final (kg, reps) = !timed && takesWeight(id) ? _courseKg(m.ex, repsIn(id, m.seconds)) : (0.0, repsIn(id, m.seconds));
    for (final st in sets) {
      st
        ..rest = m.rest
        ..goal = null
        ..aim = null
        ..work = null;
      if (timed) {
        st
          ..sec = m.seconds
          ..work = m.seconds;
        continue;
      }
      st
        ..weight = kg
        ..reps = reps;
      if (st.repsR != null) st.repsR = reps;
      counted ? st.aim = reps : st.work = kg > 0 ? (reps * paceOf(id)).round() : m.seconds;
    }
    return sets;
  }

  Map<String, double> planMuscles(WorkoutSession plan) {
    final out = <String, double>{};
    for (final e in plan.exercises) {
      final ex = exerciseById(e.id);
      if (ex == null) continue;
      for (final m in {ex.primary, ...ex.secondary}) {
        out[m] = (out[m] ?? 0) + e.sets.length * (m == ex.primary ? 1 : 0.5);
      }
    }
    return out;
  }

  WorkoutSession coursePlan({CourseSay? say}) => _courseSession(courseToday(say: say));

  List<CourseMove> courseToday({CourseSay? say}) {
    final moves = courseMoves(say: say);
    var plan = _courseSession(moves);
    final room = freeWeek.best(todayDate().weekday - 1);
    final most = room == null ? null : math.max(600, (room.to - room.from) * 60);
    while (most != null && secondsFor(plan.exercises) > most) {
      final at = moves.lastIndexWhere((m) => m.sets > 1);
      if (moves.length > 5) {
        moves.removeAt(moves.length - 2);
      } else if (at >= 0) {
        final m = moves[at];
        moves[at] = CourseMove(m.ex, m.base, m.slot, sets: m.sets - 1, seconds: m.seconds, rest: m.rest);
      } else {
        break;
      }
      plan = _courseSession(moves);
    }
    return moves;
  }

  bool _freeOn(DateTime day) => freeWeek.isEmpty || freeWeek[day.weekday - 1].isNotEmpty;

  DateTime _freeFrom(DateTime day) {
    for (var i = 0; i < 7; i++) {
      final d = shiftDays(day, i);
      if (_freeOn(d)) return d;
    }
    return day;
  }

  DateTime get courseFree => _restedFrom(_freeFrom(shiftDays(todayDate(), 1)));

  DateTime _nextCourseDay(DateTime from) {
    final gap = courseSplit == CourseSplit.whole ? 2 : 1;
    final days = _daysFor(course!.now), every = (7 / days.length).ceil();
    for (var i = gap; i <= kNextMost; i++) {
      final d = shiftDays(from, i);
      if (days.contains(d.weekday - 1) || i >= every && _freeOn(d)) return d;
    }
    return shiftDays(from, gap);
  }

  bool get courseDoneToday => sessionsOn(todayDate()).any((s) => s.course != null);

  DateTime get _dueFrom {
    final today = todayDate(), due = course!.due ?? today;
    if (due.isAfter(today)) return due;
    if (courseDoneToday) return _nextCourseDay(today);
    return _heldBack && _trainedOn(today) ? shiftDays(today, 1) : today;
  }

  bool get _chosen {
    final c = course!, today = todayDate(), at = c.askAt;
    return c.saidOn == today || at != null && dayOf(at) == today;
  }

  DateTime get _planned {
    if (_chosen && !courseDoneToday) return todayDate();
    final from = _dueFrom;
    return _remember('coursePlanned', () => _heldBack ? _freeFrom(from) : _restedFrom(_freeFrom(from)),
        (from, todayDate(), course!.step, course!.spot, freeWeek));
  }

  bool get _heldBack {
    final c = course!, due = c.due, today = todayDate();
    if (c.count == 0 || due == null || daysBetween(due, today) < _waitMost) return false;
    return _remember('courseHeld', () => courseMoves(tired: _tiredBy(_startOn(today))).length >= _heldLeast, (today, due));
  }

  bool get _easyToday => !_chosen && _readyForToday == ReadyCall.rest;

  DateTime get courseNext {
    final day = _planned;
    return day == todayDate() && _easyToday ? courseFree : day;
  }

  DateTime _restedFrom(DateTime day) {
    var d = day;
    for (var i = 0; i < 5; i++) {
      if (!_tiredAt(_startOn(d))) return d;
      d = _freeFrom(shiftDays(d, 1));
    }
    return d;
  }

  DateTime _startOn(DateTime day) {
    final minute = courseMinute(day) ?? 12 * 60;
    return atClock(day, minute ~/ 60, minute % 60);
  }

  int? courseMinute(DateTime day) =>
      _saidLater && day == todayDate() ? _minuteOf(course!.askAt!) : freeWeek.best(day.weekday - 1)?.from;

  static int _minuteOf(DateTime at) => at.hour * 60 + at.minute;

  bool get _saidLater => course!.askAt?.isAfter(DateTime.now()) ?? false;

  DateTime? get courseTurns {
    if (!courseOn || course!.sick != null) return null;
    final at = courseAsks;
    return at.isAfter(DateTime.now()) ? at : null;
  }

  DateTime get courseAsks => _saidLater ? course!.askAt! : _startOn(todayDate());

  bool _tiredAt(DateTime at) {
    final c = course!, tired = _tiredBy(at);
    if (tired.isEmpty) return false;
    final mains = [
      for (final slot in _slotsOf(_splitAfter(c.count + (c.open == null ? 0 : 1))))
        if (_mainOf(c.now, slot) case final e?) e,
    ];
    return mains.where((e) => !_fresh(e, tired)).length * 2 > mains.length;
  }

  CourseDay get courseDay {
    final c = course!, today = todayDate();
    if (c.sick != null) return CourseDay.sick;
    if (courseDoneToday) return CourseDay.done;
    if (_saidLater) return CourseDay.later;
    if (c.saidOn == today) return CourseDay.ready;
    if (c.count == 0 && c.wait == null) return CourseDay.ready;
    if (_planned.isAfter(today)) {
      return switch (c.wait) {
        CourseWait.tired => CourseDay.tired,
        CourseWait.busy => CourseDay.moved,
        _ => CourseDay.rest,
      };
    }
    if (_easyToday) return CourseDay.easy;
    return !_heldBack && !_chosen && _tiredAt(DateTime.now()) ? CourseDay.later : CourseDay.ask;
  }

  void courseYes(CourseSay how) {
    final c = course, today = todayDate();
    if (c == null) return;
    if (courseMoves(say: how).isEmpty) return _courseMoved();
    c
      ..say = how
      ..saidOn = today
      ..wait = null
      ..askAt = null;
    if (c.due?.isAfter(today) ?? true) c.due = today;
    _courseMoved();
  }

  void courseWait(CourseWait why) {
    final c = course, today = todayDate();
    if (c == null) return;
    final soon = DateTime.now().add(const Duration(hours: _laterHours));
    if (why == CourseWait.later && dayOf(soon) != today) why = CourseWait.busy;
    c
      ..say = null
      ..saidOn = null
      ..askAt = why == CourseWait.later ? DateTime(soon.year, soon.month, soon.day, soon.hour, soon.minute) : null
      ..wait = why;
    if (why != CourseWait.later) c.due = courseFree;
    c.note(DateTime.now(), 'wait', why.name);
    _courseMoved();
  }

  void courseSick() {
    course
      ?..sick = DateTime.now()
      ..say = null
      ..saidOn = null
      ..askAt = null
      ..wait = null
      ..note(DateTime.now(), 'sick');
    _courseMoved();
  }

  void courseBetter() {
    final c = course, since = c?.sick;
    if (c == null || since == null) return;
    final now = DateTime.now(), today = todayDate();
    final long = daysBetween(dayOf(since), today) > kLightDays * 4;
    for (var i = math.min(_sickMost, daysBetween(dayOf(since), today)); i > 0; i--) {
      final day = shiftDays(today, -i);
      if (!_trainedOn(day)) daysOff.putIfAbsent(dayIdOf(day), () => 'sick');
    }
    c.sick = null;
    if (long) _countAway(c, now);
    c
      ..back = kBackWorkouts
      ..due = today
      ..note(now, 'better', _awayFrom(c).days);
    if (currentStreak > 0) _keepNamed(courseFree, always: true);
    courseYes(CourseSay.normal);
  }

  void startCourse() {
    if (_backToParked() || course == null) return;
    final plan = coursePlan();
    if (plan.exercises.isNotEmpty) _begin(plan);
  }

  List<Exercise> courseSwaps(Exercise from) {
    final own = hardnessOf(from), family = moveFamily(from.name), kind = moveKind(from.id);
    final shared = from.secondary.toSet();
    final near = <({Exercise ex, double score})>[];
    for (final e in allExercises) {
      if (e.id == from.id || e.primary != from.primary || !suggests(e.id) || !_canHere(e)) continue;
      final other = ownHardness(e.id), weighs = takesWeight(e.id);
      if (other == null && !weighs && !isCustom(e.id)) continue;
      final far = own == null || other == null ? 0.0 : (other - own).abs();
      if (far > _swapReach || isCardio(e.id)) continue;
      final score = (family.isNotEmpty && moveFamily(e.name) == family ? 8 : 0) +
          (moveKind(e.id) == kind ? 6 : 0) +
          (favorites[e.id] == true ? 4 : 0) +
          (exerciseHistory(e.id).isNotEmpty ? 3 : 0) +
          (e.secondary.any(shared.contains) ? 2 : 0) -
          far * 2;
      near.add((ex: e, score: score));
    }
    near.sort((a, b) => b.score.compareTo(a.score));
    return [for (final n in near.take(8)) n.ex];
  }

  void swapCourse(CourseMove m, String to) {
    final c = course;
    if (c == null) return;
    to == m.base ? c.liked.remove(m.base) : c.liked[m.base] = to;
    c
      ..skips.remove(m.base)
      ..note(DateTime.now(), 'swap', '${m.base} $to');
    _persist();
    notifyListeners();
  }

  @override
  Exercise? get guideSwapTo {
    final ex = currentExercise;
    if (session?.course == null || course == null || ex == null || !guiding) return super.guideSwapTo;
    final first = exerciseById(ex.swappedFrom ?? ex.id);
    if (first == null) return null;
    final ring = [first, ...courseSwaps(first)];
    final at = ring.indexWhere((e) => e.id == ex.id);
    for (var k = 1; k <= ring.length; k++) {
      final to = ring[(at + k) % ring.length];
      if (to.id != ex.id && !inSession(to.id)) return to;
    }
    return null;
  }

  @override
  void swapSessionExercise(int exIdx, String toId) {
    super.swapSessionExercise(exIdx, toId);
    final s = session, c = course, ex = exerciseById(toId);
    if (s?.course == null || c == null || ex == null) return;
    final e = s!.exercises.where((e) => e.id == toId).firstOrNull;
    if (e == null || e.sets.any((st) => st.done)) return;
    final dose = _dose(ex, ex.id, c.step, sets: e.sets.where((st) => st.counts).length, plain: true);
    e.sets
      ..clear()
      ..addAll(_courseSets(dose));
    persistNow();
  }

  @override
  bool learnsFirst(SetSpot at) {
    final e = session?.course == null ? null : session!.exercises.elementAtOrNull(at.ex);
    if (e == null || course == null || e.sets.any((st) => !st.open)) return false;
    final ex = exerciseById(e.id);
    return ex != null && !course!.learned.contains(e.id) && shortSteps(ex).isNotEmpty;
  }

  GuideClock? _cutRest;

  @override
  bool asksReady(GuideClock g) =>
      session?.course != null && g.own != session!.currentIndex && !identical(_cutRest, g);

  @override
  void restStarted() => session?.course?.rests++;

  @override
  void restCut(GuideClock g) {
    if (g.leftMs > kReadySeconds * 3000 && !identical(_cutRest, g)) session?.course?.cuts++;
    _cutRest = g;
  }

  @override
  void exerciseOver(int ex) {
    final s = session, run = s?.course;
    if (run == null || run.eased || ex > 1) return;
    final did = _didOf(s!.exercises[ex]);
    if (did == null || did >= 0.7) return;
    run.eased = true;
    for (final e in s.exercises.skip(ex + 1)) {
      if (e.sets.where((st) => st.open).length > 1) e.sets.removeAt(e.sets.lastIndexWhere((st) => st.open));
    }
  }

  @override
  void guideWait(int seconds) {
    final s = session, run = s?.course;
    if (run != null && guide?.phase == Phase.again) {
      final id = currentExercise!.id;
      run.tough[id] = (run.tough[id] ?? 0) + 1;
      for (final e in s!.exercises) {
        for (final st in e.sets.where((st) => st.open)) {
          st.rest = math.min(kCourseLongRest, (st.rest ?? kCourseRest) + kEaseRest);
        }
      }
    }
    super.guideWait(seconds);
  }

  void courseEasier() {
    final s = session, run = s?.course;
    if (run == null || !guiding) return;
    run
      ..eased = true
      ..tough[currentExercise!.id] = 2;
    for (final e in s!.exercises.skip(s.currentIndex)) {
      final open = [for (final st in e.sets) if (st.open) st];
      for (final st in open.skip(1)) {
        e.sets.remove(st);
      }
    }
    guideSkip();
  }

  double? _didOf(SessionExercise e) {
    var want = 0.0, had = 0.0;
    for (final st in e.sets) {
      if (!st.counts || !st.done && !st.passed) continue;
      final timed = modeOf(e.id).isNotEmpty;
      final aim = timed ? (st.work ?? st.sec ?? 0) : (st.aim ?? (st.work == null ? st.weakReps : repsIn(e.id, st.work!)));
      final got = !st.done ? 0 : (timed ? st.sec ?? 0 : st.weakReps);
      want += aim;
      had += math.min(aim, got);
    }
    return want <= 0 || had <= 0 ? null : had / want;
  }

  bool get _hungry {
    final today = todayDate();
    var days = 0, low = 0;
    for (var i = 1; i <= 7; i++) {
      final day = shiftDays(today, -i);
      if (_proteinOn(day) == null) continue;
      days++;
      if (totalOn(day).kcal < goalsFor(day).kcal * 0.8) low++;
    }
    return days >= 4 && low * 2 > days;
  }

  List<CourseSlot> get _mainSlots => _slotsOf(courseSplit);

  static List<CourseSlot> _slotsOf(CourseSplit split) => switch (split) {
        CourseSplit.whole => CourseSlot.values,
        CourseSplit.upper => const [CourseSlot.push, CourseSlot.pull, CourseSlot.core],
        CourseSplit.lower => const [CourseSlot.legs, CourseSlot.hips, CourseSlot.core],
      };

  bool get couldCount {
    final s = _filed, c = course;
    if (s == null || c == null || c.off || c.sick != null || courseDoneToday || s.dayKey != todayDate()) return false;
    final mains = [for (final slot in _mainSlots) ?courseMoveOf(c.now, slot)];
    bool did(Exercise want) => s.exercises.any((e) {
          final ex = e.workingSets.length < 2 ? null : exerciseById(e.id);
          return ex != null && _standsFor(ex, want);
        });
    return mains.where(did).length * 5 >= mains.length * 3;
  }

  void countForCourse() {
    final c = course;
    if (c == null || !couldCount) return;
    final done = {for (final e in _filed!.exercises) if (e.workingSets.isNotEmpty) e.id};
    _filed!.course = c.step;
    c.learned.addAll([for (final m in courseStepMoves(c.step)) if (done.contains(m.ex.id)) m.ex.id]);
    c
      ..finish((answer: null, share: 1, early: false, badNight: false, hungry: _hungry, did: const {}),
          pace: level, now: DateTime.now())
      ..left = const []
      ..say = null
      ..saidOn = null
      ..askAt = null
      ..wait = null
      ..due = _nextCourseDay(todayDate());
    _courseMoved();
  }

  void _learnOwn(LoggedSession s) {
    final c = course;
    if (c == null || c.off) return;
    for (final m in courseStepMoves(c.step)) {
      for (final e in s.exercises.where((e) => e.id == m.ex.id && e.workingSets.length >= m.sets)) {
        final work = e.workingSets;
        final seconds = work.fold(0.0, (n, x) => n + (x.sec ?? x.reps * paceOf(e.id))) / work.length;
        if (seconds >= m.seconds * 1.25) c.lift(e.id);
      }
    }
  }

  @override
  void finishSession() {
    final s = session;
    if (s == null || s.complete) return;
    final again = s.reopened != null;
    if (s.course != null) course?.open = s;
    super.finishSession();
    if (!again && s.course == null && _filed != null) _learnOwn(_filed!);
  }

  List<DateTime> get _courseDates {
    final c = course;
    if (c == null || c.off || c.sick != null) return const [];
    final today = todayDate(), next = courseNext;
    return _remember('courseDates', () {
      final out = [next];
      while (out.length < 14) {
        out.add(_nextCourseDay(out.last));
      }
      return out;
    }, (today, next, c.due, c.step, c.count, c.wait, c.off, freeWeek));
  }

  bool isCourseDay(DateTime day) => _courseDates.contains(dayOf(day));

  @override
  bool excusedOn(DateTime day) {
    final sick = course?.sick;
    return super.excusedOn(day) || sick != null && !dayOf(day).isBefore(dayOf(sick));
  }

  List<({DateTime day, int room, int own})> _restRooms() {
    final rooms = <int, int>{}, out = <({DateTime day, int room, int own})>[];
    final all = [for (final s in sessions) if (!FitCore.isStretching(s)) s]..sort((a, b) => a.date.compareTo(b.date));
    var step = 1;
    for (final s in all) {
      step = s.course ?? step;
      final plan = rooms[step] ??= _longestBreak(course!.stepAt(step));
      final named = [for (var i = 1; i < (s.next ?? 1); i++) if (!_restsOn(shiftDays(s.dayKey, i))) i].length;
      out.add((day: s.dayKey, room: math.max(plan, named), own: s.course == null ? named : math.max(plan, named)));
    }
    return out;
  }

  @override
  int restRoom(DateTime day) {
    final c = course;
    if (rotating || c == null) return super.restRoom(day);
    final d = dayOf(day), on = !c.off && !d.isBefore(dayOf(c.made));
    final all = _remember('restRooms', _restRooms, freeWeek);
    var from = 0, to = all.length;
    while (from < to) {
      final mid = (from + to) ~/ 2;
      all[mid].day.isAfter(d) ? to = mid : from = mid + 1;
    }
    if (from == 0) return on ? _longestBreak(c.stepAt(1)) : super.restRoom(day);
    return on ? all[from - 1].room : all[from - 1].own;
  }

  int _longestBreak(CourseStep step) {
    final days = _daysFor(step);
    return [
      for (final (i, d) in days.indexed) i + 1 < days.length ? days[i + 1] - d : days.first + 7 - d,
    ].reduce(math.max);
  }

  void nameNext() {
    final c = course;
    if (c != null && !c.off && c.sick == null && c.count > 0) _keepNamed(courseNext);
  }

  void _keepNamed(DateTime next, {bool always = false}) {
    final today = todayDate();
    final last =
        _lastOf(sessions.where((s) => !s.dayKey.isAfter(today) && !isWatchImport(s) && !FitCore.isStretching(s)));
    if (last == null) return;
    final far = daysBetween(last.dayKey, next), named = last.next;
    if (far < 1 || named != null && named >= far) return;
    final late = named == null ? daysBetween(last.dayKey, today) > kNextMost : shiftDays(last.dayKey, named).isBefore(today);
    if (late && !always) return;
    last.next = far;
    _persist();
  }

  @override
  int targetIn(DateTime week) {
    final c = course;
    if (c == null || c.goal == 0 || c.goal != profile.weeklyGoal) return super.targetIn(week);
    final steps = [for (var i = 0; i < 7; i++) for (final s in sessionsOn(shiftDays(week, i))) ?s.course];
    return steps.isEmpty ? weeklyTarget : math.min(weeklyTarget, courseDaysIn(c.stepAt(steps.first)));
  }

  @override
  bool hasPlanOn(DateTime day) => super.hasPlanOn(day) || isCourseDay(day);

  @override
  bool restOn(DateTime day) {
    if (!courseOn || rotating) return super.restOn(day);
    final key = dayOf(day);
    if (key.isBefore(todayDate()) || _trainedOn(key)) return false;
    return routinesOn(key).isEmpty && !isCourseDay(key);
  }

  void courseAnswer(int? felt) {
    _filed?.felt = felt;
    saveAndExit();
  }

  @override
  void endGuide(EndWhy why) {
    final c = course, unused = session?.course != null && !guideDidWork;
    super.endGuide(why);
    if (c == null || c.off || !unused) return;
    if (why == EndWhy.sick) courseSick();
    if (why != EndWhy.hard) return;
    c.feel(-1, badNight: _badNight, now: DateTime.now());
    _courseMoved();
  }

  @override
  void saveAndExit() {
    final s = session, settles = s != null && s.complete && s.course != null;
    if (settles) _settle(s);
    course?.open = null;
    if (settles) syncTrainReminder();
    super.saveAndExit();
  }

  bool _standsFor(Exercise ex, Exercise want) {
    if (ex.id == want.id) return true;
    final own = hardnessOf(want) ?? 0;
    return ex.primary == want.primary && (hardnessOf(ex) ?? own) >= own * 0.7;
  }

  List<Exercise> get _mainsToday => [for (final slot in _mainSlots) ?_mainOf(course!.now, slot)];

  SessionExercise? _mainIn(WorkoutSession s, Exercise want) =>
      s.exercises.where((e) => s.course?.bases[e.swappedFrom ?? e.id] == want.id).firstOrNull ??
      s.exercises.where((e) => switch (exerciseById(e.id)) {
            final ex? => _standsFor(ex, want),
            null => false,
          }).firstOrNull;

  bool _didMains(WorkoutSession s) {
    final mains = _mainsToday, there = [for (final want in mains) ?_mainIn(s, want)];
    return there.length * 5 >= mains.length * 3 && there.every((e) => (_didOf(e) ?? 0) >= _wellDone);
  }

  void _settle(WorkoutSession s) {
    final c = course, run = s.course;
    if (c == null || run == null) return;
    final now = DateTime.now(), day = _filed?.dayKey ?? run.day;
    final full = s.ended == null && _didMains(s);
    final did = {for (final e in s.exercises) if (_didOf(e) case final part?) e.id: part};
    final sets = s.exercises.fold(0, (n, e) => n + e.sets.where((st) => st.counts && st.done).length);
    final share = run.sets <= 0 ? 0.0 : math.min(1.0, sets / run.sets), part = c.now.part;
    final answer = s.ended == EndWhy.hard ? -1 : _filed?.felt;
    _filed?.felt ??= answer;
    c.finish(
      (answer: answer, share: share, early: !full, badNight: _badNight, hungry: _hungry, did: did),
      pace: level,
      now: now,
    );
    if (c.now.part > part) c.brisk = true;
    for (final e in s.exercises) {
      final done = e.sets.any((st) => st.done);
      final base = run.bases[e.swappedFrom ?? e.id] ?? e.swappedFrom ?? e.id;
      if (done) {
        c.learned.add(e.id);
        c.skips.remove(base);
        if (e.swappedFrom != null) {
          e.id == base ? c.liked.remove(base) : c.liked[base] = e.id;
          c.note(now, 'swap', '$base ${e.id}');
        }
      } else if (e.sets.any((st) => st.passed)) {
        c.skips[base] = (c.skips[base] ?? 0) + 1;
        c.note(now, 'skip', base);
      }
    }
    final waits = run.tough.values.fold(0, (a, b) => a + b), restBy = c.restBy;
    if (waits > 1) {
      c.restBy = math.min(45, c.restBy + 5);
    } else if (run.rests >= 4 && run.cuts * 2 >= run.rests && share >= 0.98 && (answer ?? 0) >= 0) {
      c.restBy = math.max(-15, c.restBy - 5);
    }
    if (c.restBy != restBy) c.note(now, 'rest', c.restBy);
    c
      ..left = s.ended == EndWhy.time
          ? [for (final e in s.exercises) if (!e.sets.any((st) => st.done)) e.id]
          : const []
      ..say = null
      ..saidOn = null
      ..askAt = null
      ..wait = null
      ..sick = s.ended == EndWhy.sick ? now : c.sick
      ..due = s.ended == EndWhy.time && share < 0.5 ? _freeFrom(shiftDays(day, 1)) : _nextCourseDay(day);
    _courseGoal();
  }

  static const _warm = Duration(hours: 1);

  bool get _stillWarm {
    final last = session?.lastDoneAt;
    return last != null && DateTime.now().difference(last) < _warm;
  }

  @override
  void finishStaleRecovery() {
    super.finishStaleRecovery();
    final s = session, last = s?.lastDoneAt;
    if (s == null || s.complete) return;
    final overnight = s.course?.day.isBefore(todayDate()) ?? false;
    final old = last == null ? overnight : DateTime.now().difference(last) > FitCore.liveStaleAfter;
    if (old && route == 'session') _stepBack();
    if (overnight) courseTidy();
  }

  @override
  void rollNutritionDay() {
    super.rollNutritionDay();
    final before = course?.log.lastOrNull;
    if (!_stillWarm) courseTidy();
    identical(course?.log.lastOrNull, before) ? notifyListeners() : _courseMoved();
  }

  @override
  void courseTidy() {
    final c = course;
    if (c == null) return;
    final now = DateTime.now(), today = todayDate();
    c.setRight(now);
    final s = session, run = s?.course;
    if (s != null && run != null && run.day.isBefore(today) && (s.complete || route != 'session')) {
      if (s.complete) {
        saveAndExit();
      } else if (guideDidWork) {
        s
          ..ended = EndWhy.time
          ..loggedAt = s.lastDoneAt ?? atClock(run.day, 12, 0);
        finishSession();
        saveAndExit();
      } else {
        discardSession();
      }
    }
    if (c.saidOn?.isBefore(today) ?? false) {
      c
        ..say = null
        ..saidOn = null;
    }
    if (c.off || c.sick != null) return;
    _countAway(c, now);
    _courseGoal();
    _easyWeek(c, today, now);
  }

  static LoggedSession? _lastOf(Iterable<LoggedSession> all) =>
      all.fold(null, (a, s) => a == null || s.date.isAfter(a.date) ? s : a);

  bool _buildsMuscle(LoggedSession s) =>
      !isWatchImport(s) &&
      s.exercises.any((e) => e.workingSets.isNotEmpty && !RestState._isCardio(_kindOf(e)) && _kindOf(e) != 'stretch');

  ({DateTime since, DateTime last, int days}) _awayFrom(Course c) {
    final today = todayDate();
    DateTime later(DateTime a, DateTime? b) => b == null || dayOf(b).isAfter(today) || dayOf(b).isBefore(a) ? a : dayOf(b);
    final from = _lastOf(sessions.where((s) => s.course != null && !s.dayKey.isAfter(today)));
    final first = from?.dayKey ?? later(later(dayOf(c.made), c.due), c.up);
    final days = {
      for (final s in sessions)
        if (s.dayKey case final day when day.isAfter(first) && !day.isAfter(today) && _buildsMuscle(s)) day,
    }.toList()
      ..sort();
    var last = first, most = 0;
    for (final day in [...days, today]) {
      most = math.max(most, daysBetween(last, day));
      if (day != today || days.contains(today)) last = day;
    }
    return (since: from?.date ?? first, last: last, days: most);
  }

  void _countAway(Course c, DateTime now) {
    if (c.count == 0) return;
    final (:since, :last, :days) = _awayFrom(c);
    if (c.missesMore(days, since)) {
      c
        ..missed(days, now)
        ..wait = null
        ..say = null
        ..saidOn = null;
    } else if (c.lightUntil case final until? when last.isBefore(shiftDays(dayOf(until), -kLightDays))) {
      c.lightUntil = now.add(const Duration(days: kLightDays));
    }
  }

  void _easyWeek(Course c, DateTime today, DateTime now) {
    if (c.now.part == 0) return;
    final week = weekStartOf(today);
    final since = c.easyWeek ?? weekStartOf(dayOf(c.made));
    if (c.easyWeek == week) return;
    final want = math.min(2, courseDaysAWeek);
    int done(DateTime from, DateTime to) =>
        sessions.where((s) => s.course != null && !s.dayKey.isBefore(from) && s.dayKey.isBefore(to)).length;
    final steady = daysBetween(since, week) >= _steadyWeeks * 7 &&
        [
          for (var k = 1; k <= _steadyWeeks; k++) done(shiftDays(week, -7 * k), shiftDays(week, 7 - 7 * k)),
        ].every((n) => n >= want);
    final up = shiftDays(dayOf(c.up ?? c.made), 1);
    final stuck = daysBetween(since, today) >= kStallDays && done(up, today) >= kCourseGoodWorkouts[level] * 2;
    if (!steady && !stuck) return;
    c
      ..easyWeek = week
      ..note(now, 'easy week');
  }
}
