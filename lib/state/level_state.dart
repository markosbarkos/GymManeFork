part of 'fit_state.dart';

mixin LevelState on FitCore, ToolsState, LibraryState, SettingsState {
  bool guided = true;
  int level = kMediumLevel;
  bool bySets = true;
  final Map<String, int> cardioBase = {};
  final Map<String, bool> ownBySets = {};
  final Map<String, int> ownSets = {};
  final Map<String, int> ownReps = {};
  final Map<String, int> ownSeconds = {};
  final Map<String, double> nextKg = {};

  void setLevel(int to) {
    if (to == level || to < 0 || to > 2) return;
    level = to;
    _persist();
    notifyListeners();
  }

  void setBySets(bool on) {
    if (on == bySets && ownBySets.isEmpty) return;
    bySets = on;
    ownBySets.clear();
    _persist();
    notifyListeners();
  }

  static const _heavyGear = {'Barbell', 'Weighted'};

  bool countable(String id) => modeOf(id).isEmpty && !kUncounted.contains(id);

  bool canPickSets(String id) => countable(id) && !(takesWeight(id) && _heavyGear.contains(exerciseById(id)?.equipment));

  bool goesBySets(String id) => countable(id) && (!canPickSets(id) || (ownBySets[id] ?? bySets));

  void setGoesBySets(String id, bool on) {
    if (!canPickSets(id)) return;
    on == bySets ? ownBySets.remove(id) : ownBySets[id] = on;
    _persist();
    notifyListeners();
  }

  int setsOf(String id) => ownSets[id] ?? levelSets(moveKind(id), level);

  int secondsOf(String id) => ownSeconds[id] ?? levelTime(id);

  int repsOf(String id) => ownReps[id] ?? repsIn(id, levelTime(id));

  bool isHardMove(String id) =>
      moveKind(id) == MoveKind.reps && !takesWeight(id) && (ownHardness(id) ?? 0) >= kHardOwn;

  static const _hardStart = [4, 6, 8], _hardestStart = [3, 4, 6];

  int hardStart(String id) =>
      math.min(repsOf(id), (ownHardness(id)! >= kHardestOwn ? _hardestStart : _hardStart)[level]);

  void _setOwn(Map<String, int> own, String id, int to, int usual) {
    to == usual ? own.remove(id) : own[id] = to;
    _persist();
    notifyListeners();
  }

  void setOwnSets(String id, int to) => _setOwn(ownSets, id, to.clamp(1, 10), levelSets(moveKind(id), level));

  void setOwnReps(String id, int to) =>
      _setOwn(ownReps, id, to.clamp(1, 100), isHardMove(id) ? 0 : repsIn(id, levelTime(id)));

  void setOwnSeconds(String id, int to) => _setOwn(ownSeconds, id, to.clamp(5, 600), levelTime(id));

  MoveKind moveKind(String id) {
    final mode = modeOf(id);
    if (mode == 'cardio') return MoveKind.cardio;
    if (kFastMoves.contains(id)) return MoveKind.move;
    return mode == 'time' ? MoveKind.hold : MoveKind.reps;
  }

  double paceOf(String id) {
    if (kFastMoves.contains(id) || modeOf(id) == 'cardio') return 1.56;
    if (kSlowFlows.contains(id)) return 5;
    final hold = repHoldFor(id);
    if (hold > 0) return hold + 2;
    final own = kRepPace[id];
    if (own != null) return own;
    if (kSlowReps.contains(id)) return 6;
    return takesWeight(id) ? 4 : 3;
  }

  int repsIn(String id, int seconds) => math.max(1, (seconds / paceOf(id)).round());

  int setSeconds(String id, SessionSet st) =>
      (st.work ?? st.sec ?? ((st.aim ?? st.weakReps) * paceOf(id)).round()).clamp(1, 18000);

  static const _cardioStep = 600;

  int cardioSeconds(String id) =>
      ((cardioBase[id] ?? levelSeconds(MoveKind.cardio, '', kMediumLevel)) + (level - kMediumLevel) * _cardioStep)
          .clamp(300, 18000);

  void setCardioSeconds(String id, int seconds) {
    keepCardio(id, seconds.clamp(300, 18000));
    _persist();
    notifyListeners();
  }

  void keepCardio(String id, int seconds) => cardioBase[id] = seconds - (level - kMediumLevel) * _cardioStep;

  int levelTime(String id) {
    final kind = moveKind(id);
    if (kind == MoveKind.cardio) return cardioSeconds(id);
    return levelSeconds(kind, exerciseById(id)?.difficulty ?? '', level);
  }

  double firstWeight(String id) {
    final ex = exerciseById(id);
    if (ex == null || !takesWeight(id)) return 0;
    final kg = firstWeightKg(ex);
    if (stackFor(id) != null) return isAssisted(id) ? snapToStack(id, kg) : floorToStack(id, kg);
    if (!isLbFor(id)) return kg;
    final step = plateStepFor(id);
    return _round3(fromShownFor(id, math.max(step, (toShownFor(id, kg) / step).floor() * step)));
  }

  int autoRest(String id, [SessionSet? st]) {
    if (kStretchIds.contains(id)) return kBreakStretch;
    if (isCardio(id)) return kBreakLift;
    final ex = exerciseById(id), own = ownHardness(id), reps = ownReps[id];
    int inAge(double rest, int most) =>
        math.min(most, inFives(rest + (profile.age >= kCourseOld ? breakForOld(rest) : 0)));
    final seconds = st != null ? setSeconds(id, st) : (reps == null ? secondsOf(id) : reps * paceOf(id));
    final body = own == null ? 0.0 : bodyBreak(own, seconds);
    if (takesWeight(id)) {
      if (ex == null) return kBreakLift;
      final times = _timesFirstKg(ex, st);
      if (isBigLift(ex) && times >= kHeavyTimes && st!.weakReps <= kHeavyReps) return kBreakHeaviest;
      final usual = math.max(liftBreak(ex, times: times), body);
      return inAge(usual, math.max(kBreakLift, inFives(usual)));
    }
    final most = moveKind(id) == MoveKind.reps ? 45 : 30;
    if (own == null) return most;
    return inAge(body, own >= kHardOwn ? kBreakHard : most);
  }

  double _timesFirstKg(Exercise e, SessionSet? st) {
    final first = firstWeightKg(e);
    return st == null || first <= 0 || isAssisted(e.id) ? 1 : math.max(1, st.weight / first);
  }

  int restFor(String id) => exerciseRest[id] ?? (isCardio(id) ? 0 : (restSeconds > 0 ? restSeconds : autoRest(id)));
}
