part of 'fit_state.dart';

typedef TrainSlot = ({DateTime from, DateTime to});

enum TrainSpan { week, month, year }

mixin TimeState on FitCore, SettingsState, LibraryState, StatsState, LevelState {
  double _workOf(LoggedExercise e) {
    var total = 0.0;
    for (final st in e.workingSets) {
      final known = st.sec ?? (st.reps > 0 ? null : st.work);
      total += known != null && known > 0 ? known : math.max(1, st.reps) * paceOf(e.id);
    }
    return total;
  }

  Map<String, double> _muscleSecondsOf(LoggedSession s) {
    final out = <String, double>{};
    final work = {for (final e in s.exercises) e: _workOf(e)};
    final all = work.values.fold(0.0, (a, b) => a + b);
    if (all <= 0) return out;
    final whole = trainedSeconds(s);
    work.forEach((e, own) {
      if (own <= 0 || !countsForMuscles(e.id)) return;
      final share = whole * own / all;
      out[e.primary] = (out[e.primary] ?? 0) + share;
      for (final m in exerciseById(e.id)?.secondary ?? const <String>[]) {
        out[m] = (out[m] ?? 0) + share / 2;
      }
    });
    return out;
  }

  Map<String, double> musclesTrained(LoggedSession s) => _muscleSecondsOf(s);

  List<LoggedSession> sessionsFrom(DateTime from, DateTime to) {
    final last = _dayKey(to);
    return [
      for (var day = _dayKey(from); !day.isAfter(last); day = shiftDays(day, 1)) ..._sessionsOnDay(day),
    ];
  }

  int workoutsFrom(DateTime from, DateTime to) =>
      sessionsFrom(from, to).where((s) => !FitCore.isStretching(s)).length;

  int secondsFrom(DateTime from, DateTime to) =>
      sessionsFrom(from, to).fold(0, (sum, s) => sum + trainedSeconds(s));

  double volumeFrom(DateTime from, DateTime to) =>
      sessionsFrom(from, to).fold(0.0, (sum, s) => sum + _volumeOf(s));

  Map<String, double> muscleSecondsFrom(DateTime from, DateTime to) {
    final out = {for (final m in kMuscles) m.id: 0.0};
    for (final s in sessionsFrom(from, to)) {
      _muscleSecondsOf(s).forEach((id, seconds) {
        if (out.containsKey(id)) out[id] = out[id]! + seconds;
      });
    }
    return out;
  }

  List<TrainSlot> trainSlots(TrainSpan span) {
    final today = todayDate();
    switch (span) {
      case TrainSpan.week:
        return [for (var i = 0; i < 7; i++) (from: shiftDays(weekStartDate, i), to: shiftDays(weekStartDate, i))];
      case TrainSpan.month:
        final last = DateTime(today.year, today.month + 1, 0);
        final out = <TrainSlot>[];
        var from = DateTime(today.year, today.month);
        while (!from.isAfter(last)) {
          final end = shiftDays(weekStartOf(from), 6);
          final to = end.isAfter(last) ? last : end;
          out.add((from: from, to: to));
          from = shiftDays(to, 1);
        }
        return out;
      case TrainSpan.year:
        return [
          for (var m = 1; m <= 12; m++) (from: DateTime(today.year, m), to: DateTime(today.year, m + 1, 0)),
        ];
    }
  }
}
