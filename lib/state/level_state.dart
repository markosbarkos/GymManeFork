part of 'fit_state.dart';

mixin LevelState on FitCore, ToolsState, LibraryState, SettingsState {
  bool guided = true;
  int level = kMediumLevel;
  final Map<String, int> cardioBase = {};

  void setLevel(int to) {
    if (to == level || to < 0 || to > 2) return;
    level = to;
    _persist();
    notifyListeners();
  }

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
      (st.work ?? st.sec ?? (st.weakReps * paceOf(id)).round()).clamp(1, 18000);

  static const _cardioStep = 600;

  int cardioSeconds(String id) =>
      ((cardioBase[id] ?? levelSeconds(MoveKind.cardio, '', kMediumLevel)) + (level - kMediumLevel) * _cardioStep)
          .clamp(300, 18000);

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

  int autoRest(String id) {
    if (kStretchIds.contains(id)) return 10;
    if (takesWeight(id) || isCardio(id)) return 60;
    return moveKind(id) == MoveKind.reps ? 45 : 30;
  }

  int restFor(String id) => exerciseRest[id] ?? (isCardio(id) ? 0 : (restSeconds > 0 ? restSeconds : autoRest(id)));
}
