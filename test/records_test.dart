import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('mejor serie y mejor entreno', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.setUnits('kg');
    });

    tearDown(() {
      if (fit.session != null) fit.saveAndExit();
    });

    String idOf(String name) => fit.matchExerciseByName(name)!.id;

    LoggedSession day(int ago, List<LoggedExercise> exs) =>
        LoggedSession(DateTime.now().subtract(Duration(days: ago)), 1800, exs);

    test('la mejor serie es la de más 1RM y el mejor entreno el de más volumen', () {
      final bench = idOf('Barbell Bench Press');
      fit.sessions.addAll([
        day(3, [LoggedExercise(bench, 'Bench', 'chest', [LoggedSet(13, 16), LoggedSet(5, 18)])]),
        day(1, [LoggedExercise(bench, 'Bench', 'chest', [LoggedSet(10, 17), LoggedSet(10, 17), LoggedSet(10, 17)])]),
      ]);

      final set = fit.bestSet(bench)!;
      expect((set.set.weight, set.set.reps), (16, 13));

      final work = fit.bestWorkout(bench, PrKind.weight)!;
      expect(work.score, 510);
    });

    LoggedSession on(DateTime at, String id, List<LoggedSet> sets) =>
        LoggedSession(at, 1800, [LoggedExercise(id, id, 'chest', sets)]);

    test('QA-079 a workout past midnight stands on its own day in the history of an exercise', () {
      final bench = idOf('Barbell Bench Press');
      addTearDown(() => dayCutoffHour = 0);
      for (final cutoff in [0, 4]) {
        dayCutoffHour = cutoff;
        fit.sessions.clear();
        final evening = shiftDays(todayDate(), -5), next = shiftDays(evening, 1);
        fit.sessions.addAll([
          on(atClock(evening, cutoff == 0 ? 18 : 17, 0), bench, [LoggedSet(5, 60)]),
          on(atClock(next, cutoff, 10), bench, [LoggedSet(5, 70)]),
          on(atClock(next, 19, 0), bench, [LoggedSet(5, 65)]),
        ]);
        final history = fit.exerciseHistory(bench);
        expect([for (final h in history) (dayOf(h.date), h.ex.sets.single.weight)], [(next, 65), (evening, 70), (evening, 60)]);
        expect(fit.exerciseSeries(bench, TrendKind.top).map((p) => p.value), [70, 65], reason: 'one point for each day');
        expect(fit.lastSetsFor(bench).single.weight, 65);
      }
    });

    test('QA-069j a workout written down later is compared with what came before it', () {
      final bench = idOf('Barbell Bench Press');
      LoggedSession lift(int ago, double kg) =>
          on(atClock(shiftDays(todayDate(), -ago), 12, 0), bench, [LoggedSet(5, kg)]);
      fit.sessions.addAll([lift(10, 70), lift(1, 90)]);
      fit.startPicking(on: shiftDays(todayDate(), -4));
      fit.togglePick(bench);
      fit.startSession();
      fit.setSessionReps(0, 0, 5);
      fit.setSessionWeight(0, 0, 77);
      fit.toggleSet(0, 0);
      expect(fit.liveSetIsRecord(0, 0), isTrue);
      fit.finishSession();
      expect((fit.summaryPrs, fit.summaryVsLast), (1, 10));
      final s = fit.filedSession!;
      expect((fit.sessions.indexOf(s), fit.recordsIn(s)), (1, 1));
      fit.saveAndExit();
      fit.resumeLoggedSession(s);
      expect(fit.liveSetIsRecord(0, 0), isTrue);
      fit.finishSession();
      expect((fit.summaryPrs, fit.summaryVsLast), (1, 10));
    });

    test('#628 the recap counts records from the first year, with reps too', () {
      final push = idOf('Push Up');
      final bench = idOf('Barbell Bench Press');
      fit.sessions.addAll([
        on(DateTime(2026, 9, 20, 19), push, [LoggedSet(10, 0)]),
        on(DateTime(2026, 10, 5, 19), push, [LoggedSet(14, 0)]),
        on(DateTime(2026, 10, 6, 19), bench, [LoggedSet(8, 60)]),
        on(DateTime(2026, 11, 3, 19), bench, [LoggedSet(8, 70)]),
        on(DateTime(2026, 11, 4, 19), push, [LoggedSet(12, 0)]),
      ]);
      final year = fit.recapForYear(2026);
      expect(year.records.map((r) => (r.id, r.kind, r.best)), [
        (bench, PrKind.weight, 70.0),
        (push, PrKind.reps, 14.0),
      ]);
      expect(fit.recapFor(DateTime(2026, 9)).records, isEmpty, reason: 'the first time is not a record');
      expect(fit.recapFor(DateTime(2026, 10)).records.map((r) => r.id), [push]);
      expect(fit.recapFor(DateTime(2026, 11)).records.map((r) => r.id), [bench], reason: '12 reps do not beat 14');
    });

    test('#628 a timed hold counts and repeating the same does not', () {
      const plank = 'plank-test';
      fit.sessions.addAll([
        on(DateTime(2026, 9, 1, 19), plank, [LoggedSet(0, 0, sec: 60)]),
        on(DateTime(2026, 10, 1, 19), plank, [LoggedSet(0, 0, sec: 60)]),
        on(DateTime(2026, 11, 1, 19), plank, [LoggedSet(0, 0, sec: 75)]),
      ]);
      expect(fit.recapFor(DateTime(2026, 10)).records, isEmpty);
      expect(fit.recapFor(DateTime(2026, 11)).records.map((r) => (r.kind, r.best)), [(PrKind.time, 75.0)]);
    });

    test('en un ejercicio de repeticiones el mejor entreno suma repeticiones', () {
      final pull = idOf('Pull Up');
      fit.sessions.add(day(1, [LoggedExercise(pull, 'Pull', 'back', [LoggedSet(8, 0), LoggedSet(6, 0)])]));
      expect(fit.bestWorkout(pull, PrKind.reps)!.score, 14);
      expect(fit.bestSet(pull), isNull);
    });
  });

  group('#201 máquinas asistidas', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
    });

    DateTime ago(int days, [int hour = 18]) {
      final n = DateTime.now();
      return DateTime(n.year, n.month, n.day - days, hour);
    }

    void logged(String id, int days, List<LoggedSet> sets) =>
        fit.sessions.add(LoggedSession(ago(days), 1200, [LoggedExercise(id, id, 'back', sets)]));

    const pull = 'kiJ4Z2K';

    test('las dominadas asistidas vienen marcadas y se pueden desmarcar', () {
      expect(fit.isAssisted(pull), isTrue);
      expect(fit.isAssisted(fit.matchExerciseByName('Bench Press')!.id), isFalse);
      fit.toggleAssisted(pull);
      expect(fit.isAssisted(pull), isFalse);
      final data = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      fit.applyBackup(data);
      expect(fit.isAssisted(pull), isFalse);
    });

    test('el récord es la menor ayuda, no la mayor', () {
      logged(pull, 10, [LoggedSet(8, 40)]);
      logged(pull, 3, [LoggedSet(8, 35)]);
      final r = fit.exerciseRecord(pull)!;
      expect(r.best, 35);
      expect(fit.bestSet(pull)!.set.weight, 35);
      expect(fit.oneRmSeries(pull), [40, 35]);
    });

    test('con más reps y la misma ayuda también es mejor', () {
      logged(pull, 10, [LoggedSet(6, 35)]);
      logged(pull, 3, [LoggedSet(10, 35)]);
      expect(fit.bestSet(pull)!.set.reps, 10);
    });

    test('la sugerencia y los pesos de partida bajan la ayuda', () {
      fit.progressStep[pull] = 2.5;
      logged(pull, 3, [LoggedSet(8, 35), LoggedSet(8, 35)]);
      final next = fit.nextTarget(pull)!;
      expect(next.weightKg, 32.5);
      expect(next.up, isTrue);
      final r = fit.createRoutine('Espalda');
      fit.toggleRoutineExercise(r, pull);
      fit.startRoutine(fit.routines.single);
      expect(fit.session!.exercises.single.sets.where((s) => s.kind != SetKind.warmup).first.weight, 32.5);
      fit.saveAndExit();
    });

    test('la ayuda nunca baja de cero y no hay objetivo de peso', () {
      fit.progressStep[pull] = 5;
      logged(pull, 3, [LoggedSet(8, 2.5)]);
      expect(fit.nextTarget(pull)!.weightKg, 0);
      expect(fit.goalFits(pull), isFalse);
      expect(fit.bestLift(pull), 0);
    });
  });

  group('#104 récords sin peso', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.setUnits('kg');
    });

    tearDown(() {
      if (fit.session != null) fit.saveAndExit();
    });

    LoggedSession logged(DateTime at, List<LoggedSet> sets, {String id = 'push', String primary = 'chest'}) =>
        LoggedSession(at, 600, [LoggedExercise(id, id, primary, sets)]);

    test('peso corporal: el récord son las repeticiones', () {
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(15, 0), LoggedSet(22, 0)]));
      final pr = fit.personalRecords.single;
      expect(pr.kind, PrKind.reps);
      expect(pr.best, 22);
    });

    test('isométrico: el récord es el tiempo', () {
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(0, 0, sec: 45), LoggedSet(0, 0, sec: 70)]));
      final pr = fit.personalRecords.single;
      expect(pr.kind, PrKind.time);
      expect(fit.recordLabel(pr), isNot(contains('kg')));
    });

    test('con peso manda el peso y va primero en la lista', () {
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(30, 0)], id: 'dips'));
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(5, 100)], id: 'bench'));
      expect(fit.personalRecords.map((r) => r.id), ['bench', 'dips']);
      expect(fit.personalRecords.first.kind, PrKind.weight);
    });
  });

  group('#127 ideas de FitNotes', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.setUnits('kg');
    });

    const bench = 'EIeI8Vf';

    LoggedSession logged(DateTime at, List<LoggedSet> sets, {String id = bench}) =>
        LoggedSession(at, 1800, [LoggedExercise(id, 'Barbell Bench Press', 'chest', sets)]);

    test('el 1RM estimado se compara con tu peso corporal', () {
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(1, 100)]));
      fit.profile.weightKg = 0;
      expect(fit.strengthToWeight(bench, fit.exerciseRecord(bench)), isNull);
      fit.addBodyweight(80);
      expect(fit.strengthToWeight(bench, fit.exerciseRecord(bench)), 1.29);
      final pull = fit.matchExerciseByName('Weighted Pull-up')!.id;
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(1, 20)], id: pull));
      expect(fit.strengthToWeight(pull, fit.exerciseRecord(pull)), isNull);
    });

    test('el objetivo mide el mejor peso y se guarda con su fecha', () {
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(5, 100), LoggedSet(3, 110)]));
      final due = DateTime.now().add(const Duration(days: 30));
      fit.setExerciseGoal(bench, 140, due);
      expect(fit.goalBest(bench), 110);
      fit.persistNow();
      fit.loadFromStore();
      final g = fit.exerciseGoals[bench]!;
      expect(g.target, 140);
      expect((g.due!.year, g.due!.month, g.due!.day), (due.year, due.month, due.day));
      fit.clearExerciseGoal(bench);
      expect(fit.exerciseGoals, isEmpty);
    });

    test('el objetivo de un ejercicio sin peso va en repeticiones', () {
      fit.sessions.add(logged(DateTime.now(), [LoggedSet(12, 0)], id: 'I4hDWkc'));
      expect(fit.goalKind('I4hDWkc'), PrKind.reps);
      expect(fit.goalBest('I4hDWkc'), 12);
    });
  });

  group('finish screen tells the truth', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
    });

    void logSession(String exId, double kg) {
      fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(days: 3)), 600,
          [LoggedExercise(exId, 'X', 'chest', [LoggedSet(5, kg)])]));
    }

    void doWorkout(double kg) {
      fit.startWorkout();
      fit.toggleMuscle('chest');
      fit.trainContinue();
      fit.startSession();
      fit.setSessionWeight(0, 0, kg);
      fit.setSessionReps(0, 0, 5);
      fit.toggleSet(0, 0);
      fit.finishSession();
    }

    test('a real PR is counted; a lighter day is not', () {
      final id = fit.allExercises.firstWhere((e) => e.primary == 'chest').id;
      logSession(id, 60);

      doWorkout(80);
      expect(fit.summaryPrs, 1);
      fit.saveAndExit();

      doWorkout(50);
      expect(fit.summaryPrs, 0, reason: 'se compara con TODO lo anterior, no con la última vez');
      fit.saveAndExit();
    });

    test('#414 more reps with the same weight is a record on the finish screen too', () {
      final id = fit.allExercises.firstWhere((e) => e.primary == 'chest').id;
      logSession(id, 80);
      fit.startWorkout();
      fit.toggleMuscle('chest');
      fit.trainContinue();
      fit.startSession();
      fit.setSessionWeight(0, 0, 80);
      fit.setSessionReps(0, 0, 7);
      fit.toggleSet(0, 0);
      expect(fit.liveSetIsRecord(0, 0), isTrue);
      fit.finishSession();
      expect(fit.summaryPrs, 1);
      expect(fit.summaryRecords.single.$2.reps, 7);
      fit.saveAndExit();
    });

    test('the headline changes with what actually happened', () {
      expect(t.finishHeadline(prs: 1, streak: 0, goalHit: false),
          isNot(t.finishHeadline(prs: 0, streak: 0, goalHit: false)));
      expect(t.finishHeadline(prs: 0, streak: 0, goalHit: true),
          isNot(t.finishHeadline(prs: 0, streak: 0, goalHit: false)));
      expect(t.finishHeadline(prs: 2, streak: 0, goalHit: false), t.finishHeadlinePr);
      expect(t.finishBody(prs: 2, streak: 0, goalHit: false), contains('2 '));
      expect(t.finishBody(prs: 2, streak: 0, goalHit: false), isNot(t.finishBody(prs: 1, streak: 0, goalHit: false)));
    });

    test('nothing logged means no fake celebration', () {
      fit.startWorkout();
      fit.toggleMuscle('chest');
      fit.trainContinue();
      fit.startSession();
      fit.finishSession();
      expect(fit.summaryPrs, 0);
      expect(fit.summaryVsLast, isNull);
      fit.saveAndExit();
    });
  });

  group('#287 trofeo en la serie', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.setUnits('kg');
    });

    tearDown(() {
      if (fit.session != null) fit.saveAndExit();
    });

    LoggedSession day(int ago, String id, List<LoggedSet> sets) => LoggedSession(
        DateTime.now().subtract(Duration(days: ago)), 1800, [LoggedExercise(id, 'Bench', 'chest', sets)]);

    test('marca la serie que supera lo de antes y no la primera vez', () {
      final bench = fit.matchExerciseByName('Barbell Bench Press')!.id;
      final first = LoggedSet(8, 80);
      final same = LoggedSet(8, 80);
      final heavier = LoggedSet(3, 90);
      final moreReps = LoggedSet(10, 80);
      fit.sessions.addAll([
        day(4, bench, [first]),
        day(2, bench, [same, heavier]),
        day(1, bench, [moreReps, LoggedSet(5, 60)]),
      ]);
      final records = fit.recordSets;
      expect(records.contains(first), isFalse, reason: 'sin nada antes no hay récord');
      expect(records.contains(same), isFalse);
      expect(records.contains(heavier), isTrue, reason: 'más peso');
      expect(records.contains(moreReps), isTrue, reason: 'más repeticiones con el mismo peso');
      expect(records.length, 2);
    });

    test('#330 más reps con ese peso es récord aunque antes hubiera RPE y ahora no', () {
      final row = fit.matchExerciseByName('Cable Seated Row')!.id;
      final more = LoggedSet(7, 70);
      final backoff = LoggedSet(8, 40);
      final dominated = LoggedSet(5, 70);
      fit.sessions.addAll([
        day(7, row, [LoggedSet(6, 70, rpe: 9.5), LoggedSet(8, 60, rpe: 9)]),
        day(4, row, [LoggedSet(5, 70, rpe: 10), LoggedSet(8, 65, rpe: 8)]),
        day(1, row, [more, backoff, dominated]),
      ]);
      final records = fit.recordSets;
      expect(records.contains(more), isTrue, reason: '70 kg nunca había hecho 7 reps');
      expect(records.contains(backoff), isFalse, reason: 'una serie ligera de descarga no cuenta');
      expect(records.contains(dominated), isFalse, reason: 'menos reps con el mismo peso no es récord');
    });

    test('#400 repetir peso y reps no es récord aunque antes llevara RPE y ahora no', () {
      final raise = fit.matchExerciseByName('Dumbbell Lateral Raise')!.id;
      final again = LoggedSet(8, 20);
      final fewer = LoggedSet(6, 20);
      final more = LoggedSet(10, 20);
      fit.sessions.addAll([
        day(3, raise, [LoggedSet(8, 20, rpe: 10), LoggedSet(8, 20, rpe: 10)]),
        day(1, raise, [again, fewer, more]),
      ]);
      final records = fit.recordSets;
      expect(records.contains(again), isFalse, reason: 'ya había hecho 20 kg × 8');
      expect(records.contains(fewer), isFalse);
      expect(records.contains(more), isTrue, reason: '20 kg × 10 es nuevo');
    });

    test('en el entreno la serie hecha que bate la marca lleva trofeo', () {
      final bench = fit.matchExerciseByName('Barbell Bench Press')!.id;
      fit.sessions.add(day(3, bench, [LoggedSet(8, 80)]));
      final id = fit.createRoutine('Pecho');
      fit.toggleRoutineExercise(id, bench);
      fit.startRoutine(fit.routines.firstWhere((r) => r.id == id));
      fit.setSessionReps(0, 0, 8);
      fit.setSessionWeight(0, 0, 85);
      expect(fit.liveSetIsRecord(0, 0), isFalse, reason: 'aún sin marcar');
      fit.toggleSet(0, 0);
      expect(fit.liveSetIsRecord(0, 0), isTrue);
      fit.setSessionReps(0, 1, 8);
      fit.setSessionWeight(0, 1, 85);
      fit.toggleSet(0, 1);
      expect(fit.liveSetIsRecord(0, 1), isFalse, reason: 'igualar la serie anterior no es récord');
    });
  });

  test('QA-012 the list and the page of a workout count the same records', () {
    fit.resetAllData();
    final bench = fit.matchExerciseByName('Barbell Bench Press')!;
    LoggedSession at(int day, List<double> kg) => LoggedSession(DateTime(2026, 1, day, 10), 600,
        [LoggedExercise(bench.id, bench.name, 'chest', [for (final x in kg) LoggedSet(5, x)])]);
    fit.sessions.addAll([at(1, [100]), at(3, [105, 110]), at(5, [90])]);
    fit.persistNow();
    final listed = fit.recordsBySession();
    for (final s in fit.sessions) {
      expect(listed[s] ?? 0, fit.recordsIn(s));
    }
    expect(listed[fit.sessions[1]], 2);
  });

  test('QA-041 two thousand workouts without weights are counted at once', () {
    fit.resetAllData();
    final bare = [for (final e in kExercises) if (e.equipment == 'Bodyweight') e].take(60).toList();
    LoggedSession at(int day, List<LoggedExercise> done) => LoggedSession(DateTime(2021, 1, 1 + day), 1800, done);
    for (var i = 0; i < 2000; i++) {
      fit.sessions.add(at(i, [
        for (var k = 0; k < 6; k++)
          LoggedExercise(bare[(i + k * 7) % 60].id, 'x', 'chest', [LoggedSet(10, 0), LoggedSet(8 + i % 9, 0)]),
      ]));
    }
    fit.persistNow();
    final clock = Stopwatch()..start();
    expect(fit.recordsBySession(), isNotEmpty);
    expect(clock.elapsedMilliseconds, lessThan(1500));

    final id = bare.first.id;
    expect((fit.exerciseById(id), fit.isRepsOnly(id)), (bare.first, true));
    fit.sessions.add(at(2001, [LoggedExercise(id, 'x', 'chest', [LoggedSet(5, 10)])]));
    fit.persistNow();
    expect(fit.isRepsOnly(id), isFalse, reason: 'done with weight once');
    fit.sessions.removeLast();
    fit.persistNow();
    expect(fit.isRepsOnly(id), isTrue);

    final own = fit.addCustomExercise(name: 'My own move', primary: 'chest', equipment: 'Barbell');
    expect(fit.exerciseById(own)?.name, 'My own move');
    fit.setSecondary(id, ['forearm']);
    expect(fit.exerciseById(id)!.secondary, ['forearm']);
    fit.deleteCustomExercise(own);
    expect((fit.exerciseById(own), fit.exerciseById('none')), (null, null));
  });
}
