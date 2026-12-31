import 'dart:math' as math;

import '../models/workout.dart';
import 'course.dart' show kPartSteps;

enum Feat {
  workout,
  pushUp,
  dip,
  squat,
  bench,
  pullUp,
  deadlift,
  pistol,
  lSit,
  handstand,
  muscleUp,
  frontLever,
  humanFlag,
  planche,
}

enum FeatLine { workouts, hours, weeks, course, nights, steps, protein }

const kFeatNight = 7 * 60;
const kFeatSteps = 8000;
const kFeatDayLines = [FeatLine.nights, FeatLine.steps, FeatLine.protein];

const Map<Feat, List<String>> kFeatMoves = {
  Feat.pushUp: [
    'I4hDWkc', 'A9qxk2F', 'PSlvNMs', '7E06s6d', 'wigSg76', 'x6KpKpq', 'rNG2pus', 'wide-push-up', 'decline-push-up',
    'typewriter-push-up', 'hindu-push-up', 'pseudo-planche-push-up', 'one-arm-push-up', 'spiderman-push-up',
    't-push-up', 'staggered-push-up', 'single-leg-push-up',
  ],
  Feat.dip: ['9WTm7dq', 'bZq4bwK', 'rNG1dip'],
  Feat.pullUp: [
    'lBDjFxJ', 'T2mxWqc', 'Gk1r408', 'HMzLjXx', '72BC5Za', 'rNG5pul', 'rNG6chi', 'neutral-grip-pull-up',
    'commando-pull-up', 'l-sit-pull-up', 'towel-pull-up', 'high-pull-up',
  ],
  Feat.pistol: ['pistol-squat'],
  Feat.lSit: ['l-sit-hold', 'rNGclsi', 'l-sit-pull-up'],
  Feat.handstand: ['freestanding-handstand', 'handstand-push-up'],
  Feat.muscleUp: ['bar-muscle-up', 'rNGemus'],
  Feat.frontLever: ['full-front-lever'],
  Feat.humanFlag: ['human-flag-hold'],
  Feat.planche: ['full-planche'],
};

const Map<Feat, List<String>> kFeatLifts = {
  Feat.squat: ['qXTaZnJ', 'zG0zs85', 's7HX1BY', 'W9pFVv1', 'gfk9kD4'],
  Feat.bench: ['EIeI8Vf', 'JsKq9so'],
  Feat.deadlift: ['ila4NZS', 'KgI0tqW', 'trap-bar-deadlift'],
};

const Map<FeatLine, List<int>> _stages = {
  FeatLine.workouts: [10, 25, 50, 100, 200, 300, 500, 750, 1000],
  FeatLine.hours: [5, 10, 25, 50, 100, 200, 300, 500],
  FeatLine.weeks: [2, 4, 8, 12, 26, 52],
  FeatLine.course: [1],
  FeatLine.nights: [7, 30, 100, 200, 365],
  FeatLine.steps: [7, 30, 100, 200, 365],
  FeatLine.protein: [7, 30, 100, 200, 365],
};

int nextStage(FeatLine line, int have) {
  final all = _stages[line]!;
  return all.where((s) => s > have).firstOrNull ?? (have ~/ all.last + 1) * all.last;
}

int lastStage(FeatLine line, int have) {
  final all = _stages[line]!;
  return have >= all.last ? have ~/ all.last * all.last : all.where((s) => s <= have).lastOrNull ?? 0;
}

int stagesPassed(FeatLine line, int have) {
  final all = _stages[line]!;
  return have >= all.last ? all.length - 1 + have ~/ all.last : all.where((s) => s <= have).length;
}

final Map<String, List<Feat>> _movesOf = () {
  final out = <String, List<Feat>>{};
  for (final MapEntry(key: feat, value: ids) in kFeatMoves.entries) {
    for (final id in ids) {
      (out[id] ??= []).add(feat);
    }
  }
  return out;
}();

final Map<String, Feat> _liftOf = {
  for (final MapEntry(key: feat, value: ids) in kFeatLifts.entries)
    for (final id in ids) id: feat,
};

DateTime _plus(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

class FeatLog {
  FeatLog(
    Iterable<LoggedSession> sessions, {
    required double Function(DateTime day) weightOn,
    required DateTime Function(DateTime day) weekOf,
    required bool Function(DateTime day) off,
    required DateTime today,
    int courseStep = 0,
    this.partOf,
  }) : step = courseStep {
    final all = [...sessions]..sort((a, b) => a.date.compareTo(b.date));
    final weeks = <DateTime>{};
    var seconds = 0;
    for (final s in all) {
      workouts++;
      seconds += s.durationSec;
      weeks.add(weekOf(s.day));
      step = math.max(step, s.course ?? 0);
      earned.putIfAbsent(Feat.workout, () => s.day);
      for (final e in s.exercises) {
        final sets = e.workingSets;
        if (sets.isEmpty) continue;
        for (final feat in _movesOf[e.id] ?? const <Feat>[]) {
          earned.putIfAbsent(feat, () => s.day);
        }
        final lift = _liftOf[e.id];
        if (lift == null) continue;
        final top = sets.fold(0.0, (kg, x) => x.reps > 0 ? math.max(kg, x.weight) : kg);
        lifted[lift] = math.max(lifted[lift] ?? 0, top);
        if (top > 0 && top >= weightOn(s.day)) earned.putIfAbsent(lift, () => s.day);
      }
    }
    hours = seconds ~/ 3600;
    if (weeks.isEmpty) return;
    final last = weekOf(today);
    for (var w = weeks.reduce((a, b) => a.isBefore(b) ? a : b); !w.isAfter(last); w = _plus(w, 7)) {
      if (weeks.contains(w)) {
        weekRun++;
      } else if (w != last && ![for (var d = 0; d < 7; d++) _plus(w, d)].every(off)) {
        weekRun = 0;
      }
      weekBest = math.max(weekBest, weekRun);
    }
  }

  final Map<Feat, DateTime> earned = {};
  final Map<Feat, double> lifted = {};
  int workouts = 0;
  int hours = 0;
  int weekRun = 0;
  int weekBest = 0;
  int step;

  final int Function(int step)? partOf;

  int get partsDone => step < 1 ? 0 : partOf?.call(step) ?? (step - 1) ~/ kPartSteps;

  int have(FeatLine line) => switch (line) {
        FeatLine.workouts => workouts,
        FeatLine.hours => hours,
        FeatLine.weeks => weekBest,
        FeatLine.course => partsDone,
        _ => 0,
      };

  Set<String> get keys => {
        for (final feat in earned.keys) feat.name,
        for (final line in FeatLine.values)
          if (lastStage(line, have(line)) case final stage when stage > 0) '${line.name}:$stage',
      };
}
