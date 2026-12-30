part of 'fit_state.dart';

enum TodayKind { parked, plan, free, rest, done }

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

mixin TodayState on RestState, WorkoutState, GuideState, CoachState {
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
    final ids = {for (final m in tired) ?_stretchFor[m], ..._stretchFirst}.toList();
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

  int minutesOf(WorkoutSession s) => math.max(1, (secondsFor(s.exercises) / 60).round());

  String minutesLabel(WorkoutSession s) {
    final minutes = minutesOf(s);
    return s.exercises.any((e) => goesBySets(e.id)) ? t.aboutMinutes(minutes) : t.doseMinutes(minutes);
  }

  Today get today {
    final live = session;
    if (sessionParked && live != null) return _parkedToday(live);
    final day = todayDate();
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
          logged: logged.where((s) => routine != null && s.routineId == routine.id).firstOrNull ?? logged.lastOrNull);
    }
    if (!showFocus) return Today(TodayKind.free, title: t.nothingPlanned);
    final focus = suggestedFocus;
    final moves = getFilteredExercises(focus.muscles);
    return Today(TodayKind.free,
        title: focus.title,
        line: hasData ? '${focus.subtitle} · ${t.exerciseCount(moves.length)}' : t.firstSessionHint,
        exercise: moves.firstOrNull);
  }

  Today _parkedToday(WorkoutSession s) {
    final sets = [for (final e in s.exercises) ...e.sets];
    final done = sets.isEmpty ? 0.0 : sets.where((st) => !st.open).length / sets.length;
    final counts = guideCounts || guide == null;
    final left = counts
        ? s.exercises.where((e) => e.sets.any((st) => st.open)).length
        : (guideProgress.left / 60).ceil();
    final r = s.routineId == null ? null : routineById(s.routineId!);
    return Today(TodayKind.parked,
        title: r == null ? t.yourWorkout : routineTitle(r),
        line: t.stoppedHalfway,
        exercise: currentExercise == null ? null : exerciseById(currentExercise!.id),
        left: (done: done, n: left, minutes: !counts));
  }
}
