part of 'fit_state.dart';

typedef RestRow = ({List<String> muscles, MuscleRest? rest, String? helped});

mixin RestState on FitCore, SettingsState, LibraryState, StatsState, RecoveryState, HealthState, NutritionState {
  static const _lookBack = 6;
  static const _cardioLeast = 600;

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
          if (n.totalMinutes > 0)
            (
              woke: n.end,
              minutes: n.totalMinutes,
              awake: n.awakeMinutes,
              oxygen: healthOnDay(HealthMetric.spo2, dayOf(n.end))?.first,
            ),
      ];

  double? _proteinOn(DateTime day) {
    if (entriesOn(day).isEmpty) return null;
    final total = totalOn(day);
    return total.kcal * 2 < goalsFor(day).kcal ? null : total.protein;
  }

  List<RestDay> _restDays(DateTime at) {
    final today = dayOf(at);
    return [
      for (var i = 1; i <= _lookBack; i++)
        if (shiftDays(today, -i) case final day)
          if ((protein: _proteinOn(day), stress: healthOnDay(HealthMetric.stress, day)?.first) case final d
              when d.protein != null || d.stress != null)
            (over: shiftDays(day, 1).add(Duration(hours: dayCutoffHour)), protein: d.protein, stress: d.stress),
    ];
  }

  double get bodyMass {
    final kg = knownWeightKg, m = profile.heightCm / 100;
    return kg == null || m <= 0 || profile.age < 18 ? 0 : kg / (m * m);
  }

  static bool _isCardio(String kind) => kind == 'cardio' || kind == 'sport';

  int _secondsOf(LoggedSession s, LoggedExercise e) {
    final own = e.workingSets.fold(0, (n, x) => n + (x.sec ?? 0));
    return own > 0 || s.exercises.length > 1 ? own : s.durationSec;
  }

  int? _cardioHeart(LoggedSession s, LoggedExercise e) =>
      e.heart ?? (s.exercises.every((x) => _isCardio(_kindOf(x))) ? s.hrAvg : null);

  String _kindOf(LoggedExercise e) => switch (exerciseById(e.id)) {
        final ex? => kindOf(ex),
        null => isCardio(e.id) ? 'cardio' : '',
      };

  bool _tires(LoggedSession s, LoggedExercise e) {
    if (_secondsOf(s, e) < _cardioLeast) return false;
    final beats = _cardioHeart(s, e);
    return beats == null ? !e.id.contains('walk') : beats >= moderateHeart(profile.age);
  }

  Map<String, MuscleRest> _restsOf(LoggedSession s, List<RestNight> nights, List<RestDay> days) {
    final known = {for (final m in kMuscles) m.id};
    final out = <String, MuscleRest>{};
    final own = <(String, bool), List<LoggedExercise>>{};
    final helped = <(String, bool), LoggedExercise>{};
    for (final e in s.exercises) {
      if (e.workingSets.isEmpty) continue;
      final kind = _kindOf(e);
      final cardio = _isCardio(kind);
      if (kind == 'stretch' || cardio && !_tires(s, e)) continue;
      (own[(e.primary, cardio)] ??= []).add(e);
      for (final id in exerciseById(e.id)?.secondary ?? const <String>[]) {
        final most = helped[(id, cardio)];
        if (most == null || e.workingSets.length > most.workingSets.length) helped[(id, cardio)] = e;
      }
    }
    for (final key in {...own.keys, ...helped.keys}) {
      final (id, cardio) = key;
      if (!known.contains(id)) continue;
      final main = own[key];
      final beats = [for (final e in main ?? const <LoggedExercise>[]) ?_cardioHeart(s, e)];
      final rest = MuscleRest(
        start: s.date,
        effort: main == null ? null : _effortFor(s, main, cardio: cardio),
        helped: main == null ? helped[key]?.primary : null,
        legs: kLegMuscles.contains(id),
        cardio: cardio,
        sets: main?.fold<int>(0, (n, e) => n + e.workingSets.length) ?? 0,
        minutes: (main?.fold<int>(0, (n, e) => n + _secondsOf(s, e)) ?? 0) ~/ 60,
        heart: cardio ? (beats.isEmpty ? null : beats.reduce(math.max)) : s.hrAvg,
        age: profile.age,
        bmi: bodyMass,
        sleepNeed: ReadyScore.need(profile.age).low,
        proteinNeed: (knownWeightKg ?? 0) * kProteinPerKg,
        nights: nights,
        days: days,
      );
      final other = out[id];
      if (other == null || rest.ready.isAfter(other.ready)) out[id] = rest;
    }
    return out;
  }

  int _effortFor(LoggedSession s, List<LoggedExercise> main, {required bool cardio}) {
    if (s.felt case final felt?) return 1 - felt;
    if (s.course != null && s.level == null) return 1;
    return s.level ?? (cardio ? ((s.strain ?? 0) >= 4 ? 2 : 0) : _effortOf(main));
  }

  Map<String, MuscleRest> muscleRests({DateTime? now}) {
    final at = now ?? DateTime.now();
    final out = <String, MuscleRest>{};
    List<RestNight>? nights;
    List<RestDay>? days;
    for (final s in sessions) {
      if (s.date.isAfter(at) || at.difference(s.date).inHours >= kRestMost) continue;
      final rests = _restsOf(s, nights ??= _restNights, days ??= _restDays(at));
      for (final MapEntry(key: id, value: rest) in rests.entries) {
        final other = out[id];
        if (!rest.isReady(at) && (other == null || rest.ready.isAfter(other.ready))) out[id] = rest;
      }
    }
    return out;
  }

  List<RestWhy> restUnknown(MuscleRest rest, {DateTime? now}) {
    final today = dayOf(now ?? DateTime.now());
    bool never(bool Function(DateTime day) has) => !List.generate(3, (i) => shiftDays(today, -i)).any(has);
    return [
      if (rest.effort != null && rest.heart == null) RestWhy.heart,
      if (rest.night == null && never((d) => nightOn(d) != null)) RestWhy.sleep,
      if (rest.oxygen == null && never((d) => healthOnDay(HealthMetric.spo2, d) != null)) RestWhy.oxygen,
      if (rest.stress == null && never((d) => healthOnDay(HealthMetric.stress, d) != null)) RestWhy.stress,
      if (rest.protein == null && never((d) => entriesOn(d).isNotEmpty)) RestWhy.food,
    ];
  }

  List<StressFact> get stressHelps {
    final today = todayDate();
    final trained = {for (final s in sessions) s.dayKey};
    Set<DateTime> done(Set<String> kinds) => {for (final e in recovery) if (kinds.contains(e.kind)) dayOf(e.date)};
    final breathed = done({'breath'}), heated = done({'sauna', 'contrast'}), cooled = done({'cold', 'contrast'});
    final need = ReadyScore.need(profile.age).low;
    return stressFacts(
      [
        for (var i = 1; i <= kStressDays; i++)
          if (shiftDays(today, -i) case final day)
            if (healthOnDay(HealthMetric.stress, day)?.first case final level?) (day, level),
      ],
      (help, day) => switch (help) {
        StressHelp.workout => trained.contains(day),
        StressHelp.breathing => breathed.contains(day),
        StressHelp.sauna => heated.contains(day),
        StressHelp.cold => cooled.contains(day),
        StressHelp.sleep => switch (sleptOn(day)) { null => null, final minutes => minutes >= need },
      },
    );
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

  List<RestRow> restRows({DateTime? now}) {
    final rests = muscleRests(now: now);
    final groups = <String, List<String>>{};
    final ready = <String>[];
    for (final m in kMuscles) {
      final r = rests[m.id];
      r == null ? ready.add(m.id) : (groups[r.sameAs] ??= []).add(m.id);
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
