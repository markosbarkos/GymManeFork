part of 'fit_state.dart';

mixin FeatsState on StatsState, StepsState, HealthState, NutritionState, WorkoutState, CoachState, CourseState {
  final Map<FeatLine, Set<String>> featDays = {for (final line in kFeatDayLines) line: {}};
  Set<String> _featsSeen = {};

  FeatLog _featLog(Iterable<LoggedSession> of, {int? step}) => FeatLog(
        of.where((s) => !FitCore.isStretching(s)),
        weightOn: _weightOn,
        weekOf: weekStartOf,
        off: (day) => dayOffOn(day) != null,
        today: todayDate(),
        courseStep: step ?? course?.best ?? 0,
        partOf: switch (course) { null => null, final c => (n) => math.max(c.parts, c.stepAt(n).part) },
      );

  FeatLog get feats => _remember('feats', () => _featLog(sessions),
      (todayDate(), identityHashCode(course), course?.best, course?.shifts.length, bodyweight.length, profile.weightKg,
          weekStartDay));

  int featHave(FeatLine line) => featDays[line]?.length ?? feats.have(line);

  int featNow(FeatLine line) => line == FeatLine.weeks ? feats.weekRun : featHave(line);

  double get featCourseShare {
    final c = course, part = feats.partsDone;
    final from = c?.partStart(part) ?? part * kPartSteps + 1, to = c?.partStart(part + 1) ?? from + kPartSteps;
    return ((feats.step - from) / (to - from)).clamp(0.0, 1.0);
  }

  int featNext(FeatLine line) => nextStage(line, featHave(line));

  bool featLineShown(FeatLine line) => switch (line) {
        FeatLine.course => course != null || feats.step > 0,
        _ => featHave(line) > 0,
      };

  Set<String> get featKeys => {
        ...feats.keys,
        for (final line in kFeatDayLines)
          if (lastStage(line, featHave(line)) case final stage when stage > 0) '${line.name}:$stage',
      };

  int get featCount =>
      feats.earned.length + FeatLine.values.fold(0, (n, line) => n + stagesPassed(line, featHave(line)));

  Set<String> get newFeats => featKeys.difference(_featsSeen);

  List<String> get featsJustNow {
    final now = filedSession;
    if (now == null) return const [];
    return _remember('featsJustNow', () {
      final before = _featLog(sessions.where((s) => !identical(s, now)), step: now.course == null ? null : 0).keys;
      return [for (final key in feats.keys) if (!before.contains(key)) key];
    }, identityHashCode(now));
  }

  bool get _liftsFit =>
      feats.lifted.isNotEmpty || gear.values.any((items) => items.contains('barbell'));

  List<Feat> get featsAhead => [
        for (final feat in Feat.values)
          if (!feats.earned.containsKey(feat) && (!kFeatLifts.containsKey(feat) || _liftsFit)) feat,
      ];

  Exercise featExercise(Feat feat) {
    final first = feat == Feat.workout && feats.earned.containsKey(feat)
        ? sessions.reduce((a, b) => a.date.isBefore(b.date) ? a : b).exercises.firstOrNull?.id
        : null;
    final id = first ?? kFeatMoves[feat]?.first ?? kFeatLifts[feat]?.first ?? '6YUfHPL';
    return exerciseById(id) ?? exerciseById('6YUfHPL')!;
  }

  double get featWeight => _weightOn(todayDate());

  void countFeatDays({bool all = false}) {
    var moved = false;
    void mark(FeatLine line, String day, bool on) {
      if (on ? featDays[line]!.add(day) : featDays[line]!.remove(day)) moved = true;
    }

    healthNights.forEach((day, night) => mark(FeatLine.nights, day, night.totalMinutes >= kFeatNight));
    stepsByDay.forEach((day, n) => mark(FeatLine.steps, day, n >= kFeatSteps));
    final today = todayDate();
    final fed = all ? {for (final e in foodLog) _dayKey(e.at)} : {today, shiftDays(today, -1)};
    for (final day in fed) {
      final goal = goalsFor(day).protein;
      mark(FeatLine.protein, _dayId(day), goal > 0 && totalOn(day).protein >= goal);
    }
    if (moved) _persist();
  }

  @override
  void rollNutritionDay() {
    super.rollNutritionDay();
    countFeatDays();
  }

  void seeFeats() {
    final now = featKeys;
    if (setEquals(now, _featsSeen)) return;
    _featsSeen = now;
    _persist();
    notifyListeners();
  }

  void loadFeats(Object? raw) {
    final j = raw is Map ? raw : null;
    for (final line in kFeatDayLines) {
      featDays[line]!
        ..clear()
        ..addAll([...?(j?[line.name] as List?)?.whereType<String>()]);
    }
    countFeatDays(all: j == null);
    _featsSeen = j == null ? featKeys : {...?(j['seen'] as List?)?.whereType<String>()};
  }

  Map<String, dynamic> featsJson() => {
        'seen': [..._featsSeen],
        for (final line in kFeatDayLines)
          if (featDays[line]!.isNotEmpty) line.name: [...featDays[line]!],
      };
}
