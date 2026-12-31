part of 'fit_state.dart';

typedef NextTarget = ({
  double weightKg,
  int reps,
  bool up,
  bool deload,
  NextMove move,
  int sets,
  List<int> perSet,
});

mixin WorkoutState on FitCore, ToolsState, LibraryState, SettingsState, PlacesState, StatsState, MomentsState, RoutinesState, LevelState {
  final List<String> selectedMuscles = [];
  final Set<String> sessionPicks = {};
  final Map<String, String> _pickOrigin = {};
  bool _choosing = false;
  String trainStep = 'select';
  String? trainKind;
  WorkoutSession? session;
  Timer? _sessionTimer;
  Timer? _restTimer;
  DateTime? _runningSince;
  int _elapsedBefore = 0;
  bool sessionPaused = false;
  DateTime? logDay;
  int restDoneTick = 0;
  final ValueNotifier<int> clock = ValueNotifier(0);
  int restTotal = 0;

  void startWorkout([List<String>? initialMuscles, DateTime? on]) {
    if (_backToParked()) return;
    logDay = on;
    trainKind = null;
    selectedMuscles
      ..clear()
      ..addAll(initialMuscles ?? const []);
    trainStep = 'select';
    pushRoute('train');
  }

  void startFocusWorkout() => startWorkout(suggestedFocus.muscles);

  void startPicking({DateTime? on}) {
    if (_backToParked()) return;
    logDay = on;
    trainKind = null;
    selectedMuscles.clear();
    _setPicks(const []);
    trainStep = 'review';
    pushRoute('train');
  }

  List<Exercise> getFilteredExercises(List<String> sel) {
    if (sel.isEmpty) return const [];
    return allExercises
        .where((ex) => sel.contains(ex.primary) || ex.secondary.any(sel.contains))
        .where((ex) => fitsHere(ex) && !isArchived(ex.id))
        .toList();
  }

  void toggleMuscle(String id) {
    if (selectedMuscles.contains(id)) {
      selectedMuscles.remove(id);
    } else {
      selectedMuscles.add(id);
    }
    notifyListeners();
  }

  void trainContinue() {
    if (selectedMuscles.isEmpty) return;
    trainKind = null;
    trainStep = 'review';
    _setPicks(_defaultPicks(selectedMuscles));
    notifyListeners();
  }

  void _setPicks(Iterable<Exercise> picks) {
    sessionPicks
      ..clear()
      ..addAll(picks.map((e) => e.id));
    _pickOrigin.clear();
  }

  List<Exercise> _kindPool(String kind) => (kind == 'cardio'
          ? allExercises.where((e) => isCardio(e.id) || kCardioExtras.contains(e.id))
          : [for (final id in kWarmupIds) ?exerciseById(id)])
      .where((ex) => fitsHere(ex) && !isArchived(ex.id))
      .toList();

  void startKindWorkout(String kind) {
    trainKind = kind;
    trainStep = 'review';
    final pool = _kindPool(kind).where((e) => suggests(e.id)).toList();
    if (kind == 'cardio') {
      DateTime last(Exercise e) => exerciseHistory(e.id).firstOrNull?.date ?? DateTime(0);
      int seat(Exercise e) => _firstCardio.contains(e.id) ? _firstCardio.indexOf(e.id) : _firstCardio.length;
      pool.sort((a, b) {
        final by = last(b).compareTo(last(a));
        return by != 0 ? by : seat(a).compareTo(seat(b));
      });
    }
    _setPicks(pool.take(kind == 'cardio' ? 1 : _warmupMoves));
    notifyListeners();
  }

  static const _firstCardio = ['running', 'cycling', 'outdoor-run', 'outdoor-walk', 'jump-rope'];
  static const _warmupMoves = 6;
  static const _warmupRest = 10;

  List<Exercise> _usualPicks() {
    final ids = <String>{};
    for (final s in sessions.reversed) {
      for (final e in s.exercises) {
        ids.add(e.id);
      }
      if (ids.length >= 30) break;
    }
    ids.addAll(favorites.entries.where((e) => e.value).map((e) => e.key));
    final usual = [
      for (final ex in ids.map(exerciseById).whereType<Exercise>())
        if (fitsHere(ex) && !isArchived(ex.id)) ex,
    ];
    final seen = {for (final ex in usual) ex.id};
    return [...usual, for (final ex in allExercises) if (fitsHere(ex) && !isArchived(ex.id) && !seen.contains(ex.id)) ex];
  }

  List<Exercise> pickPool([String? muscle]) {
    final kind = trainKind;
    if (muscle == null && kind != null) return _kindPool(kind);
    final focus = muscle == null ? selectedMuscles : [muscle];
    if (focus.isEmpty) return _usualPicks();
    final all = getFilteredExercises(focus);
    return [...all.where((e) => focus.contains(e.primary)), ...all.where((e) => !focus.contains(e.primary))];
  }

  List<Exercise> get usualPicks => _usualPicks();

  bool suggests(String id) => !noSuggest.contains(id);

  void toggleSuggest(String id) {
    if (!noSuggest.remove(id)) {
      noSuggest.add(id);
      sessionPicks.remove(id);
    }
    _persist();
    notifyListeners();
  }

  List<Exercise> trainSearchResults(String query) {
    if (query.trim().isEmpty) return const [];
    return allExercises.where((e) => !isArchived(e.id)).where(exerciseSearch(query)).take(40).toList();
  }

  static const _core = {'abdomen', 'obliques', 'lowerback'};
  static const _bigLifts = {
    'press', 'push-up', 'dip', 'row', 'pull-up', 'squat', 'leg press', 'lunge', 'deadlift', 'hinge', 'bridge', 'swing',
  };

  bool _isBigLift(Exercise e) => _bigLifts.contains(moveFamily(e.name));

  bool _outOfReach(Exercise e) =>
      activePlace != null &&
      gearHere.length == 1 &&
      kNeedsKit.contains(e.id) &&
      favorites[e.id] != true &&
      exerciseHistory(e.id).isEmpty;

  static const _hardest = [5.5, 7.5, 10.0];

  bool _tooHard(Exercise e) => e.difficulty == 'Advanced' || (ownHardness(e.id) ?? 0) > _hardest[level];

  List<Exercise> _defaultPicks(List<String> muscles) {
    if (muscles.isEmpty) return const [];
    final pool = getFilteredExercises(muscles).where((e) => suggests(e.id) && !isCardio(e.id)).toList();
    final picks = <Exercise>[];
    int known(Exercise e) => favorites[e.id] == true ? 0 : (exerciseHistory(e.id).isNotEmpty ? 1 : 2);
    final fair = pool.where((e) => !_outOfReach(e) && (known(e) < 2 || !_tooHard(e))).length;
    final most = const [4, 5, 6][math.min(muscles.length, 3) - 1];
    final want = math.min(fair > 0 ? fair : pool.length, most);
    int again(Exercise e) {
      final family = moveFamily(e.name);
      if (family.isEmpty || favorites[e.id] == true) return 0;
      return picks.where((p) => p.primary == e.primary && moveFamily(p.name) == family).length;
    }

    List<int> order(Exercise e, String muscle) => [
          _outOfReach(e) ? 1 : 0,
          e.primary == muscle ? 0 : (muscles.contains(e.primary) ? 1 : 2),
          known(e) < 2 ? 0 : (_tooHard(e) ? 2 : (kRarePicks.contains(e.id) ? 1 : 0)),
          kStretchIds.contains(e.id) ? 1 : 0,
          known(e) == 2 && moveFamily(e.name).isEmpty ? 1 : 0,
          again(e),
          known(e),
          isTimed(e.id) && !_core.contains(e.primary) ? 1 : 0,
          level == 0 && e.difficulty != 'Beginner' ? 1 : 0,
        ];

    while (picks.length < want) {
      final muscle = muscles[picks.length % muscles.length];
      Exercise? best;
      List<int>? bestOrder;
      for (final e in pool) {
        if (picks.contains(e)) continue;
        final mine = order(e, muscle);
        if (bestOrder == null || _before(mine, bestOrder)) {
          best = e;
          bestOrder = mine;
        }
      }
      picks.add(best!);
    }
    int lane(Exercise e) => moveKind(e.id) == MoveKind.move
        ? 3
        : _core.contains(e.primary)
            ? 2
            : (_isBigLift(e) ? 0 : 1);
    return [for (var k = 0; k < 4; k++) ...picks.where((e) => lane(e) == k)];
  }

  static bool _before(List<int> a, List<int> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return a[i] < b[i];
    }
    return false;
  }

  List<Exercise> alikes(Exercise from, {int n = 12}) {
    final family = moveFamily(from.name);
    final kind = moveKind(from.id);
    final shared = from.secondary.toSet();
    final stretch = kStretchIds.contains(from.id);
    int score(Exercise e) =>
        (family.isNotEmpty && moveFamily(e.name) == family ? 8 : 0) +
        (moveKind(e.id) == kind ? 6 : 0) +
        (favorites[e.id] == true ? 4 : 0) +
        (exerciseHistory(e.id).isNotEmpty ? 3 : 0) +
        (isCustom(e.id) ? 3 : 0) +
        (e.equipment == from.equipment ? 1 : 0) +
        (e.secondary.any(shared.contains) ? 1 : 0) -
        (e.difficulty == 'Advanced' && from.difficulty != 'Advanced' ? 6 : 0) -
        (_outOfReach(e) ? 30 : 0) -
        (kStretchIds.contains(e.id) != stretch ? 20 : 0);
    final pool = [
      for (final e in allExercises)
        if (e.id != from.id &&
            e.primary == from.primary &&
            isCardio(e.id) == isCardio(from.id) &&
            fitsHere(e) &&
            !isArchived(e.id) &&
            suggests(e.id))
          e,
    ];
    final ranked = [for (final (i, e) in pool.indexed) (ex: e, score: score(e), seat: i)]
      ..sort((a, b) => a.score == b.score ? a.seat.compareTo(b.seat) : b.score.compareTo(a.score));
    return [for (final r in ranked.take(n)) r.ex];
  }

  Exercise? turnOver(String id, {String? from, List<Exercise> first = const [], required bool Function(String id) taken}) {
    final origin = exerciseById(from ?? id);
    if (origin == null) return null;
    final ring = {origin.id, for (final e in first) e.id, for (final e in alikes(origin)) e.id}.toList();
    final at = ring.indexOf(id);
    for (var k = 1; k <= ring.length; k++) {
      final to = ring[(at + k) % ring.length];
      if (to != id && !taken(to)) return exerciseById(to);
    }
    return null;
  }

  void swapPick(String id) {
    final to = turnOver(id, from: _pickOrigin[id], taken: sessionPicks.contains);
    if (to != null) replacePick(id, to.id);
  }

  void replacePick(String id, String to) {
    if (!sessionPicks.contains(id) || sessionPicks.contains(to)) return;
    final list = [for (final x in sessionPicks) x == id ? to : x];
    sessionPicks
      ..clear()
      ..addAll(list);
    _pickOrigin[to] = _pickOrigin.remove(id) ?? id;
    notifyListeners();
  }

  WorkoutSession get pickPlan {
    final s = WorkoutSession()
      ..exercises = [
        for (final id in sessionPicks)
          if (exerciseById(id) case final ex?)
            SessionExercise(ex.id, ex.name, ex.primary, _pickSets(ex.id)),
      ];
    if (deloadWeek) _lighten(s);
    return s;
  }

  List<SessionSet> _pickSets(String id, {bool live = true, bool? short}) {
    final brief = short ?? trainKind == 'warmup';
    final sets = _openingSets(id, count: brief ? 1 : null, live: live);
    if (brief && !hasCustomRest(id)) {
      for (final st in sets) {
        st.rest = _warmupRest;
      }
    }
    return sets;
  }

  void togglePick(String id) {
    if (!sessionPicks.remove(id)) sessionPicks.add(id);
    if (sessionPicks.isEmpty) _choosing = false;
    notifyListeners();
  }

  bool get choosing => _choosing && route == 'exercises';

  void startChoosing(String id) {
    if (choosing) return togglePick(id);
    logDay = null;
    trainKind = null;
    selectedMuscles.clear();
    _setPicks([?exerciseById(id)]);
    _choosing = sessionPicks.isNotEmpty;
    notifyListeners();
  }

  void stopChoosing() {
    _choosing = false;
    _setPicks(const []);
    notifyListeners();
  }

  @override
  void _leave() {
    _choosing = false;
    super._leave();
  }

  @override
  void _stepBack([String fallback = 'home']) {
    _choosing = false;
    super._stepBack(fallback);
  }

  @override
  void resetRoute(String r) {
    _choosing = false;
    super.resetRoute(r);
  }

  void playChosen() => startWithExercises(sessionPicks.toList());

  String get chosenName => workoutNameFor(sessionPicks);

  String saveChosen(String name) {
    final ids = [for (final id in sessionPicks) if (exerciseById(id) != null) id];
    if (ids.isEmpty) return '';
    final id = createRoutine(name);
    for (final ex in ids) {
      addRoutineSlot(id, ex);
    }
    stopChoosing();
    persistNow();
    return id;
  }

  bool isPicked(String id) => sessionPicks.contains(id);

  void trainBack() {
    trainStep = 'select';
    trainKind = null;
    notifyListeners();
  }

  void closeTrain() {
    trainStep = 'select';
    trainKind = null;
    selectedMuscles.clear();
    _setPicks(const []);
    logDay = null;
    popRoute();
  }

  void startRoutine(Routine r, {DateTime? on}) {
    if (_backToParked()) return;
    final s = routinePlan(r, on: on);
    if (s.exercises.isNotEmpty) _begin(s);
  }

  WorkoutSession routinePlan(Routine r, {DateTime? on}) {
    final slots = routineSlots(r);
    return _plan([for (final s in slots) s.ex],
        slots: [for (final s in slots) s.slot],
        plan: {for (final s in slots) s.slot: routineSets(r, s.slot)},
        planned: {for (final s in slots) if (hasPlan(r, s.slot)) s.slot: plannedSets(r, s.slot)},
        chained: {for (final s in slots) if (chainsToNext(r, s.slot)) s.slot},
        jumped: {for (final s in slots) if (jumpsToNext(r, s.slot)) s.slot},
        routineId: r.id,
        on: on);
  }

  ({int n, int of}) blockOf(SessionExercise e) {
    final s = session;
    if (s == null) return (n: 1, of: 1);
    return (n: nthInSession(e) + 1, of: s.exercises.where((x) => x.id == e.id).length);
  }

  int nthInSession(SessionExercise e) {
    final s = session;
    if (s == null) return 0;
    var n = 0;
    for (final x in s.exercises) {
      if (identical(x, e)) return n;
      if (x.id == e.id) n++;
    }
    return 0;
  }

  void startSession() {
    final exs = [for (final id in sessionPicks) ?exerciseById(id)];
    if (exs.isNotEmpty) _begin(_plan(exs, on: logDay, brief: trainKind == 'warmup'));
  }

  List<SessionSet> _fromPlan(String id, List<PlannedSet> planned, [int nth = 0]) {
    final working = planned.where((p) => p.kind != SetKind.warmup).length;
    final next = _writtenNext(id, planned, nth);
    final base = next == null
        ? _workingOpeners(id, count: working == 0 ? 1 : working, nth: nth)
        : _atNextKg(id, next.sets);
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    final drives = next != null ||
        hasProgress(id) &&
        (last.isEmpty ? _waving(id) && waveState(id) != null : _drivesReps(id) || _schemed(id));
    if (drives && _drivesSets(id) && base.length != working) {
      planned = [
        ...planned.where((p) => p.kind == SetKind.warmup),
        for (var i = 0; i < base.length; i++) const PlannedSet(),
      ];
    }
    final first = base.isEmpty ? SessionSet(10, 0, false) : base.first;
    final warmWeight = fromShownFor(id, _roundTo(toShownFor(id, first.weight * 0.5), plateStepFor(id)));
    final out = <SessionSet>[];
    var w = 0;
    final hold = nextHoldSeconds(id, nth);
    final known = modeOf(id).isEmpty && !isRepsOnly(id) && last.isNotEmpty;
    double weightFor(PlannedSet p, SessionSet b, bool warm) {
      final set = p.weightKg;
      if (set == null) return warm ? warmWeight : b.weight;
      if (warm || !known) return set;
      if (hasProgress(id)) return b.weight;
      return math.max(set, b.weight);
    }

    for (final p in planned) {
      final warm = p.kind == SetKind.warmup;
      final b = warm || base.isEmpty ? first : base[(w++).clamp(0, base.length - 1)];
      final own = !warm && drives;
      out.add(SessionSet(
        own ? b.reps : p.reps ?? (warm ? 10 : b.reps),
        own ? b.weight : weightFor(p, b, warm),
        false,
        kind: p.kind,
        sec: !warm && hold != null ? hold : p.sec ?? b.sec,
        km: p.km ?? b.km,
        goal: own ? b.goal : (warm || p.repsMax == null ? null : p.repsLabel),
      ));
    }
    return out;
  }

  bool _missed(List<LoggedSet> last, List<int> goals) =>
      last.length < goals.length || last.indexed.any((l) => l.$2.reps < goals[math.min(l.$1, goals.length - 1)]);

  bool _wouldRise(String id, int nth) =>
      hasProgress(id) &&
      const {ProgressKind.linear, ProgressKind.amrap}.contains(progressRule(id).kind) &&
      !nextKg.containsKey(id) &&
      _nextPlan(id, nth)?.move == NextMove.up;

  List<SessionSet> _openingSets(String id,
      {int? count, List<PlannedSet>? planned, int nth = 0, bool? live, bool warm = true}) {
    final timed = guided && (live ?? session?.manual == false);
    final many = count ?? (timed ? setsOf(id) : null);
    final sets = warm
        ? _openingSetsRaw(id, count: many, planned: planned, nth: nth)
        : _workingOpeners(id, count: many, nth: nth);
    if (timed) {
      if (planned == null || planned.isEmpty) _toLevel(id, sets, nth);
      _aimSets(id, sets);
    }
    return _withSides(id, sets);
  }

  void _toLevel(String id, List<SessionSet> sets, int nth) {
    final mode = modeOf(id);
    if (mode == 'time' && nextHoldSeconds(id, nth) != null) return;
    if (planDecides(id, nth)) return;
    final counted = goesBySets(id);
    final seconds = secondsOf(id);
    final reps = counted ? askedReps(id, nth) : repsIn(id, seconds);
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    final own =
        last.isNotEmpty && last.every((l) => l.work == null) && !isAssisted(id) && !nextKg.containsKey(id);
    final most = last.fold(0, (m, l) => math.max(m, l.reps));
    final working = [for (final st in sets) if (st.counts) st];
    final kept = own && _wouldRise(id, nth) && _missed(last, List.filled(working.length, reps));
    for (final (i, st) in working.indexed) {
      if (!counted) st.work = seconds;
      if (mode.isNotEmpty) {
        st.sec = seconds;
        continue;
      }
      final did = counted ? most : st.reps;
      if (own && st.weight > 0 && reps - did > 1) {
        st.weight = _forReps(id, st.weight, did, reps);
      } else if (kept) {
        st.weight = last[math.min(i, last.length - 1)].weight;
      }
      st.reps = reps;
    }
  }

  int askedReps(String id, [int nth = 0]) {
    if (!isHardMove(id) || ownReps.containsKey(id)) return repsOf(id);
    final did = [for (final l in lastSetsFor(id, nth)) if (l.counts) l.reps];
    if (did.isEmpty) return hardStart(id);
    final most = did.reduce(math.max);
    return (did.every((r) => r == most) ? most + 1 : most).clamp(1, repsOf(id));
  }

  bool planDecides(String id, [int nth = 0]) =>
      modeOf(id).isEmpty && (_drivesReps(id) || (_schemed(id) && hasProgress(id))) && _nextPlan(id, nth) != null;

  void _aimSets(String id, List<SessionSet> sets) {
    final counted = goesBySets(id);
    for (final st in sets) {
      counted ? st.aim ??= st.weakReps : st.work ??= setSeconds(id, st);
    }
  }

  List<SessionSet> openingSets(String id) => [
        for (final st in _openingSets(id, live: true))
          if (st.counts) st,
      ];

  void setNextKg(String id, double kg) {
    if (!kg.isFinite) return;
    nextKg[id] = kg.clamp(0, 1000).toDouble();
    _persist();
    notifyListeners();
  }

  double _forReps(String id, double weight, int from, int to) {
    final aim = weight * (1 + from / 30) / (1 + to / 30);
    if (stackFor(id) != null) return floorToStack(id, aim);
    final grid = weightStepFor(id);
    return _round3(fromShownFor(id, math.max(grid, (toShownFor(id, aim) / grid).floor() * grid)));
  }

  List<SessionSet> _openingSetsRaw(String id, {int? count, List<PlannedSet>? planned, int nth = 0}) {
    if (planned != null && planned.isNotEmpty) return _fromPlan(id, planned, nth);
    final sets = _workingOpeners(id, count: count, nth: nth);
    if (!warmsUp(id) || isRepsOnly(id) || modeOf(id).isNotEmpty) return sets;
    return [..._warmupFor(sets, id), ...sets];
  }

  List<SessionSet> _withSides(String id, List<SessionSet> sets) {
    if (isSidedReps(id)) {
      for (final st in sets) {
        st.repsR ??= st.reps;
      }
    }
    return sets;
  }

  bool? _routineSides(SessionExercise e, [String? routineId]) {
    if (e.swappedFrom != null) return null;
    return (routineId == null ? sessionRoutine : _routine(routineId))?.sides[e.routineSlot];
  }

  bool sidedRepsIn(SessionExercise e, [String? routineId]) =>
      !isTimed(e.id) && modeOf(e.id) != 'cardio' && (_routineSides(e, routineId) ?? isSidedReps(e.id));

  @override
  bool? sessionSided(String id) {
    final s = session;
    if (s == null || s.complete || isTimed(id) || modeOf(id) == 'cardio') return null;
    for (final e in s.exercises) {
      if (e.id == id) return sidedRepsIn(e);
    }
    return null;
  }

  bool eachSideIn(SessionExercise e, [String? routineId]) =>
      isTimed(e.id) && (_routineSides(e, routineId) ?? isEachSide(e.id));

  bool sidesInRoutine(String routineId, String slot) {
    final id = slotExercise(slot);
    final timed = isTimed(id);
    return routineById(routineId)?.sides[slot] ?? (timed ? isEachSide(id) : isSidedReps(id));
  }

  void toggleRoutineSides(String routineId, String slot) {
    final r = routineById(routineId);
    if (r == null) return;
    r.sides[slot] = !sidesInRoutine(routineId, slot);
    final s = session;
    if (s != null && !s.complete && s.routineId == routineId) {
      for (final e in s.exercises) {
        if (e.routineSlot == slot) syncSides(e);
      }
    }
    _persist();
    notifyListeners();
  }

  T _pickingSided<T>(bool? sided, T Function() build) {
    final was = pickSided;
    pickSided = sided;
    try {
      return build();
    } finally {
      pickSided = was;
    }
  }

  void syncSides(SessionExercise e) {
    final sided = sidedRepsIn(e);
    for (final st in e.sets) {
      if (sided) {
        st.repsR ??= st.reps;
      } else if (st.repsR != null) {
        st.reps = st.weakReps;
        st.repsR = null;
      }
    }
  }

  void toggleSidedReps(String id) {
    flipSidedReps(id);
    final s = session;
    if (s != null && !s.complete) {
      for (final e in s.exercises) {
        if (e.id == id) syncSides(e);
      }
    }
    _persist();
    notifyListeners();
  }

  int? nextHoldSeconds(String id, [int nth = 0]) {
    if (modeOf(id) != 'time') return null;
    final step = holdStepFor(id);
    if (step <= 0) return null;
    final secs = [for (final l in lastSetsFor(id, nth)) if (l.counts && (l.sec ?? 0) > 0) l.sec!];
    if (secs.isEmpty) return null;
    final aim = secs.reduce(math.max);
    return secs.every((s) => s >= aim) ? aim + step : aim;
  }

  bool holdGoesUp(String id) {
    final next = nextHoldSeconds(id);
    final last = [for (final l in lastSetsFor(id)) if (l.counts && (l.sec ?? 0) > 0) l.sec!];
    return next != null && last.isNotEmpty && next > last.reduce(math.max);
  }

  List<SessionSet> _modeOpeners(String mode, List<LoggedSet> last, [String? id, int nth = 0]) {
    final cardio = mode == 'cardio';
    final hold = id == null ? null : nextHoldSeconds(id, nth);
    final fromLast = [
      for (final l in last)
        if ((l.sec ?? 0) > 0 || (l.km ?? 0) > 0)
          SessionSet(0, cardio ? 0 : l.weight, false,
              sec: hold ?? l.sec ?? (cardio ? 1200 : 30), km: cardio ? (l.km ?? 0) : null),
    ];
    if (fromLast.isNotEmpty) return fromLast;
    if (cardio) return [SessionSet(0, 0, false, sec: 1200, km: 0)];
    final weight = id == null ? 0.0 : firstWeight(id);
    return [for (var i = 0; i < kDefaultRoutineSets; i++) SessionSet(0, weight, false, sec: 30)];
  }

  List<SessionSet> _workingOpeners(String id, {int? count, int nth = 0}) {
    return _atNextKg(id, _usualOpeners(id, count: count, nth: nth));
  }

  List<SessionSet> _atNextKg(String id, List<SessionSet> sets) {
    if (nextKg[id] case final kg? when takesWeight(id)) {
      for (final st in sets) {
        st.weight = kg;
      }
    }
    return sets;
  }

  List<SessionSet> _usualOpeners(String id, {int? count, int nth = 0}) {
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    final mode = modeOf(id);
    final List<SessionSet> base;
    if (mode.isNotEmpty) {
      base = _modeOpeners(mode, last, id, nth);
    } else if (last.isNotEmpty || (hasProgress(id) && _waving(id) && waveState(id) != null)) {
      final plan = hasProgress(id) ? _nextPlan(id, nth) : null;
      base = plan?.sets ?? last.map((l) => SessionSet(l.reps, l.weight, false)).toList();
      if (plan != null && count != null && count > 0 && count != base.length && _schemed(id)) {
        return schemeSets(id, base.first.weight, base.first.reps, count);
      }
    } else {
      final w = firstWeight(id);
      base = [for (var i = 0; i < kDefaultRoutineSets; i++) SessionSet(10, w, false)];
    }
    if (count == null || count == base.length || _drivesSets(id)) return base;
    if (count < base.length) return base.take(count).toList();
    final fill = base.last;
    return [
      ...base,
      for (var i = base.length; i < count; i++) fill.copy(),
    ];
  }

  bool _drivesSets(String id) =>
      hasProgress(id) && (progressRule(id).kind == ProgressKind.volume || (_waving(id) && waveState(id) != null));

  bool waveable(String id) => modeOf(id).isEmpty && !isRepsOnly(id) && !isAssisted(id);

  bool _waving(String id) => progressRule(id).kind == ProgressKind.wave && waveable(id);

  double _waveRound(String id, double aim) {
    if (stackFor(id) != null) return floorToStack(id, aim);
    final grid = weightStepFor(id);
    return _round3(fromShownFor(id, math.max(0.0, (toShownFor(id, aim) / grid).round() * grid)));
  }

  double? waveSuggestedTm(String id) {
    var best = 0.0;
    for (final h in progressHistory(id).take(12)) {
      for (final st in h.ex.workingSets) {
        best = math.max(best, liftScore(id, st));
      }
    }
    return best > 0 ? _waveRound(id, best * 0.9) : null;
  }

  ({double tm, int since, int week, bool rolled})? _waveRoll(String id) {
    final rule = progressRule(id);
    if (!_waving(id)) return null;
    var tm = rule.tm > 0 ? rule.tm : (waveSuggestedTm(id) ?? 0);
    if (tm <= 0) return null;
    var since = rule.since;
    var done = [for (final h in progressHistory(id).reversed) if (h.date.millisecondsSinceEpoch > since) h];
    final step = progressStep[id] ?? fromShownFor(id, weightStepFor(id));
    var rolled = false;
    while (done.length >= 4) {
      var passed = true;
      for (var w = 0; w < 3; w++) {
        final sets = done[w].ex.workingSets;
        final top = sets.length >= 3 ? sets[2] : (sets.isEmpty ? null : sets.last);
        if (top == null || top.reps < kWaveReps[w][2]) passed = false;
      }
      tm = passed ? _round3(tm + step) : _waveRound(id, tm * (100 - rule.deloadPct) / 100);
      since = done[3].date.millisecondsSinceEpoch;
      done = done.sublist(4);
      rolled = true;
    }
    return (tm: tm, since: since, week: done.length, rolled: rolled);
  }

  ({double tm, int week})? waveState(String id) {
    final r = _waveRoll(id);
    return r == null ? null : (tm: r.tm, week: r.week);
  }

  void _settleWave(String id) {
    final r = _waveRoll(id);
    if (r == null || !r.rolled) return;
    progressRules[id] = progressRule(id).copyWith(tm: r.tm, since: r.since);
  }

  void startWave(String id) {
    final rule = progressRule(id);
    setProgressRule(id,
        rule.copyWith(kind: ProgressKind.wave, tm: waveSuggestedTm(id) ?? 0, since: DateTime.now().millisecondsSinceEpoch));
  }

  void bumpWaveTm(String id, int dir) {
    _settleWave(id);
    final rule = progressRule(id);
    final cur = waveState(id)?.tm ?? 0;
    final grid = weightStepFor(id);
    final double next;
    if (cur <= 0) {
      next = dir > 0 ? 20.0 : 0.0;
    } else {
      next = math.max(grid, (toShownFor(id, cur) / grid).round() * grid + dir * grid);
    }
    setProgressRule(id, rule.copyWith(tm: _round3(fromShownFor(id, next)), since: rule.since > 0 ? rule.since : DateTime.now().millisecondsSinceEpoch));
  }

  List<SessionSet>? wavePreview(String id) => _wavePlan(id)?.sets;

  ({List<SessionSet> sets, double weightKg, int reps, NextMove move})? _wavePlan(String id) {
    final st = waveState(id);
    if (st == null) return null;
    final w = st.week;
    final light = w == 3;
    final sets = [
      for (var i = 0; i < 3; i++)
        SessionSet(kWaveReps[w][i], _waveRound(id, st.tm * kWavePct[w][i] / 100), false,
            goal: light || i < 2 ? null : '${kWaveReps[w][i]}+'),
      if (!light)
        for (var i = 0; i < progressRule(id).extra; i++)
          SessionSet(kWaveReps[w][0], _waveRound(id, st.tm * kWavePct[w][0] / 100), false),
    ];
    return (sets: sets, weightKg: sets[2].weight, reps: sets[2].reps, move: NextMove.wave);
  }

  bool _schemed(String id) =>
      progressRule(id).activeScheme != SetScheme.straight && modeOf(id).isEmpty && !isRepsOnly(id) && !isAssisted(id);

  double _lighterBy(String id, double top, int pct) {
    final aim = top * (100 - pct) / 100;
    if (stackFor(id) != null) return floorToStack(id, aim);
    final grid = weightStepFor(id);
    return _round3(fromShownFor(id, math.max(0.0, (toShownFor(id, aim) / grid).round() * grid)));
  }

  List<SessionSet> schemeSets(String id, double top, int reps, int count) {
    final rule = progressRule(id);
    return [
      for (var i = 0; i < math.max(count, 1); i++)
        if (i == 0)
          SessionSet(reps, top, false)
        else if (rule.activeScheme == SetScheme.topSet)
          SessionSet(reps, _lighterBy(id, top, rule.dropPct), false)
        else
          SessionSet(reps + 2 * i, _lighterBy(id, top, math.min(rule.dropPct * i, 60)), false),
    ];
  }

  List<SessionSet>? schemePreview(String id) {
    if (!_schemed(id)) return null;
    final plan = _nextPlan(id);
    if (plan != null) return plan.sets;
    final last = lastSetsFor(id).where((l) => l.counts).toList();
    if (last.isEmpty) return null;
    return schemeSets(id, last.first.weight, last.first.reps, math.max(last.length, 2));
  }

  bool _drivesReps(String id) {
    if (!hasProgress(id)) return false;
    final kind = progressRule(id).kind;
    return kind == ProgressKind.double || kind == ProgressKind.volume || kind == ProgressKind.amrap || _waving(id);
  }

  static const deloadAfter = 3;

  int stallStreak(String id) {
    final h = progressHistory(id);
    if (h.isEmpty) return 0;
    final rule = progressRule(id);
    final load = headlineWeight(h.first.ex);
    final schemed = _schemed(id);
    List<LoggedSet> judged(LoggedExercise e) => schemed ? e.workingSets.take(1).toList() : e.workingSets;
    bool same(LoggedExercise e) => (headlineWeight(e) - load).abs() <= 0.01;
    int total(List<LoggedSet> l) => l.fold(0, (sum, x) => sum + x.reps);
    var n = 0;
    for (var i = 0; i < h.length; i++) {
      final sets = judged(h[i].ex);
      if (sets.isEmpty || !same(h[i].ex)) break;
      if (schemed && !rule.usesRange) {
        final older = i + 1 < h.length ? h[i + 1].ex : null;
        if (older == null || judged(older).isEmpty || !same(older)) break;
        if (sets.first.reps >= judged(older).first.reps) break;
      } else if (rule.usesRange) {
        if (sets.every((s) => s.reps >= rule.high)) break;
        final older = i + 1 < h.length ? h[i + 1].ex : null;
        if (older == null || judged(older).isEmpty || !same(older)) break;
        if (total(sets) > total(judged(older))) break;
      } else {
        final target = sets.first.reps;
        if (target <= 0 || sets.every((s) => s.reps >= target)) break;
      }
      n++;
    }
    return n;
  }

  bool needsDeload(String id) =>
      hasProgress(id) && !_waving(id) && modeOf(id).isEmpty && !isRepsOnly(id) && stallStreak(id) >= progressRule(id).fails;

  double deloadWeight(String id, double from) {
    final step = progressStep[id] ?? fromShownFor(id, weightStepFor(id));
    if (stackFor(id) != null) {
      if (isAssisted(id)) return snapToStack(id, from, dir: 1);
      final aim = from * (100 - progressRule(id).deloadPct) / 100;
      final down = floorToStack(id, aim);
      return down < from - 0.001 ? down : snapToStack(id, from, dir: -1);
    }
    if (isAssisted(id)) return from + step;
    final grid = weightStepFor(id);
    final shown = toShownFor(id, from);
    var next = (shown * (100 - progressRule(id).deloadPct) / 100 / grid).round() * grid;
    if (next >= shown) next = shown - grid;
    return _round3(fromShownFor(id, math.max(0.0, next)));
  }

  ({List<SessionSet> sets, double weightKg, int reps, NextMove move})? _nextPlan(String id, [int nth = 0]) {
    final plan = _rulePlan(id, nth);
    if (plan == null) return null;
    final cap = progressRule(id).maxRpe;
    if (cap <= 0 || plan.move == NextMove.wave || (plan.move != NextMove.up && plan.move != NextMove.addSet)) return plan;
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    if (!last.any((l) => (l.rpe ?? 0) > cap + 0.001)) return plan;
    return (
      sets: [for (final l in last) SessionSet(l.reps, l.weight, false)],
      weightKg: isAssisted(id) ? last.map((l) => l.weight).reduce(math.min) : last.map((l) => l.weight).reduce(math.max),
      reps: last.first.reps,
      move: NextMove.tough,
    );
  }

  ({List<SessionSet> sets, double weightKg, int reps, NextMove move})? _rulePlan(String id, [int nth = 0]) {
    if (_waving(id)) return _wavePlan(id);
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    if (last.isEmpty || !_schemed(id)) return _rulePlanOn(id, last);
    final h = progressHistory(id);
    final before = h.length > 1 ? h[1].ex.workingSets : const <LoggedSet>[];
    final top = _rulePlanOn(id, [last.first], goal: before.isEmpty ? null : before.first.reps);
    if (top == null) return null;
    final first = top.sets.first;
    return (
      sets: schemeSets(id, first.weight, first.reps, math.max(last.length, 2)),
      weightKg: first.weight,
      reps: first.reps,
      move: top.move,
    );
  }

  ({List<SessionSet> sets, double weightKg, int reps, NextMove move})? _writtenNext(
      String id, List<PlannedSet> planned, [int nth = 0]) {
    final work = [for (final p in planned) if (p.kind != SetKind.warmup) p];
    final last = lastSetsFor(id, nth).where((l) => l.counts).toList();
    if (last.isEmpty || !hasProgress(id) || modeOf(id).isNotEmpty || isRepsOnly(id) || _schemed(id)) return null;
    final rule = progressRule(id);
    final more = rule.kind == ProgressKind.double && !progressRules.containsKey(id);
    if (!more && rule.kind != ProgressKind.linear && rule.kind != ProgressKind.amrap) return null;
    if (more ? work.any((p) => p.reps == null) : work.every((p) => p.reps == null)) return null;
    LoggedSet was(int i) => last[math.min(i, last.length - 1)];
    final goals = [for (final (i, p) in work.indexed) p.reps ?? was(i).reps];
    final missed = _missed(last, goals);
    final tops = [
      for (final (i, p) in work.indexed)
        !more ? goals[i] : math.max(goals[i], p.repsMax ?? rule.high),
    ];
    final done = !missed && !_missed(last, tops);
    final tough = done && rule.maxRpe > 0 && last.any((l) => (l.rpe ?? 0) > rule.maxRpe + 0.001);
    final up = done && !tough;
    final deload = !done && needsDeload(id);
    final climbs = more && !missed && !done && !deload;
    final times = rule.kind == ProgressKind.amrap && last.last.reps >= goals.last * 2 ? 2 : 1;
    double weighs(double w) => up ? _heavier(id, w, times) : deload ? deloadWeight(id, w) : w;
    final sets = [
      for (final (i, p) in work.indexed)
        SessionSet(climbs ? (was(i).reps + 1).clamp(goals[i], tops[i]) : goals[i], weighs(was(i).weight), false,
            goal: more || p.repsMax == null ? null : p.repsLabel),
    ];
    final loads = sets.map((st) => st.weight);
    return (
      sets: sets,
      weightKg: loads.reduce(isAssisted(id) ? math.min : math.max),
      reps: sets.first.reps,
      move: up
          ? NextMove.up
          : tough
              ? NextMove.tough
              : deload
                  ? NextMove.deload
                  : climbs
                      ? NextMove.reps
                      : NextMove.hold,
    );
  }

  double _heavier(String id, double w, [int times = 1]) {
    final assisted = isAssisted(id);
    if (stackFor(id) != null) {
      var v = w;
      for (var i = 0; i < times; i++) {
        v = snapToStack(id, v, dir: assisted ? -1 : 1);
      }
      return v;
    }
    final step = progressStep[id] ?? fromShownFor(id, weightStepFor(id));
    return assisted ? math.max(0.0, w - step * times) : w + step * times;
  }

  ({List<SessionSet> sets, double weightKg, int reps, NextMove move})? _rulePlanOn(String id, List<LoggedSet> last,
      {int? goal}) {
    if (modeOf(id).isNotEmpty) return null;
    final rule = progressRule(id);
    if (rule.kind == ProgressKind.manual) return null;
    if (last.isEmpty) return null;
    final reps = last.first.reps;
    if (reps <= 0) return null;
    if (isRepsOnly(id)) {
      final hit = last.every((l) => l.reps >= reps);
      return (
        sets: [for (final l in last) SessionSet(hit ? l.reps + 1 : l.reps, l.weight, false)],
        weightKg: 0.0,
        reps: hit ? reps + 1 : reps,
        move: hit ? NextMove.reps : NextMove.hold,
      );
    }
    final load = isAssisted(id) ? last.map((l) => l.weight).reduce(math.min) : last.map((l) => l.weight).reduce(math.max);
    double heavier(double w, [int times = 1]) => _heavier(id, w, times);
    final volume = rule.kind == ProgressKind.volume;

    List<SessionSet> shaped(int Function(LoggedSet l) repsOf, double Function(double w) weightOf, [int? count]) => [
          for (var i = 0; i < (count ?? last.length); i++)
            SessionSet(repsOf(last[math.min(i, last.length - 1)]), weightOf(last[math.min(i, last.length - 1)].weight), false),
        ];

    ({List<SessionSet> sets, double weightKg, int reps, NextMove move}) deload(int r) => (
          sets: shaped((_) => r, (w) => deloadWeight(id, w), volume ? rule.sets : null),
          weightKg: deloadWeight(id, load),
          reps: r,
          move: NextMove.deload,
        );

    switch (rule.kind) {
      case ProgressKind.double:
      case ProgressKind.volume:
        final top = last.every((l) => l.reps >= rule.high);
        if (top && volume && last.length < rule.maxSets) {
          return (sets: shaped((_) => rule.low, (w) => w, last.length + 1), weightKg: load, reps: rule.low, move: NextMove.addSet);
        }
        if (top) {
          return (
            sets: shaped((_) => rule.low, heavier, volume ? rule.sets : null),
            weightKg: heavier(load),
            reps: rule.low,
            move: NextMove.up,
          );
        }
        if (needsDeload(id)) return deload(rule.low);
        int more(LoggedSet l) => (l.reps + 1).clamp(rule.low, rule.high);
        return (sets: shaped(more, (w) => w), weightKg: load, reps: more(last.first), move: NextMove.reps);
      case ProgressKind.amrap:
        final open = last.last.reps;
        final hit = last.take(last.length - 1).every((l) => l.reps >= reps) && open >= reps;
        if (hit) {
          final times = open >= reps * 2 ? 2 : 1;
          return (
            sets: shaped((_) => reps, (w) => heavier(w, times)),
            weightKg: heavier(load, times),
            reps: reps,
            move: NextMove.up,
          );
        }
        if (needsDeload(id)) return deload(reps);
        return (sets: shaped((_) => reps, (w) => w), weightKg: load, reps: reps, move: NextMove.hold);
      case ProgressKind.manual:
      case ProgressKind.linear:
      case ProgressKind.wave:
        final hit = last.every((l) => l.reps >= (goal ?? reps));
        if (!hit && needsDeload(id)) return deload(reps);
        if (hit) return (sets: shaped((l) => l.reps, heavier), weightKg: heavier(load), reps: reps, move: NextMove.up);
        return (sets: shaped((l) => l.reps, (w) => w), weightKg: load, reps: reps, move: NextMove.hold);
    }
  }

  NextTarget? nextTarget(String id) {
    final last = lastSetsFor(id).where((l) => l.counts).toList();
    final ex = progressHistory(id).firstOrNull?.ex;
    final from = ex == null ? null : sessions.where((s) => s.exercises.contains(ex)).firstOrNull;
    final r = from?.routineId == null ? null : _routine(from!.routineId!);
    final slot = r?.exerciseIds.where((x) => slotExercise(x) == id && hasPlan(r, x)).firstOrNull;
    final written = slot == null ? null : _writtenNext(id, plannedSets(r!, slot));
    final plan = written ?? _nextPlan(id);
    if (plan == null) return null;
    final byLevel = written == null && from?.level != null && guided && goesBySets(id) && _wouldRise(id, 0);
    final open = byLevel ? openingSets(id).firstOrNull : null;
    if (open != null && last.any((l) => l.reps < repsOf(id))) {
      return (
        weightKg: open.weight,
        reps: open.weakReps,
        up: false,
        deload: false,
        move: NextMove.hold,
        sets: last.length,
        perSet: List.filled(last.length, open.weakReps),
      );
    }
    final move = plan.move;
    return (
      weightKg: plan.weightKg,
      reps: plan.reps,
      up: move == NextMove.up || move == NextMove.reps || move == NextMove.addSet,
      deload: move == NextMove.deload,
      move: move,
      sets: plan.sets.length,
      perSet: [for (final s in plan.sets) s.reps],
    );
  }

  String? nextWhy(String id) {
    final target = nextTarget(id);
    if (target == null) return null;
    final amrap = progressRule(id).kind == ProgressKind.amrap && !isRepsOnly(id);
    return switch (target.move) {
      NextMove.deload => t.nextDeload(stallStreak(id)),
      NextMove.reps => isRepsOnly(id) ? null : t.nextMoreReps,
      NextMove.addSet => t.nextAddSet,
      NextMove.hold => amrap ? t.nextAmrap : t.nextHold,
      NextMove.tough => t.nextTough(effortLabel(progressRule(id).maxRpe)),
      NextMove.up => amrap ? t.nextAmrap : null,
      NextMove.wave => switch (waveState(id)?.week) { 3 => t.nextWaveLight, final w? => t.nextWave(w + 1), null => null },
    };
  }

  String? nextTargetLabel(String id) {
    final hold = nextHoldSeconds(id);
    if (hold != null) return durationLabel(hold);
    if (!hasProgress(id)) return null;
    final target = nextTarget(id);
    if (target == null) return null;
    if (isRepsOnly(id)) return '${target.reps} ${t.repsCol.toLowerCase()}';
    if (target.move == NextMove.wave) {
      return '${weightLabelFor(id, target.weightKg)} × ${target.reps}${waveState(id)?.week == 3 ? '' : '+'}';
    }
    final reps = target.move == NextMove.reps && target.perSet.toSet().length > 1 && !_schemed(id)
        ? target.perSet.join('/')
        : '${target.reps}';
    final main = '${weightLabelFor(id, target.weightKg)} × $reps';
    return target.move == NextMove.addSet ? '${target.sets} × $main' : main;
  }

  WorkoutSession _plan(List<Exercise> exs,
      {List<String>? slots,
      Map<String, int>? plan,
      Map<String, List<PlannedSet>> planned = const {},
      Set<String> chained = const {},
      Set<String> jumped = const {},
      String? routineId,
      DateTime? on,
      bool brief = false}) {
    final s = WorkoutSession()..routineId = routineId;
    if (on != null) {
      final noon = DateTime(on.year, on.month, on.day, 12), now = DateTime.now();
      s.loggedAt = noon.isAfter(now) && dayOf(on) == todayDate() ? now : noon;
      s.manual = true;
    }
    final seen = <String, int>{};
    final sides = routineId == null ? null : routineById(routineId)?.sides;
    s.exercises = [];
    for (final (i, ex) in exs.indexed) {
      final key = slots?[i] ?? ex.id;
      final nth = seen[ex.id] ?? 0;
      seen[ex.id] = nth + 1;
      final reps = !isTimed(ex.id) && modeOf(ex.id) != 'cardio';
      s.exercises.add(SessionExercise(
        ex.id,
        ex.name,
        ex.primary,
        _pickingSided(reps ? (sides?[key] ?? isSidedReps(ex.id)) : null,
            () => brief
                ? _pickSets(ex.id, live: !s.manual, short: true)
                : _openingSets(ex.id, count: plan?[key], planned: planned[key], nth: nth, live: !s.manual)),
        linkedNext: chained.contains(key),
        jumpNext: jumped.contains(key),
        slot: slots?[i],
      ));
    }
    if (deloadWeek && !s.manual) _lighten(s);
    return s;
  }

  void _begin(WorkoutSession s) {
    if (session?.complete ?? false) saveAndExit();
    logDay = null;
    _restTimer?.cancel();
    _elapsedBefore = 0;
    sessionPaused = false;
    final steered = guided && !s.manual;
    session = s;
    _startTicking();
    for (final e in s.exercises) {
      syncSides(e);
    }
    _toSession();
    if (steered) startGuide();
    syncTrainReminder();
    persistNow();
    notifyListeners();
    if (!steered) _sayNext();
  }

  void startGuide() {}

  void _sayNext() {
    if (!voiceCoach || session == null || session!.manual || sessionPaused) return;
    final next = voiceNext();
    if (next != null) VoiceCoach.say(next, voiceLocale);
  }

  void _lighten(WorkoutSession s) {
    s.deload = true;
    s.lightened = true;
    for (final e in s.exercises) {
      final working = e.sets.where((st) => st.kind != SetKind.warmup).toList();
      if (working.isEmpty) continue;
      final keep = (working.length / 2).ceil();
      final drop = working.sublist(keep).toSet();
      e.sets.removeWhere(drop.contains);
      if (modeOf(e.id).isNotEmpty || isRepsOnly(e.id)) continue;
      for (final st in e.sets) {
        if (st.kind == SetKind.warmup || st.weight <= 0) continue;
        final helped = isAssisted(e.id), light = st.weight * (helped ? 1.1 : 0.9);
        st.weight = stackFor(e.id) == null
            ? fromShownFor(e.id, _roundTo(toShownFor(e.id, light), plateStepFor(e.id)))
            : helped
                ? snapToStack(e.id, st.weight, dir: 1)
                : floorToStack(e.id, light);
      }
    }
  }

  bool get canSkipDeload {
    final s = session;
    return s != null && s.deload && s.routineId != null && !s.exercises.any((e) => e.sets.any((st) => st.done));
  }

  void skipDeload() {
    final s = session;
    final r = routineById(s?.routineId ?? '');
    if (s == null || r == null || !canSkipDeload) return;
    for (final e in s.exercises) {
      final slot = e.routineSlot;
      final fresh = _pickingSided(
          sidedRepsIn(e),
          () => _openingSets(e.id,
              count: routineSets(r, slot), planned: hasPlan(r, slot) ? plannedSets(r, slot) : null, nth: nthInSession(e)));
      e.sets
        ..clear()
        ..addAll(fresh);
      syncSides(e);
    }
    s.deload = false;
    s.lightened = false;
    persistNow();
    notifyListeners();
  }

  void toggleLightSession() {
    final s = session;
    if (s == null || s.complete) return;
    if (s.deload) {
      if (s.lightened && canSkipDeload) {
        skipDeload();
        return;
      }
      s.deload = false;
      s.lightened = false;
    } else {
      s.deload = true;
    }
    persistNow();
    notifyListeners();
  }

  void _startTicking({DateTime? from}) {
    _sessionTimer?.cancel();
    _runningSince = null;
    if (session?.manual ?? false) return;
    _runningSince = from ?? DateTime.now();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) => secondPassed());
  }

  void secondPassed() => clock.value++;

  int get sessionElapsed => _runningSince == null
      ? _elapsedBefore
      : _elapsedBefore + math.max(0, DateTime.now().difference(_runningSince!).inSeconds);

  void toggleSessionPause() {
    final s = session;
    if (holding && !holdPaused) toggleHoldPause();
    if (sessionPaused) {
      _startTicking();
      sessionPaused = false;
      final frozen = s?.restFrozen;
      if (frozen != null) _armRest(frozen);
    } else {
      _elapsedBefore = sessionElapsed;
      _runningSince = null;
      _sessionTimer?.cancel();
      _restTimer?.cancel();
      RestAlarm.instance
        ..cancel()
        ..stopSound();
      VoiceCoach.stop();
      if (s != null) {
        s.restFrozen = s.restRemaining;
        s.restEndsAt = null;
      }
      sessionPaused = true;
    }
    persistNow();
    notifyListeners();
  }

  void resumeSession() {
    final s = session;
    if (s == null || s.complete) return;
    _toSession();
    notifyListeners();
  }

  void parkSession() {
    if (route != 'session') return;
    popRoute();
  }

  bool isDayPartial(int i) {
    if (i != todayIndex || !isSessionDay(i)) return false;
    final day = dateForWeekday(i);
    return routinesOn(day).length > 1 && pendingRoutinesOn(day).isNotEmpty;
  }

  bool get todayPlanDone {
    final now = todayDate();
    return routinesOn(now).length > 1 ? pendingRoutinesOn(now).isEmpty : isDayDone(todayIndex);
  }

  Routine? get nextRoutineToday {
    final s = session;
    if (s == null || s.manual) return null;
    for (final r in pendingRoutinesOn(todayDate())) {
      if (r.id != s.routineId && r.exerciseIds.isNotEmpty) return r;
    }
    return null;
  }

  void startNextRoutine() {
    final r = nextRoutineToday;
    if (r == null || !isSessionComplete) return;
    saveAndExit();
    startRoutine(r);
  }

  bool get sessionParked => session != null && !session!.complete && route != 'session';

  void stepBackIntoSession() => resumeSession();

  DateTime? get manualStart {
    final s = session;
    final at = s?.loggedAt;
    if (s == null || !s.manual || at == null) return null;
    return at.subtract(Duration(seconds: _elapsedBefore));
  }

  int get manualMinutes => _elapsedBefore ~/ 60;

  void setManualStart(int minuteOfDay) {
    final start = manualStart;
    if (start == null) return;
    final next = atClock(dayOf(start), minuteOfDay ~/ 60, minuteOfDay % 60);
    final length = Duration(seconds: _elapsedBefore), now = DateTime.now();
    final ahead = next.isAfter(now) && dayOf(now.subtract(length)) == dayOf(start);
    session!.loggedAt = ahead ? now : next.add(length);
    persistNow();
    notifyListeners();
  }

  void setManualMinutes(int minutes) {
    final start = manualStart;
    if (start == null) return;
    _elapsedBefore = minutes.clamp(0, 24 * 60) * 60;
    final length = Duration(seconds: _elapsedBefore), now = DateTime.now(), end = start.add(length);
    final fits = !start.isAfter(now) && dayOf(now.subtract(length)) == dayOf(start);
    session!.loggedAt = end.isAfter(now) && fits ? now : end;
    persistNow();
    notifyListeners();
  }

  bool _backToParked() {
    if (!sessionParked) return false;
    stepBackIntoSession();
    return true;
  }

  String get elapsedLabel {
    final e = session?.manual == true ? _elapsedBefore : sessionElapsed;
    final ss = (e % 60).toString().padLeft(2, '0');
    if (e < 3600) return '${(e ~/ 60).toString().padLeft(2, '0')}:$ss';
    return '${e ~/ 3600}:${(e % 3600 ~/ 60).toString().padLeft(2, '0')}:$ss';
  }

  SessionExercise? get currentExercise {
    final s = session;
    if (s == null || s.exercises.isEmpty) return null;
    return s.exercises[s.currentIndex];
  }

  bool restsBetweenSides(int exIdx, SessionSet st) {
    final s = session;
    return s != null &&
        !s.manual &&
        sideRestSeconds > 0 &&
        st.repsR != null &&
        exIdx >= 0 &&
        exIdx < s.exercises.length &&
        sidedRepsIn(s.exercises[exIdx]);
  }

  void toggleSet(int exIdx, int setIdx) {
    final st = session!.exercises[exIdx].sets[setIdx];
    _advanceTimer?.cancel();
    if (!st.done && !st.half && restsBetweenSides(exIdx, st)) {
      st.half = true;
      _persist();
      startRest(seconds: sideRestSeconds, switchSides: true);
      notifyListeners();
      return;
    }
    st.half = false;
    st.done = !st.done;
    st.span = null;
    if (st.done) {
      final now = DateTime.now();
      st.span = (from: now.subtract(Duration(seconds: st.sec ?? st.work ?? 40)), to: now);
      session!
        ..lastDoneAt = now
        ..lastDoneElapsed = sessionElapsed;
    }
    _persist();
    notifyListeners();
    if (!st.done) return;
    final sets = session!.exercises[exIdx].sets;
    final mini = setIdx + 1 < sets.length && const [SetKind.restPause, SetKind.cluster].contains(sets[setIdx + 1].kind);
    final chain = chainAt(exIdx);
    if (chain.length > 1) {
      _advanceChain(chain, exIdx, mini: mini, rest: st.rest);
      return;
    }
    startRest(mini: mini, seconds: st.rest ?? (mini ? null : _changeRestAfter(exIdx)));
    _advanceWhenDone(exIdx);
  }

  void _focusExercise(int exIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length || s.currentIndex == exIdx) return;
    _advanceTimer?.cancel();
    s.currentIndex = exIdx;
  }

  void toggleSetAt(int exIdx, int setIdx) {
    _focusExercise(exIdx);
    toggleSet(exIdx, setIdx);
  }

  LoggedSet? previousFor(int exIdx, int setIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return null;
    final e = s.exercises[exIdx];
    if (setIdx < 0 || setIdx >= e.sets.length) return null;
    final counts = e.sets[setIdx].counts;
    final at = e.sets.take(setIdx).where((st) => st.counts == counts).length;
    return lastSetsFor(e.id, nthInSession(e)).where((l) => l.counts == counts).elementAtOrNull(at);
  }

  void copyPreviousSet(int exIdx, int setIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    final prev = previousFor(exIdx, setIdx);
    if (prev == null || setIdx >= sets.length) return;
    final st = sets[setIdx];
    if (st.repsR != null) {
      st.reps = prev.left ?? prev.reps;
      st.repsR = prev.right ?? prev.reps;
    } else {
      st.reps = prev.reps;
    }
    st.weight = prev.weight;
    if (prev.sec != null) st.sec = prev.sec;
    if (prev.km != null) st.km = prev.km;
    _persist();
    notifyListeners();
  }

  void moveSessionExercise(int exIdx, int delta) {
    final s = session;
    if (s == null) return;
    final to = exIdx + delta;
    if (exIdx < 0 || exIdx >= s.exercises.length || to < 0 || to >= s.exercises.length) return;
    reorderSessionExercise(exIdx, delta > 0 ? to + 1 : to);
  }

  void toggleSessionLink(int exIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length - 1) return;
    s.exercises[exIdx].linkedNext = !s.exercises[exIdx].linkedNext;
    if (!s.exercises[exIdx].linkedNext) s.exercises[exIdx].jumpNext = false;
    _persist();
    notifyListeners();
  }

  double get sessionVolumeKg {
    var kg = 0.0;
    for (final e in session?.exercises ?? const <SessionExercise>[]) {
      final times = isPaired(e.id) ? 2 : 1;
      final now = DateTime.now();
      for (final st in e.sets) {
        if (!st.done || !st.counts) continue;
        final x = st.logged;
        final reps = x.sided ? x.left! + x.right! : x.reps;
        if (reps > 0) kg += reps * loadOf(e.id, x.weight, now) * (x.sided ? 1 : times);
      }
    }
    return kg;
  }

  List<int> chainAt(int exIdx) => chainIn(session?.exercises ?? const [], exIdx);

  bool get inSuperset => chainAt(session?.currentIndex ?? -1).length > 1;

  void _advanceChain(List<int> chain, int exIdx, {bool mini = false, int? rest}) {
    final s = session!;
    final after = chain.where((i) => i > exIdx && s.exercises[i].hasUndone).toList();
    if (after.isNotEmpty) {
      final rests = s.exercises[exIdx].jumpNext;
      if (rests) startRest(mini: mini, seconds: rest);
      s.currentIndex = after.first;
      if (!rests) _sayNext();
      _persist();
      notifyListeners();
      return;
    }
    final left = chain.where((i) => s.exercises[i].hasUndone).toList();
    final next = pendingAfter(chain.last);
    startRest(seconds: rest ?? (left.isEmpty && next != null && changeRestSeconds > 0 ? changeRestSeconds : null));
    if (left.isNotEmpty) {
      s.currentIndex = left.first;
    } else if (next != null) {
      s.currentIndex = next;
    } else {
      _finishWhenAllDone();
    }
    _persist();
    notifyListeners();
  }

  int? pendingAfter(int exIdx) {
    final s = session;
    if (s == null) return null;
    final n = s.exercises.length;
    for (var k = 1; k < n; k++) {
      final i = (exIdx + k) % n;
      if (s.exercises[i].hasUndone) return i;
    }
    return null;
  }

  void goNextPending() {
    final s = session;
    if (s == null) return;
    final next = pendingAfter(s.currentIndex);
    if (next == null) {
      nextExercise();
      return;
    }
    goToExercise(next);
  }

  static const advanceDelay = Duration(milliseconds: 900);

  Timer? _advanceTimer;

  void _advanceWhenDone(int exIdx) {
    final s = session;
    if (s == null || exIdx != s.currentIndex) return;
    if (s.exercises[exIdx].sets.any((st) => !st.done)) return;
    if (pendingAfter(exIdx) == null) {
      _finishWhenAllDone();
      return;
    }
    _advanceTimer?.cancel();
    _advanceTimer = Timer(_waitForEffort(exIdx) ? effortDelay : advanceDelay, () {
      final live = session;
      if (live == null || live.currentIndex != exIdx) return;
      if (live.exercises[exIdx].sets.any((st) => !st.done)) return;
      final next = pendingAfter(exIdx);
      if (next == null) return;
      live.currentIndex = next;
      _persist();
      notifyListeners();
    });
  }

  static const finishDelay = Duration(milliseconds: 1500);

  static const effortDelay = Duration(milliseconds: 3500);

  bool _waitForEffort(int exIdx) {
    final s = session;
    if (!logRpe || s == null || exIdx < 0 || exIdx >= s.exercises.length) return false;
    final ex = s.exercises[exIdx];
    if (modeOf(ex.id) == 'cardio') return false;
    final last = ex.sets.lastIndexWhere((st) => st.done);
    return last >= 0 && ex.sets[last].counts && ex.sets[last].rpe == null;
  }

  void _finishWhenAllDone() {
    final s = session;
    if (s == null || s.manual || s.complete || s.exercises.any((e) => e.hasUndone)) return;
    _advanceTimer?.cancel();
    _advanceTimer = Timer(_waitForEffort(s.currentIndex) ? effortDelay : finishDelay, () {
      final live = session;
      if (live == null || live.complete || live.exercises.any((e) => e.hasUndone)) return;
      if (route != 'session') return;
      finishSession();
    });
  }

  bool liveSetIsRecord(int exIdx, int setIdx) {
    final ex = session?.exercises[exIdx];
    if (ex == null || setIdx >= ex.sets.length) return false;
    final target = ex.sets[setIdx];
    if (!target.done || !target.counts) return false;
    var best = _bestBefore(ex.id, session!.loggedAt);
    for (var i = 0; i < setIdx; i++) {
      final st = ex.sets[i];
      if (st.done && st.counts) best = _raise(ex.id, st.logged, best);
    }
    return _beats(ex.id, target.logged, best);
  }

  int? _changeRestAfter(int exIdx) {
    final s = session;
    if (s == null || changeRestSeconds <= 0 || exIdx < 0 || exIdx >= s.exercises.length) return null;
    return s.exercises[exIdx].hasUndone || pendingAfter(exIdx) == null ? null : changeRestSeconds;
  }

  void startRest({bool mini = false, int? seconds, bool switchSides = false}) {
    if (sessionPaused || session?.manual == true) return;
    _restTimer?.cancel();
    RestAlarm.instance.stopSound();
    final current = session!.exercises.isEmpty
        ? null
        : session!.exercises[session!.currentIndex.clamp(0, session!.exercises.length - 1)];
    final exId = current?.id ?? '';
    seconds ??= mini && miniRestSeconds > 0
        ? miniRestSeconds
        : routineRest(session!.routineId, current?.routineSlot ?? '') ?? restFor(exId);
    if (seconds <= 0) {
      session!.clearRest();
      notifyListeners();
      _sayNext();
      return;
    }

    restTotal = seconds;
    _armRest(seconds);
    session!.restSwitch = switchSides;
    if (voiceCoach && switchSides) {
      VoiceCoach.say(t.switchSides, voiceLocale);
    } else if (voiceCoach) {
      final next = voiceNext();
      if (next != null) VoiceCoach.say('${t.voiceRest(voiceDuration(seconds))} $next', voiceLocale);
    }
    askAlarmPermission();
    notifyListeners();
  }

  String voiceDuration(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    if (m == 0) return t.voiceSeconds(s);
    if (s == 0) return t.voiceMinutes(m);
    return '${t.voiceMinutes(m)} ${t.voiceAnd} ${t.voiceSeconds(s)}';
  }

  String? voiceNext() {
    final s = session;
    if (s == null || s.exercises.isEmpty) return null;
    var i = s.currentIndex.clamp(0, s.exercises.length - 1);
    var pending = s.exercises[i].sets.indexWhere((st) => !st.done);
    if (pending < 0) {
      final after = pendingAfter(i);
      if (after == null) return null;
      i = after;
      pending = s.exercises[i].sets.indexWhere((st) => !st.done);
      if (pending < 0) return null;
    }
    final ex = s.exercises[i];
    final st = ex.sets[pending];
    final name = ex.name;
    final String load;
    if (st.sec != null) {
      load = voiceDuration(st.sec!);
    } else if (st.km != null) {
      load = fit.loggedSetLabel(st.logged);
    } else if (isRepsOnly(ex.id) || st.weight <= 0) {
      load = t.voiceReps(st.reps);
    } else {
      load = t.voiceLoad(st.reps, weightLabelFor(ex.id, st.weight));
    }
    return t.voiceNext(name, load);
  }

  void _armRest(int seconds) {
    final s = session;
    if (s == null) return;
    _restTimer?.cancel();
    s.restFrozen = null;
    s.restEndsAt = DateTime.now().add(Duration(seconds: seconds));
    RestAlarm.instance.schedule(Duration(seconds: seconds));
    _restTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      final live = session;
      if (live == null || live.restEndsAt == null) {
        t.cancel();
        return;
      }
      final left = live.restRemaining;
      if (left == null) {
        restElapsed();
        return;
      }
      if (voiceCoach && left <= 3 && voiceNext() != null) VoiceCoach.say('$left', voiceLocale);
      clock.value++;
    });
  }

  void restElapsed() {
    final s = session;
    if (s == null || s.restEndsAt == null || s.restRemaining != null) return;
    _restTimer?.cancel();
    s.clearRest();
    restDoneTick++;
    if (voiceCoach && voiceNext() != null) VoiceCoach.say(t.voiceGo, voiceLocale);
    RestAlarm.instance.fireNow();
    notifyListeners();
  }

  void syncRest() {
    final s = session;
    if (s == null || s.restEndsAt == null) return;
    final left = s.restRemaining;
    if (left == null) {
      _restTimer?.cancel();
      s.clearRest();
      RestAlarm.instance.cancel();
    } else if (!(_restTimer?.isActive ?? false)) {
      restTotal = math.max(restTotal, left);
      _armRest(left);
    } else {
      return;
    }
    notifyListeners();
  }

  void nudgeRest(int seconds) {
    final s = session;
    final left = s?.restRemaining;
    if (s == null || left == null) return;
    final next = (left + seconds).clamp(5, math.max<int>(600, left)).toInt();
    restTotal = seconds > 0 ? math.max(next, restTotal + (next - left)) : math.max(restTotal, next);
    if (sessionPaused) {
      s.restFrozen = next;
      _persist();
    } else {
      _armRest(next);
    }
    notifyListeners();
  }

  void skipRest() {
    _restTimer?.cancel();
    RestAlarm.instance.cancel();
    RestAlarm.instance.stopSound();
    session?.clearRest();
    notifyListeners();
  }

  void addSet(int exIdx) {
    final ex = session!.exercises[exIdx];
    final sets = ex.sets;
    if (sets.isEmpty) {
      final mode = modeOf(ex.id);
      sets.add(mode.isEmpty
          ? SessionSet(10, firstWeight(ex.id), false)
          : _modeOpeners(mode, const []).first);
    } else {
      final last = sets.last;
      sets.add(SessionSet(last.reps, last.weight, false,
          kind: last.kind, sec: last.sec, km: last.km, repsR: last.repsR));
    }
    syncSides(ex);
    _persist();
    notifyListeners();
  }

  void setSessionSeconds(int exIdx, int setIdx, int sec) {
    _carry(exIdx, setIdx, (st) => st.sec, (st, v) => st.sec = v, sec.clamp(0, 24 * 3600));
    _persist();
    notifyListeners();
  }

  void bumpSessionSeconds(int exIdx, int setIdx, int delta) {
    final st = session!.exercises[exIdx].sets[setIdx];
    final now = st.sec ?? 0;
    final step = delta.abs();
    final snapped = ((now / step).round() * step) + delta;
    setSessionSeconds(exIdx, setIdx, snapped < 0 ? 0 : snapped);
  }

  void setSessionKm(int exIdx, int setIdx, double km) {
    _carry(exIdx, setIdx, (st) => st.km, (st, v) => st.km = v, _round3(km.clamp(0, 1000)));
    _persist();
    notifyListeners();
  }

  void setSessionDistanceShown(int exIdx, int setIdx, double shown) =>
      setSessionKm(exIdx, setIdx, fromDisplayKmFor(session!.exercises[exIdx].id, shown));

  void bumpSessionDistance(int exIdx, int setIdx, int dir) {
    final st = session!.exercises[exIdx].sets[setIdx];
    final shown = toDisplayKmFor(session!.exercises[exIdx].id, st.km ?? 0);
    final next = ((shown / distanceStep).round() + dir) * distanceStep;
    setSessionDistanceShown(exIdx, setIdx, next < 0 ? 0 : next);
  }

  DateTime? holdEndsAt;
  DateTime? holdStartsAt;
  int holdEx = -1;
  int holdSet = -1;
  int holdSide = 0;
  int holdSides = 1;
  DateTime? holdOverFrom;
  int _pausedOverMs = 0;
  Timer? _holdTimer;

  bool get holdOvertime => holdOverFrom != null;

  int get holdExtra {
    final from = holdOverFrom;
    if (from == null) return 0;
    if (holdPaused) return _pausedOverMs ~/ 1000;
    return math.max(0, DateTime.now().difference(from).inSeconds);
  }

  static const holdLeadIn = 5;

  static int _secondsUntil(DateTime? at) {
    if (at == null) return 0;
    final left = at.difference(DateTime.now()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  bool holdPaused = false;
  int _pausedLeadMs = 0;
  int _pausedEndMs = 0;

  int get holdLead => holdPaused ? (_pausedLeadMs / 1000).ceil() : _secondsUntil(holdStartsAt);

  int? get holdRemaining {
    final end = holdEndsAt;
    if (end == null) return null;
    return math.min(holdPaused ? (_pausedEndMs / 1000).ceil() : _secondsUntil(end), holdTotal);
  }

  void toggleHoldPause() {
    final start = holdStartsAt, end = holdEndsAt;
    if (start == null || end == null) return;
    final now = DateTime.now();
    final over = holdOverFrom;
    if (over != null) {
      if (holdPaused) {
        holdOverFrom = now.subtract(Duration(milliseconds: _pausedOverMs));
        holdPaused = false;
        _runHold();
      } else {
        _pausedOverMs = math.max(0, now.difference(over).inMilliseconds);
        _holdTimer?.cancel();
        holdPaused = true;
      }
      notifyListeners();
      return;
    }
    if (holdPaused) {
      holdStartsAt = now.add(Duration(milliseconds: _pausedLeadMs));
      holdEndsAt = now.add(Duration(milliseconds: _pausedEndMs));
      holdPaused = false;
      _runHold();
    } else {
      _pausedLeadMs = math.max(0, start.difference(now).inMilliseconds);
      _pausedEndMs = math.max(0, end.difference(now).inMilliseconds);
      _holdTimer?.cancel();
      holdPaused = true;
    }
    notifyListeners();
  }

  bool get holding => holdEndsAt != null;

  int holdTotal = 0;

  ({int done, int total}) get sessionSetCount {
    final s = session;
    if (s == null) return (done: 0, total: 0);
    var done = 0, total = 0;
    for (final e in s.exercises) {
      for (final st in e.sets) {
        if (!st.counts) continue;
        total++;
        if (st.done) done++;
      }
    }
    return (done: done, total: total);
  }

  void startHold(int exIdx, int setIdx) {
    final s = session;
    if (s == null || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    if (setIdx < 0 || setIdx >= sets.length) return;
    final secs = (sets[setIdx].sec ?? 30).clamp(1, 18000);
    if (s.restRemaining != null) skipRest();
    holdEx = exIdx;
    holdSet = setIdx;
    holdSide = 0;
    holdSides = eachSideIn(s.exercises[exIdx]) ? 2 : 1;
    holdTotal = secs;
    holdOverFrom = null;
    final now = DateTime.now();
    holdStartsAt = now.add(const Duration(seconds: holdLeadIn));
    holdEndsAt = holdStartsAt!.add(Duration(seconds: secs));
    holdPaused = false;
    _runHold();
    notifyListeners();
  }

  void _runHold() {
    _holdTimer?.cancel();
    final sound = alarmStyle != 'vibrate';
    var shownLead = holdLead;
    var shown = holdRemaining;
    var shownExtra = holdExtra;
    _holdTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (holdOverFrom != null) {
        final extra = holdExtra;
        if (extra != shownExtra) {
          shownExtra = extra;
          clock.value++;
        }
        return;
      }
      final lead = holdLead;
      final left = holdRemaining;
      if (left == 0) {
        Beeper.instance.go(sound: sound);
        if (holdSide + 1 < holdSides) {
          _nextSide();
        } else if (_holdKeepsCounting) {
          holdOverFrom = DateTime.now();
          shownExtra = 0;
          clock.value++;
          notifyListeners();
        } else {
          _finishHold();
        }
        return;
      }
      if (lead != shownLead) {
        shownLead = lead;
        if (lead == 0) {
          Beeper.instance.go(sound: sound);
        } else if (lead <= 3) {
          Beeper.instance.tick(sound: sound);
        }
        clock.value++;
      } else if (left != shown) {
        shown = left;
        if (lead == 0 && left != null && left <= 3) Beeper.instance.tick(sound: sound);
        clock.value++;
      }
    });
  }

  String holdLength(SessionExercise e, int sec) =>
      eachSideIn(e) ? '${durationLabel(sec)} × 2' : durationLabel(sec);

  bool get switchingSides => holdSide > 0 && holdLead > 0;

  void _nextSide() {
    holdSide++;
    holdStartsAt = DateTime.now().add(const Duration(seconds: holdLeadIn));
    holdEndsAt = holdStartsAt!.add(Duration(seconds: holdTotal));
    _runHold();
    notifyListeners();
  }

  bool get _holdKeepsCounting {
    final s = session;
    if (s == null || holdEx < 0 || holdEx >= s.exercises.length || holdSides > 1) return false;
    return keepsCounting(s.exercises[holdEx].id);
  }

  void _finishOvertime() {
    final s = session;
    if (s != null && holdEx >= 0 && holdEx < s.exercises.length) {
      final sets = s.exercises[holdEx].sets;
      if (holdSet >= 0 && holdSet < sets.length) sets[holdSet].sec = (holdTotal + holdExtra).clamp(1, 18000);
    }
    _finishHold();
  }

  void stopHold() {
    if (holdOvertime) {
      _finishOvertime();
      return;
    }
    _clearHold();
  }

  void _clearHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    holdPaused = false;
    holdSide = 0;
    holdSides = 1;
    holdEndsAt = null;
    holdStartsAt = null;
    holdOverFrom = null;
    holdEx = -1;
    holdSet = -1;
    notifyListeners();
  }

  void _finishHold() {
    final exIdx = holdEx, setIdx = holdSet;
    _clearHold();
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    if (setIdx < 0 || setIdx >= sets.length || sets[setIdx].done) return;
    toggleSet(exIdx, setIdx);
  }

  SessionSet? removeSet(int exIdx, int setIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return null;
    final sets = s.exercises[exIdx].sets;
    if (setIdx < 0 || setIdx >= sets.length) return null;
    final gone = sets.removeAt(setIdx);
    _persist();
    notifyListeners();
    return gone;
  }

  SessionSet? duplicateSet(int exIdx, int setIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return null;
    final sets = s.exercises[exIdx].sets;
    if (setIdx < 0 || setIdx >= sets.length) return null;
    final copy = sets[setIdx].copy();
    sets.insert(setIdx + 1, copy);
    _persist();
    notifyListeners();
    return copy;
  }

  void removeSetObject(int exIdx, SessionSet set) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return;
    if (!s.exercises[exIdx].sets.remove(set)) return;
    _persist();
    notifyListeners();
  }

  void insertSet(int exIdx, int setIdx, SessionSet set) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    sets.insert(setIdx.clamp(0, sets.length), set);
    _persist();
    notifyListeners();
  }

  void removeWarmupSets(int exIdx) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return;
    s.exercises[exIdx].sets.removeWhere((st) => st.kind == SetKind.warmup && !st.done);
    _persist();
    notifyListeners();
  }

  void goToExercise(int i) {
    final s = session;
    if (s == null || i < 0 || i >= s.exercises.length || i == s.currentIndex) return;
    _advanceTimer?.cancel();
    s.currentIndex = i;
    _persist();
    notifyListeners();
  }

  SessionExercise _unchain(SessionExercise ex) => ex
    ..linkedNext = false
    ..jumpNext = false;

  void reorderSessionExercise(int from, int to) {
    final s = session;
    if (s == null || from < 0 || from >= s.exercises.length) return;
    if (to > from) to -= 1;
    to = to.clamp(0, s.exercises.length - 1);
    if (to == from) return;
    final current = s.exercises[s.currentIndex];
    if (from > 0) _unchain(s.exercises[from - 1]);
    final moved = _unchain(s.exercises.removeAt(from));
    s.exercises.insert(to, moved);
    if (to > 0) _unchain(s.exercises[to - 1]);
    s.currentIndex = s.exercises.indexOf(current);
    _persist();
    notifyListeners();
  }

  void bumpSessionReps(int exIdx, int setIdx, int d) =>
      setSessionReps(exIdx, setIdx, session!.exercises[exIdx].sets[setIdx].reps + d);

  void bumpSessionWeight(int exIdx, int setIdx, int dir) {
    final id = session!.exercises[exIdx].id;
    setSessionWeight(exIdx, setIdx, steppedKg(id, session!.exercises[exIdx].sets[setIdx].weight, dir));
  }

  List<SessionSet> _warmupFor(List<SessionSet> sets, String id) {
    if (sets.isEmpty) return const [];
    final target = sets.map((st) => st.weight).reduce(math.max);
    if (target <= 0) {
      final reps = sets.map((st) => st.reps).reduce(math.max);
      return reps < 2 ? const [] : [SessionSet((reps / 2).ceil(), 0, false, kind: SetKind.warmup)];
    }
    return [
      for (final spec in warmupRamp)
        SessionSet(
          spec.$2,
          stackFor(id) != null
              ? snapToStack(id, target * spec.$1 / 100)
              : fromShownFor(id, _roundTo(toShownFor(id, target * spec.$1 / 100), plateStepFor(id))),
          false,
          kind: SetKind.warmup,
        ),
    ];
  }

  bool hasWarmup(int exIdx) {
    final s = session;
    if (s == null || exIdx >= s.exercises.length) return false;
    return s.exercises[exIdx].sets.any((st) => st.kind == SetKind.warmup);
  }

  void addWarmupSets(int exIdx) {
    final s = session;
    if (s == null || exIdx >= s.exercises.length) return;
    if (modeOf(s.exercises[exIdx].id).isNotEmpty) return;
    final sets = s.exercises[exIdx].sets;
    if (hasWarmup(exIdx)) return;
    final warm = _warmupFor(sets, s.exercises[exIdx].id);
    if (warm.isEmpty) return;
    sets.insertAll(0, warm);
    syncSides(s.exercises[exIdx]);
    _persist();
    notifyListeners();
  }

  void setSessionRpe(int exIdx, int setIdx, double? rpe) {
    final s = session;
    if (s == null || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    if (setIdx >= sets.length) return;
    sets[setIdx].rpe = rpe;
    _persist();
    notifyListeners();
    if (rpe != null && sets[setIdx].done && _advanceTimer?.isActive == true) {
      _advanceWhenDone(exIdx);
    }
  }

  void setSetNote(int exIdx, int setIdx, String note) {
    final s = session;
    if (s == null || exIdx < 0 || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    if (setIdx < 0 || setIdx >= sets.length) return;
    final clean = note.length > 280 ? note.substring(0, 280) : note;
    if (sets[setIdx].note == clean) return;
    sets[setIdx].note = clean;
    _persist();
    notifyListeners();
  }

  List<(int, String)> lastSetNotes(String exId, [int nth = 0]) {
    final last = lastSetsFor(exId, nth);
    return [
      for (var i = 0; i < last.length; i++)
        if (last[i].note.isNotEmpty) (i + 1, last[i].note),
    ];
  }

  void setSetKind(int exIdx, int setIdx, SetKind kind) {
    final s = session;
    if (s == null || exIdx >= s.exercises.length) return;
    final sets = s.exercises[exIdx].sets;
    if (setIdx >= sets.length) return;
    sets[setIdx].kind = kind;
    _persist();
    notifyListeners();
  }

  void setSessionReps(int exIdx, int setIdx, int reps) {
    _carry(exIdx, setIdx, (st) => st.reps, (st, v) => st.reps = v, reps.clamp(0, 999));
    _persist();
    notifyListeners();
  }

  void setSessionRepsRight(int exIdx, int setIdx, int reps) {
    _carry(exIdx, setIdx, (st) => st.repsR ?? st.reps, (st, v) => st.repsR = v, reps.clamp(0, 999));
    _persist();
    notifyListeners();
  }

  void setSessionWeight(int exIdx, int setIdx, double kg) {
    _carry(exIdx, setIdx, (st) => st.weight, (st, v) => st.weight = v, _round3(kg.clamp(0, 1000)));
    _persist();
    notifyListeners();
  }

  void _carry<T>(int exIdx, int setIdx, T Function(SessionSet) read, void Function(SessionSet, T) write, T value) {
    final sets = session!.exercises[exIdx].sets;
    final st = sets[setIdx];
    final before = read(st);
    write(st, value);
    if (before == value) return;
    for (var j = setIdx + 1; j < sets.length; j++) {
      final later = sets[j];
      if (later.done || later.kind != st.kind || read(later) != before) break;
      write(later, value);
    }
  }

  void setSessionWeightShown(int exIdx, int setIdx, double shown) =>
      setSessionWeight(exIdx, setIdx, fromShownFor(session!.exercises[exIdx].id, shown));

  void removeSessionExercise(int exIdx) {
    final s = session!;
    if (exIdx < 0 || exIdx >= s.exercises.length) return;
    if (holdEx == exIdx) _clearHold();
    if (holdEx > exIdx) holdEx--;
    final gone = s.exercises.removeAt(exIdx);
    if (exIdx > 0 && !gone.linkedNext) _unchain(s.exercises[exIdx - 1]);
    if (exIdx < s.currentIndex) s.currentIndex--;
    if (s.exercises.isEmpty) {
      discardSession();
      return;
    }
    _unchain(s.exercises.last);
    s.currentIndex = s.currentIndex.clamp(0, s.exercises.length - 1);
    persistNow();
    notifyListeners();
  }

  bool get sessionOpen => session != null && !session!.complete;

  void startWithExercise(String id) => startWithExercises([id]);

  void startWithExercises(List<String> ids) {
    if (ids.isEmpty) return;
    if (sessionOpen) {
      final first = _firstNew(ids);
      addExercisesToSession(ids);
      goToExercise(session!.exercises.indexWhere((e) => e.id == first));
      resumeSession();
      return;
    }
    trainKind = null;
    sessionPicks
      ..clear()
      ..addAll(ids);
    logDay = null;
    startSession();
  }

  String _firstNew(List<String> ids) =>
      ids.firstWhere((id) => !inSession(id) && exerciseById(id) != null, orElse: () => ids.first);

  void addExerciseToSession(String id) => addExercisesToSession([id]);

  void addExercisesToSession(List<String> ids) {
    final s = session;
    final fresh = [for (final id in ids) if (!inSession(id)) ?exerciseById(id)];
    if (s == null || fresh.isEmpty) return;
    final chain = chainAt(s.currentIndex);
    final at = chain.isEmpty ? s.exercises.length : chain.last + 1;
    s.exercises.insertAll(
        at, [for (final ex in fresh) SessionExercise(ex.id, ex.name, ex.primary, _openingSets(ex.id))]);
    _advanceTimer?.cancel();
    s.currentIndex = at;
    persistNow();
    notifyListeners();
  }

  List<Exercise> sessionAltsFor(int exIdx) {
    final s = session;
    final r = sessionRoutine;
    if (s == null || r == null || exIdx < 0 || exIdx >= s.exercises.length) return const [];
    final slot = s.exercises[exIdx].routineSlot;
    final back = s.exercises[exIdx].swappedFrom;
    return [
      if (back != null && !inSession(back)) ?exerciseById(back),
      for (final id in r.alts[slot] ?? const <String>[])
        if (id != s.exercises[exIdx].id && !inSession(id)) ?exerciseById(id),
    ];
  }

  List<Exercise> swapOptions(String exId, {int n = 15}) {
    final from = exerciseById(exId);
    if (from == null) return const [];
    final cardio = modeOf(exId) == 'cardio';
    final pool = allExercises
        .where((e) =>
            e.id != exId &&
            e.primary == from.primary &&
            !inSession(e.id) &&
            !isArchived(e.id) &&
            (modeOf(e.id) == 'cardio') == cardio)
        .toList();
    final shared = from.secondary.toSet();
    int score(Exercise e) =>
        (fitsHere(e) ? 8 : 0) +
        (favorites[e.id] == true ? 4 : 0) +
        (lastSetsFor(e.id).isNotEmpty ? 3 : 0) +
        (isCustom(e.id) ? 3 : 0) +
        (e.secondary.where(shared.contains).isNotEmpty ? 1 : 0);
    final ranked = [
      for (var i = 0; i < pool.length; i++) (ex: pool[i], score: score(pool[i]), seat: i),
    ]..sort((a, b) => a.score == b.score ? a.seat.compareTo(b.seat) : b.score.compareTo(a.score));
    return [for (final r in ranked.take(n)) r.ex];
  }

  void swapSessionExercise(int exIdx, String toId) {
    final s = session;
    final to = exerciseById(toId);
    if (s == null || to == null || exIdx < 0 || exIdx >= s.exercises.length || inSession(toId)) return;
    final from = s.exercises[exIdx];
    final left = from.sets.where((st) => !st.done && st.counts).length;
    final started = from.sets.any((st) => st.done);
    final count = left > 0 ? left : null;
    final next = SessionExercise(to.id, to.name, to.primary,
        _openingSets(toId, count: count, warm: !started),
        linkedNext: from.linkedNext,
        jumpNext: from.jumpNext,
        swappedFrom: from.swappedFrom ?? from.id,
        slot: from.slot);
    if (started) {
      from.sets.removeWhere((st) => !st.done);
      _unchain(from);
      s.exercises.insert(exIdx + 1, next);
      s.currentIndex = exIdx + 1;
    } else {
      s.exercises[exIdx] = next;
      s.currentIndex = exIdx;
    }
    persistNow();
    notifyListeners();
  }

  List<Exercise> sessionSuggestions() {
    final doing = session?.exercises ?? const <SessionExercise>[];
    final skip = {for (final e in doing) e.id};
    final out = <Exercise>[];
    void take(Exercise? ex) {
      if (ex != null && !isArchived(ex.id) && fitsHere(ex) && skip.add(ex.id)) out.add(ex);
    }

    for (final e in allExercises) {
      if (favorites[e.id] == true) take(e);
    }
    for (final s in sessions.reversed) {
      if (out.length >= 12) break;
      for (final e in s.exercises) {
        take(exerciseById(e.id));
      }
    }
    if (out.length < 6) {
      _defaultPicks({for (final e in doing) e.primary}.toList()).forEach(take);
      recommendedExercises(8).forEach(take);
    }
    return out.take(12).toList();
  }

  bool inSession(String id) => session?.exercises.any((e) => e.id == id) ?? false;

  void nextExercise() {
    final s = session!;
    var next = s.currentIndex + 1;
    final chain = chainAt(s.currentIndex);
    if (chain.length > 1) {
      final after = chain.where((i) => i > s.currentIndex && s.exercises[i].hasUndone);
      next = after.isNotEmpty ? after.first : chain.last + 1;
      if (next >= s.exercises.length) next = s.currentIndex + 1;
    }
    s.currentIndex = math.min(next, s.exercises.length - 1);
    _persist();
    notifyListeners();
  }

  void prevExercise() {
    final s = session!;
    s.currentIndex = math.max(s.currentIndex - 1, 0);
    _persist();
    notifyListeners();
  }

  void finishSession() {
    if (session?.complete ?? true) return;
    _holdTimer?.cancel();
    holdEndsAt = null;
    holdOverFrom = null;
    _advanceTimer?.cancel();
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    RestAlarm.instance
      ..cancel()
      ..stopSound();
    VoiceCoach.stop();
    final s = session!;
    final done = <SessionSet>[];
    final working = <SessionSet>[];
    for (final e in s.exercises) {
      for (final st in e.sets) {
        if (!st.done) continue;
        done.add(st);
        if (st.counts) working.add(st);
      }
    }
    s.summaryVolume = sessionVolumeKg.round();
    s.summarySets = working.length;
    final kept = s.fromHistory && !s.manual && !_wentOn(s) ? s.reopened : null;
    s.summaryDuration = s.manual ? _elapsedBefore : kept?.durationSec ?? sessionElapsed;
    s.complete = true;
    s.clearRest();

    if (done.isNotEmpty) {
      final logged = <LoggedExercise>[];
      for (final e in s.exercises) {
        final doneSets = e.sets.where((st) => st.done).map((st) => st.logged).toList();
        if (doneSets.isNotEmpty) {
          logged.add(LoggedExercise(e.id, e.name, e.primary, doneSets, incline: lastIncline(e.id)));
        }
      }
      final was = s.reopened, step = s.course?.step ?? was?.course;
      final entry = LoggedSession(kept?.date ?? (_wentOn(s) ? DateTime.now() : s.loggedAt ?? DateTime.now()), s.summaryDuration ?? 0, logged,
          routineId: s.routineId,
          name: s.name,
          deload: s.deload,
          level: s.level ?? (guided && !s.manual && kept == null && step == null ? level : null),
          course: step);
      if (s.manual) entry.band = BandHeart.none;
      _keepExtras(entry, was, whole: s.manual || kept != null);
      if (was != null && !s.fromHistory) _dropCopy(was);
      _file(entry);
      final later = [for (final x in sessions) if (x.date.isAfter(entry.date)) x];
      for (final e in logged) {
        _settleWave(e.id);
        final old = later.any((x) => x.exercises.any((l) => l.id == e.id));
        if (!old && (!s.fromHistory || was?.exercises.any((x) => x.id == e.id) != true)) nextKg.remove(e.id);
      }
      _rotationBefore = (rotationNextId, rotationRestDay);
      if (!s.fromHistory && !later.any((x) => inRotation(x.routineId ?? ''))) _advanceRotation(entry.routineId, entry.dayKey);
      _filed = entry;
      if (was != null) {
        if (s.fromHistory && was.date != entry.date) healthForget(was);
        _moveMoments(was.date, entry.date);
      }
      _filedAgain = s.fromHistory;
      s
        ..reopened = null
        ..fromHistory = false;
      _computeSummaryHighlights(entry);
      _offerLevelUp(entry);
      healthSave(entry);
      if (!s.manual) bandAfterWorkout(entry);
    } else {
      _filedAgain = s.fromHistory;
      _filed = s.fromHistory ? s.reopened : null;
      if (_filed case final was?) _putBack(was);
      summaryPrs = 0;
      summaryRecords = const [];
      summaryVsLast = null;
      summaryFirstTime = false;
      summaryLevelUp = null;
    }
    persistNow();
    syncTrainReminder();
    notifyListeners();
  }

  bool _wentOn(WorkoutSession s) {
    final was = s.reopened;
    if (was == null || !s.fromHistory || s.manual) return false;
    int second(SetSpan span) => span.from.millisecondsSinceEpoch ~/ 1000;
    final had = {for (final e in was.exercises) for (final span in e.spans) second(span)};
    return s.exercises.any((e) => e.sets.any((st) => st.done && st.span != null && !had.contains(second(st.span!))));
  }

  List<SessionExercise> get _savable =>
      [for (final e in session?.exercises ?? const <SessionExercise>[]) if (exerciseById(e.id) != null) e];

  String? _keptSlot(SessionExercise e) {
    final r = sessionRoutine;
    if (r == null) return null;
    final slot = e.routineSlot;
    if (!r.exerciseIds.contains(slot)) return null;
    if (slotExercise(slot) == e.id || r.alts[slot]?.contains(e.id) == true) return slot;
    return null;
  }

  Map<String, String> get _swaps {
    final r = sessionRoutine;
    if (r == null) return const {};
    final out = <String, String>{};
    for (final e in _savable) {
      final slot = e.routineSlot;
      if (!r.exerciseIds.contains(slot) || _keptSlot(e) != null || out.containsKey(slot)) continue;
      out[slot] = e.id;
    }
    return out;
  }

  List<({String? slot, SessionExercise e, bool keep})> get _routineLayout {
    final r = sessionRoutine;
    if (r == null) return const [];
    final swaps = _swaps;
    final used = <String>{};
    final out = <({String? slot, SessionExercise e, bool keep})>[];
    for (final e in _savable) {
      final slot = e.routineSlot;
      final swapped = swaps[slot];
      if (swapped != null) {
        if (swapped == e.id && used.add(slot)) out.add((slot: slot, e: e, keep: false));
        continue;
      }
      final kept = _keptSlot(e);
      if (kept != null) {
        if (used.add(kept)) out.add((slot: kept, e: e, keep: true));
        continue;
      }
      if (session?.course != null && !e.sets.any((st) => st.counts)) continue;
      out.add((slot: null, e: e, keep: false));
    }
    return out;
  }

  void _planFromSession(String routineId, String slot, SessionExercise ex) {
    if (ex.sets.isEmpty) return;
    setPlannedSets(routineId, slot, [
      for (final st in ex.sets)
        PlannedSet(
          reps: modeOf(ex.id).isEmpty ? st.weakReps : null,
          weightKg: st.weight > 0 ? st.weight : null,
          kind: st.kind,
          sec: st.sec,
          km: st.km,
        ),
    ]);
  }

  Routine? get sessionRoutine {
    final id = session?.routineId;
    return id == null ? null : _routine(id);
  }

  bool get sessionEditedRoutine {
    final r = sessionRoutine;
    if (r == null) return false;
    final now = [for (final l in _routineLayout) l.keep ? l.slot! : '+${l.e.id}'];
    final before = [for (final x in routineSlots(r)) x.slot];
    return now.join('|') != before.join('|') || _sessionSetChanges.isNotEmpty || _sessionValueChanges.isNotEmpty;
  }

  static String _valuesLabel(List<String> v) => v.toSet().length == 1 ? v.first : v.join(' · ');

  List<({Exercise ex, String slot, bool reps, String from, String to, bool down})> get _sessionValueChanges {
    final r = sessionRoutine;
    final s = session;
    if (r == null || s == null || s.deload) return const [];
    final out = <({Exercise ex, String slot, bool reps, String from, String to, bool down})>[];
    final tuned = {for (final v in _votes.values) v.exId};
    for (final l in _routineLayout) {
      final slot = l.slot;
      if (!l.keep || slot == null || slotExercise(slot) != l.e.id || tuned.contains(slot)) continue;
      if (modeOf(l.e.id).isNotEmpty || _drivesReps(l.e.id)) continue;
      final ex = exerciseById(l.e.id);
      if (ex == null) continue;
      final planned = [for (final p in plannedSets(r, slot)) if (p.kind != SetKind.warmup) p];
      final sets = [for (final st in l.e.sets) if (st.kind != SetKind.warmup) st];
      final n = math.min(planned.length, sets.length);
      final repsFrom = <String>[], repsTo = <String>[], kgFrom = <String>[], kgTo = <String>[];
      var repsMoved = false, kgMoved = false;
      var repsDelta = 0;
      var kgDelta = 0.0;
      for (var i = 0; i < n; i++) {
        final p = planned[i];
        final st = sets[i];
        final reps = p.reps;
        if (reps != null && st.work == null && (p.repsMax == null || p.repsMax! <= reps)) {
          repsFrom.add('$reps');
          repsTo.add('${st.weakReps}');
          if (reps != st.weakReps) repsMoved = true;
          repsDelta += st.weakReps - reps;
        }
        final kg = p.weightKg;
        if (kg != null && st.weight > 0) {
          kgFrom.add(weightValueFor(l.e.id, kg));
          kgTo.add(weightValueFor(l.e.id, st.weight));
          if ((kg - st.weight).abs() > 0.01) kgMoved = true;
          kgDelta += st.weight - kg;
        }
      }
      if (repsMoved) {
        out.add((ex: ex, slot: slot, reps: true, from: _valuesLabel(repsFrom), to: _valuesLabel(repsTo), down: repsDelta < 0));
      }
      if (kgMoved) {
        out.add((
          ex: ex,
          slot: slot,
          reps: false,
          from: '${_valuesLabel(kgFrom)} ${unitsFor(l.e.id)}',
          to: '${_valuesLabel(kgTo)} ${unitsFor(l.e.id)}',
          down: kgDelta < 0,
        ));
      }
    }
    return out;
  }

  List<({String key, String kind, Exercise ex, Exercise? was, String? slot, String detail, bool down})> get sessionRoutineEdits {
    final r = sessionRoutine;
    if (r == null) return const [];
    final layout = _routineLayout;
    final kept = [for (final l in layout) if (l.keep) l.slot!];
    final keptSet = kept.toSet();
    final swapped = {for (final l in layout) if (!l.keep && l.slot != null) l.slot!};
    final before = routineSlots(r);
    final out = <({String key, String kind, Exercise ex, Exercise? was, String? slot, String detail, bool down})>[];
    for (var i = 0; i < layout.length; i++) {
      final l = layout[i];
      if (l.keep) continue;
      final ex = exerciseById(l.e.id);
      if (ex == null) continue;
      final slot = l.slot;
      if (slot == null) {
        out.add((key: 'add:$i', kind: 'add', ex: ex, was: null, slot: null, detail: '', down: false));
      } else {
        final was = before.where((x) => x.slot == slot).firstOrNull?.ex;
        out.add((key: 'swap:$slot', kind: 'swap', ex: ex, was: was, slot: slot, detail: '', down: false));
      }
    }
    for (final x in before) {
      if (!keptSet.contains(x.slot) && !swapped.contains(x.slot)) {
        out.add((key: 'remove:${x.slot}', kind: 'remove', ex: x.ex, was: null, slot: x.slot, detail: '', down: false));
      }
    }
    if (before.isNotEmpty && [for (final x in before) if (keptSet.contains(x.slot)) x.slot].join('|') != kept.join('|')) {
      out.add((key: 'order', kind: 'order', ex: before.first.ex, was: null, slot: null, detail: '', down: false));
    }
    for (final c in _sessionSetChanges) {
      out.add((key: 'sets:${c.slot}', kind: 'sets', ex: c.ex, was: null, slot: c.slot, detail: '${c.from} → ${c.to}', down: false));
    }
    for (final c in _sessionValueChanges) {
      final kind = c.reps ? 'reps' : 'weight';
      out.add((key: '$kind:${c.slot}', kind: kind, ex: c.ex, was: null, slot: c.slot, detail: '${c.from} → ${c.to}', down: c.down));
    }
    return out;
  }

  void _saveValues(Routine r, String slot, SessionExercise e, {required bool reps}) {
    final planned = [...plannedSets(r, slot)];
    final sets = [for (final st in e.sets) if (st.kind != SetKind.warmup) st];
    var w = 0;
    for (var i = 0; i < planned.length && w < sets.length; i++) {
      final p = planned[i];
      if (p.kind == SetKind.warmup) continue;
      final st = sets[w++];
      if (reps) {
        final fixed = p.reps;
        if (fixed != null && (p.repsMax == null || p.repsMax! <= fixed)) planned[i] = p.copyWith(reps: st.weakReps);
      } else if (p.weightKg != null && st.weight > 0) {
        planned[i] = p.copyWith(weightKg: st.weight);
      }
    }
    setPlannedSets(r.id, slot, planned);
  }

  List<({Exercise ex, String slot, int from, int to})> get _sessionSetChanges {
    final r = sessionRoutine;
    if (r == null) return const [];
    final out = <({Exercise ex, String slot, int from, int to})>[];
    final tuned = {for (final v in _votes.values) v.exId};
    for (final l in _routineLayout) {
      final slot = l.slot;
      if (!l.keep || slot == null || slotExercise(slot) != l.e.id || tuned.contains(slot)) continue;
      final to = l.e.sets.where((st) => st.kind != SetKind.warmup).length;
      final from = routineSets(r, slot);
      if (to > 0 && to != from) out.add((ex: exerciseById(l.e.id)!, slot: slot, from: from, to: to));
    }
    return out;
  }

  ({List<Exercise> added, List<Exercise> removed, bool reordered, List<({Exercise ex, String slot, int from, int to})> sets})
      get sessionRoutineChanges {
    final r = sessionRoutine;
    final layout = _routineLayout;
    final kept = [for (final l in layout) if (l.keep) l.slot!];
    final keptSet = kept.toSet();
    final before = r == null ? const <({String slot, Exercise ex})>[] : routineSlots(r);
    return (
      added: [for (final l in layout) if (!l.keep) ?exerciseById(l.e.id)],
      removed: [for (final x in before) if (!keptSet.contains(x.slot)) x.ex],
      reordered: [for (final x in before) if (keptSet.contains(x.slot)) x.slot].join('|') != kept.join('|'),
      sets: _sessionSetChanges,
    );
  }

  String saveSessionAsRoutine(String name) {
    final all = _savable, work = [for (final e in all) if (e.sets.any((st) => st.counts)) e];
    final exs = session?.course != null && work.isNotEmpty ? work : all;
    if (exs.isEmpty) return '';
    final id = createRoutine(name);
    for (final ex in exs) {
      final slot = addRoutineSlot(id, ex.id);
      if (slot.isEmpty) continue;
      ex.slot = slot;
      if (ex.linkedNext) toggleChain(id, slot);
      if (ex.jumpNext) toggleJump(id, slot);
      _planFromSession(id, slot, ex);
    }
    session!.routineId = id;
    persistNow();
    notifyListeners();
    return id;
  }

  String routineFromLogged(LoggedSession s, String name) {
    final all = s.course == null ? s.exercises : s.moves;
    final exs = [for (final e in all) if (exerciseById(e.id) != null) e];
    if (exs.isEmpty) return '';
    final id = createRoutine(name);
    for (final e in exs) {
      final slot = addRoutineSlot(id, e.id);
      if (slot.isEmpty || e.sets.isEmpty) continue;
      setPlannedSets(id, slot, [
        for (final st in e.sets)
          PlannedSet(
            reps: modeOf(e.id).isEmpty ? st.reps : null,
            weightKg: st.weight > 0 ? st.weight : null,
            kind: st.kind,
            sec: st.sec,
            km: st.km,
          ),
      ]);
    }
    persistNow();
    notifyListeners();
    return id;
  }

  void saveSessionIntoRoutine({Set<String> skip = const {}}) {
    final r = sessionRoutine;
    if (r == null) return;
    final layout = _routineLayout;
    final counts = _sessionSetChanges;
    final values = _sessionValueChanges;
    final before = [...r.exerciseIds], renamed = <String, String>{};
    for (final c in values) {
      if (skip.contains('${c.reps ? 'reps' : 'weight'}:${c.slot}')) continue;
      final l = layout.where((x) => x.keep && x.slot == c.slot).firstOrNull;
      if (l != null) _saveValues(r, c.slot, l.e, reps: c.reps);
    }
    final order = <String>[];
    for (var i = 0; i < layout.length; i++) {
      final l = layout[i];
      final slot = l.slot;
      if (l.keep) {
        order.add(slot!);
      } else if (slot != null) {
        if (skip.contains('swap:$slot')) {
          order.add(slot);
          continue;
        }
        final made = replaceRoutineExercise(r.id, slot, l.e.id, beside: true);
        if (made == null) continue;
        l.e.slot = renamed[slot] = made;
        order.add(made);
      } else {
        if (skip.contains('add:$i')) continue;
        final made = r.freeSlot(l.e.id);
        r.exerciseIds.add(made);
        _planFromSession(r.id, made, l.e);
        l.e.slot = made;
        order.add(made);
      }
    }
    for (var b = 0; b < before.length; b++) {
      final slot = before[b];
      if (order.contains(slot) || !skip.contains('remove:$slot')) continue;
      var at = 0;
      for (var p = b - 1; p >= 0; p--) {
        final i = order.indexOf(before[p]);
        if (i >= 0) {
          at = i + 1;
          break;
        }
      }
      order.insert(at, slot);
    }
    if (skip.contains('order')) {
      final spots = [for (var i = 0; i < order.length; i++) if (before.contains(order[i])) i];
      final original = [for (final i in spots) order[i]]..sort((a, b) => before.indexOf(a).compareTo(before.indexOf(b)));
      for (var k = 0; k < spots.length; k++) {
        order[spots[k]] = original[k];
      }
    }
    for (final slot in [...r.exerciseIds]) {
      if (!order.contains(slot)) r.dropSlot(slot);
    }
    r.exerciseIds
      ..clear()
      ..addAll(order);
    final was = [for (final slot in before) renamed[slot] ?? slot].where(order.contains).toList();
    for (var i = 0; i + 1 < order.length; i++) {
      final at = was.indexOf(order[i]);
      if (at >= 0 && at + 1 < was.length && was[at + 1] == order[i + 1]) continue;
      final e = layout.where((l) => l.e.routineSlot == order[i]).firstOrNull?.e;
      r.unchain(order[i]);
      if (e?.linkedNext ?? false) r.chained.add(order[i]);
      if (e?.jumpNext ?? false) r.jumped.add(order[i]);
    }
    for (final c in counts) {
      if (skip.contains('sets:${c.slot}')) continue;
      bumpRoutineSets(r.id, c.slot, c.to - c.from);
    }
    persistNow();
    notifyListeners();
  }

  List<SessionExercise> get sessionExtras => [
        for (final l in _routineLayout)
          if (!l.keep && l.slot == null && l.e.sets.any((st) => st.done)) l.e,
      ];

  bool addExtraToRoutine(String exId) {
    final r = sessionRoutine;
    final s = session;
    if (r == null || s == null) return false;
    final ex = sessionExtras.where((e) => e.id == exId).firstOrNull;
    if (ex == null) return false;
    final i = s.exercises.indexOf(ex);
    var at = 0;
    for (var j = i - 1; j >= 0; j--) {
      final k = r.exerciseIds.indexOf(s.exercises[j].routineSlot);
      if (k >= 0) {
        at = k + 1;
        break;
      }
    }
    final slot = r.freeSlot(exId);
    r.exerciseIds.insert(at.clamp(0, r.exerciseIds.length), slot);
    ex.slot = slot;
    final done = ex.sets.where((st) => st.done).toList();
    final timed = modeOf(exId).isNotEmpty;
    if (done.isNotEmpty) {
      setPlannedSets(r.id, slot, [
        for (final st in done)
          PlannedSet(
            reps: timed ? null : st.weakReps,
            weightKg: st.weight > 0 ? st.weight : null,
            kind: st.kind,
            sec: st.sec,
            km: st.km,
          ),
      ]);
    }
    persistNow();
    notifyListeners();
    return true;
  }

  double get summaryVolumeKg => (session?.summaryVolume ?? 0).toDouble();

  int summaryPrs = 0;
  List<(LoggedExercise, LoggedSet)> summaryRecords = const [];
  int? summaryVsLast;
  bool summaryFirstTime = false;

  void _computeSummaryHighlights(LoggedSession entry) {
    final earlier = [for (final s in sessions) if (!identical(s, entry) && !s.date.isAfter(entry.date)) s];
    final records = <(LoggedExercise, LoggedSet)>[];
    final carried = <String, _Best?>{};
    for (final e in entry.exercises) {
      _Best? best;
      if (carried.containsKey(e.id)) {
        best = carried[e.id];
      } else {
        for (final s in earlier) {
          for (final x in s.exercises) {
            if (x.id != e.id) continue;
            for (final st in x.workingSets) {
              best = _raise(e.id, st, best);
            }
          }
        }
      }
      LoggedSet? top;
      for (final st in e.workingSets) {
        if (_beats(e.id, st, best) && (top == null || _setScore(e.id, st) >= _setScore(e.id, top))) top = st;
        best = _raise(e.id, st, best);
      }
      carried[e.id] = best;
      if (top != null) records.add((e, top));
    }
    summaryRecords = records;
    summaryPrs = records.length;

    final ids = entry.exercises.map((e) => e.id).toSet();
    LoggedSession? previous;
    for (final s in earlier.reversed) {
      if (s.exercises.any((e) => ids.contains(e.id))) {
        previous = s;
        break;
      }
    }
    summaryFirstTime = previous == null;
    summaryVsLast = previous == null ? null : _vsLastPct(entry, previous);
  }

  int? _vsLastPct(LoggedSession now, LoggedSession before) {
    double measure(LoggedExercise e, double Function(LoggedSet) of) =>
        e.workingSets.fold(0.0, (sum, x) => sum + of(x));
    final measures = <double Function(LoggedSet)>[
      (x) => x.weight * x.reps,
      (x) => x.reps.toDouble(),
      (x) => (x.sec ?? 0).toDouble(),
      (x) => x.km ?? 0,
    ];
    final changes = <double>[];
    final seen = <String, int>{};
    for (final e in now.exercises) {
      final nth = seen[e.id] ?? 0;
      seen[e.id] = nth + 1;
      final old = before.exercises.where((x) => x.id == e.id).toList();
      if (old.isEmpty) continue;
      final pair = nth < old.length ? old[nth] : old.first;
      for (final of in measures) {
        final a = measure(e, of), b = measure(pair, of);
        if (a <= 0 || b <= 0) continue;
        changes.add((a - b) / b);
        break;
      }
    }
    if (changes.isEmpty) return null;
    return (changes.reduce((a, b) => a + b) / changes.length * 100).round();
  }

  ({Exercise from, Exercise to, int reps})? summaryLevelUp;
  int? _levelQuietBefore;

  static const _levelQuiet = Duration(days: 7);
  static const _levelLater = Duration(days: 21);

  bool _clearsLevel(List<LoggedSet> sets, int reps) => sets.where((s) => s.counts && s.reps >= reps).length >= 3;

  void _offerLevelUp(LoggedSession entry) {
    summaryLevelUp = null;
    _levelQuietBefore = null;
    if (!levelHints) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final done = {for (final e in entry.exercises) e.id};
    final routine = entry.routineId == null ? null : routineById(entry.routineId!);
    ({Exercise from, Exercise to, int reps})? best;
    var bestStep = -1;
    for (final e in entry.exercises) {
      final next = nextStepIn(routine, e.id);
      if (next == null || done.contains(next) || levelStay.contains(e.id) || isArchived(next)) continue;
      if ((levelSeen[e.id] ?? 0) > now || modeOf(e.id).isNotEmpty) continue;
      final from = exerciseById(e.id);
      final to = exerciseById(next);
      if (from == null || to == null) continue;
      final reps = kSlowReps.contains(e.id) || (kRepPace[e.id] ?? 0) > 4 ? 5 : 8;
      if (!_clearsLevel(e.sets, reps)) continue;
      LoggedExercise? before;
      for (final s in sessions.reversed) {
        if (identical(s, entry)) continue;
        for (final x in s.exercises) {
          if (x.id == e.id) before = x;
        }
        if (before != null) break;
      }
      if (before == null || !_clearsLevel(before.sets, reps)) continue;
      final step = stepIndexIn(routine, e.id);
      if (step > bestStep) {
        bestStep = step;
        best = (from: from, to: to, reps: reps);
      }
    }
    if (best == null) return;
    summaryLevelUp = best;
    _levelQuietBefore = levelSeen[best.from.id];
    levelSeen[best.from.id] = now + _levelQuiet.inMilliseconds;
    levelShown[best.from.id] = [entry.date.millisecondsSinceEpoch, _levelQuietBefore ?? 0];
  }

  bool get levelUpInRoutine {
    final l = summaryLevelUp;
    final r = sessionRoutine;
    return l != null && r != null && r.hasExercise(l.from.id) && !r.hasExercise(l.to.id);
  }

  String? levelUpSwap() {
    final l = summaryLevelUp;
    final r = sessionRoutine;
    if (l == null || r == null || !levelUpInRoutine) return null;
    for (final slot in r.slotsOf(l.from.id)) {
      replaceRoutineExercise(r.id, slot, l.to.id, beside: true);
    }
    summaryLevelUp = null;
    persistNow();
    notifyListeners();
    return routineTitle(r);
  }

  void levelUpLater() {
    final l = summaryLevelUp;
    if (l == null) return;
    levelSeen[l.from.id] = DateTime.now().add(_levelLater).millisecondsSinceEpoch;
    levelShown.remove(l.from.id);
    summaryLevelUp = null;
    persistNow();
    notifyListeners();
  }

  VoidCallback? levelUpStay() {
    final l = summaryLevelUp;
    if (l == null) return null;
    levelStay.add(l.from.id);
    summaryLevelUp = null;
    persistNow();
    notifyListeners();
    return () {
      levelStay.remove(l.from.id);
      summaryLevelUp = l;
      persistNow();
      notifyListeners();
    };
  }

  LoggedSession? _filed;
  (String, DateTime?)? _rotationBefore;
  bool _heartCarried = false;
  bool _filedAgain = false;

  LoggedSession? get filedSession => _filed;

  void _file(LoggedSession entry) => sessions
    ..add(entry)
    ..sort((a, b) => a.date.compareTo(b.date));

  void _dropCopy(LoggedSession was, {bool changed = false}) {
    String sets(LoggedSession s) => jsonEncode([for (final e in s.exercises) e.toJson()]);
    final there = [
      for (final s in sessions)
        if (s.date.isAtSameMomentAs(was.date) && s.routineId == was.routineId) s,
    ];
    final same = sets(was), ids = {for (final e in was.exercises) e.id};
    final copy = there.where((s) => s.durationSec == was.durationSec && sets(s) == same).firstOrNull ??
        (changed ? there.where((s) => s.exercises.any((e) => ids.contains(e.id))).firstOrNull : null);
    if (copy != null) sessions.remove(copy);
  }

  void _putBack(LoggedSession was) {
    _file(was);
    healthSave(was);
  }

  void _keepExtras(LoggedSession entry, LoggedSession? was, {required bool whole}) {
    _heartCarried = was?.liveHeart ?? false;
    if (was == null) return;
    entry
      ..route = was.route
      ..sleep = was.sleep
      ..energy = was.energy
      ..stars = was.stars
      ..strain = was.strain
      ..felt = was.felt
      ..next = was.next;
    if (whole || was.liveHeart) {
      entry
        ..hrAvg = was.hrAvg
        ..hrMax = was.hrMax;
    }
    if (whole) {
      entry
        ..kcal = was.kcal
        ..oxygen = was.oxygen
        ..split = was.split
        ..band = was.band;
    }
    for (final e in entry.exercises) {
      final old = was.exercises.where((x) => x.id == e.id).firstOrNull;
      if (old == null) continue;
      e
        ..incline = old.incline
        ..kcal = old.kcal
        ..heart = old.heart
        ..peak = old.peak
        ..oxygen = old.oxygen;
    }
  }

  void fileHeart(({int avg, int max}) heart, {Duration? heard}) {
    final s = _filed;
    if (s == null || (s.hrAvg != null && !_heartCarried)) return;
    if (heard != null && bandWorn && heard.inSeconds * 2 < s.durationSec) return;
    _heartCarried = false;
    s.hrAvg = heart.avg;
    s.hrMax = heart.max;
    _persist();
    notifyListeners();
  }

  void renameSession(LoggedSession s, String name) {
    final clean = name.trim().isEmpty ? null : name.trim();
    if (!sessions.contains(s) || clean == s.name) return;
    final own = !isWatchImport(s);
    s.name = clean;
    if (identical(s, _filed)) session?.name = clean;
    if (own) healthSave(s);
    persistNow();
    notifyListeners();
  }

  final Map<String, ({String exId, int vote})> _votes = {};

  List<({String muscle, String exId})> get tuneTargets {
    final r = sessionRoutine;
    final s = session;
    if (!muscleTune || r == null || s == null || _filed == null) return const [];
    final last = <String, String>{};
    final done = <String, int>{};
    for (final e in s.exercises) {
      final slot = _keptSlot(e);
      if (slot == null || modeOf(e.id).isNotEmpty || _drivesSets(slotExercise(slot))) continue;
      final n = e.sets.where((st) => st.done && st.counts).length;
      if (n == 0) continue;
      done[e.primary] = (done[e.primary] ?? 0) + n;
      last[e.primary] = slot;
    }
    final ranked = done.entries.where((e) => e.value >= 2).toList()..sort((a, b) => b.value.compareTo(a.value));
    return [for (final m in ranked.take(3)) (muscle: m.key, exId: _votes[m.key]?.exId ?? last[m.key]!)];
  }

  int? muscleVote(String muscle) => _votes[muscle]?.vote;

  void voteMuscle(String muscle, int? vote) {
    final r = sessionRoutine;
    if (r == null) return;
    final target = tuneTargets.where((m) => m.muscle == muscle).firstOrNull;
    if (target == null) return;
    final old = muscleVote(muscle) ?? 0;
    final next = vote?.clamp(-1, 1);
    final delta = (next ?? 0) - old;
    if (routineSets(r, target.exId) + delta < 1) return;
    if (delta != 0) bumpRoutineSets(r.id, target.exId, delta);
    if (next == null) {
      _votes.remove(muscle);
    } else {
      _votes[muscle] = (exId: target.exId, vote: next);
    }
    persistNow();
    notifyListeners();
  }

  void _undoVotes() {
    final r = sessionRoutine;
    if (r != null) {
      for (final v in _votes.values) {
        bumpRoutineSets(r.id, v.exId, -v.vote);
      }
    }
    _votes.clear();
  }

  void continueSession() {
    final s = session;
    if (s == null || !s.complete) return;
    _undoVotes();
    final level = summaryLevelUp;
    if (level != null) {
      final before = _levelQuietBefore;
      if (before == null) {
        levelSeen.remove(level.from.id);
      } else {
        levelSeen[level.from.id] = before;
      }
      levelShown.remove(level.from.id);
      summaryLevelUp = null;
    }
    final filed = _filed;
    if (filed != null) {
      s
        ..reopened = filed
        ..fromHistory = _filedAgain;
      sessions.remove(filed);
      if (!s.fromHistory) healthForget(filed);
      final back = _rotationBefore;
      if (back != null) {
        rotationNextId = back.$1;
        rotationRestDay = back.$2;
      }
    }
    _filed = null;
    _rotationBefore = null;
    _elapsedBefore = s.summaryDuration ?? _elapsedBefore;
    s
      ..complete = false
      ..ended = null
      ..summaryVolume = null
      ..summarySets = null
      ..summaryDuration = null;
    sessionPaused = false;
    _startTicking();
    persistNow();
    syncTrainReminder();
    notifyListeners();
  }

  void resumeLoggedSession(LoggedSession ls) {
    if (session != null && !session!.complete) return;
    if (session != null) saveAndExit();
    sessions.remove(ls);
    final s = WorkoutSession()
      ..reopened = ls
      ..fromHistory = true
      ..loggedAt = ls.date
      ..manual = ls.dayKey != todayDate()
      ..routineId = ls.routineId
      ..name = ls.name
      ..deload = ls.deload
      ..level = ls.level
      ..exercises = ls.exercises
          .map((e) => SessionExercise(
              e.id,
              e.name,
              e.primary,
              e.sets
                  .map((x) => SessionSet(x.sided ? x.left! : x.reps, x.weight, true,
                      kind: x.kind, rpe: x.rpe, sec: x.sec, km: x.km, note: x.note, repsR: x.right)
                    ..work = x.work
                    ..span = x.span)
                  .toList()))
          .toList();
    _restTimer?.cancel();
    _elapsedBefore = ls.durationSec;
    sessionPaused = false;
    session = s;
    _startTicking();
    _toSession();
    persistNow();
    notifyListeners();
  }

  static const forgotGap = 30 * 60;

  DateTime? get forgotEndAt {
    final s = session;
    final filed = _filed;
    if (s == null || !s.complete || s.manual || filed == null) return null;
    final at = s.lastDoneAt, mark = s.lastDoneElapsed;
    if (at == null || mark == null) return null;
    if ((s.summaryDuration ?? 0) - mark < forgotGap) return null;
    return at;
  }

  void endAtLastSet() {
    final s = session;
    final filed = _filed;
    final mark = s?.lastDoneElapsed;
    final at = forgotEndAt;
    if (s == null || filed == null || mark == null || at == null) return;
    s.summaryDuration = mark + 60;
    _moveEnd(filed, mark + 60, at.add(const Duration(minutes: 1)));
  }

  String get summaryDurationLabel => durationLabel(session?.summaryDuration ?? 0);

  void saveAndExit() {
    _holdTimer?.cancel();
    holdEndsAt = null;
    holdOverFrom = null;
    holdEx = -1;
    holdSet = -1;
    _advanceTimer?.cancel();
    _sessionTimer?.cancel();
    _restTimer?.cancel();
    RestAlarm.instance
      ..cancel()
      ..stopSound();
    VoiceCoach.stop();
    _runningSince = null;
    _elapsedBefore = 0;
    sessionPaused = false;
    session = null;
    _filed = null;
    _votes.clear();
    selectedMuscles.clear();
    _setPicks(const []);
    trainStep = 'select';
    logDay = null;
    if (route == 'session') _stepBack();
    syncTrainReminder();
    persistNow();
    notifyListeners();
  }

  void discardSession() {
    final s = session;
    if (s != null && !s.complete && s.fromHistory) {
      if (s.reopened case final was?) _putBack(was);
    }
    saveAndExit();
  }

  bool get isSessionActive => route == 'session' && session != null && !session!.complete;

  @override
  bool get midWorkout => session?.complete == false;

  bool get isWorkoutRunning {
    final s = session;
    return s != null && !s.complete && !s.manual && !sessionPaused;
  }
  bool get isSessionComplete => route == 'session' && session != null && session!.complete;
}
