part of 'fit_state.dart';

mixin GuideState on FitCore, ToolsState, SettingsState, LibraryState, PlacesState, StatsState, MomentsState, RoutinesState, LevelState, WorkoutState {
  static const _asleepMs = 10000;
  static const _awayMs = 600000;
  static const _againMs = 2000;
  static const _apart = Duration(hours: 1);

  Timer? _guideTimer;
  int _guideShown = -1;

  GuideClock? get guide => session?.guide;

  bool get guiding => guided && session?.complete == false && session?.manual == false;

  SessionSet? get guideSet {
    final g = guide, ex = currentExercise;
    return g == null || ex == null || g.set >= ex.sets.length ? null : ex.sets[g.set];
  }

  int sidesOf(SessionExercise e, [String? routineId]) =>
      eachSideIn(e, routineId) || sidedRepsIn(e, routineId) ? 2 : 1;

  int get turnSeconds => sideRestSeconds > 0 ? sideRestSeconds : kReadySeconds;

  bool get guideOver => guide?.phase == Phase.work && guide!.rawLeftMs <= 0 && _keepsOn(guide!);

  int get guideExtra => guideOver ? -guide!.rawLeftMs ~/ 1000 : 0;

  bool _keepsOn(GuideClock g) {
    final ex = currentExercise;
    return ex != null && g.phase == Phase.work && !g.counted && sidesOf(ex) == 1 && keepsCounting(ex.id);
  }

  bool get guideCounts => session?.exercises.any((e) => goesBySets(e.id)) ?? false;

  bool get guideByHand {
    final g = guide, ex = currentExercise;
    if (g == null || ex == null) return false;
    return switch (g.phase) {
      Phase.learn => true,
      Phase.work => g.counted,
      _ => guideCounts && (bySets || goesBySets(ex.id)),
    };
  }

  List<double> get guideSetBars {
    final s = session;
    if (s == null) return const [];
    double done(SessionExercise e) => e.sets.isEmpty ? 0 : e.sets.where((st) => !st.open).length / e.sets.length;
    if (s.exercises.length != 1) return [for (final e in s.exercises) done(e)];
    return [for (final st in s.exercises.first.sets) st.open ? 0 : 1];
  }

  int againSeconds(int rest) => rest < kBreakChange ? kReadySeconds : kAgainSeconds;

  int? restAfter(SessionExercise e, SessionSet st) => st.rest;

  int restToNext(int rest, SessionExercise from, SessionExercise to) => rest;

  int? _ownBreak(SessionExercise e, String? routineId) =>
      routineRest(routineId, e.routineSlot) ?? exerciseRest[e.id] ?? (restSeconds > 0 ? restSeconds : null);

  int _autoBreak(SessionExercise e, int set, SessionSet? next, {required bool alone}) {
    final st = e.sets[set];
    var usual = autoRest(e.id, st);
    if (!st.counts) return math.min(usual, _warmBreak(next));
    for (var i = set; alone && i > 0 && e.sets[i].kind == SetKind.drop; i--) {
      if (!e.sets[i - 1].passed) usual = math.max(usual, autoRest(e.id, e.sets[i - 1]));
    }
    return usual;
  }

  int _warmBreak(SessionSet? next) => next == null || next.counts ? kBreakWarmLast : kBreakWarm;

  int _roundBreak(List<SessionExercise> exs, SetSpot done, String? routineId, {SetSpot? next}) {
    final own = _ownBreak(exs[done.ex], routineId), last = exs[done.ex].sets.elementAtOrNull(done.set);
    if (own != null) return last == null || last.counts ? own : math.min(own, _warmBreak(next == null ? null : exs[next.ex].sets[next.set]));
    final chain = chainIn(exs, done.ex), to = next == null ? null : exs[next.ex];
    final after = to == null || chain.contains(next!.ex) ? null : exerciseById(to.id);
    var most = 0;
    for (var i = done.ex; i >= chain.first; i--) {
      if (i < done.ex && exs[i].jumpNext) break;
      final e = exs[i], st = e.sets.elementAtOrNull(done.set), ex = exerciseById(e.id);
      if (st == null || i < done.ex && st.passed) continue;
      final set = st.rest ?? _ownBreak(e, routineId),
          rest = set ?? _autoBreak(e, done.set, to?.sets[next!.set], alone: chain.length == 1);
      most = math.max(
          most,
          set != null || ex == null || after == null
              ? rest
              : changeBreak(rest, ex, after, lifts: takesWeight(e.id), old: profile.age >= kCourseOld));
    }
    return most;
  }

  int usualBreak(String id) => !guided
      ? restFor(id)
      : exerciseRest[id] ?? (restSeconds > 0 ? restSeconds : autoRest(id, openingSets(id).firstOrNull));

  List<String> roundOf(Routine r, String slot) {
    final ids = r.exerciseIds, at = ids.indexOf(slot);
    if (!guided || at < 0) return [slot];
    bool goesOn(int i) => i >= 0 && chainsToNext(r, ids[i]) && !jumpsToNext(r, ids[i]);
    var from = at, to = at;
    while (goesOn(from - 1)) {
      from--;
    }
    while (goesOn(to)) {
      to++;
    }
    return ids.sublist(from, to + 1);
  }

  int breakIn(Routine r, String slot) {
    final exs = guided ? routinePlan(r).exercises : const <SessionExercise>[];
    final ex = exs.indexWhere((e) => e.routineSlot == slot);
    if (ex < 0 || !exs[ex].sets.any((st) => st.counts)) {
      return routineRest(r.id, slot) ?? usualBreak(slotExercise(slot));
    }
    final gone = <SetSpot>{};
    var at = firstSpot(exs, 0, (_, _) => true)!, met = false;
    while (true) {
      gone.add(at);
      met = met || at.ex == ex && exs[ex].sets[at.set].counts;
      final next = nextSpot(exs, at.ex, (i, j) => !gone.contains((ex: i, set: j)));
      if (next == null) return _roundBreak(exs, at, r.id);
      if (met && !_sameRound(exs, at, next)) return _restBetween(exs, at, next, course: false, routineId: r.id);
      at = next;
    }
  }

  static const _joined = {SetKind.drop, SetKind.restPause, SetKind.cluster};

  bool _sameRound(List<SessionExercise> exs, SetSpot done, SetSpot next) => next.ex == done.ex
      ? _joined.contains(exs[next.ex].sets[next.set].kind)
      : next.ex > done.ex && !exs[done.ex].jumpNext && chainIn(exs, done.ex).contains(next.ex);

  int _restBetween(List<SessionExercise> exs, SetSpot done, SetSpot next, {required bool course, String? routineId}) {
    final e = exs[done.ex], to = exs[next.ex].sets[next.set];
    final chain = chainIn(exs, done.ex);
    final linked = chain.length > 1 && chain.contains(next.ex);
    if (linked && next.ex > done.ex && !e.jumpNext) return 0;
    final own = restAfter(e, e.sets[done.set]);
    if (own != null) {
      return course && next.ex != done.ex && e.sets[done.set].counts ? restToNext(own, e, exs[next.ex]) : own;
    }
    if (next.ex == done.ex) {
      if (to.kind == SetKind.drop) return 0;
      if (to.kind == SetKind.restPause || to.kind == SetKind.cluster) return miniRestSeconds;
    } else if (!linked && changeRestSeconds > 0) {
      return changeRestSeconds;
    }
    return _roundBreak(exs, done, routineId ?? session?.routineId, next: next);
  }

  bool newMove(SessionExercise e) => false;

  List<({int own, int seconds})> _ahead(List<SessionExercise> exs, SetSpot? at, OpenSet open,
      {bool course = false, String? routineId}) {
    final out = <({int own, int seconds})>[];
    final gone = <SetSpot>{};
    while (at != null) {
      final spot = at;
      final e = exs[spot.ex];
      final sides = sidesOf(e, routineId);
      final work = setSeconds(e.id, e.sets[spot.set]);
      final learn = course && gone.isEmpty && newMove(e) ? kLearnSeconds : 0;
      final turn = course || sideRestSeconds > 0 || !goesBySets(e.id) ? turnSeconds : 0;
      out.add((own: spot.ex, seconds: learn + work * sides + turn * (sides - 1)));
      gone.add(spot);
      at = nextSpot(exs, spot.ex, (i, j) => open(i, j) && !gone.contains((ex: i, set: j)));
      if (at == null) break;
      final to = at.ex, rest = _restBetween(exs, spot, at, course: course, routineId: routineId);
      if (course && newMove(exs[to]) && !gone.any((x) => x.ex == to)) {
        out.add((own: spot.ex, seconds: math.max(kLearnSeconds, rest)));
        continue;
      }
      final asks = course && to != spot.ex && rest > kReadySeconds;
      final least = course || !goesBySets(exs[to].id) ? kReadySeconds : 0;
      out.add((own: spot.ex, seconds: rest > kReadySeconds ? rest + (asks ? againSeconds(rest) : 0) : least));
    }
    return out;
  }

  int secondsFor(List<SessionExercise> exs, {bool course = false, String? routineId}) =>
      _ahead(exs, firstSpot(exs, 0, (_, _) => true), (_, _) => true, course: course, routineId: routineId)
          .fold(course && exs.isNotEmpty && newMove(exs.first) ? 0 : kReadySeconds, (a, p) => a + p.seconds);

  int get minutesLeft => _minutes(guideProgress.left);

  static int _minutes(int seconds) => math.max(1, (seconds / 60).round());

  ({int left, List<double> bars}) get guideProgress {
    final s = session, g = guide;
    if (s == null || s.exercises.isEmpty) return (left: 0, bars: const []);
    final exs = s.exercises;
    final whole = List.filled(exs.length, 0), ahead = List.filled(exs.length, 0);
    final course = s.course != null;
    for (final p in _ahead(exs, firstSpot(exs, 0, (_, _) => true), (_, _) => true, course: course)) {
      whole[p.own] += p.seconds;
    }
    if (g != null) {
      final at = (ex: s.currentIndex, set: g.set);
      final e = exs[at.ex];
      final work = setSeconds(e.id, e.sets[at.set]);
      final rest = _ahead(exs, at, (i, j) => exs[i].sets[j].open, course: course);
      var now = rest.isEmpty ? 0 : rest.first.seconds;
      final met = g.phase == Phase.learn || g.phase == Phase.work || g.phase == Phase.turn;
      if (course && met && newMove(e)) now -= kLearnSeconds;
      if (g.phase == Phase.rest && asksReady(g)) now += againSeconds(g.seconds);
      if (g.phase == Phase.turn || g.side > 0) now = work;
      if (g.phase == Phase.work) now -= math.min(work, g.goneMs ~/ 1000);
      if (g.phase == Phase.turn) now += g.left;
      ahead[at.ex] += math.max(0, now);
      for (final p in rest.skip(1)) {
        ahead[p.own] += p.seconds;
      }
      if (g.phase != Phase.work && g.phase != Phase.turn) {
        final own = g.own >= 0 && g.own < exs.length ? g.own : at.ex;
        ahead[own] += g.left;
      }
    }
    return (
      left: ahead.fold(0, (a, b) => a + b),
      bars: [
        for (var i = 0; i < exs.length; i++)
          whole[i] == 0 ? 0 : (1 - ahead[i] / whole[i]).clamp(0.0, 1.0).toDouble(),
      ],
    );
  }

  @override
  void startGuide({bool run = true}) {
    final s = session;
    if (s == null || !guiding) return;
    for (final e in s.exercises) {
      _aimSets(e.id, e.sets);
    }
    final at = firstSpot(s.exercises, s.currentIndex, (i, j) => s.exercises[i].sets[j].open);
    if (at == null) {
      s.guide = null;
      return;
    }
    _arriveAt(at, run: run);
  }

  bool learnsFirst(SetSpot at) => false;

  bool asksReady(GuideClock g) => false;

  void restStarted(int ex) {}

  void restCut(GuideClock g) {}

  void restOver(GuideClock g) {}

  void setOver(SessionExercise e, SessionSet st) {}

  bool _breaks(GuideClock g) => g.phase == Phase.rest || g.phase == Phase.learn && g.own >= 0;

  void exerciseOver(int ex) {}

  void _arriveAt(SetSpot at, {bool run = true, int own = -1}) {
    session!.currentIndex = at.ex;
    if (learnsFirst(at)) {
      _enter(GuideClock(Phase.learn, kLearnSeconds, set: at.set, own: own), run: run, opening: true);
    } else if (goesBySets(session!.exercises[at.ex].id)) {
      _startWork(at.set, 0, run: run, opening: true);
    } else {
      _enter(GuideClock(Phase.ready, kReadySeconds, set: at.set, own: own), run: run);
    }
  }

  void _enter(GuideClock g, {bool run = true, bool opening = false, bool later = false}) {
    final s = session!;
    s.guide = g;
    _guideShown = g.left;
    if (run && !sessionPaused) {
      g.start();
      _watchGuide();
    }
    if (!later || WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) _persist();
    clock.value++;
    notifyListeners();
    _tell(g, opening: opening);
  }

  void _watchGuide() {
    _guideTimer?.cancel();
    if (guide?.counted ?? true) return;
    if (!guide!.running || !guiding) return;
    final raw = guide!.rawLeftMs;
    _guideTimer = Timer(Duration(milliseconds: raw > 0 ? (raw - 1) % 1000 + 1 : 1000 - -raw % 1000), () {
      try {
        guideTick();
      } finally {
        _watchGuide();
      }
    });
  }

  @override
  void secondPassed() {
    if (!(_guideTimer?.isActive ?? false)) super.secondPassed();
  }

  void _tell(GuideClock g, {bool opening = false}) {
    if (!voiceCoach || sessionPaused) return;
    final next = voiceNext();
    final line = switch (g.phase) {
      Phase.ready => next,
      _ when _breaks(g) => next == null ? null : '${t.voiceRest(voiceDuration(g.seconds))} $next',
      Phase.turn => t.switchSides,
      Phase.learn => next,
      Phase.again => t.readyAsk,
      Phase.work when g.counted && g.side > 0 => t.switchSides,
      _ => opening ? next : t.voiceGo,
    };
    if (line != null) VoiceCoach.say(line, voiceLocale);
  }

  @override
  String? voiceNext() {
    final ex = currentExercise, st = guideSet;
    if (!guiding || ex == null || st == null) return super.voiceNext();
    final aim = st.aim;
    final time = aim != null && goesBySets(ex.id) ? t.voiceReps(aim) : voiceDuration(setSeconds(ex.id, st));
    return t.voiceNext(ex.name, takesWeight(ex.id) && st.weight > 0 ? '$time, ${weightLabelFor(ex.id, st.weight)}' : time);
  }

  void guideTick() {
    final g = guide;
    if (g == null || !g.running || g.counted || !guiding) {
      _guideTimer?.cancel();
      return;
    }
    final raw = g.rawLeftMs;
    if (raw > g.seconds * 1000) {
      _clockWentBack(g, raw);
      return;
    }
    if (raw <= 0 && _keepsOn(g)) {
      final extra = -raw ~/ 1000;
      if (_guideShown == -extra) return;
      if (_guideShown > 0) _cue();
      _guideShown = -extra;
      clock.value++;
      return;
    }
    if (raw <= 0) {
      _guideOn(asleepMs: -raw);
      return;
    }
    if (g.left == _guideShown) return;
    _guideShown = g.left;
    if (g.left <= 3) {
      Beeper.instance.tick(sound: alarmStyle != 'vibrate');
      if (voiceCoach && g.phase != Phase.work) VoiceCoach.say('${g.left}', voiceLocale);
    }
    clock.value++;
  }

  void _cue({bool rested = false}) {
    if (rested && alarmSound != null) {
      RestAlarm.instance.fireNow();
      return;
    }
    Beeper.instance.go(sound: alarmStyle != 'vibrate');
    RestAlarm.instance.nudge();
  }

  void _guideOn({int asleepMs = 0}) {
    final g = guide!;
    final slept = asleepMs > (goesBySets(currentExercise!.id) ? _awayMs : _asleepMs);
    if (slept) _dropSleep(asleepMs);
    if (!slept) _cue(rested: _breaks(g));
    if (g.phase == Phase.work) {
      _closeSide(whole: true);
    } else {
      if (g.phase == Phase.rest) restDoneTick++;
      _moveOn(g);
    }
    if (slept && guiding && !sessionPaused) toggleSessionPause();
  }

  void _moveOn(GuideClock g, {bool ready = false}) {
    final at = (ex: session!.currentIndex, set: g.set);
    if (g.phase == Phase.rest) restOver(g);
    if (!ready && g.phase == Phase.rest && asksReady(g)) {
      _enter(GuideClock(Phase.again, againSeconds(g.seconds), set: g.set, own: g.own), later: true);
    } else if ((g.phase == Phase.rest || g.phase == Phase.again) && learnsFirst(at)) {
      _enter(GuideClock(Phase.learn, kLearnSeconds, set: g.set, own: g.own), later: true);
    } else {
      _startWork(g.set, g.phase == Phase.turn ? 1 : 0, later: true);
    }
  }

  void _clockWentBack(GuideClock g, int raw) {
    final left = _guideShown.clamp(1, g.seconds);
    _dropSleep(left * 1000 - raw);
    g.again(left);
    notifyListeners();
  }

  void _dropSleep(int ms) {
    final since = _runningSince;
    if (since != null) _runningSince = since.add(Duration(milliseconds: ms));
  }

  void _startWork(int set, int side, {bool run = true, bool opening = false, bool later = false}) {
    final ex = currentExercise!, st = ex.sets[set];
    final counted = goesBySets(ex.id);
    if (counted) st.aim ??= st.weakReps;
    _enter(
        GuideClock(Phase.work, setSeconds(ex.id, st), set: set, side: side, reps: counted ? st.aim : null),
        run: run,
        opening: opening,
        later: later);
  }

  void _clockSet(SessionSet st, GuideClock g, {bool whole = false}) {
    final ends = g.endsAt, now = guideNow(), before = g.side > 0 ? st.span : null;
    final gone = Duration(milliseconds: g.goneMs), last = before?.to ?? session!.lastDoneAt;
    final to = !g.running && last != null && now.difference(last) > _apart
        ? last.add(gone)
        : (whole && !g.counted && ends != null && ends.isBefore(now) ? ends : now);
    final from = to.subtract(gone);
    st.span = (from: before != null && from.difference(before.to) < _apart ? before.from : from, to: to);
  }

  void _closeSide({required bool whole, int? did}) {
    final s = session!, g = guide!, ex = currentExercise!, st = ex.sets[g.set];
    _clockSet(st, g, whole: whole);
    final sides = sidesOf(ex);
    final ran = whole ? g.seconds : g.goneMs ~/ 1000 + guideExtra;
    final timed = modeOf(ex.id).isNotEmpty;
    final reps = g.counted
        ? did ?? g.reps!
        : whole
            ? repsIn(ex.id, g.seconds)
            : (ran / paceOf(ex.id)).floor();
    final real = g.counted ? reps > 0 : whole || _counts(ex, ran);
    if (timed) {
      if (real) st.sec = g.side > 0 ? math.min(st.sec ?? ran, ran) : ran;
    } else if (sides > 1) {
      g.side > 0 ? st.repsR = reps : st.reps = reps;
      if (g.side == 0) st.repsR = 0;
    } else {
      st.reps = reps;
    }
    if (g.side + 1 < sides && real) {
      if (g.counted && sideRestSeconds <= 0) {
        _startWork(g.set, g.side + 1);
      } else {
        _enter(GuideClock(Phase.turn, turnSeconds, set: g.set, side: g.side + 1));
      }
      return;
    }
    final spot = (ex: s.currentIndex, set: g.set);
    if (real || (g.side > 0 && (timed || st.reps > 0))) {
      st
        ..done = true
        ..passed = false;
      s
        ..lastDoneAt = DateTime.now()
        ..lastDoneElapsed = sessionElapsed;
      setOver(ex, st);
    } else {
      _refill(ex, st);
      st.passed = true;
    }
    s.trail.add(spot);
    if (!ex.sets.any((x) => x.open)) exerciseOver(spot.ex);
    final next = nextSpot(s.exercises, spot.ex, (i, j) => s.exercises[i].sets[j].open);
    if (next == null) {
      guideEnd();
      return;
    }
    final rest = g.counted && !real ? 0 : _restBetween(s.exercises, spot, next, course: s.course != null);
    if (rest <= kReadySeconds) {
      _arriveAt(next, own: spot.ex);
      return;
    }
    s.currentIndex = next.ex;
    if (learnsFirst(next)) {
      _enter(GuideClock(Phase.learn, math.max(kLearnSeconds, rest), set: next.set, own: spot.ex));
      return;
    }
    restStarted(spot.ex);
    _enter(GuideClock(Phase.rest, rest, set: next.set, own: spot.ex));
  }

  void _refill(SessionExercise ex, SessionSet st) {
    final work = setSeconds(ex.id, st);
    if (modeOf(ex.id).isNotEmpty) {
      st.sec = work;
    } else {
      st.reps = st.work == null ? st.aim ?? st.reps : repsIn(ex.id, work);
      if (st.repsR != null) st.repsR = st.reps;
    }
  }

  void guideFewer(int did) {
    final g = guide;
    if (g == null || !guiding || !g.counted) return;
    _closeSide(whole: true, did: math.max(0, did));
    if (guiding && sessionPaused) toggleSessionPause();
  }

  void guidePass() {
    final s = session, g = guide;
    if (s == null || g == null || !guiding) return;
    if (g.phase == Phase.work) {
      _closeSide(whole: false, did: 0);
    } else {
      final at = (ex: s.currentIndex, set: g.set);
      s.exercises[at.ex].sets[at.set].passed = true;
      s.trail.add(at);
      final next = nextSpot(s.exercises, at.ex, (i, j) => s.exercises[i].sets[j].open);
      if (next == null) {
        guideEnd();
        return;
      }
      _arriveAt(next, own: at.ex);
    }
    if (guiding && sessionPaused) toggleSessionPause();
  }

  void guideSkip() {
    final g = guide, ex = currentExercise;
    if (g == null || ex == null || !guiding) return;
    if (g.phase == Phase.rest) restCut(g);
    if (g.phase == Phase.work) {
      _closeSide(whole: g.counted);
    } else if (g.phase == Phase.learn || g.phase == Phase.again || goesBySets(ex.id)) {
      _moveOn(g, ready: true);
    } else if (g.leftMs > kLeadMs + 200) {
      g.lead();
      _guideShown = g.left;
      clock.value++;
      notifyListeners();
    } else {
      _moveOn(g, ready: true);
    }
    if (guiding && sessionPaused) toggleSessionPause();
  }

  void guideWait(int seconds) {
    final g = guide;
    if (g == null || !guiding || g.phase != Phase.again) return;
    _enter(GuideClock(Phase.rest, seconds, set: g.set, own: g.own));
    if (sessionPaused) toggleSessionPause();
  }

  void guideBack() {
    final s = session, g = guide;
    if (s == null || g == null || !guiding) return;
    if (g.phase == Phase.work && !g.counted && g.goneMs > _againMs) {
      _startWork(g.set, g.side);
    } else if (g.side > 0) {
      _refill(s.exercises[s.currentIndex], s.exercises[s.currentIndex].sets[g.set]);
      _startWork(g.set, 0);
    } else {
      final at = _backSpot(s);
      if (at == null) {
        _arriveAt((ex: s.currentIndex, set: g.set));
      } else {
        final st = s.exercises[at.ex].sets[at.set]
          ..done = false
          ..passed = false;
        _refill(s.exercises[at.ex], st);
        s.currentIndex = at.ex;
        _startWork(at.set, 0);
      }
    }
    if (sessionPaused) toggleSessionPause();
  }

  SetSpot? _backSpot(WorkoutSession s) {
    while (s.trail.isNotEmpty) {
      final at = s.trail.removeLast();
      if (at.ex >= s.exercises.length) continue;
      final sets = s.exercises[at.ex].sets;
      if (at.set < sets.length && !sets[at.set].open) return at;
    }
    return null;
  }

  void _slideTrail(WorkoutSession s, int at, [int by = 1]) =>
      s.trail = [for (final p in s.trail) p.ex >= at ? (ex: p.ex + by, set: p.set) : p];

  void guideJump(int ex) {
    final s = session;
    if (s == null || !guiding || ex < 0 || ex >= s.exercises.length) return;
    final e = s.exercises[ex];
    if (!e.sets.any((st) => st.open)) {
      final passed = e.sets.where((st) => st.passed).toList();
      for (final st in passed) {
        st.passed = false;
      }
      if (passed.isEmpty && e.sets.isNotEmpty) {
        final again = e.sets.last.copy();
        _refill(e, again);
        e.sets.add(again);
      }
    }
    final at = e.sets.indexWhere((st) => st.open);
    if (at < 0) return;
    _aimSets(e.id, e.sets);
    _arriveAt((ex: ex, set: at));
    if (sessionPaused) toggleSessionPause();
  }

  void guideEnd() => guideDidWork ? finishSession() : discardSession();

  bool get guideDidWork {
    final s = session, g = guide, ex = currentExercise;
    if (s == null) return false;
    if (s.exercises.any((e) => e.sets.any((st) => st.done && (st.counts || s.course == null)))) return true;
    if (g == null || ex == null || s.course != null && !ex.sets[g.set].counts) return false;
    return g.side > 0 || (g.phase == Phase.work && !g.counted && _counts(ex, g.goneMs ~/ 1000));
  }

  void endGuide(EndWhy why) {
    session?.ended = why;
    guideEnd();
    if (why == EndWhy.sick && isSessionComplete) saveAndExit();
  }

  bool _counts(SessionExercise ex, int ran) =>
      modeOf(ex.id).isNotEmpty ? ran >= 3 : (ran / paceOf(ex.id)).floor() > 0;

  Exercise? get guideSwapTo {
    final s = session, ex = currentExercise;
    if (s == null || ex == null || !guiding) return null;
    return turnOver(ex.id, from: ex.swappedFrom, first: sessionAltsFor(s.currentIndex), taken: inSession);
  }

  void guideSwap() {
    final s = session, to = guideSwapTo;
    if (s == null || to == null) return;
    final many = s.exercises.length;
    swapSessionExercise(s.currentIndex, to.id);
    if (s.exercises.length > many) _slideTrail(s, s.currentIndex);
    guideJump(s.currentIndex);
  }

  void guideWeigh(int dir) {
    final s = session, g = guide, st = guideSet;
    if (s == null || g == null || st == null) return;
    final id = s.exercises[s.currentIndex].id;
    if (!isCardio(id)) {
      bumpSessionWeight(s.currentIndex, g.set, dir);
      return;
    }
    final was = setSeconds(id, st);
    var to = ((was / 300).round() + dir) * 300;
    if (g.phase == Phase.work) to = math.max(to, (g.goneMs ~/ 300000 + 1) * 300);
    to = to.clamp(300, 18000);
    if (to == was) return;
    st
      ..work = to
      ..sec = to;
    if (g.phase == Phase.work) g.stretch(to - g.seconds);
    keepCardio(id, to);
    _persist();
    clock.value++;
    notifyListeners();
  }

  @override
  void toggleSessionPause() {
    final g = guide;
    if (g == null || !guiding) {
      super.toggleSessionPause();
      return;
    }
    if (sessionPaused) {
      g.start();
      _watchGuide();
    } else {
      g.stop();
      _guideTimer?.cancel();
    }
    super.toggleSessionPause();
  }

  @override
  void parkSession() {
    if (guiding && !sessionPaused && route == 'session') toggleSessionPause();
    super.parkSession();
  }

  @override
  void resumeSession() {
    super.resumeSession();
    if (guiding && sessionPaused) toggleSessionPause();
  }

  @override
  void addExercisesToSession(List<String> ids) {
    if (ids.isEmpty) return;
    final many = session?.exercises.length ?? 0, first = _firstNew(ids);
    super.addExercisesToSession(ids);
    final s = session;
    if (s == null || !guiding) return;
    final at = s.exercises.indexWhere((e) => e.id == first);
    if (at < 0) return;
    if (s.exercises.length > many) _slideTrail(s, at, s.exercises.length - many);
    guideJump(at);
  }

  @override
  void finishSession() {
    _guideTimer?.cancel();
    final g = guide;
    if (guiding && g != null && (g.phase == Phase.work || g.phase == Phase.turn)) _bankRunning(g);
    session?.guide = null;
    super.finishSession();
  }

  void _bankRunning(GuideClock g) {
    final ex = currentExercise!, st = ex.sets[g.set];
    if (st.done) return;
    if (g.phase == Phase.turn) {
      st.done = true;
      return;
    }
    _clockSet(st, g);
    if (g.counted) {
      if (g.side > 0) {
        st
          ..repsR = 0
          ..done = true;
      }
      return;
    }
    final ran = g.goneMs ~/ 1000 + guideExtra;
    if (modeOf(ex.id).isNotEmpty) {
      if (g.side > 0) {
        st.done = true;
      } else if (ran >= 3) {
        st
          ..sec = ran
          ..done = true;
      }
      return;
    }
    final reps = (ran / paceOf(ex.id)).floor();
    if (g.side > 0) {
      st
        ..repsR = reps
        ..done = true;
    } else if (reps > 0) {
      st
        ..reps = reps
        ..done = true;
      if (st.repsR != null) st.repsR = 0;
    }
  }

  @override
  void continueSession() {
    super.continueSession();
    startGuide();
  }

  @override
  void skipDeload() {
    super.skipDeload();
    if (guiding) startGuide();
  }

  @override
  void saveAndExit() {
    _guideTimer?.cancel();
    super.saveAndExit();
  }

  void syncGuide() {
    if (guide?.running ?? false) {
      guideTick();
      if (guide?.running ?? false) _watchGuide();
    }
  }
}
