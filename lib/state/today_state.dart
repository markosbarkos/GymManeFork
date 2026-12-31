part of 'fit_state.dart';

enum TodayKind { parked, plan, free, rest, done, course, ask, wait, sick, easy }

class Today {
  const Today(this.kind, {required this.title, this.line, this.exercise, this.plan, this.routine, this.logged, this.left});

  final TodayKind kind;
  final String title;
  final String? line;
  final Exercise? exercise;
  final WorkoutSession? plan;
  final Routine? routine;
  final LoggedSession? logged;
  final ({double done, int n, bool minutes})? left;
}

mixin TodayState on RestState, WorkoutState, GuideState, CoachState, CourseState {
  static const _stretchFirst = [
    'cat-cow-stretch',
    'childs-pose',
    'hamstring-stretch',
    'cobra-stretch',
    'knee-to-chest-stretch',
    'standing-quad-stretch',
  ];
  static const _stretchFor = {
    'chest': 'doorway-chest-stretch',
    'back': 'thread-the-needle',
    'lowerback': 'knee-to-chest-stretch',
    'trapezius': 'neck-side-stretch',
    'shoulders': 'cross-body-shoulder-stretch',
    'triceps': 'overhead-triceps-stretch',
    'biceps': 'wrist-flexor-stretch',
    'forearm': 'wrist-flexor-stretch',
    'abdomen': 'cobra-stretch',
    'obliques': 'standing-side-stretch',
    'glutes': 'figure-four-stretch',
    'quads': 'standing-quad-stretch',
    'hamstrings': 'hamstring-stretch',
    'calves': 'wall-calf-stretch',
  };
  static const _stretchLength = 170;

  WorkoutSession get stretchPlan {
    final tired = muscleRests().keys.toList()..sort();
    final day = daysBetween(DateTime(2026), todayDate()).abs();
    List<String> from(List<String> all) => [for (var i = 0; i < all.length; i++) all[(day + i) % all.length]];
    final ids = {...from([for (final m in tired) ?_stretchFor[m]]), ...from(_stretchFirst)}.toList();
    var plan = WorkoutSession();
    for (var n = 1; n <= ids.length; n++) {
      plan = _plan([for (final id in ids.take(n)) ?exerciseById(id)], brief: true);
      if (secondsFor(plan.exercises) >= _stretchLength) break;
    }
    return plan;
  }

  void startStretch() {
    if (!_backToParked()) _begin(stretchPlan);
  }

  int minutesOf(WorkoutSession s) =>
      GuideState._minutes(s.course == null ? secondsFor(s.exercises, routineId: s.routineId) : courseSecondsOf(s));

  String minutesLabel(WorkoutSession s) {
    final minutes = minutesOf(s);
    return s.exercises.any((e) => goesBySets(e.id)) ? t.aboutMinutes(minutes) : t.doseMinutes(minutes);
  }

  Today get today {
    final live = session;
    if (sessionParked && live != null) return _parkedToday(live);
    final day = todayDate();
    if (courseOn) {
      if (_courseToday case final today?) return today;
    }
    if (restingToday) {
      final next = rotating ? null : nextPlannedAfter(day);
      final routine = next?.routine ?? rotationUpcoming;
      return Today(TodayKind.rest,
          title: t.restDayShort,
          line: routine == null
              ? null
              : t.nextNamed([routineTitle(routine), if (next != null) t.weekday(next.day.weekday)].join(' · ')),
          routine: routine);
    }
    final routine = todayRoutine;
    if (routine != null && routineSlots(routine).isNotEmpty && pendingRoutinesOn(day).isNotEmpty) {
      final plan = routinePlan(routine);
      return Today(TodayKind.plan,
          title: routineTitle(routine),
          line: '${t.exerciseCount(plan.exercises.length)} · ${minutesLabel(plan)}',
          exercise: exerciseById(plan.exercises.first.id),
          plan: plan,
          routine: routine);
    }
    if (trainedToday) {
      final logged = [for (final s in sessionsOn(day)) if (!FitCore.isStretching(s)) s];
      final next = rotating ? null : nextPlannedAfter(day);
      return Today(TodayKind.done,
          title: t.doneToday,
          line: next == null
              ? t.niceWork
              : t.nextNamed('${routineTitle(next.routine)} · ${t.weekday(next.day.weekday)}'),
          logged: logged.where((s) => routine != null && s.routineId == routine.id).firstOrNull ?? logged.firstOrNull);
    }
    if (!showFocus) return Today(TodayKind.free, title: t.nothingPlanned);
    final focus = suggestedFocus;
    return Today(TodayKind.free,
        title: focus.title,
        line: hasData ? focus.subtitle : t.firstSessionHint,
        exercise: _remember(('focus', focus.title),
            () => _defaultPicks(focus.muscles).firstOrNull ?? getFilteredExercises(focus.muscles).firstOrNull,
            (todayDate(), activePlaceId, level)));
  }

  String courseTitle(WorkoutSession plan) {
    final main = {for (final slot in _mainSlots) ?courseMoveOf(course!.now, slot)?.primary};
    final now = {for (final e in plan.exercises) if (e.sets.any((st) => st.counts)) ?exerciseById(e.id)?.primary};
    if (main.where(now.contains).length * 2 < main.length) return listOfMuscles(now.take(3));
    return switch (courseSplit) {
      CourseSplit.whole => t.fullBody,
      CourseSplit.upper => t.upperBody,
      CourseSplit.lower => t.lowerBody,
    };
  }

  String get courseNextLine {
    final day = courseNext, minute = courseMinute(day);
    return t.nextNamed([
      t.dayAhead(day, daysBetween(todayDate(), day)),
      if (minute != null) t.clockTime(atClock(day, minute ~/ 60, minute % 60)),
    ].join(', '));
  }

  Exercise? get _nextMove => courseStepMoves(course!.step).firstOrNull?.ex;

  Today? get _courseToday {
    final now = courseDay;
    final routine = todayRoutine;
    final own = routine != null && routineSlots(routine).isNotEmpty && pendingRoutinesOn(todayDate()).isNotEmpty;
    switch (now) {
      case CourseDay.ready:
        final plan = coursePlan();
        final work = [for (final e in plan.exercises) if (e.sets.any((st) => st.counts)) e];
        if (work.isEmpty) return null;
        return Today(TodayKind.course,
            title: courseTitle(plan),
            line: '${courseLightWeek ? t.lightWeek : t.exerciseCount(work.length)} · ${minutesLabel(plan)}',
            exercise: exerciseById(work.first.id),
            plan: plan);
      case CourseDay.ask:
        return Today(TodayKind.ask, title: t.readyAgain, line: courseLightWeek ? t.lightWeek : t.restOver);
      case CourseDay.later:
        if (own && !_saidLater) return null;
        return Today(TodayKind.wait, title: t.laterToday, line: t.askAgainAt(t.clockTime(courseAsks)), exercise: _nextMove);
      case CourseDay.tired:
        final soon = daysBetween(todayDate(), courseNext) < 2;
        return own ? null : Today(TodayKind.wait, title: soon ? t.moreRest : t.restDayShort, line: courseNextLine);
      case CourseDay.moved:
        final day = courseNext;
        final when = t.dayAheadInline(day, daysBetween(todayDate(), day));
        return own ? null : Today(TodayKind.wait, title: t.workoutMoved(when), line: t.nothingLost, exercise: _nextMove);
      case CourseDay.sick:
        return Today(TodayKind.sick, title: t.getWell, line: t.courseWaits);
      case CourseDay.easy when !trainedToday:
        return own ? null : Today(TodayKind.easy, title: t.easyDay, line: t.bodyNeedsRest);
      case CourseDay.rest when !trainedToday:
        return own ? null : Today(TodayKind.rest, title: t.restDayShort, line: courseNextLine);
      case CourseDay.rest || CourseDay.easy || CourseDay.done:
        if (own) return null;
        final logged = [for (final s in sessionsOn(todayDate())) if (!FitCore.isStretching(s)) s];
        return Today(TodayKind.done, title: t.doneToday, line: courseNextLine, logged: logged.firstOrNull);
    }
  }

  Today _parkedToday(WorkoutSession s) {
    final sets = [for (final e in s.exercises) ...e.sets];
    final done = sets.isEmpty ? 0.0 : sets.where((st) => !st.open).length / sets.length;
    final counts = guideCounts || guide == null;
    final left = counts
        ? s.exercises.where((e) => e.sets.any((st) => st.open && (st.counts || s.course == null))).length
        : minutesLeft;
    final r = s.routineId == null ? null : routineById(s.routineId!);
    return Today(TodayKind.parked,
        title: s.course != null ? t.courseWorkout : (r == null ? t.yourWorkout : routineTitle(r)),
        line: t.stoppedHalfway,
        exercise: currentExercise == null ? null : exerciseById(currentExercise!.id),
        left: (done: done, n: left, minutes: !counts));
  }
}
