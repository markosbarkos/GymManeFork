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
  static const _swapsShown = 8;
  static const _noStrength = {'cardio', 'stretch', 'sport'};
  static const _twoDays = 48;
  static const _lightRest = 0.6;
  static const _mostRest = 0.8;
  static const _barSlack = 1.1;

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

  bool get courseOn => course?.off == false;

  double get _courseBmi {
    final kg = knownWeightKg, m = profile.heightCm / 100;
    return kg == null || m <= 0 ? 0 : kg / (m * m);
  }

  int get _gentle => courseGentle(age: profile.age, bmi: _courseBmi);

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
    course = Course(made: DateTime.now())
      ..due = todayDate()
      ..spot = spot
      ..goal = goal
      ..startSlow(_gentle);
    _courseMoved();
  }

  void setCourseOff(bool off) {
    final c = course;
    if (c == null || c.off == off) return;
    c.off = off;
    if (!off) c.due = todayDate();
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

  String get courseSpot {
    final own = course?.spot ?? '';
    if (gear.containsKey(own)) return own;
    return spots.fold('', (a, b) => a.isEmpty || gear[b]!.length > gear[a]!.length ? b : a);
  }

  void setCourseSpot(String spot) {
    final c = course;
    if (c == null || !gear.containsKey(spot) || courseSpot == spot) return;
    c.spot = spot;
    final at = places.where((p) => p.kind == spot).firstOrNull;
    if (at != null) activePlaceId = at.id;
    _persist();
    notifyListeners();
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
    if (isCustom(id)) return true;
    if (kJumps.contains(id) || calm && kOverheadLifts.contains(id)) return false;
    if (kSkillMoves.contains(id) && (calm || s.part < kSkillFrom)) return false;
    if (e.equipment == 'Barbell' && (calm || !_barFits(e))) return false;
    if (weighs && s.part < kFreeLifts && e.difficulty == 'Advanced') return false;
    if (exerciseById(kPlainOf[id] ?? '') case final plain?) {
      if (old || s.part < kFreeLifts || ownHardness(plain.id)! > _mainOwn(s, courseSlotOf(plain))) return false;
    }
    if (old && (kUnsteady.contains(id) || needsOf(e).split(' ').contains('bar'))) return false;
    return !old && _courseBmi < kObese || !kHeadLow.contains(id) && !kDips.contains(id);
  }

  List<Exercise> _here(Iterable<String> ids, CourseStep s) =>
      ids.map(exerciseById).nonNulls.where((e) => _canHere(e) && _suits(e, s)).toList();

  int _rungOf(CourseStep s, CourseSlot slot) => math.min(s.rungOf(slot) + s.lapOf(slot), courseTop(_gentle));

  List<String> _rungIds(CourseStep s, CourseSlot slot) => kCourseLadder[slot]![_rungOf(s, slot)];

  int _lapOf(CourseStep s, CourseSlot slot) => s.rungOf(slot) + s.lapOf(slot) - _rungOf(s, slot);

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
    final lap = _lapOf(s, slot);
    final last = [for (var r = _rungOf(s, slot); r >= 0; r--) ..._here(kCourseLadder[slot]![r], s)].firstOrNull;
    if (lap == 0) return last;
    final weights = _here(kCourseWeights[slot] ?? const [], s);
    final more = _gentle > 0 ? math.min(kMoveMost, 1 + lap / 100) : 1 + lap / 100;
    final top = math.max(_mainOwn(s, slot) * more, last == null ? 0 : hardnessOf(last) ?? 0);
    List<Exercise> upTo(List<String> ids) => [for (final e in _here(ids, s)) if ((hardnessOf(e) ?? 0) <= top) e];
    var hard = upTo(kCourseLater[slot]!);
    if (hard.length < kLaterLeast) hard = {?last, ...hard, ...upTo(kCourseSeconds[slot]!)}.toList();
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

  double _mainOwn(CourseStep s, CourseSlot slot) => ownHardness(_rungIds(s, slot).first)!;

  int _lengthOf(CourseStep s, CourseSlot slot) {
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
    if (own == null || isCustom(e.id)) return true;
    if (own > math.max(usual, main * kMoveMost) && !_rungIds(s, slot).contains(e.id)) return false;
    return !again || own >= usual * kWishLeast;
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
    if (_lapOf(s, slot) > 0 || !_mains[slot]!.contains(base.id)) return null;
    for (final MapEntry(:key, :value) in course!.liked.entries.toList().reversed) {
      if (key == base.id || key == value || !_mains[slot]!.contains(key)) continue;
      if (exerciseById(value) case final e? when _mayLike(e, base, s, again: true)) return e;
    }
    return null;
  }

  Exercise _wanted(Exercise base, CourseStep s, Set<String> not) {
    final c = course!;
    if (exerciseById(c.liked[base.id] ?? '') case final e?) {
      final again = c.step >= (c.likedAt[base.id] ?? c.step) + kPartSteps;
      if (e.id == base.id || _mayLike(e, base, s, again: again)) return e;
    } else if (_wishOf(courseSlotOf(base), base, s) case final e?) {
      return e;
    }
    if ((c.skips[base.id] ?? 0) < 2) return base;
    return _spare(s, {...not, base.id}, const {}, muscle: base.primary) ?? base;
  }

  int courseDaysIn(CourseStep step) =>
      math.min(_courseMost, courseDays(step, freeWeek.isEmpty ? 7 : freeWeek.days.length));

  int courseSetsIn(CourseStep step) => math.min(_courseMost, step.sets);

  int get courseDaysAWeek => courseDaysIn(course!.now);

  @override
  int get trainDays => course == null ? super.trainDays : courseDaysAWeek;

  Exercise? courseMoveOf(CourseStep s, CourseSlot slot) => switch (_mainOf(s, slot)) {
        final base? => _wanted(base, s, const {}),
        null => null,
      };

  bool courseSplits(CourseStep step) => step.part >= 2 && courseDaysIn(step) >= 4;

  CourseSplit get courseSplit => !courseSplits(course!.now)
      ? CourseSplit.whole
      : (course!.count.isEven ? CourseSplit.upper : CourseSplit.lower);

  bool get _badNight => switch (sleptOn(todayDate())) {
        null => false,
        final slept => slept < ReadyScore.need(profile.age).low,
      };

  bool? _light;

  bool get courseLight => _light ?? _lightNow;

  bool get _lightNow {
    final c = course!, today = todayDate();
    if (c.lightUntil?.isAfter(DateTime.now()) ?? false) return true;
    if (c.easyWeek case final from? when daysBetween(from, today) < 7) return true;
    return switch (readyToday?.score?.call) { null || ReadyCall.hard => false, _ => true };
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
          if (_wanted(base, s, taken) case final e when taken.add(e.id))
            _dose(e, base.id, n, seconds: _lengthOf(s, slot), plain: true),
    ];
  }

  static int _smallMoves(CourseStep s) => s.part == 0 ? (s.inPart < kPartSteps ~/ 2 ? 0 : 1) : math.min(2, s.part);

  int courseExtras(int n) {
    final s = course!.stepAt(n);
    final small = _smallMoves(s) + (profile.age >= kCourseOld ? 1 : 0);
    return s.part == 0 ? small : (courseSplits(s) ? 2 : 1) + small;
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

  Exercise? _turn(List<String> ids, int turn, CourseStep s, Set<String> not, {double most = kMoveMost}) {
    final here = [
      for (final e in _here(ids, s))
        if ((hardnessOf(e) ?? 0) <= _mainOwn(s, courseSlotOf(e)) * most && (s.part > 0 || !takesWeight(e.id))) e,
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

  List<CourseExtra> _extrasNow(CourseStep s, CourseSplit split, List<CourseSlot> again) {
    final whole = split == CourseSplit.whole, count = course!.count;
    final all = switch (split) {
      CourseSplit.whole => CourseExtra.values,
      CourseSplit.upper => kUpperExtras,
      CourseSplit.lower => kLowerExtras,
    };
    final next = _leastFirst(all, (whole ? count : count ~/ 2) * _smallMoves(s),
        (extra, ex) => ex.primary == _smallMuscles[extra] || kCourseExtras[extra]!.contains(ex.id));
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
    final near = _spare(s, not, tired, muscle: e.primary, had: had) ??
        _spare(s, not, tired, planned: planned, slots: _near[slot] ?? {slot}, had: had);
    if (near != null || !main) return near;
    return _spare(s, not, tired, planned: planned, slots: {...CourseSlot.values}..remove(CourseSlot.core), had: had) ??
        _spare(s, not, tired, planned: planned, had: had);
  }

  CourseMove _balance(Exercise e, CourseStep s, CourseSay? say) => CourseMove(e, e.id, courseSlotOf(e),
      sets: _setsNow(s.part == 0 ? 1 : 2, say: say),
      seconds: math.min(30, 20 + 5 * s.part),
      rest: kCourseShortRest);

  List<CourseMove> _movesOf({CourseSay? say, Map<String, double>? tired}) {
    final c = course!, s = c.now, split = courseSplit;
    final left = tired ?? courseTired();
    final block = s.at ~/ 4;
    final taken = <String>{};
    final planned = <String, double>{};
    final large = <CourseMove>[], small = <CourseMove>[], core = <CourseMove>[];

    bool add(Exercise? base, List<CourseMove> to, {int? sets, int? seconds, int? most, int? rest}) {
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
        }
      }
      taken.add(e.id);
      for (final MapEntry(key: m, value: share) in muscleShares(e).entries) {
        planned[m] = (planned[m] ?? 0) + share;
      }
      final length = own == base.id && seconds != null ? seconds : s.secondsOf(courseSlotOf(e));
      to.add(_dose(e, own, c.step, sets: many, seconds: math.min(most ?? length, length), rest: rest, say: say));
      return true;
    }

    const big = [CourseSlot.push, CourseSlot.pull, CourseSlot.legs, CourseSlot.hips];
    final slots = switch (split) {
      CourseSplit.whole => big,
      CourseSplit.upper => big.sublist(0, 2),
      CourseSplit.lower => big.sublist(2),
    };
    for (final slot in slots) {
      add(_mainOf(s, slot), large, seconds: _lengthOf(s, slot));
    }
    final again = switch ((split, s.part)) {
      (CourseSplit.whole, 0) => const <CourseSlot>[],
      (CourseSplit.whole, _) =>
        _leastFirst(big, c.count, (slot, ex) => _bigMuscles[slot]!.contains(ex.primary)).take(1).toList(),
      _ => slots,
    };
    for (final slot in again) {
      final ids = [...?kCourseWeights[slot], ...kCourseSeconds[slot]!, if (slot == CourseSlot.pull) ...kCourseBackFloor];
      add(_turn(ids, block, s, taken), large, sets: math.min(3, s.sets));
    }
    var more = _smallMoves(s);
    for (final extra in _extrasNow(s, split, again)) {
      if (more == 0) break;
      if ([...large, ...small].any((m) => m.ex.primary == _smallMuscles[extra])) continue;
      final e = _turn(kCourseExtras[extra]!, block, s, taken, most: kExtraMost);
      if (add(e, small, sets: math.min(2, s.sets), most: _extraSeconds, rest: kCourseShortRest)) more--;
    }
    if (profile.age >= kCourseOld) {
      final steady = _here(kCourseBalance, s);
      if (steady.isNotEmpty) small.add(_balance(steady[c.count % steady.length], s, say));
    }
    add(_mainOf(s, CourseSlot.core), core, seconds: _lengthOf(s, CourseSlot.core));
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
    final many = room != null && room.to - room.from <= _shortDay ? 2 : lists.length;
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

  WorkoutSession _courseSession(List<CourseMove> moves) => WorkoutSession()
    ..exercises = [..._warmUp(moves), for (final m in moves) courseExercise(m)]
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

  DateTime get courseFree => _freeFrom(shiftDays(todayDate(), 1));

  DateTime _nextCourseDay(DateTime from) {
    final gap = courseSplit == CourseSplit.whole ? 2 : 1;
    final days = {for (final x in trainTimes(courseDaysAWeek)) x.day};
    final every = (7 / courseDaysAWeek).ceil();
    for (var i = gap; i <= 9; i++) {
      final d = shiftDays(from, i);
      if (days.contains(d.weekday - 1) || i >= every && _freeOn(d)) return d;
    }
    return shiftDays(from, gap);
  }

  bool get courseDoneToday => sessionsOn(todayDate()).any((s) => s.course != null);

  DateTime get courseNext {
    final today = todayDate(), due = course!.due ?? today;
    final from = courseDoneToday && !due.isAfter(today) ? shiftDays(today, 1) : (due.isBefore(today) ? today : due);
    return _remember('courseNext', () => _restedFrom(_freeFrom(from)),
        (from, course!.step, course!.spot, freeWeek, DateTime.now().hour));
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
    final now = DateTime.now(), minute = courseMinute(day) ?? 12 * 60, at = atClock(day, minute ~/ 60, minute % 60);
    return at.isAfter(now) ? at : now;
  }

  int? courseMinute(DateTime day) => freeWeek.best(day.weekday - 1)?.from;

  bool get _stillTired => _tiredAt(DateTime.now());

  bool get _saidLater => course!.askAt?.isAfter(DateTime.now()) ?? false;

  DateTime get courseAsks => _saidLater ? course!.askAt! : _startOn(todayDate());

  bool _tiredAt(DateTime at) {
    final c = course!, tired = courseTired(now: at);
    if (tired.isEmpty) return false;
    final mains = [
      for (final slot in _mainSlots)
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
    if (courseNext.isAfter(today)) {
      return switch (c.wait) {
        CourseWait.tired => CourseDay.tired,
        CourseWait.busy => CourseDay.moved,
        _ => CourseDay.rest,
      };
    }
    if (readyToday?.score?.call == ReadyCall.rest) return CourseDay.easy;
    return _stillTired ? CourseDay.later : CourseDay.ask;
  }

  void courseYes(CourseSay how) {
    final c = course, today = todayDate();
    if (c == null) return;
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
      ..askAt = why == CourseWait.later ? soon : null
      ..wait = why;
    if (why != CourseWait.later) c.due = _freeFrom(shiftDays(today, 1));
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
    for (var d = dayOf(since); d.isBefore(todayDate()); d = shiftDays(d, 1)) {
      if (!_trainedOn(d)) daysOff.putIfAbsent(dayIdOf(d), () => 'sick');
    }
    c
      ..sick = null
      ..back = kBackWorkouts
      ..note(DateTime.now(), 'better');
    courseYes(CourseSay.normal);
  }

  void startCourse() {
    if (_backToParked() || course == null) return;
    final plan = coursePlan();
    if (plan.exercises.isNotEmpty) _begin(plan);
  }

  List<Exercise> courseSwaps(Exercise from) {
    if (course == null) return const [];
    final s = course!.now, slot = courseSlotOf(from), tired = courseTired();
    final not = {from.id, for (final m in courseMoves(tired: tired)) m.ex.id};
    final all = _swapsFor(from, not);
    final fresh = [for (final e in all) if (_fresh(e, tired)) e];
    final rung = _rungIds(s, slot);
    return {
      ...(fresh.isEmpty ? all : fresh).take(_swapsShown),
      if (rung.contains(from.id))
        for (final e in _here(rung, s))
          if (e.primary == from.primary && !not.contains(e.id)) e,
    }.toList();
  }

  List<Exercise> _swapsFor(Exercise from, [Set<String> not = const {}]) {
    final s = course!.now, own = hardnessOf(from), family = moveFamily(from.name), kind = moveKind(from.id);
    final top = math.max(own ?? 0, _mainOwn(s, courseSlotOf(from)) * kMoveMost);
    final shared = from.secondary.toSet(), wishes = course!.liked.values.toSet(), jumps = kJumps.contains(from.id);
    final near = <({Exercise ex, double far})>[];
    for (final e in allExercises) {
      if (e.id == from.id || e.primary != from.primary || not.contains(e.id) || !suggests(e.id)) continue;
      if (!_canHere(e) || !(jumps && kJumps.contains(e.id)) && (_noStrength.contains(kindOf(e)) || !_suits(e, s))) continue;
      final other = ownHardness(e.id);
      if (other == null && !takesWeight(e.id) && !isCustom(e.id) || (other ?? 0) > top) continue;
      final gap = own == null || other == null
          ? (own == other ? 0.0 : 1.5)
          : (other <= own ? own - other : (other - own) * 2);
      near.add((
        ex: e,
        far: gap -
            (wishes.contains(e.id) ? 100 : 0) -
            (favorites[e.id] == true ? 2 : 0) -
            (family.isNotEmpty && moveFamily(e.name) == family ? 1 : 0) -
            (moveKind(e.id) == kind ? 0.5 : 0) -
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
    final ring = [first, ..._swapsFor(first).take(_swapsShown)];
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
    if (e == null || course == null || e.sets.any((st) => !st.open || !st.counts)) return false;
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

  List<CourseSlot> get _mainSlots => switch (courseSplit) {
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
          if (ex == null || ex.id == want.id) return ex != null;
          final own = hardnessOf(want) ?? 0;
          return ex.primary == want.primary && (hardnessOf(ex) ?? own) >= own * 0.7;
        });
    return mains.where(did).length * 5 >= mains.length * 3;
  }

  void countForCourse() {
    final c = course;
    if (c == null || !couldCount) return;
    _filed!.course = c.step;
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
    final today = todayDate();
    return _remember('courseDates', () {
      final out = [courseNext];
      while (out.length < 14) {
        out.add(_nextCourseDay(out.last));
      }
      return out;
    }, (today, c.due, c.step, c.count, c.wait, c.off, freeWeek));
  }

  bool get remindsAtFree => courseOn && !freeWeek.isEmpty;

  bool isCourseDay(DateTime day) => _courseDates.contains(dayOf(day));

  @override
  bool excusedOn(DateTime day) {
    final sick = course?.sick;
    return super.excusedOn(day) || sick != null && !dayOf(day).isBefore(dayOf(sick));
  }

  @override
  int restRoom(DateTime day) {
    final c = course;
    if (rotating || c == null || c.off || dayOf(day).isBefore(dayOf(c.made))) return super.restRoom(day);
    final step = sessions.reversed.where((s) => s.course != null && !s.dayKey.isAfter(day)).firstOrNull?.course ?? 1;
    return _longestBreak(courseDaysIn(c.stepAt(step)));
  }

  int _longestBreak(int workouts) {
    final days = [for (final x in trainTimes(workouts)) x.day]..sort();
    if (days.isEmpty) return (7 / workouts).ceil();
    return [
      for (final (i, d) in days.indexed) i + 1 < days.length ? days[i + 1] - d : days.first + 7 - d,
    ].reduce(math.max);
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
    final s = session;
    if (s?.course == null || guideDidWork) {
      super.endGuide(why);
      return;
    }
    s!.ended = why;
    _settle(s);
    super.endGuide(why);
  }

  @override
  void saveAndExit() {
    final s = session;
    if (s != null && s.complete && s.course != null) _settle(s);
    course?.open = null;
    super.saveAndExit();
  }

  void _settle(WorkoutSession s) {
    final c = course, run = s.course;
    if (c == null || run == null) return;
    final now = DateTime.now(), day = _filed?.dayKey ?? run.day;
    final did = {for (final e in s.exercises) if (_didOf(e) case final part?) e.id: part};
    final sets = s.exercises.fold(0, (n, e) => n + e.sets.where((st) => st.counts && st.done).length);
    final share = run.sets <= 0 ? 0.0 : math.min(1.0, sets / run.sets);
    final answer = s.ended == EndWhy.hard ? -1 : _filed?.felt;
    _filed?.felt ??= answer;
    c.finish(
      (answer: answer, share: share, early: s.ended != null, badNight: _badNight, hungry: _hungry, did: did),
      pace: level,
      now: now,
    );
    for (final e in s.exercises) {
      final done = e.sets.any((st) => st.done);
      final base = run.bases[e.swappedFrom ?? e.id] ?? e.swappedFrom ?? e.id;
      if (done) {
        c.learned.add(e.id);
        c.skips.remove(base);
        if (e.swappedFrom != null) _like(base, e.id);
      } else if (e.sets.any((st) => st.passed)) {
        c.skips[base] = (c.skips[base] ?? 0) + 1;
      }
    }
    final waits = run.tough.values.fold(0, (a, b) => a + b);
    if (waits > 1) {
      c.restBy = math.min(45, c.restBy + 5);
    } else if (run.rests >= 4 && run.cuts * 2 >= run.rests && share >= 0.98 && (answer ?? 0) >= 0) {
      c.restBy = math.max(-15, c.restBy - 5);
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
    if (c.off || c.sick != null) return;
    final late = c.due == null || c.count == 0 ? 0 : daysBetween(c.due!, today);
    if (late > 7) {
      c
        ..missed(late, now)
        ..due = today
        ..wait = null
        ..say = null
        ..saidOn = null;
      _courseGoal();
    }
    _easyWeek(c, today, now);
  }

  void _easyWeek(Course c, DateTime today, DateTime now) {
    if (c.now.part == 0) return;
    final week = weekStartOf(today);
    final since = c.easyWeek ?? weekStartOf(dayOf(c.made));
    if (c.easyWeek == week) return;
    final want = math.min(3, courseDaysAWeek);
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
