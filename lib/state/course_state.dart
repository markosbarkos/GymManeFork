part of 'fit_state.dart';

enum CourseDay { ask, ready, later, tired, moved, sick, rest, done }

enum CourseSplit { whole, upper, lower }

class CourseMove {
  const CourseMove(this.ex, this.base, this.slot,
      {required this.sets, required this.seconds, required this.rest, this.share = 1});

  final Exercise ex;
  final String base;
  final CourseSlot slot;
  final int sets;
  final int seconds;
  final int rest;
  final double share;

  CourseMove withSets(int sets) =>
      CourseMove(ex, base, slot, sets: sets, seconds: seconds, rest: rest, share: share);

  CourseMove withRest(int rest) =>
      CourseMove(ex, base, slot, sets: sets, seconds: seconds, rest: rest, share: share);
}

typedef _Lift = ({DateTime at, double kg, double reps, int felt, bool soft, bool own});

typedef _Had = ({double done, double before, bool whole, bool hard, bool soft});

typedef _Pools = ({
  Map<Enum, Set<String>> all,
  Map<CourseSlot, Set<String>> heavy,
  Map<String, int> from,
  Map<String, int> least,
});

mixin CourseState on RestState, LevelState, WorkoutState, GuideState, CoachState {
  Course? _course;

  Course? get course => _course;

  set course(Course? to) => _course = to?..comesTrue = _comesTrue;

  static const _laterHours = 3;
  static const _extraSeconds = 40;
  static const _firstSeconds = 20.0;
  static const _firstReps = 8;
  static const _leastReps = 5;
  static const _leastPairs = 6;
  static const _lightMove = 5.0;
  static const _less = 0.75;
  static const _moreShare = 0.15;
  static const _moreHold = 5.0;
  static const _holdFactor = 1.14;
  static const _lastWorkouts = 3;
  static const _longBreak = 28;
  static const _movesLeast = 3;
  static const _slowLeast = 3;
  static const _afterHard = 0.95;
  static const _hardLeast = 4;
  static const _newSets = 2;
  static const _weekMost = 20;
  static const _tightDay = 10;
  static const _tightRest = 45;
  static const _warmTime = 100;
  static const _hardSets = 4;
  static const _swapsShown = 8;
  static const _noStrength = {'cardio', 'stretch', 'sport'};
  static const _twoDays = 48;
  static const _lightRest = 0.6;
  static const _mostRest = 0.8;
  static const _barSlack = 1.1;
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

  static final Map<CourseSlot, Set<String>> _mains = {
    for (final slot in CourseSlot.values)
      slot: {for (final ids in kCourseLadder[slot]!) ...ids, ...?kCourseWeights[slot], ...kCourseLater[slot]!},
  };

  static const _near = {
    CourseSlot.legs: {CourseSlot.legs, CourseSlot.hips},
    CourseSlot.hips: {CourseSlot.legs, CourseSlot.hips},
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

  static final _Pools _pools = _makePools();

  Map<Enum, Set<String>> get coursePools => _pools.all;

  Map<CourseSlot, Set<String>> get courseHeavy => _pools.heavy;

  static _Pools _makePools() {
    final all = <Enum, Set<String>>{
      for (final slot in _bigMuscles.keys)
        slot: {
          ...?kCourseWeights[slot],
          ...kCourseSeconds[slot]!,
          if (slot == CourseSlot.pull) ...kCourseBackFloor,
        },
      for (final MapEntry(:key, :value) in kCourseExtras.entries) key: {...value},
      CourseSlot.core: {...kCourseLater[CourseSlot.core]!, ...kCourseSeconds[CourseSlot.core]!},
    };
    final heavy = {for (final slot in _bigMuscles.keys) slot: <String>{}};
    final from = <String, int>{}, least = <String, int>{};
    final rest = <Enum, Map<String, List<Exercise>>>{};
    for (final e in kExercises) {
      if (_leftOut(e)) continue;
      final family = _familyOf(e), slot = _slots[_worksOn(e)];
      if (e.equipment == 'Barbell' && kHeavyFirst.contains(family) && heavy.containsKey(slot)) {
        heavy[slot]!.add(e.id);
        if (!all[slot]!.contains(e.id)) from[e.id] = kCourseRungs;
        continue;
      }
      for (final to in _placesOf(e, family)) {
        if (!all[to]!.contains(e.id)) ((rest[to] ??= {})[family] ??= []).add(e);
      }
    }
    for (final MapEntry(key: to, value: families) in rest.entries) {
      bool weighs(Exercise e) => ownHardness(e.id) == null;
      final weights = _inTurns(families.values).where(weighs).toList();
      final plain = [for (final l in families.values) ...l.where((e) => !weighs(e))]
        ..sort((a, b) => ownHardness(a.id)!.compareTo(ownHardness(b.id)!));
      for (final e in weights) {
        least[e.id] = switch (e.difficulty) { 'Beginner' => 0, 'Advanced' => kSkillFrom, _ => kFreeLifts };
      }
      for (final list in [weights, plain]) {
        for (final (i, e) in list.indexed) {
          final part = (kAllOpen * math.pow((i + 1) / list.length, 2)).ceil() - 1;
          from[e.id] = math.max(least[e.id] ?? 0, math.min(from[e.id] ?? part, part));
        }
      }
      all[to]!.addAll([for (final e in weights) e.id, for (final e in plain) e.id]);
    }
    return (all: all, heavy: heavy, from: from, least: least);
  }

  static List<Exercise> _inTurns(Iterable<List<Exercise>> lists) => [
        for (var i = 0; lists.any((l) => i < l.length); i++)
          for (final l in lists)
            if (i < l.length) l[i],
      ];

  static bool _leftOut(Exercise e) =>
      _noStrength.contains(e.kind) ||
      kExerciseModes[e.id] == 'cardio' ||
      kStretchIds.contains(e.id) ||
      kCardioExtras.contains(e.id) ||
      const [kJumps, kSkillMoves, kNeedsHelper, kSameMove, kOddMoves].any((ids) => ids.contains(e.id));

  static List<Enum> _placesOf(Exercise e, String family) => switch (_worksOn(e)) {
        'biceps' when family == 'pull-up' => const [CourseSlot.pull],
        'biceps' || 'forearm' => const [CourseExtra.biceps],
        'triceps' => const [CourseExtra.triceps],
        'calves' => const [CourseExtra.calves],
        'lowerback' => const [CourseExtra.lowerback],
        'trapezius' => const [CourseExtra.upperback],
        'shoulders' when kRearRaises.contains(e.id) || const {'row', 'fly'}.contains(family) =>
          const [CourseExtra.upperback],
        'shoulders' => const [CourseExtra.shoulders],
        'back' when const {'raise', 'hang', 'push-up'}.contains(family) => const [CourseExtra.upperback],
        'back' => const [CourseSlot.pull],
        'chest' => const [CourseSlot.push],
        'glutes' when !kCompound.contains(family) => const [CourseExtra.hips],
        'glutes' || 'hamstrings' => const [CourseSlot.hips],
        'quads' when family == 'hip' => const [CourseExtra.hips],
        'quads' => const [CourseSlot.legs],
        _ when family == 'twist' && e.equipment == 'Cable' => const [CourseExtra.sides],
        _ => const [CourseSlot.core, CourseExtra.sides],
      };

  static final Map<String, String> _families = {};

  static String _familyOf(Exercise e) => _families[e.name] ??= moveFamily(e.name);

  static bool _sameKind(Exercise a, Exercise b) {
    final family = _familyOf(a), other = _familyOf(b);
    return family.isNotEmpty && family == other || kHipLifts.contains(family) && kHipLifts.contains(other);
  }

  static bool _alike(Exercise a, Exercise b) {
    final family = _familyOf(a), both = {_worksOn(a), _worksOn(b)};
    return family.isNotEmpty &&
        family == _familyOf(b) &&
        (both.length == 1 || !both.contains('shoulders') && _slots[both.first] == _slots[both.last]);
  }

  static int _prime(int n) {
    var p = math.max(2, n);
    while ([for (var d = 2; d * d <= p; d++) d].any((d) => p % d == 0)) {
      p++;
    }
    return p;
  }

  static Exercise? _ringAt(List<Exercise> ring, int turn, bool Function(Exercise) fits) {
    if (ring.isEmpty) return null;
    final size = _prime(ring.length);
    final step = math.max(1, (size * 0.618).floor()), next = math.max(1, (size * 0.382).floor());
    for (var i = 0; i < size; i++) {
      final at = (turn * step + i * next) % size;
      if (at < ring.length && fits(ring[at])) return ring[at];
    }
    return null;
  }

  List<Exercise> _ringOf(Enum pool) =>
      _remember(('ring', pool), () => [for (final id in coursePools[pool]!) ?exerciseById(id)], 0);

  Object _levels(CourseStep s) => (s.at, s.down.isEmpty ? '' : '${s.rungs} ${s.laps}');

  Set<String> _poolHere(Enum pool, CourseStep s) =>
      _remember(('pool', pool, _levels(s)), () => _findPool(pool, s), _placeStamp);

  Set<String> _findPool(Enum pool, CourseStep s) {
    final most = pool is CourseExtra ? kExtraMost : kMoveMost;
    bool light(Exercise e) => _gentle < 2 && const {'Dumbbell', 'Kettlebell'}.contains(e.equipment);
    final here = [
      for (final e in _here(coursePools[pool]!, s))
        if ((hardnessOf(e) ?? 0) <= _mainOwn(s, courseSlotOf(e)) * most)
          if (!takesWeight(e.id) || s.part > 0 || light(e)) e,
    ];
    final least = _hardest(here) * (s.part < kSkillFrom ? kFarFromBest : kNearBest);
    final near = [
      for (final e in here)
        if ((hardnessOf(e) ?? least) >= least && (_pools.least[e.id] ?? 0) <= s.part)
          if (_gentle < 2 || !kBendsBack.contains(e.id)) e,
    ];
    if (near.any((e) => takesWeight(e.id))) near.removeWhere((e) => kOnlyWithoutWeights.contains(e.id));
    final open = [for (final e in near) if ((_pools.from[e.id] ?? 0) <= s.part) e];
    return {for (final e in open.length > 2 ? open : near) e.id};
  }

  double _hardest(Iterable<Exercise> all) => all.fold(0.0, (n, e) => math.max(n, hardnessOf(e) ?? 0));

  static const _finishFrom = 6;
  static const _finishTo = 21;
  static const _finishUses = 8;

  Map<String, int> get _unfinished => _remember('unfinished', () {
        final today = todayDate(), out = <String, int>{};
        for (final MapEntry(key: id, value: all) in _remember('history', _historyIndex).entries) {
          final ago = daysBetween(dayOf(all.first.date), today);
          if (ago < _finishFrom || ago > _finishTo || !takesWeight(id)) continue;
          final days = [for (final h in all.take(_finishUses)) dayOf(h.date)];
          final gaps = [for (var i = 1; i < days.length; i++) daysBetween(days[i], days[i - 1])];
          if (days.length < _finishUses || gaps.any((n) => n > _finishTo)) out[id] = ago;
        }
        return out;
      }, todayDate());

  Exercise? _begun(List<Exercise> ring, bool Function(Exercise) fits) {
    final all = _unfinished;
    Exercise? out;
    if (all.isEmpty) return out;
    for (final e in ring) {
      if ((all[e.id] ?? 0) > (all[out?.id] ?? 0) && fits(e)) out = e;
    }
    return out;
  }

  Exercise? _pick(Enum pool, CourseStep s, int turn, Set<String> not, {required List<Exercise> beside}) {
    final here = _poolHere(pool, s), ring = _ringOf(pool);
    bool open(Exercise e) => here.contains(e.id) && !not.contains(e.id);
    bool fits(Exercise e) => open(e) && (takesWeight(e.id) || _enoughReps(e));
    bool unlike(Exercise e) => open(e) && !beside.any((x) => _alike(x, e)) && fits(e);
    bool third(Exercise e) => beside.where((x) => _sameKind(x, e)).length > 1;
    bool other(Exercise e) => unlike(e) && !third(e);
    bool opens(Exercise e) => _pools.from[e.id] == s.part && other(e);
    if (turn.isEven) {
      final loved = [for (final e in ring) if (favorites[e.id] == true) e];
      if (_ringAt(loved, turn ~/ 2, fits) case final e?) return e;
    }
    if (_begun(ring, other) case final e?) return e;
    final known = [for (final id in kCourseWeights[pool] ?? const <String>[]) ?exerciseById(id)];
    if (_ringAt(turn.isOdd ? ring : known, turn ~/ 2, turn.isOdd ? opens : other) case final e?) return e;
    final weights = [for (final e in ring) if (takesWeight(e.id)) e];
    final plain = [for (final e in ring) if (!takesWeight(e.id)) e];
    final many = weights.where((e) => here.contains(e.id)).length;
    final heavy = math.min(kWeightsMost, many), light = heavy == 1 ? 2 : 1;
    final round = turn ~/ (heavy + light), at = turn % (heavy + light);
    final lists = at < heavy
        ? [(weights, round * heavy + at), (plain, turn)]
        : [(plain, round * light + at - heavy), (weights, turn)];
    bool onFeet(Exercise e) => other(e) && !_onBareGround(e);
    for (final rule in [if (turn % 3 != 2) onFeet, other, unlike, fits]) {
      for (final (list, n) in lists) {
        if (_ringAt(list, n, rule) case final e?) return e;
      }
    }
    return null;
  }

  bool get courseOn => course?.off == false;

  double get _courseBmi {
    final kg = knownWeightKg, m = profile.heightCm / 100;
    return kg == null || m <= 0 ? 0 : kg / (m * m);
  }

  int get _gentle => courseGentle(age: profile.age, bmi: _courseBmi);

  int get _courseMost => courseMost(age: profile.age, gentle: _gentle);

  bool get _restsLong => _gentle > 1;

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
      ..nameStep()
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
    final spot = course?.spot ?? '', goal = course?.goal ?? 0, parts = course?.partsDone ?? 0;
    session?.course = null;
    if (course?.sick != null) _markSick(course!.sick!);
    course = Course(made: DateTime.now())
      ..due = todayDate()
      ..brisk = true
      ..spot = spot
      ..goal = goal
      ..parts = parts
      ..nameStep()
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

  @override
  void _seedCalculatorsFromProfile() {
    super._seedCalculatorsFromProfile();
    final goal = course?.goal;
    _courseGoal();
    if (!_loading && course?.goal != goal) syncTrainReminder();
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
  void toggleItem(String spot, String item) {
    course?.owned.removeWhere((_, most) => most.spot == spot);
    super.toggleItem(spot, item);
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

  bool _barFits(Exercise e) =>
      courseSpot == 'gym' &&
      profile.age >= 16 &&
      toDisplayWeight(math.max(firstWeightKg(e), bestLift(e.id))) * _barSlack >= barFor(e.id);

  bool _suits(Exercise e, CourseStep s) {
    final id = e.id, calm = _gentle > 0 || s.part < kFreeLifts, old = _gentle > 1, weighs = takesWeight(id);
    final lifts = s.part >= kFreeLifts && _gentle <= (profile.age >= kCourseMid ? 1 : 0);
    if (isCustom(id)) return true;
    if (kJumps.contains(id) || !lifts && kOverheadLifts.contains(id)) return false;
    if (kSkillMoves.contains(id) && (calm || s.part < kSkillFrom)) return false;
    if (e.equipment == 'Barbell' && (!lifts || !_barFits(e))) return false;
    if (weighs && s.part < kFreeLifts && e.difficulty == 'Advanced') return false;
    if (exerciseById(kPlainOf[id] ?? '') case final plain?) {
      if (old || s.part < kFreeLifts || ownHardness(plain.id)! > _mainOwn(s, courseSlotOf(plain))) return false;
    }
    if (old && (kUnsteady.contains(id) || needsOf(e).split(' ').contains('bar'))) return false;
    return !old && _courseBmi < kObese || !kHeadLow.contains(id) && !kDips.contains(id);
  }

  Iterable<Exercise> _fitting(Iterable<String> ids, CourseStep s) =>
      ids.map(exerciseById).nonNulls.where((e) => _canHere(e) && _suits(e, s));

  List<Exercise> _here(Iterable<String> ids, CourseStep s) => _fitting(ids, s).toList();

  int _rungOf(CourseStep s, CourseSlot slot) => math.min(s.rungOf(slot) + s.lapOf(slot), courseTop(_gentle));

  List<String> _ladderAt(CourseSlot slot, int level) => kCourseLadder[slot]![math.min(level, courseTop(_gentle))];

  List<String> _rungIds(CourseStep s, CourseSlot slot) => _ladderAt(slot, s.rungOf(slot) + s.lapOf(slot));

  int _lapOf(CourseStep s, CourseSlot slot) => s.rungOf(slot) + s.lapOf(slot) - _rungOf(s, slot);

  double _reach(Exercise e) {
    final own = hardnessOf(e);
    return own == null ? 0 : own * math.sqrt(_longest(e) / 20);
  }

  int _longest(Exercise e) =>
      longestSet(hardnessOf(e), hold: isTimed(e.id), sided: isEachSide(e.id) || isSidedReps(e.id));

  Iterable<Exercise> _onRung(CourseStep s, CourseSlot slot, int rung) {
    final ids = kCourseLadder[slot]![rung];
    if (s.at >= course!.rowsFrom || !ids.contains(kCourseRows.first)) return _fitting(ids, s);
    return _fitting([...ids.where((id) => !kCourseRows.contains(id) && id != 'vertical-row'), 'banded-row', 'vertical-row'], s);
  }

  Exercise? _mainOf(CourseStep s, CourseSlot slot) => s.down.isNotEmpty
      ? _findMain(s, slot)
      : _remember(('mainOf', s.at, slot), () => _findMain(s, slot), _placeStamp);

  Object get _placeStamp {
    final spot = courseSpot;
    return (identityHashCode(course), spot, identityHashCode(gear[spot]), profile.age, _courseBmi);
  }

  Exercise? _findMain(CourseStep s, CourseSlot slot) {
    final lap = _lapOf(s, slot);
    final badly = s.down.contains(slot) ? _mainOf(courseStep(s.at), slot) : null;
    Exercise? last;
    for (var r = _rungOf(s, slot); r >= 0 && last == null; r--) {
      last = _onRung(s, slot, r).where((e) => e.id != badly?.id).firstOrNull;
    }
    last ??= badly;
    if (lap == 0) return last;
    final weights = _here(kCourseWeights[slot] ?? const [], s);
    final more = _gentle > 0 ? math.min(kMoveMost, 1 + lap / 100) : 1 + lap / 100;
    final top = math.max(_mainOwn(s, slot) * more, last == null ? 0 : hardnessOf(last) ?? 0);
    List<Exercise> upTo(List<String> ids) => [for (final e in _here(ids, s)) if ((hardnessOf(e) ?? 0) <= top) e];
    var hard = upTo(kCourseLater[slot]!);
    if (hard.length < kLaterLeast) hard = {?last, ...hard, ...upTo(kCourseSeconds[slot]!)}.toList();
    final least = hard.fold(0.0, (n, e) => math.max(n, _reach(e))) * kNearReach;
    final all = [...weights, if (weights.length < kLaterLeast) for (final e in hard) if (_reach(e) >= least) e];
    if (all.isEmpty) return last;
    return all[(all.first.id == last?.id ? lap : lap - 1) % all.length];
  }

  double? hardnessOf(Exercise e) {
    final own = ownHardness(e.id);
    if (own != null || takesWeight(e.id)) return own;
    return switch (e.difficulty) { 'Beginner' => 3, 'Advanced' => 7.5, _ => 5 };
  }

  CourseSlot courseSlotOf(Exercise e) => _slots[_worksOn(e)] ?? CourseSlot.core;

  static String _worksOn(Exercise e) =>
      e.primary == 'quads' && kHipLifts.contains(_familyOf(e)) ? 'glutes' : e.primary;

  static String _moveOf(Exercise e) => kSameKind[_familyOf(e)] ?? _familyOf(e);

  double _mainOwn(CourseStep s, CourseSlot slot) => ownHardness(_rungIds(s, slot).first)!;

  int _lengthOf(CourseStep s, CourseSlot slot) {
    if (s.down.contains(slot)) return s.secondsOf(slot);
    final now = _mainOf(s, slot)?.id, age = s.ages[slot.index];
    var from = s.at - age;
    while (from > 1 && s.at - from < kPartSteps * 2) {
      final before = courseStep(from - 1);
      if (_mainOf(before, slot)?.id != now) break;
      from = before.at - before.ages[slot.index];
    }
    return math.min(kCourseLongSet, s.secondsOf(slot) + 5 * ((s.at - from) ~/ 4 - age ~/ 4));
  }

  Exercise? courseNewMove(int n) {
    final s = course!.stepAt(n), slot = s.fresh;
    if (slot == null) return null;
    final e = courseMoveOf(s, slot);
    return e?.id == courseMoveOf(course!.stepAt(n - 1), slot)?.id ? null : e;
  }

  double _level(Exercise e) {
    final c = course!, slot = courseSlotOf(e);
    return c.levelAt(c.step, slot, _mainOwn(c.now, slot)) * (c.skill[e.id] ?? 1);
  }

  double hardnessFelt(LoggedSession s, LoggedExercise e) {
    final work = e.workingSets, ex = exerciseById(e.id);
    if (ex == null || work.isEmpty || course == null) return 0;
    final kind = _kindOf(e);
    if (kind == 'stretch') return 0;
    if (RestState._isCardio(kind)) return _tires(s, e, plain: true) ? math.min(1.2, 0.5 * math.sqrt(_secondsOf(s, e) / 1800)) : 0;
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
    final at = now ?? DateTime.now(), most = _restsLong ? kRestMost : kRestBase;
    final out = <String, double>{};
    for (final s in sessions) {
      if (s.date.isAfter(at) || at.difference(s.date).inHours >= most) continue;
      final rests = _restsOf(s, plain: true);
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
      {String? muscle, Set<CourseSlot>? slots, Set<String> had = const {}, Map<String, double> planned = const {}}) {
    Exercise? best;
    var least = double.infinity;
    for (final id in _spares) {
      final e = not.contains(id) ? null : exerciseById(id);
      if (e == null || muscle != null && e.primary != muscle) continue;
      if (slots != null && !slots.contains(courseSlotOf(e))) continue;
      final top = _mainOwn(s, courseSlotOf(e)), own = hardnessOf(e) ?? top;
      if (own > top * kMoveMost || own < top * kFarFromBest || s.part == 0 && takesWeight(e.id) || !_fresh(e, tired)) continue;
      if (muscle == null && (planned[e.primary] ?? 0) >= 1 || !_canHere(e) || !_suits(e, s)) continue;
      final load = muscle != null
          ? 0.0
          : muscleShares(e)
              .entries
              .fold(0.0, (n, m) => n + ((tired[m.key] ?? 0) + (planned[m.key] ?? 0)) * m.value);
      final score = load * 10 + (top - own).abs() - (favorites[id] == true ? 1 : 0) +
          (_onBareGround(e) ? 3 : 0) +
          (had.contains(id) ? 2 : 0);
      if (score < least) {
        least = score;
        best = e;
      }
    }
    return best;
  }

  bool _mayLike(Exercise e, Exercise base, CourseStep s, {required bool again}) {
    if (!_canHere(e) || !_suits(e, s)) return false;
    final slot = courseSlotOf(base), main = _mainOwn(s, slot), own = hardnessOf(e), usual = hardnessOf(base) ?? main;
    if (s.down.contains(slot) && (own == null ? !takesWeight(base.id) : own > usual)) return false;
    if (own == null || isCustom(e.id)) return true;
    final near = _gentle == 0 || own <= main * kRungNear;
    if (own > math.max(usual, main * kMoveMost) && !(near && _sameRung(e, base, s)) && !_goesWell(e.id)) return false;
    return !again || own >= usual * kWishLeast;
  }

  bool _sameRung(Exercise a, Exercise b, CourseStep s) {
    final rung = _rungIds(s, courseSlotOf(b));
    return rung.contains(a.id) && rung.contains(b.id);
  }

  bool _goesWell(String id) {
    final last = exerciseHistory(id).firstOrNull, had = _had(id);
    return last != null &&
        had != null &&
        had.whole &&
        !had.hard &&
        had.done >= kCourseShortSet &&
        daysBetween(dayOf(last.date), todayDate()) <= _longBreak;
  }

  void _like(String base, String to) {
    final c = course!;
    c.liked.remove(base);
    c.likedAt.remove(base);
    final slot = exerciseById(base) == null ? null : courseSlotOf(exerciseById(base)!);
    if (to == base && (slot == null || _wishOf(slot, exerciseById(base)!, c.now) == null)) return;
    c.liked[base] = to;
    c.likedAt[base] = c.step;
  }

  Exercise? _wishOf(CourseSlot slot, Exercise base, CourseStep s) {
    final c = course!;
    if (c.liked.isEmpty || _lapOf(s, slot) > 0 || !_mains[slot]!.contains(base.id)) return null;
    for (final MapEntry(:key, :value) in c.liked.entries.toList().reversed) {
      final since = c.likedAt[key] ?? 0, old = since < 0 ? exerciseById(key) : null;
      final at = old != null && !_canHere(old) ? -since : since;
      if (at < 1 || key == base.id || key == value || !_ladderAt(slot, c.levelOf(at, slot)).contains(key)) continue;
      if (exerciseById(value) case final e? when _mayLike(e, base, s, again: true)) return e;
    }
    return null;
  }

  Exercise _wanted(Exercise base, CourseStep s, Set<String> not) {
    final c = course!;
    if (exerciseById(c.liked[base.id] ?? '') case final e?) {
      final again = c.step >= (c.likedAt[base.id] ?? c.step).abs() + kPartSteps;
      if (e.id == base.id || _mayLike(e, base, s, again: again)) return e;
    } else if (_wishOf(courseSlotOf(base), base, s) case final e?) {
      return e;
    }
    if ((c.skips[base.id] ?? 0) < 2) return base;
    return _spare(s, {...not, base.id}, const {}, muscle: base.primary) ?? base;
  }

  static const _anyDay = FreeWeek([_noon, _noon, _noon, _noon, _noon, _noon, _noon]);
  static const _noon = [(from: 12 * 60, to: 13 * 60)];
  static const _briskStep = 5;
  static const _restedPart = 0.78;
  static const _workoutMinutes = 45;

  FreeWeek get _week => freeWeek.isEmpty ? _anyDay : freeWeek;

  int _daysWanted(CourseStep step, {bool old = false}) {
    final free = _week.days.length, quick = profile.age < 18 || level == 2 && _gentle == 0;
    final steady = old || course?.brisk == false && step.part <= course!.part;
    final most = steady ? math.min(_courseMost, math.max(_splitDays - 1, old ? 0 : course!.goal)) : _courseMost;
    final want = math.min(courseDays(step, free, gentle: _gentle), most);
    return !steady && quick && step.part == 0 && step.at >= _briskStep ? math.min(free, want + 1) : want;
  }

  bool _restsBetween(List<int> days, {required bool halves}) {
    final rest = _restsLong
        ? MuscleRest(start: DateTime(2000), effort: 1, age: profile.age, bmi: bodyMass).hours * _restedPart
        : kRestBase;
    final short = _restsLong && days.length < 3 ? _shortRest * 2 : _shortRest, apart = halves ? 2 : 1;
    final need = rest * 60 + _workoutMinutes - short.inMinutes;
    int at(int i) => (days[i % days.length] + 7 * (i ~/ days.length)) * kDayMinutes + _week.best(days[i % days.length])!.from;
    return [for (var i = 0; i < days.length; i++) at(i + apart) - at(i)].every((gap) => gap >= need);
  }

  List<int> _daysFor(CourseStep step, {bool old = false}) =>
      _remember(('courseDays', step.part, _daysWanted(step, old: old)), () => _restedDays(step, _daysWanted(step, old: old)),
          (freeWeek, profile.age, level, bodyMass, course?.brisk, course?.part, course?.goal));

  List<int> _restedDays(CourseStep step, int most) {
    List<int> pick(int n) => _week.spread(n, fits: (days) => _restsBetween(days, halves: n >= _splitDays));
    final split = step.part > _splitPart || step.part == _splitPart && pick(_splitDays - 1).isNotEmpty;
    for (var n = most; n > 1; n--) {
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

  int courseSetsIn(CourseStep step) => math.min(math.max(1, _courseMost - 1), step.sets);

  int get courseDaysAWeek => courseDaysIn(course!.now);

  @override
  int get trainDays => courseDaysIn(course?.now ?? courseStep(1));

  Exercise? courseMoveOf(CourseStep s, CourseSlot slot) => switch (_mainOf(s, slot)) {
        final base? => _wanted(base, s, const {}),
        null => null,
      };

  static const _splitPart = 2;
  static const _splitDays = 4;

  bool courseSplits(CourseStep step) => step.part >= _splitPart && courseDaysIn(step) >= _splitDays;

  CourseSplit get courseSplit => _splitAfter(course!.count);

  CourseSplit _splitAfter(int count) => !courseSplits(course!.now)
      ? CourseSplit.whole
      : (count.isEven ? CourseSplit.upper : CourseSplit.lower);

  bool? _light, _meets;

  bool get _meetsNew => _meets ?? _meetsNow;

  bool get _meetsNow {
    final step = course!.now, slot = step.fresh;
    final e = slot == null ? null : courseMoveOf(step, slot);
    return e != null && !course!.learned.contains(e.id);
  }

  bool get courseLight => _light ?? _lightWeek;

  bool _lightWeekOn(DateTime at) {
    final until = course!.lightUntil;
    return until != null && until.isAfter(at) && !shiftDays(dayOf(until), -kLightDays).isAfter(at);
  }

  bool get _lightWeek => _lightWeekOn(DateTime.now());

  bool get courseLightWeek =>
      _lightWeek && course!.say != CourseSay.hard && _remember('lightWeek', _isLighter, (_planStamp, course!.say));

  bool _isLighter() {
    int sets() => _todayOf(null).fold(0, (n, m) => n + m.sets);
    final now = _withLight(sets);
    _light = false;
    _meets = _meetsNow;
    try {
      return now < sets();
    } finally {
      _light = _meets = null;
    }
  }

  bool get _held => courseLight || course!.back > 0;

  DateTime? get _hardAt {
    final last = sessions.reversed.where((s) => s.course != null).firstOrNull;
    return last?.felt == -1 ? last!.date : null;
  }

  bool get _afterLight {
    final last = sessions.reversed.where((s) => s.course != null).firstOrNull;
    return last != null && _lightWeekOn(last.date);
  }

  bool get _stays => _held || _hardAt != null || _afterLight;

  bool get _fewSets {
    if (_held) return true;
    for (final s in sessions.reversed.where((s) => s.course != null)) {
      if (s.felt != -1) return false;
      if (_lightWeekOn(s.date) || course!.wasSoft(s.date)) return true;
    }
    return false;
  }

  bool get _half => course!.back > kBackWorkouts ~/ 2;

  int _mostSets(Exercise e) => (hardnessOf(e) ?? 0) > kLastEasy ? math.min(_courseMost, _hardSets) : _courseMost;

  int _setsNow(int sets, {CourseSay? say, int? most}) {
    final now = math.max(1, _half ? (sets / 2).ceil() : (_fewSets ? sets - 1 : sets));
    return switch (say ?? course!.say) {
      CourseSay.easy => 1,
      CourseSay.hard => math.min(now + 1, _fewSets ? sets : most ?? _courseMost),
      _ => now,
    };
  }

  double _shareNow(int sets, {CourseSay? say}) {
    final easy = (say ?? course!.say) == CourseSay.easy && _setsNow(sets, say: CourseSay.normal) == 1;
    return (_half ? _less : 1) * (easy ? _less : 1);
  }

  CourseMove _dose(Exercise e, String base, int n,
      {int? sets, int? seconds, CourseSay? say, bool plain = false, bool done = false, CourseStep? as}) {
    final c = course!, s = as ?? c.stepAt(n), slot = courseSlotOf(e), known = done || _knownAt(e, slot, n, s);
    final most = known ? _mostSets(e) : _newSets, many = math.min(sets ?? s.setsOf(slot, _courseMost), most);
    final share = plain ? 1.0 : _shareNow(many, say: say);
    final want = _workSeconds(e, slot, n, s, known: known, base: seconds) * share;
    final length = math.max(want, _leastFor(e, slot, s));
    return CourseMove(e, base, slot,
        sets: plain ? many : _setsNow(many, say: say, most: most),
        seconds: _inPairs(e, length).round(),
        rest: breakAfter(e, s, n, length),
        share: share);
  }

  bool _knownAt(Exercise e, CourseSlot slot, int n, CourseStep s) =>
      n == course!.step ? course!.learned.contains(e.id) : s.fresh != slot;

  double _workSeconds(Exercise e, CourseSlot slot, int n, CourseStep s, {required bool known, int? base}) {
    final c = course!, own = hardnessOf(e);
    final first = isTimed(e.id) ? _firstSeconds : _firstReps * paceOf(e.id);
    if (own == null) return known ? _extraSeconds.toDouble() : math.min(kCourseLongSet.toDouble(), first);
    final main = _mainOwn(s, slot);
    final want = c.secondsAt(n, slot,
        own: own,
        mainOwn: isTimed(e.id) ? math.min(main, own * _holdFactor) : main,
        id: e.id,
        base: base ?? s.secondsOf(slot),
        known: known);
    final long = _longest(e).toDouble(), had = known && n == c.step ? _had(e.id) : null;
    if (had != null) return math.min(long, _nearLast(e, want, had, longer: s.kind == CourseKind.longer));
    return math.min(long, known && n != c.step ? want : math.min(want, first));
  }

  double _leastFor(Exercise e, CourseSlot slot, CourseStep s) {
    final own = hardnessOf(e);
    if (own == null) return 0;
    final easy = own <= ownHardness(kCourseLadder[slot]!.first.first)! * 1.1;
    final pairs = kInTurns.contains(e.id) && own <= math.min(_lightMove, _mainOwn(s, slot));
    final reps = pairs ? _leastPairs : easy ? _leastReps : (kSlowReps.contains(e.id) ? _slowLeast : _hardLeast);
    final least = easy ? kCourseEasySet : kCourseShortSet;
    return math.min(_longest(e).toDouble(), math.max(least.toDouble(), isTimed(e.id) ? 0 : reps * paceOf(e.id)));
  }

  double _nearLast(Exercise e, double want, _Had had, {required bool longer}) {
    final one = isTimed(e.id) ? _moreHold / 2 : paceOf(e.id);
    final rises = !had.hard && !_stays && had.whole;
    final less = math.min(had.done * _afterHard, had.done - (isTimed(e.id) ? 0 : one));
    if (_meetsNew) return rises ? had.done : math.min(want, had.hard ? less : had.done);
    if (!rises) return math.min(want, had.hard ? less : had.done);
    final most = had.done + math.max(had.done * _moreShare, isTimed(e.id) ? _moreHold : 2 * one);
    final least = math.max(had.done, longer && had.before > 0 ? had.before + one : 0);
    return want.clamp(math.min(least, most), most).toDouble();
  }

  double _inPairs(Exercise e, double length) {
    if (!kInTurns.contains(e.id) || modeOf(e.id).isNotEmpty) return length;
    final pace = paceOf(e.id);
    return math.max(2, repsIn(e.id, length.round()) ~/ 2 * 2) * pace;
  }

  LoggedSession? _sessionWith(({DateTime date, LoggedExercise ex}) h) =>
      _sessionsOnDay(h.date).where((s) => s.exercises.any((e) => identical(e, h.ex))).firstOrNull;

  DateTime get _trainedSince => _remember('trainedSince', () {
        var since = DateTime.now();
        for (final s in sessions.reversed) {
          if (isWatchImport(s) || FitCore.isStretching(s)) continue;
          if (since.difference(s.date).inDays > _longBreak) break;
          since = s.date;
        }
        return dayOf(since);
      }, todayDate());

  bool _beforeBreak(DateTime day) => daysBetween(day, todayDate()) > _longBreak && day.isBefore(_trainedSince);

  double _doneSeconds(LoggedExercise e) {
    final work = [for (final x in e.workingSets) if ((x.sec ?? 0) > 0 || x.reps > 0) x];
    return work.isEmpty ? 0 : work.fold(0.0, (n, x) => n + (x.sec ?? x.reps * paceOf(e.id))) / work.length;
  }

  Object _courseStamp(String id) =>
      (identityHashCode(course), course!.step, course!.count, course!.short[id]?.$1, todayDate());

  _Had? _had(String id) => _remember(('had', id), () => _hadOf(id), _courseStamp(id));

  _Had? _hadOf(String id) {
    final c = course!;
    _Had? out;
    var seen = 0;
    for (final h in exerciseHistory(id)) {
      final s = _sessionWith(h), done = _doneSeconds(h.ex);
      if (s == null || s.course == null || done <= 0) continue;
      if (_beforeBreak(s.dayKey) || seen == _lastWorkouts) break;
      final short = _shortOn(id, s.date), had = out;
      if (had == null || had.soft) {
        out = (done: done, before: 0, whole: !short, hard: s.felt == -1, soft: !short && c.wasSoft(s.date));
      }
      if (out != null && s.course! < c.step) {
        out = (done: out.done, before: math.max(out.before, done), whole: out.whole, hard: out.hard, soft: out.soft);
      }
      if (short) break;
      seen++;
    }
    return out;
  }

  Object get _planStamp {
    final c = course!;
    return (_placeStamp, c.step, c.count, c.back, c.learned.length, c.eases.length, c.shifts.length, todayDate(),
        freeWeek, c.restBy, Object.hashAll([for (final kind in BreakKind.values) c.cutBy[kind]]));
  }

  List<CourseMove> courseStepMoves(int n) =>
      _remember(('stepMoves', n), () => List.unmodifiable(_stepMoves(n, course!.stepAt(n))), _planStamp);

  double get _freeMost => freeWeek.isEmpty
      ? double.infinity
      : freeWeek.days.map((d) => freeWeek.best(d)!).fold(0.0, (n, t) => math.max(n, t.to - t.from.toDouble()));

  double _stepRoom(CourseStep s) => _freeMost * 60 - (s.part == 0 ? 0 : _warmTime);

  int _movesTime(List<CourseMove> moves, [Map<CourseMove, SessionExercise>? made]) {
    final all = made ?? {};
    return courseSecondsOf(WorkoutSession()..exercises = [for (final m in moves) all[m] ??= courseExercise(m)]);
  }

  List<CourseMove> _stepMoves(int n, CourseStep s, {bool done = false}) {
    final out = _stepMains(n, s, done: done), room = _stepRoom(s), made = <CourseMove, SessionExercise>{};
    while (room.isFinite && _movesTime(out, made) > room && _lessSets(out)) {}
    return out;
  }

  List<CourseMove> _stepMains(int n, CourseStep s, {bool done = false}) {
    final taken = <String>{};
    return [
      for (final slot in CourseSlot.values)
        if (_mainOf(s, slot) case final base?)
          if (_wanted(base, s, taken) case final e when taken.add(e.id))
            _dose(e, base.id, n, seconds: _lengthOf(s, slot), plain: true, done: done, as: s),
    ];
  }

  List<int> courseStepSets(int n) =>
      _remember(('stepSets', n), () => [for (final m in courseStepMoves(n)) m.sets], _planStamp);

  bool _comesTrue(int n, CourseStep step, CourseStep was) => _remember(('comesTrue', n, step.kind), () {
        if (step.fresh case final slot?) return courseMoveOf(step, slot)?.id != courseMoveOf(was, slot)?.id;
        if (step.kind == CourseKind.shorter) return _cutsBreaks(n, step, was);
        int sets(int n, CourseStep s) => _stepMoves(n, s, done: true).fold(0, (all, m) => all + m.sets);
        final before = _meets;
        _meets = false;
        try {
          return sets(n, step) > sets(n - 1, was);
        } finally {
          _meets = before;
        }
      }, _planStamp);

  bool _splitsSoftly(CourseStep s) => s.part == _splitPart + 1 && courseSplits(s) && _twoBefore;

  bool get _twoBefore => _remember(
      'twoBefore',
      () => _week.spread(_splitDays - 1, fits: (days) => _restsBetween(days, halves: false)).isEmpty,
      (freeWeek, profile.age, level, bodyMass));

  static const _dayIsNew = kPartSteps ~/ 2;

  bool _gotDay(CourseStep s) => s.at > _dayIsNew && courseDaysIn(s) > courseDaysIn(courseStep(s.at - _dayIsNew));

  int _smallMoves(CourseStep s) {
    final all = s.part == 0 ? (s.inPart < 12 ? 0 : 1) : math.min(2, s.part);
    return math.max(0, all - (_gotDay(s) ? 1 : 0));
  }

  int _smallOf(CourseStep s) => _smallMoves(s) + (profile.age >= kCourseOld ? 1 : 0);

  int _secondOf(CourseStep s) => s.part == 0 ? 0 : (courseSplits(s) && !_splitsSoftly(s) ? 2 : 1);

  static const _cutPart = 4;
  static const _breaksLeast = 3;

  int breakAfter(Exercise e, CourseStep s, int n, num seconds) {
    final c = course!, own = hardnessOf(e), kind = breakKind(e, own), times = own == null ? _timesFirst(e) : 1.0;
    final usual = own == null ? liftBreak(e, times: times) : bodyBreak(own, seconds);
    final part = c.restOf(s, n, kind: kind) / kCourseRest;
    final more = profile.age >= kCourseOld ? breakForOld(usual) : 0;
    final least = breakLeast(kind, times: times, cut: c.cutsShort(kind));
    return inFives(usual * part + more).clamp(least, c.restMost(s));
  }

  double _timesFirst(Exercise e) {
    if (isAssisted(e.id)) return 2;
    final kg = _lifted(e.id).firstOrNull?.kg ?? 0, first = kg <= 0 ? 0 : firstWeightKg(e);
    return first <= 0 ? 1 : kg / first;
  }

  @override
  int restToNext(int rest, SessionExercise from, SessionExercise to) =>
      switch ((exerciseById(from.id), exerciseById(to.id))) {
        (final a?, final b?) => _breakTo(rest, a, b),
        _ => rest,
      };

  int _breakTo(int rest, Exercise from, Exercise to) =>
      changeBreak(rest, from, to, lifts: hardnessOf(from) == null, old: profile.age >= kCourseOld);

  Set<int> courseBreaks(List<CourseMove> moves) {
    final out = {
      for (final (i, m) in moves.indexed) ...[
        if (m.sets > 1) m.rest,
        if (moves.elementAtOrNull(i + 1)?.ex case final next?)
          math.max(_stepsFirst(next) ? kLearnSeconds : 0, _breakTo(m.rest, m.ex, next)),
      ],
    };
    return out.isEmpty ? {for (final m in moves) m.rest} : out;
  }

  Set<int> courseRests(int n) {
    final s = course!.stepAt(n), today = n == course!.step ? courseToday() : const <CourseMove>[];
    if (today.isNotEmpty && !courseSplits(s)) return courseBreaks(today);
    final moves = courseStepMoves(n), tight = _freeMost < _tightDay && _movesTime(moves) > _stepRoom(s);
    final all = [...moves, ..._smallIn(s, n, [for (final m in moves) m.ex])];
    return courseBreaks([for (final m in all) tight ? _tightened(m) : m]);
  }

  Exercise? _small(CourseExtra extra, CourseStep s,
      {required bool whole, required Set<String> taken, required List<Exercise> beside}) {
    final uses = _poolHere(extra, s).any(takesWeight) ? kLiftUses : kPlainUses;
    return _pick(extra, s, _daysOf(whole) ~/ uses ~/ (whole ? 2 : 1), taken, beside: beside);
  }

  List<CourseMove> _smallIn(CourseStep s, int n, List<Exercise> beside) {
    final old = profile.age >= kCourseOld, many = courseExtras(n) - _secondOf(s) - (old ? 1 : 0);
    final steady = old ? _here(kCourseBalance, s).firstOrNull : null;
    final whole = courseSplit == CourseSplit.whole, taken = {for (final e in beside) e.id};
    return [
      if (many > 0)
        for (final extra in _extrasNow(s, courseSplit, const []).take(many))
          if (_small(extra, s, whole: whole, taken: taken, beside: beside) case final e?)
            _dose(e, e.id, n, sets: math.min(2, s.sets), seconds: _extraSeconds, as: s),
      if (steady != null) _balance(steady, s, taken, null),
    ];
  }

  CourseMove _tightened(CourseMove m) => m.withRest(math.min(m.rest, _tightRest));

  CourseMove _inTime(CourseMove m) {
    final room = freeWeek.best(todayDate().weekday - 1);
    return room != null && room.to - room.from < _tightDay ? _tightened(m) : m;
  }

  bool _cutsBreaks(int n, CourseStep step, CourseStep was) => CourseSlot.values.any((slot) {
        final e = courseMoveOf(step, slot), seconds = step.secondsOf(slot);
        return e != null && breakAfter(e, step, n, seconds) <= breakAfter(e, was, n - 1, seconds) - kLessRest;
      });

  BreakKind? _kindAfter(int ex) {
    final s = session, e = s?.exercises.elementAtOrNull(math.max(0, ex));
    final move = e == null || !e.sets.any((st) => st.counts) ? null : exerciseById(e.id);
    if (move == null) return null;
    final last = s!.trail.lastOrNull, st = last?.ex == ex ? e!.sets.elementAtOrNull(last!.set) : null;
    return st != null && _fellShort(e!, st) ? null : breakKind(move, hardnessOf(move));
  }

  void _countBreak(int ex, int rests, int cuts) {
    final run = session?.course, kind = _kindAfter(ex);
    if (run == null || kind == null) return;
    final (all, cut) = run.breaks[kind] ?? (0, 0);
    run.breaks[kind] = (all + rests, cut + cuts);
  }

  void _settleBreaks(Course c, CourseRun run, DateTime now, {required bool well, required bool hard}) {
    final waits = run.tough.values.fold(0, (a, b) => a + b) > 1;
    void noted(BreakKind kind, bool changed) {
      if (changed) c.note(now, 'rest ${kind.name}', c.cutBy[kind] ?? 0);
    }

    if (waits || hard) {
      for (final kind in BreakKind.values) {
        noted(kind, c.easeBreaks(kind, 2 * kRestChange));
      }
      if (!waits) return;
      c
        ..waitLonger()
        ..note(now, 'rest', c.restBy);
      return;
    }
    final all = run.breaks.values, taken = all.fold(0, (n, b) => n + b.$1);
    for (final MapEntry(key: kind, value: (rests, cuts)) in run.breaks.entries) {
      if (taken >= _breaksLeast && rests > 1 && cuts * 2 >= rests) {
        noted(kind, well && c.cutBreaks(kind));
      } else if (cuts == 0 || run.longer.contains(kind)) {
        noted(kind, c.easeBreaks(kind, kRestChange));
      }
    }
    if (c.restBy >= 0 || taken < _breaksLeast || all.any((b) => b.$2 > 0)) return;
    c
      ..restBy = math.min(0, c.restBy + kRestChange)
      ..note(now, 'rest', c.restBy);
  }

  int courseExtras(int n) {
    final s = course!.stepAt(n);
    final all = _secondOf(s) + _smallOf(s);
    if (all == 0 || freeWeek.isEmpty) return all;
    return _remember(('extrasFit', n, all), () => _extrasFit(n, s, all), _planStamp);
  }

  int _extrasFit(int n, CourseStep s, int all) {
    final here = CourseSlot.values.length, day = courseSplits(s) ? _slotsOf(CourseSplit.upper).length : here;
    final room = _stepRoom(s), each = s.sets * (_extraSeconds + kBreakEasy) + kReadySeconds;
    final least = (_freeMost < _tightDay ? 0 : here - day) + (profile.age >= kCourseOld ? 1 : 0);
    final mains = _stepMains(n, s);
    int time(CourseSplit half) =>
        _movesTime([for (final m in mains) if (_slotsOf(half).contains(courseSlotOf(m.ex))) m]);
    final free = room - (day == here ? time(CourseSplit.whole) : math.min(time(CourseSplit.upper), time(CourseSplit.lower)));
    return math.min(all, math.max(least, free ~/ each));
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

  bool _enoughReps(Exercise e) =>
      isTimed(e.id) || repsIn(e.id, _dose(e, e.id, course!.step, plain: true).seconds) >= kRepsLeast;

  int _daysOf(bool whole) => whole ? course!.count : course!.count ~/ 2;

  Exercise? _twin(CourseStep s, CourseSlot slot, Exercise? main) {
    if (main == null || s.at < kTwinsFrom || s.fresh == slot || s.down.contains(slot)) return null;
    final c = course!, core = slot == CourseSlot.core, start = s.part == 0;
    final day = _daysOf(core || courseSplit == CourseSplit.whole);
    final turns = core && courseSplit != CourseSplit.whole ? c.count + c.count ~/ 2 : day;
    if ((turns + slot.index).isEven || !c.learned.contains(main.id)) return null;
    if (_wanted(main, s, const {}).id != main.id) return null;
    final begins = !start || s.kind == CourseKind.longer || s.kind == CourseKind.shorter;
    final here = _twinsOf(s, slot, main), ring = _twinRing(slot);
    bool fits(Exercise e) =>
        here.contains(e.id) && (c.skips[e.id] ?? 0) < 2 && (begins || c.learned.contains(e.id));
    if (_begun(ring, fits) case final e?) return e;
    final weights = [for (final e in ring) if (takesWeight(e.id)) e];
    final plain = [for (final e in ring) if (!takesWeight(e.id)) e];
    final many = weights.where((e) => here.contains(e.id)).length;
    final heavy = math.min(core ? 1 : kWeightsMost, many);
    final light = core ? (many < 3 ? 3 : 1) : (!start && many > 1 && _lapOf(s, slot) == 0 ? 0 : 1);
    final turn = day ~/ (start ? kPlainUses : (core ? kCoreUses : kLiftUses));
    final round = turn ~/ (heavy + light), at = turn % (heavy + light);
    return at < heavy
        ? _ringAt(weights, round * heavy + at, fits) ?? _ringAt(plain, turn, fits)
        : _ringAt(plain, round * light + at - heavy, fits) ?? _ringAt(weights, turn, fits);
  }

  List<Exercise> _twinRing(CourseSlot slot) => _remember(('twinRing', slot), () {
        final ids = {
          for (final rung in kCourseLadder[slot]!) ...rung,
          ...kCourseLater[slot]!,
          ...coursePools[slot]!,
          ...?courseHeavy[slot],
          ...kCourseTwins.values,
        };
        return [for (final id in ids) ?exerciseById(id)];
      }, 0);

  Set<String> _twinsOf(CourseStep s, CourseSlot slot, Exercise main) =>
      _remember(('twins', _levels(s), slot, main.id), () => _findTwins(s, slot, main), _placeStamp);

  Set<String> _findTwins(CourseStep s, CourseSlot slot, Exercise main) {
    final here = [
      for (final e in _twinRing(slot))
        if (e.id != main.id && courseSlotOf(e) == slot && _canHere(e) && _suits(e, s)) e,
    ];
    final pair = kCourseTwins[main.id], own = hardnessOf(main) ?? _mainOwn(s, slot);
    bool big(Exercise e) => kCompound.contains(_familyOf(e));
    final free = slot == CourseSlot.pull || slot == CourseSlot.core;
    if (s.part == 0) {
      return {
        for (final e in here)
          if (hardnessOf(e) case final x? when x <= own * kMoveMost && x >= own * kNearBest)
            if (e.id == pair || _mayLead(e, s) && (free || big(e)))
              if (e.primary == main.primary && !isTimed(e.id)) e.id,
      };
    }
    final most = own * (_gentle > 0 ? 1 : kMoveMost);
    final best = _hardest(here.where((e) => (hardnessOf(e) ?? 0) <= most));
    final near = best * (slot == CourseSlot.core ? kTwinCore : kTwinLeast);
    final least = math.max(near, free ? 0 : own * kTwinFar);
    final easiest = {...kCourseLadder[slot]!.first}..removeAll(_rungIds(s, slot));
    final known = kCourseWeights[slot] ?? const [], first = _lapOf(s, slot) == 0;
    bool fits(Exercise e) {
      final x = hardnessOf(e);
      if (x == null) return slot == CourseSlot.core || (first ? known.contains(e.id) : big(e));
      if (x > most || x < least || easiest.contains(e.id)) return false;
      return slot != CourseSlot.hips || _placesOf(e, _familyOf(e)).contains(slot);
    }

    return {for (final e in here) if (_mayLead(e, s) && fits(e)) e.id};
  }

  bool _mayLead(Exercise e, CourseStep s) =>
      !kNeverMain.contains(e.id) &&
      !isAssisted(e.id) &&
      (_pools.from[e.id] ?? 0) <= s.part &&
      (_gentle < 2 || !kBendsBack.contains(e.id)) &&
      _familyOf(e) != 'side bend';

  Exercise? _leadOf(CourseStep s, CourseSlot slot) {
    final main = _mainOf(s, slot);
    return _twin(s, slot, main) ?? main;
  }

  T _withLight<T>(T Function() build) {
    if (_light != null) return build();
    _light = _lightWeek;
    _meets = _meetsNow;
    try {
      return build();
    } finally {
      _light = _meets = null;
    }
  }

  List<CourseExtra> _extrasNow(CourseStep s, CourseSplit split, List<CourseSlot> again) {
    final whole = split == CourseSplit.whole, count = course!.count;
    final all = switch (split) {
      CourseSplit.whole => CourseExtra.values,
      CourseSplit.upper => kUpperExtras,
      CourseSplit.lower => kLowerExtras,
    };
    final next = _leastFirst(all, (whole ? count : count ~/ 2) * _smallMoves(s),
        (extra, ex) => ex.primary == _smallMuscles[extra] || coursePools[extra]!.contains(ex.id));
    if (!whole || !again.contains(CourseSlot.push)) return next;
    bool pushes(CourseExtra extra) => _slots[_smallMuscles[extra]] == CourseSlot.push;
    return [...next.where((x) => !pushes(x)), ...next.where(pushes)];
  }

  static final Set<String> _mainMuscles = {for (final all in _bigMuscles.values) ...all};

  int? _setsLessWhenNearlyFresh(Exercise e, Map<String, double> tired) {
    final now = DateTime.now();
    bool room(double part) => muscleShares(e)
        .entries
        .every((m) => (tired[m.key] ?? 0) + kJustRight * part * m.value <= kCourseLimit);
    if (!room(_lightRest) ||
        sessions.any((s) =>
            now.difference(s.date).inHours < _twoDays &&
            s.exercises.any((x) =>
                x.workingSets.isNotEmpty && (muscleShares(exerciseById(x.id) ?? e)[e.primary] ?? 0) >= kSome))) {
      return null;
    }
    return room(_mostRest) ? 0 : 1;
  }

  Exercise? _instead(Exercise e, CourseStep s, Set<String> not, Map<String, double> tired, Map<String, double> planned,
      {required bool main}) {
    final slot = courseSlotOf(e);
    final had = {for (final s in sessions.reversed.take(2)) for (final x in s.exercises) x.id};
    final near = _spare(s, not, tired, muscle: _worksOn(e), had: had) ??
        _spare(s, not, tired, planned: planned, slots: _near[slot] ?? {slot}, had: had);
    if (near != null || !main) return near;
    return _spare(s, not, tired, planned: planned, slots: {...CourseSlot.values}..remove(CourseSlot.core), had: had) ??
        _spare(s, not, tired, planned: planned, had: had);
  }

  CourseMove _balance(Exercise base, CourseStep s, Set<String> taken, CourseSay? say) {
    final wish = _wanted(base, s, taken), e = taken.contains(wish.id) ? base : wish;
    final known = course!.learned.contains(e.id);
    return CourseMove(e, base.id, courseSlotOf(base),
        sets: _setsNow(known && s.part > 0 ? 2 : 1, say: say),
        seconds: known ? math.min(30, 20 + 5 * s.part) : 20,
        rest: breakAfter(e, s, course!.step, 20));
  }

  static double _countsFor(Exercise e, String muscle) =>
      e.primary == muscle ? 1 : (e.secondary.contains(muscle) ? 0.5 : 0);

  List<CourseMove> courseMoves({CourseSay? say, Map<String, double>? tired}) =>
      _withLight(() => _movesOf(say: say, tired: tired));

  List<CourseMove> _movesOf({CourseSay? say, Map<String, double>? tired, CourseSplit? half}) {
    final c = course!, s = c.now, split = half ?? courseSplit;
    final left = tired ?? const <String, double>{};
    final taken = <String>{};
    final planned = <String, double>{};
    final large = <CourseMove>[], small = <CourseMove>[], core = <CourseMove>[];
    final waiting = <bool Function()>[];
    late final week = muscleSetsOver(7);

    bool full(Exercise e) {
      final today = [...large, ...small, ...core].fold(0.0, (n, m) => n + m.sets * _countsFor(m.ex, e.primary));
      return today + (week[e.primary] ?? 0) >= _weekMost;
    }

    bool add(Exercise? base, List<CourseMove> to, {int? sets, int? seconds, int? most, bool over = false}) {
      if (base == null) return false;
      var e = _wanted(base, s, taken), own = base.id, many = sets;
      if (taken.contains(e.id)) e = base;
      if (taken.contains(e.id)) return false;
      if (!_fresh(e, left)) {
        final less = seconds == null ? null : _setsLessWhenNearlyFresh(e, left);
        if (less == 1) many = math.max(1, s.sets - 1);
        if (less == null) {
          final other = to == small ? null : _instead(e, s, taken, left, planned, main: seconds != null);
          if (other == null) return false;
          own = other.id;
          e = _wanted(other, s, taken);
          if (taken.contains(e.id) || !_fresh(e, left)) e = other;
          to = courseSlotOf(e) == CourseSlot.core ? core : (_mainMuscles.contains(e.primary) ? large : small);
          if (to != large && !_mains[CourseSlot.core]!.contains(e.id)) many = math.min(many ?? s.sets, _newSets);
        }
      }
      if (seconds == null && !over && full(e)) {
        waiting.add(() => add(base, to, sets: sets, most: most, over: true));
        return false;
      }
      taken.addAll([e.id, base.id]);
      for (final MapEntry(key: m, value: share) in muscleShares(e).entries) {
        planned[m] = (planned[m] ?? 0) + share;
      }
      final length = own == base.id && seconds != null ? seconds : s.secondsOf(courseSlotOf(e));
      to.add(_dose(e, own, c.step, sets: many, seconds: math.min(most ?? length, length), say: say));
      return true;
    }

    const big = [CourseSlot.push, CourseSlot.pull, CourseSlot.legs, CourseSlot.hips];
    final slots = switch (split) {
      CourseSplit.whole => big,
      CourseSplit.upper => big.sublist(0, 2),
      CourseSplit.lower => big.sublist(2),
    };
    void addMain(CourseSlot slot, List<CourseMove> to) =>
        add(_leadOf(s, slot), to, seconds: _lengthOf(s, slot));

    for (final slot in slots) {
      addMain(slot, large);
    }
    addMain(CourseSlot.core, core);
    bool trains(CourseSlot slot, Exercise ex) => _bigMuscles[slot]!.contains(_worksOn(ex));
    final again = switch ((split, s.part)) {
      (CourseSplit.whole, 0) => const <CourseSlot>[],
      (CourseSplit.whole, _) =>
        _leastFirst(big, c.count, trains).take(1).toList(),
      _ when _splitsSoftly(s) =>
        _leastFirst(slots, c.count ~/ 2, trains).take(1).toList(),
      _ => slots,
    };
    final whole = split == CourseSplit.whole, day = _daysOf(whole);
    for (final slot in again) {
      final turn = whole ? day ~/ (kLiftUses * 2) : day ~/ kLiftUses * 2 + (day + slot.index) % 2;
      final e = _pick(slot, s, turn, taken, beside: [for (final m in large) m.ex]);
      add(e, large, sets: math.min(3, s.sets));
    }
    var more = _smallMoves(s) + waiting.length;
    for (final extra in _extrasNow(s, split, again)) {
      if (more == 0) break;
      if ([...large, ...small].any((m) => m.ex.primary == _smallMuscles[extra])) continue;
      final beside = [for (final m in [...large, ...small, ...core]) m.ex];
      final e = _small(extra, s, whole: whole, taken: taken, beside: beside);
      if (add(e, small, sets: math.min(2, s.sets), most: _extraSeconds)) more--;
    }
    for (final late in waiting) {
      if (more > 0 && late()) more--;
    }
    if (profile.age >= kCourseOld) {
      final steady = [for (final e in _here(kCourseBalance, s)) if (!taken.contains(e.id)) e];
      if (steady.isNotEmpty) small.add(_balance(steady[c.count % steady.length], s, taken, say));
    }
    final out = [...large, ...small, ...core];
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

  static const _warmSeconds = [40, 30, 30];
  static const _warmRest = 15;
  static const _shortDay = 20;

  List<SessionExercise> _warmUp(List<CourseMove> moves) {
    final c = course!;
    if (c.now.part == 0 || moves.isEmpty) return const [];
    final taken = {for (final m in moves) m.ex.id}, all = <Exercise>[];
    final room = freeWeek.best(todayDate().weekday - 1);
    final (lists, turn) = switch (courseSplit) {
      CourseSplit.whole => (kWarmWhole, _gentle > 1 ? 0 : c.count),
      CourseSplit.upper => (kWarmUpper, c.count ~/ 2),
      CourseSplit.lower => (kWarmLower, c.count ~/ 2),
    };
    final free = room == null ? kDayMinutes : room.to - room.from;
    final many = free < 10 ? 1 : (free <= _shortDay ? 2 : lists.length);
    for (final ids in lists.take(many)) {
      final fits = _here([ids[turn % ids.length], ...ids], c.now).where((e) => suggests(e.id) && !taken.contains(e.id));
      if (fits.firstOrNull case final e? when taken.add(e.id)) all.add(e);
    }
    return [
      for (final (i, e) in all.indexed)
        SessionExercise(e.id, e.name, e.primary, [_warmSet(e, _warmSeconds[i], i + 1 == all.length ? _warmRest : 0)]),
    ];
  }

  SessionSet _warmSet(Exercise e, int seconds, int rest) {
    final timed = modeOf(e.id).isNotEmpty, reps = repsIn(e.id, seconds) ~/ 2 * 2;
    final st = SessionSet(timed ? 0 : reps, 0, false, kind: SetKind.warmup, sec: timed ? seconds : null, rest: rest);
    goesBySets(e.id) ? st.aim = reps : st.work = seconds;
    return st;
  }

  WorkoutSession _courseSession(List<CourseMove> moves) {
    final all = [for (final m in moves) courseExercise(m)];
    return WorkoutSession()
      ..exercises = [..._warmUp(moves), ...all]
      ..course = CourseRun(course!.step, moves.fold(0, (n, m) => n + m.sets), todayDate(),
          bases: {for (final m in moves) m.ex.id: m.base},
          kg: {for (final e in all) if (e.sets.firstOrNull case final st? when st.weight > 0) e.id: st.weight});
  }

  static const _repsLeast = 8;
  static const _sunkReach = 40;
  static const _repsMost = 20;
  static const _repsFew = 6;
  static const _moreReps = 2;
  static const _spareReps = 4;
  static const _startReps = 12;
  static const _helpReps = 12;
  static const _smallStep = 1.21;
  static const _midStep = 1.36;
  static const _bigStep = 1.51;
  static const _findsIn = 3;

  bool get _lightWeights => profile.age < 16 || profile.age >= 65;

  bool get _growing => profile.age < 18 || profile.age >= 65;

  double courseMostKg(Exercise e) => math.min(
        firstWeightKg(e) * (profile.age < 18 || _gentle > 0 ? 2.5 : 4),
        _firstKg(e) * (1.5 + course!.part),
      );

  double _leastKg(Exercise e) => e.equipment == 'Barbell' ? fromDisplayWeight(barFor(e.id)) : 0;

  double _firstKg(Exercise e) {
    final kg = firstWeight(e.id);
    if (isAssisted(e.id)) return steppedKg(e.id, steppedKg(e.id, math.max(kg, (knownWeightKg ?? 0) / 2), 1), -1);
    final own = !_lightWeights
        ? kg
        : stackFor(e.id) != null
            ? floorToStack(e.id, kg / 2)
            : steppedKg(e.id, steppedKg(e.id, kg / 2, 1), -1);
    return math.max(own, _leastKg(e));
  }

  static int _freeness(Exercise e) => switch (e.equipment) {
        'Barbell' => 2,
        'Dumbbell' || 'Kettlebell' => 1,
        _ => 0,
      };

  bool _oneSided(Exercise e) => isEachSide(e.id) || isSidedReps(e.id) || kInTurns.contains(e.id);

  double _startKg(Exercise e) => _remember(('startKg', e.id), () => _findStart(e), _courseStamp(e.id));

  List<Exercise> get _recentLifts => _remember('recentLifts', () {
        final since = shiftDays(todayDate(), -kStartDays);
        final all = [
          for (final MapEntry(key: id, value: had) in _remember('history', _historyIndex).entries)
            if (!dayOf(had.first.date).isBefore(since) && takesWeight(id) && !isAssisted(id)) ?exerciseById(id),
        ];
        return all.where((e) => e.equipment != 'Weighted').toList();
      }, todayDate());

  double _findStart(Exercise e) {
    final first = _firstKg(e), move = _moveOf(e), muscle = _worksOn(e), one = _oneSided(e), today = todayDate();
    if (isAssisted(e.id) || move.isEmpty || e.equipment == 'Weighted') return first;
    var most = 0.0;
    for (final x in _recentLifts) {
      final near = _worksOn(x) == muscle;
      if (_moveOf(x) != move || !near && move != 'squat') continue;
      final last = _lifted(x.id).firstOrNull, usual = firstWeightKg(x);
      if (last == null || usual <= 0 || daysBetween(dayOf(last.at), today) > kStartDays) continue;
      final shown = last.kg * (1 + math.min(last.reps, _startReps) / 30) * _afterBreak(last.at);
      final able = shown / (1 + _firstReps / 30);
      final same = _familyOf(x) == _familyOf(e) && _freeness(e) <= _freeness(x);
      final part = one && !_oneSided(x) ? kStartOne : (same && near ? kStartSame : kStartNear);
      most = math.max(most, able / usual * part * (last.felt < 0 ? _afterHard : 1));
    }
    final kg = math.min(firstWeightKg(e) * most, courseMostKg(e));
    if (kg <= first) return first;
    final on = stackFor(e.id) != null ? floorToStack(e.id, kg) : steppedKg(e.id, steppedKg(e.id, kg, 1), -1);
    return math.max(first, on);
  }

  (double, int) _courseKg(Exercise e, int asked) {
    final id = e.id, last = _lifted(id);
    if (nextKg[id] case final kg? when kg > 0) {
      final fits = last.isEmpty ? asked : _repsAt(kg, last.first.kg * (1 + last.first.reps / 30));
      return (kg, math.min(asked, math.max(_leastReps, fits)));
    }
    if (last.isEmpty) return (_startKg(e), math.min(asked, _firstReps));
    final now = last.first, top = now.kg, left = _afterBreak(now.at);
    final most = math.min(_repsMost, kCourseLongSet ~/ paceOf(id));
    final rests = daysBetween(dayOf(now.at), todayDate()) > _longBreak;
    final rare = rests && _comesRarely(id, now.at), easy = now.felt > 0 && !_growing && !rare;
    final long = kInTurns.contains(id) ? most ~/ 2 * 2 : most;
    final least = math.min(_leastReps, long), short = _shortOn(id, now.at) || now.reps < least;
    final rises = !short && now.felt >= 0 && !_stays && !_meetsNew && left == 1 && (!rests || rare);
    final owned = _ownedOf(id), asks = owned == null || now.reps >= long && owned.reps < long;
    bool may(double kg) => asks || kg <= owned.kg + 0.01;
    final again = owned != null && now.felt >= 0 && (now.kg - owned.kg).abs() < 0.01 && !now.at.isAfter(owned.at);
    final did = again ? math.max(now.reps, math.min(long, owned.reps)) : now.reps;
    if (rests && left == 1 && !short && now.felt >= 0 && !_stays && !_meetsNew && !isAssisted(id)) {
      final fell = exerciseHistory(id).any((h) => h.ex.workingSets.any((x) => x.weight > top + 0.01));
      final kg = fell ? top : _startKg(e);
      if (kg > top + 0.01 && may(kg)) return (kg, math.min(asked, _firstReps));
    }
    if (rises && !rare && !isAssisted(id)) {
      if (_sunkFrom(e, last) case final kg? when may(kg)) return (kg, math.min(_repsLeast, long));
    }
    double able(num reps) => top * (1 + reps / 30) * left;
    final up = steppedKg(id, top, 1), step = up / top;
    if (rises && !isAssisted(id) && up > top && may(up) && up <= math.max(top, courseMostKg(e))) {
      final fits = _repsAt(up, able(now.reps + (easy ? _spareReps : _moreReps)));
      final at = math.min(step <= _midStep ? _repsFew : _leastReps, long);
      if (fits >= (_growing || rare ? _firstReps : _repsFew) ||
          easy && step <= _smallStep ||
          step <= _midStep && !now.own && !rare && _findsKg(id) ||
          now.reps >= long && (easy || step <= _bigStep)) {
        return (up, fits.clamp(at, math.max(at, math.min(long, now.reps.floor()))));
      }
    }
    final had = did + (short ? math.min(0, now.felt) : 0);
    if (isAssisted(id)) {
      final help = steppedKg(id, top, rises ? -1 : 1), many = math.min(_helpReps, long);
      if (help > 0 && (rises ? now.reps >= many : had < least)) return (help, math.min(_firstReps, long));
      return (top, (rises ? now.reps.round() + _moreReps : had.floor()).clamp(least, many));
    }
    var kg = math.max(top, _leastKg(e));
    final few = left < 1 ? _repsLeast : (short ? least : 0);
    while (_repsAt(kg, able(had)) < few) {
      final down = steppedKg(id, kg, -1);
      if (down <= 0 || down >= kg || down < _leastKg(e) - 0.01) break;
      kg = down;
    }
    final reps = rises ? did.round() + _moreReps : _repsAt(kg, able(had));
    final lighter = math.min(long, math.max(_repsLeast, now.reps.round() + _moreReps));
    return (kg, reps.clamp(least, kg < top ? lighter : long));
  }

  CourseOwned? _ownedOf(String id) {
    final most = course!.owned[id];
    if (most == null || most.spot != courseSpot || daysBetween(dayOf(most.at), todayDate()) > kOwnedDays) return null;
    final since = exerciseHistory(id).where((h) => h.date.isAfter(most.at));
    return since.any((h) => h.ex.workingSets.any((x) => x.weight > most.kg + 0.01)) ? null : most;
  }

  void _keepOwned(WorkoutSession s, CourseRun run, DateTime now) {
    final c = course!;
    double topOf(Iterable<double> all) => all.fold(0.0, math.max);
    for (final e in s.exercises) {
      final want = run.kg[e.id], work = [for (final st in e.sets) if (st.counts && st.done) st];
      final top = topOf(work.map((st) => st.weight));
      if (want == null || top <= 0 || isAssisted(e.id)) continue;
      if (top > (c.owned[e.id]?.kg ?? top) + 0.01) c.owned.remove(e.id);
      if (top > want - 0.01 || (_didOf(e) ?? 0) < kDoneWhole) continue;
      final before = exerciseHistory(e.id).where((h) => !(_filed?.exercises.contains(h.ex) ?? false)).firstOrNull;
      final sets = before?.ex.workingSets ?? const <LoggedSet>[], most = topOf(sets.map((x) => x.weight));
      if (most > top + 0.01) continue;
      final same = most > top - 0.01 && daysBetween(dayOf(before!.date), todayDate()) <= _longBreak;
      final reps = [
        [for (final st in work) if (st.weight == top) st.weakReps],
        [if (same) for (final x in sets) if ((x.weight - top).abs() < 0.01) x.reps],
      ].where((all) => all.isNotEmpty).map((all) => all.reduce((a, b) => a + b) ~/ all.length);
      c.owns(e.id, (kg: top, reps: reps.reduce(math.max), at: now, spot: courseSpot));
    }
    c.owned.removeWhere((_, most) => daysBetween(dayOf(most.at), todayDate()) > kOwnedDays);
  }

  bool _comesRarely(String id, DateTime at) {
    final day = dayOf(at);
    for (final h in exerciseHistory(id)) {
      final before = dayOf(h.date);
      if (before.isBefore(day)) return daysBetween(before, day) > _longBreak;
    }
    return false;
  }

  bool _findsKg(String id) {
    if (_lightWeights || _gentle > 1) return false;
    return exerciseHistory(id).where((h) => h.ex.workingSets.isNotEmpty).take(_findsIn + 1).length <= _findsIn;
  }

  int _repsAt(double kg, double most) => (30 * (most / kg - 1) + 1e-6).floor();

  bool _shortOn(String id, DateTime at) => switch (course!.short[id]?.$1) {
        null => false,
        final missed => !at.isAfter(missed),
      };

  double _afterBreak(DateTime at) {
    if (!_beforeBreak(dayOf(at))) return 1;
    return daysBetween(dayOf(at), _trainedSince) > 90 ? 0.6 : 0.8;
  }

  List<_Lift> _lifted(String id) => _remember(('lifted', id), () => _liftedOf(id), _courseStamp(id));

  List<_Lift> _liftedOf(String id) {
    final light = _lightExercises, out = <_Lift>[], reach = _maySink ? _sunkReach : 1;
    var hard = false;
    for (final h in exerciseHistory(id)) {
      final work = [for (final x in h.ex.workingSets) if (x.reps > 0 && x.weight > 0) x];
      if (work.isEmpty) continue;
      final s = _sessionWith(h), at = s?.date ?? h.date;
      if (light.contains(h.ex)) {
        hard = hard || out.isEmpty && s?.felt == -1;
        continue;
      }
      if (out.isNotEmpty && _beforeBreak(dayOf(at))) break;
      final top = work.map((x) => x.weight).reduce(math.max);
      final heavy = [for (final x in work) if (x.weight == top) x.reps];
      if (out.length == 1 && out.first.soft && (out.first.kg - top).abs() < 0.01) {
        hard = out.first.felt < 0;
        out.clear();
      }
      final soft = !_shortOn(id, at) && course!.wasSoft(at);
      final reps = heavy.reduce((a, b) => a + b) / heavy.length;
      out.add((at: at, kg: top, soft: soft, reps: reps, felt: hard && out.isEmpty ? -1 : s?.felt ?? 0, own: s?.course == null));
      if (out.length == reach && !out.first.soft) break;
    }
    return out;
  }

  bool get _maySink => course!.exact != course!.made;

  double? _sunkFrom(Exercise e, List<_Lift> last) {
    final exact = course!.exact ?? DateTime.now(), top = last.first.kg;
    var kg = top, proven = top, old = false;
    for (final l in last.skip(1)) {
      final before = !l.at.isAfter(exact);
      if (!before && l.kg > kg + 0.01 || l.kg > steppedKg(e.id, steppedKg(e.id, kg, 1), 1) + 0.01) break;
      kg = l.kg;
      old = old || before;
      if (before && l.reps >= _repsLeast) proven = math.max(proven, kg);
    }
    final up = steppedKg(e.id, top, 1);
    return old && up > top && up <= proven + 0.01 ? up : null;
  }

  (double, int) _amountOf(CourseMove m, bool timed) {
    final id = m.ex.id, asked = repsIn(id, m.seconds);
    if (timed || !takesWeight(id)) return (0, asked);
    final (kg, reps) = _courseKg(m.ex, (asked / m.share).round());
    final many = m.share == 1 ? reps : math.max(math.min(reps, _leastReps), (reps * m.share).round());
    if (!kInTurns.contains(id)) return (kg, many);
    return (kg, math.max(2, (many / 2).ceil() * 2));
  }

  List<SessionSet> _courseSets(CourseMove m) {
    final id = m.ex.id, timed = modeOf(id).isNotEmpty, counted = goesBySets(id);
    final sets = _openingSets(id, count: m.sets, live: true, warm: false);
    final (kg, reps) = _amountOf(m, timed);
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
        out[m] = (out[m] ?? 0) + e.sets.length * _countsFor(ex, m);
      }
    }
    return out;
  }

  WorkoutSession coursePlan({CourseSay? say}) => _withLight(() => _courseSession(courseToday(say: say)));

  List<CourseMove> courseToday({CourseSay? say}) => _withLight(() => _todayOf(say));

  List<CourseMove> _todayOf(CourseSay? say) {
    final moves = courseMoves(say: say), room = freeWeek.best(todayDate().weekday - 1);
    if (room == null) return moves;
    _cutTo(room.to - room.from, moves);
    if (!course!.fits) _growSlowly(moves, hard: (say ?? course!.say) == CourseSay.hard);
    return moves;
  }

  void _cutTo(num free, List<CourseMove> moves) {
    while (courseSecondsOf(_courseSession(moves)) > free * 60) {
      if (!_shorten(moves, tight: free < _tightDay)) break;
    }
  }

  static const _setsSeen = 4;
  static const _moreSets = 2;

  int get _setsLately => sessions.reversed
      .where((s) => s.course != null)
      .take(_setsSeen)
      .fold(0, (n, s) => math.max(n, s.exercises.fold(0, (a, e) => a + e.workingSets.length)));

  void _growSlowly(List<CourseMove> moves, {required bool hard}) {
    final had = _setsLately, most = had + _moreSets + (hard ? moves.length : 0);
    while (had > 0 && moves.fold(0, (n, m) => n + m.sets) > most) {
      if (!_shorten(moves, tight: false)) return;
    }
  }

  bool get _caughtUp => _withLight(() {
        if (_fewSets) return false;
        final most = _setsLately + _moreSets;
        return [
          if (courseSplits(course!.now)) ...[CourseSplit.upper, CourseSplit.lower] else CourseSplit.whole,
        ].every((split) {
          final moves = _movesOf(say: CourseSay.normal, tired: const {}, half: split);
          _cutTo(_freeMost, moves);
          return moves.fold(0, (n, m) => n + m.sets) <= most;
        });
      });

  bool _lessSets(List<CourseMove> moves) {
    final most = moves.fold(1, (n, m) => math.max(n, m.sets));
    if (most < 2) return false;
    final at = moves.lastIndexWhere((m) => m.sets == most);
    moves[at] = moves[at].withSets(most - 1);
    return true;
  }

  static const _turns = [
    [CourseSlot.push, CourseSlot.legs, CourseSlot.core, null, CourseSlot.pull, CourseSlot.hips],
    [CourseSlot.pull, CourseSlot.hips, null, CourseSlot.core, CourseSlot.push, CourseSlot.legs],
  ];

  bool _shorten(List<CourseMove> moves, {required bool tight}) {
    bool steadies(CourseMove m) => kCourseBalance.contains(m.ex.id);
    final steady = moves.any(steadies) ? 1 : 0;
    if (moves.length > CourseSlot.values.length + steady) {
      moves.removeAt(moves.length - 2 - steady);
      return true;
    }
    if (_lessSets(moves)) return true;
    if (tight && moves.any((m) => m.rest > _tightRest)) {
      for (final (i, m) in moves.indexed) {
        moves[i] = m.withRest(math.min(m.rest, _tightRest));
      }
      return true;
    }
    if (moves.length <= _movesLeast) return false;
    final turn = _turns[course!.count % _turns.length], fresh = course!.now.fresh, seen = <CourseSlot?>{};
    final ranks = [
      for (final m in moves)
        if (steadies(m) ? null : m.slot case final slot)
          (slot != null && slot == fresh ? -1 : turn.indexOf(slot)) + (seen.add(slot) ? 0 : turn.length),
    ];
    moves.removeAt(ranks.indexOf(ranks.reduce(math.max)));
    return true;
  }

  int courseSecondsOf(WorkoutSession plan) => secondsFor(plan.exercises, course: true);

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
    return today;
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
    if (due == null || daysBetween(due, today) < _waitMost) return false;
    final start = _startOn(today), now = DateTime.now();
    bool enough(DateTime at) => courseMoves(tired: _tiredBy(at)).length >= _heldLeast;
    return _remember('courseHeld', () => enough(start) && (!start.isBefore(now) || enough(now)),
        (today, due, start.isBefore(now)));
  }

  DateTime get courseNext => _planned;

  DateTime _restedFrom(DateTime day) {
    var d = day;
    for (var i = 0; i < 5; i++) {
      if (!_tiredOn(d)) return d;
      d = _freeFrom(shiftDays(d, 1));
    }
    return d;
  }

  bool _tiredOn(DateTime day) {
    final now = DateTime.now(), start = _startOn(day);
    return _tiredAt(start) || start.isBefore(now) && _tiredAt(now);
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
    final c = course!, tired = {..._tiredBy(at)}..remove('abdomen')..remove('obliques');
    if (tired.isEmpty) return false;
    final mains = [
      for (final slot in _slotsOf(_splitAfter(c.count + (c.open == null ? 0 : 1))))
        if (slot != CourseSlot.core)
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
    if (c.count == 0 && c.wait == null && !_tiredAt(DateTime.now()) && !_namesLater) return CourseDay.ready;
    if (_planned.isAfter(today)) {
      return switch (c.wait) {
        CourseWait.tired => CourseDay.tired,
        CourseWait.busy => CourseDay.moved,
        _ => CourseDay.rest,
      };
    }
    return !_heldBack && !_chosen && _tiredAt(DateTime.now()) ? CourseDay.later : CourseDay.ask;
  }

  bool get _namesLater {
    final made = dayOf(course!.made);
    return _planned.isAfter(todayDate()) && sessions.any((s) => _buildsMuscle(s) && daysBetween(s.dayKey, made) <= _waitMost);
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

  void _markSick(DateTime since) {
    final today = todayDate();
    for (var i = math.min(_sickMost, daysBetween(dayOf(since), today)); i > 0; i--) {
      final day = shiftDays(today, -i);
      if (!_trainedOn(day)) daysOff.putIfAbsent(dayIdOf(day), () => 'sick');
    }
  }

  void courseBetter() {
    final c = course, since = c?.sick;
    if (c == null || since == null) return;
    final now = DateTime.now(), today = todayDate();
    final long = daysBetween(dayOf(since), today) > kLightDays * 4;
    _markSick(since);
    c.sick = null;
    if (long) _countAway(c, now);
    c
      ..back = kBackWorkouts
      ..due = today
      ..note(now, 'better', _awayFrom(c).days);
    if (currentStreak > 0) _keepNamed(courseFree, always: true);
    courseYes(CourseSay.normal);
  }

  bool get courseStarts => courseOn && !const {CourseDay.done, CourseDay.sick}.contains(courseDay);

  void trainAnyway() {
    if (_backToParked() || !courseStarts) return;
    if (courseDay != CourseDay.ready) courseYes(CourseSay.normal);
    startCourse();
  }

  void startCourse() {
    if (_backToParked() || course == null) return;
    final plan = coursePlan();
    if (plan.exercises.isEmpty) return;
    if (!course!.fits && _caughtUp) course!.fits = true;
    _begin(plan);
  }

  List<Exercise> courseSwaps(Exercise from) => course == null
      ? const []
      : _remember(('swaps', from.id), () => List.unmodifiable(_courseSwapsOf(from)),
          (_planStamp, DateTime.now().millisecondsSinceEpoch ~/ 60000));

  List<Exercise> _courseSwapsOf(Exercise from) {
    final tired = _tiredBy(DateTime.now()), moves = courseMoves();
    final base = exerciseById(moves.where((m) => m.ex.id == from.id).firstOrNull?.base ?? '') ?? from;
    final all = _swapsFor(from, base, {for (final m in moves) m.ex.id});
    final fresh = [for (final e in all) if (_fresh(e, tired)) e];
    return (fresh.isEmpty ? all : fresh).take(_swapsShown).toList();
  }

  int _swapRank(Exercise e, Exercise from, CourseStep s) {
    final own = ownHardness(from.id), other = ownHardness(e.id);
    if (_sameRung(e, from, s)) return 0;
    if (isCustom(e.id)) return 1;
    if (own == null) return other == null ? 1 : 2;
    if (other != null) return other < own * kNearBest ? 4 : 1;
    return !kDips.contains(e.id) && const {'Machine', 'Cable'}.contains(e.equipment) ? 2 : 3;
  }

  List<Exercise> _swapsFor(Exercise from, Exercise base, [Set<String> not = const {}]) {
    final s = course!.now, own = hardnessOf(from), family = moveFamily(from.name), kind = moveKind(from.id);
    if (kCourseBalance.contains(from.id)) return [for (final e in _here(kCourseBalance, s)) if (e.id != from.id) e];
    final shared = from.secondary.toSet(), wishes = course!.liked.values.toSet();
    final known = kCourseWeights[courseSlotOf(from)] ?? const [];
    final near = <({Exercise ex, double far})>[];
    for (final e in allExercises) {
      if (e.id == from.id || _worksOn(e) != _worksOn(from) || not.contains(e.id) || !suggests(e.id)) continue;
      if (kNoStandIn.contains(e.id) || _noStrength.contains(kindOf(e))) continue;
      final other = ownHardness(e.id);
      if (other == null && !takesWeight(e.id) && !isCustom(e.id) || !_mayLike(e, base, s, again: false)) continue;
      final gap = own == null || other == null
          ? (own == other ? 0.0 : 1.5 + (other ?? 0) / 20)
          : (other <= own ? own - other : (other - own) * 2);
      near.add((
        ex: e,
        far: _swapRank(e, from, s) * 20 +
            gap -
            (wishes.contains(e.id) ? 200 : 0) -
            (favorites[e.id] == true ? 2 : 0) -
            (family.isNotEmpty && moveFamily(e.name) == family ? 1 : 0) -
            (moveKind(e.id) == kind ? 0.5 : 0) -
            (own != null && known.contains(e.id) ? 0.5 : 0) -
            (exerciseHistory(e.id).isNotEmpty ? 0.3 : 0) -
            (e.secondary.any(shared.contains) ? 0.2 : 0),
      ));
    }
    near.sort((a, b) => a.far.compareTo(b.far));
    return [for (final n in near) n.ex];
  }

  void swapCourse(CourseMove m, String to) {
    final c = course;
    if (c == null) return;
    _like(m.base, to);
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
    if (first == null || ex.sets.every((st) => !st.counts)) return null;
    final base = exerciseById(session!.course!.bases[first.id] ?? '') ?? first;
    final top = math.max(hardnessOf(first) ?? 0, _mainOwn(course!.now, courseSlotOf(first)) * kRungNear);
    final ring = [first, ..._swapsFor(first, base).where((e) => (hardnessOf(e) ?? 0) <= top).take(_swapsShown)];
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
    final dose = _inTime(_dose(ex, ex.id, c.step, sets: e.sets.where((st) => st.counts).length, plain: true));
    e.sets
      ..clear()
      ..addAll(_courseSets(dose));
    final kg = e.sets.firstOrNull?.weight ?? 0;
    kg > 0 ? s.course!.kg[toId] = kg : s.course!.kg.remove(toId);
    persistNow();
  }

  @override
  bool newMove(SessionExercise e) {
    if (course == null || course!.learned.contains(e.id) || e.sets.any((st) => !st.open || !st.counts)) return false;
    final ex = exerciseById(e.id);
    return ex != null && _stepsFirst(ex);
  }

  bool _stepsFirst(Exercise ex) => !course!.learned.contains(ex.id) && shortSteps(ex).isNotEmpty;

  @override
  bool learnsFirst(SetSpot at) {
    final e = session?.course == null ? null : session!.exercises.elementAtOrNull(at.ex);
    return e != null && newMove(e);
  }

  GuideClock? _cutRest;
  DateTime? _restAt;
  bool _waits = false;

  int _restedOver(GuideClock g) => switch (_restAt) {
        null => -g.seconds,
        final at => guideNow().difference(at).inSeconds - g.seconds,
      };

  @override
  bool asksReady(GuideClock g) =>
      session?.course != null &&
      g.own != session!.currentIndex &&
      !identical(_cutRest, g) &&
      !learnsFirst((ex: session!.currentIndex, set: g.set));

  @override
  void restStarted(int ex) {
    _restAt = guideNow();
    _waits = false;
    _countBreak(ex, 1, 0);
  }

  @override
  void restOver(GuideClock g) {
    final kind = _waits || _restedOver(g) < kRestChange ? null : _kindAfter(g.own);
    if (kind != null) session?.course?.longer.add(kind);
    _restAt = null;
  }

  double _doneOf(SessionExercise e, SessionSet st) {
    final want = _wantOf(e, st);
    return want <= 0 ? 1 : _gotOf(e, st) / want;
  }

  bool _fellShort(SessionExercise e, SessionSet st) => st.done && st.counts && _doneOf(e, st) < kShortShare;

  @override
  int? restAfter(SessionExercise e, SessionSet st) {
    final rest = st.rest, ex = session?.course == null || rest == null || !_fellShort(e, st) ? null : exerciseById(e.id);
    return ex == null ? rest : breakWhenShort(breakKind(ex, hardnessOf(ex)), rest!);
  }

  @override
  void setOver(SessionExercise e, SessionSet st) {
    if (session?.course == null || !st.counts) return;
    final short = _fellShort(e, st), got = _gotOf(e, st), timed = modeOf(e.id).isNotEmpty;
    for (final x in e.sets.where((x) => x.open && x.counts)) {
      if (!short && x.full == null) continue;
      final byReps = !timed && x.aim != null, full = x.full ?? (byReps ? x.aim : x.work);
      if (full == null) continue;
      final did = timed ? math.max(_holdLeast, got) : (kInTurns.contains(e.id) ? math.max(2, got ~/ 2 * 2) : got);
      final next = short ? math.min(full, byReps || timed ? did : (did * paceOf(e.id)).round()) : full;
      x.full = short ? full : null;
      if (timed) {
        x
          ..work = next
          ..sec = next;
        continue;
      }
      byReps ? x.aim = next : x.work = next;
      x.reps = byReps ? next : repsIn(e.id, next);
      if (x.repsR != null) x.repsR = x.reps;
    }
  }

  static const _holdLeast = 5;

  int _wantOf(SessionExercise e, SessionSet st) {
    if (modeOf(e.id).isNotEmpty) return st.full ?? st.work ?? st.sec ?? 0;
    if (st.aim != null) return st.full ?? st.aim!;
    final work = st.full ?? st.work;
    return work == null ? st.weakReps : repsIn(e.id, work);
  }

  int _gotOf(SessionExercise e, SessionSet st) =>
      !st.done ? 0 : (modeOf(e.id).isNotEmpty ? st.sec ?? 0 : st.weakReps);

  @override
  void restCut(GuideClock g) {
    final early = !_waits && _restedOver(g) < 0 && g.leftMs * _cutPart > g.seconds * 1000;
    if (early && !identical(_cutRest, g)) _countBreak(g.own, 0, 1);
    _cutRest = g;
  }

  @override
  void exerciseOver(int ex) {
    final s = session, run = s?.course;
    if (run == null || run.eased || ex > s!.exercises.indexWhere((e) => e.sets.any((st) => st.counts)) + 1) return;
    final did = _didOf(s.exercises[ex]);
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
      _waits = true;
      run.tough[id] = (run.tough[id] ?? 0) + 1;
      for (final e in s!.exercises) {
        for (final st in e.sets.where((st) => st.open)) {
          st.rest = math.min(kCourseLongRest, (st.rest ?? restFor(e.id)) + kEaseRest);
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
      final aim = _wantOf(e, st);
      want += aim;
      had += math.min(aim, _gotOf(e, st));
    }
    return want <= 0 || had <= 0 ? null : had / want;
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
    return math.max(mains.where(did).length, _leadsToday.where(did).length) * 5 >= mains.length * 3;
  }

  void countForCourse() {
    final c = course;
    if (c == null || !couldCount) return;
    final done = {for (final e in _filed!.exercises) if (e.workingSets.isNotEmpty) e.id};
    _filed!.course = c.step;
    c.learned.addAll([for (final m in courseStepMoves(c.step)) if (done.contains(m.ex.id)) m.ex.id]);
    c
      ..finish((answer: null, early: false, did: const {}),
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
    final own = !again && s.course == null, rested = s.course == null && !s.fromHistory && _mayTire;
    super.finishSession();
    if (own && _filed != null) _learnOwn(_filed!);
    if (rested && _tiredAt(DateTime.now())) _forgetYes();
  }

  bool get _mayTire {
    final c = course;
    if (c == null || c.off || c.sick != null || c.saidOn == null && c.askAt == null) return false;
    return !courseDoneToday && !_tiredAt(DateTime.now());
  }

  @override
  void setDayOff(DateTime d, String? reason) {
    if (reason != null && dayOf(d) == todayDate() && course?.askAt != null) {
      course
        ?..askAt = null
        ..wait = null;
    }
    super.setDayOff(d, reason);
  }

  void _forgetYes() {
    course
      ?..say = null
      ..saidOn = null
      ..askAt = null
      ..wait = null;
    _courseMoved();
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
    }, (today, next, c.due, c.step, c.count, c.wait, courseDaysAWeek, freeWeek));
  }

  bool get remindsAtFree => courseOn && !freeWeek.isEmpty;

  bool isCourseDay(DateTime day) => _courseDates.contains(dayOf(day));

  @override
  bool excusedOn(DateTime day) {
    final sick = course?.sick;
    return super.excusedOn(day) || sick != null && !dayOf(day).isBefore(dayOf(sick));
  }

  List<({DateTime day, int room, int own})> _restRooms() {
    final rooms = <int, int>{}, before = <int, int>{}, out = <({DateTime day, int room, int own})>[];
    final all = [for (final s in sessions) if (!FitCore.isStretching(s)) s]..sort((a, b) => a.date.compareTo(b.date));
    var step = 1;
    for (final s in all) {
      step = s.course ?? step;
      final plan = _wasSteady(s, step)
          ? before[step] ??= _longestBreak(course!.stepAt(step), old: true)
          : rooms[step] ??= _longestBreak(course!.stepAt(step));
      final named = [for (var i = 1; i < (s.next ?? 1); i++) if (!_restsOn(shiftDays(s.dayKey, i))) i].length;
      out.add((day: s.dayKey, room: math.max(plan, named), own: s.course == null ? named : math.max(plan, named)));
    }
    return out;
  }

  bool _wasSteady(LoggedSession s, int step) =>
      s.next == null || course!.rowsFrom > 1 && course!.stepAt(step).part * kPartSteps < course!.rowsFrom - 1;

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

  int _longestBreak(CourseStep step, {bool old = false}) {
    final days = _daysFor(step, old: old);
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
    final all = [for (var i = 0; i < 7; i++) for (final s in sessionsOn(shiftDays(week, i))) if (s.course != null) s];
    if (all.isEmpty) return weeklyTarget;
    final old = all.any((s) => _wasSteady(s, s.course!));
    return math.min(weeklyTarget, _daysFor(c.stepAt(all.first.course!), old: old).length);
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
    c.feel(-1, now: DateTime.now());
    _courseMoved();
  }

  @override
  void saveAndExit() {
    final s = session, settles = s != null && s.complete && s.course != null;
    if (settles) _settle(s);
    course?.open = null;
    super.saveAndExit();
  }

  bool _standsFor(Exercise ex, Exercise want) {
    if (ex.id == want.id) return true;
    final own = hardnessOf(want) ?? 0;
    return _worksOn(ex) == _worksOn(want) && (hardnessOf(ex) ?? own) >= own * 0.7;
  }

  List<Exercise> get _mainsToday => [for (final slot in _mainSlots) ?_leadOf(course!.now, slot)];

  List<Exercise> get _leadsToday => [for (final e in _mainsToday) _wanted(e, course!.now, const {})];

  SessionExercise? _mainIn(WorkoutSession s, Exercise want) =>
      s.exercises.where((e) => s.course?.bases[e.swappedFrom ?? e.id] == want.id).firstOrNull ??
      s.exercises.where((e) => switch (exerciseById(e.id)) {
            final ex? => _standsFor(ex, want),
            null => false,
          }).firstOrNull;

  List<Exercise> _mainsOf(WorkoutSession s) {
    final now = course!.now, bases = s.course!.bases.values.toSet();
    Exercise? trained(CourseSlot slot) {
      final main = _mainOf(now, slot);
      if (main == null || bases.contains(main.id)) return main;
      final twins = _twinsOf(now, slot, main);
      return exerciseById(bases.where(twins.contains).firstOrNull ?? '') ?? main;
    }

    return [for (final slot in _mainSlots) ?trained(slot)];
  }

  bool _didMains(WorkoutSession s, List<Exercise> mains) {
    bool done(SessionExercise? e) => e != null && (_didOf(e) ?? 0) >= _wellDone;
    final steady = s.exercises.any((e) => kCourseBalance.contains(e.id) && done(e)) &&
        mains.any((want) => _mainIn(s, want) == null);
    return (mains.where((want) => done(_mainIn(s, want))).length + (steady ? 1 : 0)) * 5 >= mains.length * 3;
  }

  bool _atLongest(SessionExercise e) {
    final ex = exerciseById(e.id);
    if (ex == null || hardnessOf(ex) == null || (_didOf(e) ?? 0) < kDoneWhole) return false;
    final timed = modeOf(e.id).isNotEmpty, seconds = _inPairs(ex, _longest(ex).toDouble()).round();
    final long = timed ? seconds : repsIn(e.id, seconds);
    return e.sets.where((st) => st.counts && st.done).every((st) => (timed ? st.sec ?? 0 : st.weakReps) >= long);
  }

  void _settle(WorkoutSession s) {
    final c = course, run = s.course;
    if (c == null || run == null) return;
    final now = DateTime.now(), day = _filed?.dayKey ?? run.day, calm = _held || c.say == CourseSay.easy;
    final own = {for (final slot in _mainSlots) ?_mainOf(c.now, slot)?.id}, wanted = _mainsOf(s);
    final enough = _didMains(s, wanted), mains = {for (final want in wanted) ?_mainIn(s, want)};
    double? did(SessionExercise e) =>
        _didOf(e) ?? (mains.contains(e) && e.sets.any((st) => st.counts && (st.done || st.passed)) ? 0 : null);
    for (final e in s.exercises) {
      final base = run.bases[e.swappedFrom ?? e.id] ?? e.swappedFrom ?? e.id;
      if (e.sets.any((st) => st.done) || !e.sets.any((st) => st.counts && st.passed)) continue;
      c.skips[base] = (c.skips[base] ?? 0) + 1;
      c.note(now, 'skip', base);
    }
    final sets = s.exercises.fold(0, (n, e) => n + e.sets.where((st) => st.counts && st.done).length);
    final share = run.sets <= 0 ? 0.0 : math.min(1.0, sets / run.sets), later = c.due?.isAfter(day) ?? false;
    final answer = s.ended == EndWhy.hard ? -1 : _filed?.felt;
    _filed?.felt ??= answer;
    _settleBreaks(c, run, now, well: share >= 0.98 && (answer ?? 0) >= 0, hard: (answer ?? 0) < 0);
    c.learned.addAll([for (final e in s.exercises) if (e.sets.any((st) => st.counts && st.done)) e.id]);
    c.finish(
      (
        answer: answer,
        early: s.ended != null || !enough,
        did: {for (final e in s.exercises) if (did(e) case final part?) e.id: part},
      ),
      pace: level,
      now: now,
      mains: own,
      longest: wanted.every((want) => switch (_mainIn(s, want)) { final e? => _atLongest(e), null => false }),
    );
    if (!calm) _keepOwned(s, run, now);
    for (final e in s.exercises.where((e) => e.sets.any((st) => st.counts))) {
      final done = e.sets.any((st) => st.done);
      final base = run.bases[e.swappedFrom ?? e.id] ?? e.swappedFrom ?? e.id;
      if (done) {
        c.skips.remove(base);
        if (e.swappedFrom != null) {
          _like(base, e.id);
          c.note(now, 'swap', '$base ${e.id}');
        }
      }
    }
    c
      ..left = s.ended == EndWhy.time
          ? [for (final e in s.exercises) if (!e.sets.any((st) => st.done)) e.id]
          : const []
      ..say = null
      ..saidOn = null
      ..askAt = null
      ..wait = null
      ..sick = s.ended == EndWhy.sick ? now : c.sick
      ..due = later && !enough
          ? c.due
          : (s.ended == EndWhy.time && share < 0.5 ? _freeFrom(shiftDays(day, 1)) : _nextCourseDay(day));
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
    if (session?.course == null && (c.saidOn?.isBefore(today) ?? false)) {
      c
        ..say = null
        ..saidOn = null;
    }
    if (c.off || c.sick != null) return;
    _countAway(c, now);
    c.nameStep();
    _courseGoal();
  }

  static LoggedSession? _lastOf(Iterable<LoggedSession> all) =>
      all.fold(null, (a, s) => a == null || s.date.isAfter(a.date) ? s : a);

  bool _buildsMuscle(LoggedSession s) =>
      !isWatchImport(s) &&
      s.exercises.any((e) => e.workingSets.isNotEmpty && !RestState._isCardio(_kindOf(e)) && _kindOf(e) != 'stretch');

  ({DateTime since, DateTime last, int days}) _awayFrom(Course c) {
    final today = todayDate();
    final from = _lastOf(sessions.where((s) => s.course != null && !s.dayKey.isAfter(today)));
    final known = dayOf(c.lastNoted ?? c.up ?? c.due ?? c.made);
    final first = from?.dayKey ?? (known.isAfter(today) ? today : known);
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
}
