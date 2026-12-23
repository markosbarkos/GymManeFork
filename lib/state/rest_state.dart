part of 'fit_state.dart';

typedef RestRow = ({List<String> muscles, MuscleRest? rest, String? helped});

mixin RestState on FitCore, SettingsState, LibraryState, StatsState, HealthState, NutritionState {
  static const _lookBack = 6;

  int _effortOf(Iterable<LoggedExercise> own) {
    var sets = 0, moves = 0, rated = 0;
    var rpe = 0.0;
    for (final e in own) {
      final work = e.workingSets;
      if (work.isEmpty) continue;
      moves++;
      sets += work.length;
      for (final st in work) {
        if (st.kind == SetKind.failure) return 2;
        if (st.rpe case final felt?) {
          rpe += felt;
          rated++;
        }
      }
    }
    if (moves == 0) return 0;
    if (rated > 0 && rpe / rated >= 9) return 2;
    if (rated > 0 && rpe / rated <= 6) return 0;
    final each = sets / moves;
    return each >= 4 ? 2 : (each > 2 ? 1 : 0);
  }

  List<RestNight> get _restNights => [
        for (final n in healthNights.values)
          if (n.totalMinutes > 0) (woke: n.end, minutes: n.totalMinutes),
      ];

  List<RestDay> _restDays(DateTime at) {
    final today = DateTime(at.year, at.month, at.day);
    final out = <RestDay>[];
    for (var i = 1; i <= _lookBack; i++) {
      final day = shiftDays(today, -i);
      if (entriesOn(day).isEmpty) continue;
      final total = totalOn(day);
      if (total.kcal * 2 < goalsFor(day).kcal) continue;
      out.add((over: shiftDays(day, 1), protein: total.protein));
    }
    return out;
  }

  Map<String, MuscleRest> muscleRests({DateTime? now}) {
    final at = now ?? DateTime.now();
    final known = {for (final m in kMuscles) m.id};
    final out = <String, MuscleRest>{};
    List<RestNight>? nights;
    List<RestDay>? days;
    for (final s in sessions.reversed) {
      if (s.date.isAfter(at)) continue;
      if (at.difference(s.date).inHours >= kRestMost) break;
      final own = <String, List<LoggedExercise>>{};
      final helped = <String, LoggedExercise>{};
      for (final e in s.exercises) {
        if (e.workingSets.isEmpty || !countsForMuscles(e.id)) continue;
        (own[e.primary] ??= []).add(e);
        for (final id in exerciseById(e.id)?.secondary ?? const <String>[]) {
          final most = helped[id];
          if (most == null || e.workingSets.length > most.workingSets.length) helped[id] = e;
        }
      }
      for (final id in {...own.keys, ...helped.keys}) {
        if (!known.contains(id)) continue;
        final main = own[id];
        final rest = MuscleRest(
          start: s.date,
          effort: main == null ? null : s.level ?? _effortOf(main),
          helped: main == null ? helped[id]?.primary : null,
          legs: kLegMuscles.contains(id),
          sleepNeed: ReadyScore.need(profile.age).low,
          proteinNeed: (knownWeightKg ?? 0) * kProteinPerKg,
          nights: nights ??= _restNights,
          days: days ??= _restDays(at),
        );
        final other = out[id];
        if (!rest.isReady(at) && (other == null || rest.ready.isAfter(other.ready))) out[id] = rest;
      }
    }
    return out;
  }

  Map<String, double> muscleRecovery({DateTime? now}) {
    final at = now ?? DateTime.now();
    final rests = muscleRests(now: at);
    return {for (final m in kMuscles) m.id: rests[m.id]?.done(at) ?? 1};
  }

  int overallRecovery({DateTime? now}) {
    final r = muscleRecovery(now: now);
    return (r.values.reduce((a, b) => a + b) / r.length * 100).round();
  }

  List<String> stillRecovering({DateTime? now}) {
    final rests = muscleRests(now: now);
    return rests.keys.toList()..sort((a, b) => rests[a]!.ready.compareTo(rests[b]!.ready));
  }

  List<RestRow> restRows({DateTime? now}) {
    final rests = muscleRests(now: now);
    final groups = <(DateTime, int, int?), List<String>>{};
    final ready = <String>[];
    for (final m in kMuscles) {
      final r = rests[m.id];
      r == null ? ready.add(m.id) : (groups[(r.start, r.hours, r.effort)] ??= []).add(m.id);
    }
    final rows = [
      for (final ids in groups.values)
        (muscles: ids, rest: rests[ids.first], helped: {for (final id in ids) rests[id]!.helped}.singleOrNull),
    ]
      ..sort((a, b) {
        final by = a.rest!.ready.compareTo(b.rest!.ready);
        return by != 0 ? by : a.rest!.hours.compareTo(b.rest!.hours);
      });
    return [if (ready.isNotEmpty) (muscles: ready, rest: null, helped: null), ...rows];
  }
}
