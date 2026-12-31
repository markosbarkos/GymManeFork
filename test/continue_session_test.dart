import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/route_track.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class _Heard extends FitState {
  final sent = <LoggedSession>[], gone = <LoggedSession>[];

  @override
  void healthSave(LoggedSession s) => sent.add(s);

  @override
  void healthForget(LoggedSession s) => gone.add(s);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.setUnits('kg');
  });

  tearDown(() {
    if (fit.session != null) fit.saveAndExit();
  });

  Routine routine(List<String> names) {
    final id = fit.createRoutine('Push');
    for (final name in names) {
      fit.toggleRoutineExercise(id, fit.matchExerciseByName(name)!.id);
    }
    return fit.routines.firstWhere((r) => r.id == id);
  }

  test('a rep range from the routine shows as the goal in the live session and survives a restart', () {
    final r = routine(['Barbell Bench Press']);
    final bench = fit.matchExerciseByName('Barbell Bench Press')!.id;
    fit.setPlannedSets(r.id, bench, const [
      PlannedSet(reps: 10, weightKg: 20, kind: SetKind.warmup),
      PlannedSet(reps: 8, repsMax: 12, weightKg: 60),
      PlannedSet(reps: 8, weightKg: 60),
    ]);
    fit.startRoutine(fit.routines.firstWhere((x) => x.id == r.id));
    final sets = fit.session!.exercises.first.sets;
    expect(sets.map((s) => s.goal), [null, '8-12', null]);
    final back = SessionSet.fromJson(sets[1].toJson());
    expect(back.goal, '8-12');
    expect(sets[1].copy().goal, '8-12');
  });

  test('a heavier weight lifted last time is proposed over the routine weight', () {
    final r = routine(['Barbell Bench Press']);
    final bench = fit.matchExerciseByName('Barbell Bench Press')!.id;
    fit.setPlannedSets(r.id, bench, const [
      PlannedSet(reps: 12, weightKg: 50),
      PlannedSet(reps: 12, weightKg: 50),
      PlannedSet(reps: 12, weightKg: 50),
    ]);
    Routine fresh() => fit.routines.firstWhere((x) => x.id == r.id);
    fit.startRoutine(fresh());
    expect(fit.session!.exercises.first.sets.map((s) => s.weight), [50, 50, 50]);
    for (final (i, kg) in [(0, 55.0), (1, 55.0), (2, 50.0)]) {
      fit.setSessionReps(0, i, 10);
      fit.setSessionWeight(0, i, kg);
      fit.toggleSet(0, i);
    }
    fit.finishSession();
    fit.saveAndExit();

    fit.startRoutine(fresh());
    final sets = fit.session!.exercises.first.sets;
    expect(sets.map((s) => s.weight), [55, 55, 50]);
    expect(sets.map((s) => s.reps), [12, 12, 12]);
  });

  test('a lighter weight last time keeps the routine weight', () {
    final r = routine(['Barbell Bench Press']);
    final bench = fit.matchExerciseByName('Barbell Bench Press')!.id;
    fit.setPlannedSets(r.id, bench, const [PlannedSet(reps: 8, weightKg: 60)]);
    Routine fresh() => fit.routines.firstWhere((x) => x.id == r.id);
    fit.startRoutine(fresh());
    fit.setSessionWeight(0, 0, 40);
    fit.toggleSet(0, 0);
    fit.finishSession();
    fit.saveAndExit();

    fit.startRoutine(fresh());
    expect(fit.session!.exercises.first.sets.single.weight, 60);
  });

  test('finishing by mistake can be undone and nothing is lost', () {
    fit.startRoutine(routine(['Barbell Bench Press', 'Barbell Squat']));
    fit.toggleSet(0, 0);
    final pending = fit.session!.exercises.expand((e) => e.sets).where((s) => !s.done).length;
    expect(pending, greaterThan(0));

    fit.finishSession();
    expect(fit.isSessionComplete, isTrue);
    expect(fit.sessions, hasLength(1));

    fit.continueSession();
    expect(fit.isSessionActive, isTrue);
    expect(fit.sessions, isEmpty, reason: 'la entrada guardada por error se quita');
    expect(fit.session!.exercises.expand((e) => e.sets).where((s) => !s.done).length, pending);
    expect(fit.session!.exercises.first.sets.first.done, isTrue);
  });

  test('finishing again leaves a single workout for the day', () {
    fit.startRoutine(routine(['Barbell Bench Press']));
    fit.toggleSet(0, 0);
    fit.finishSession();
    fit.continueSession();
    fit.toggleSet(0, 1);
    fit.finishSession();

    expect(fit.sessions, hasLength(1));
    expect(fit.sessions.single.exercises.single.sets, hasLength(2));
  });

  test('the clock carries on from where it stopped', () {
    fit.startRoutine(routine(['Barbell Bench Press']));
    fit.toggleSet(0, 0);
    fit.finishSession();
    final before = fit.session!.summaryDuration!;
    fit.continueSession();
    expect(fit.sessionElapsed, greaterThanOrEqualTo(before));
  });

  test('an empty finish keeps the history untouched', () {
    final old = LoggedSession(DateTime.now().subtract(const Duration(days: 2)), 1800, [
      LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(8, 60)]),
    ]);
    fit.sessions.add(old);
    fit.startRoutine(routine(['Barbell Squat']));
    fit.finishSession();
    fit.continueSession();
    expect(fit.sessions, [old]);
    expect(fit.isSessionActive, isTrue);
  });

  test('after save and exit there is nothing to continue', () {
    fit.startRoutine(routine(['Barbell Bench Press']));
    fit.toggleSet(0, 0);
    fit.finishSession();
    fit.saveAndExit();
    fit.continueSession();
    expect(fit.session, isNull);
    expect(fit.sessions, hasLength(1));
  });

  test('#264 las fotos del entreno siguen a la sesión aunque se siga entrenando', () async {
    fit.startRoutine(routine(['Barbell Bench Press']));
    fit.toggleSet(0, 0);
    fit.finishSession();
    final first = fit.filedSession!;
    fit.moments.add(Moment(first.date, 'a.jpg'));
    fit.moments.add(Moment(first.date.subtract(const Duration(days: 1)), 'b.jpg'));
    expect(fit.momentsOf(first).map((m) => m.file), ['a.jpg']);

    fit.continueSession();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    fit.toggleSet(0, 1);
    fit.finishSession();
    final again = fit.filedSession!;
    expect(again.date.isAtSameMomentAs(first.date), isFalse);
    expect(fit.momentsOf(again).map((m) => m.file), ['a.jpg']);
    expect(fit.moments.firstWhere((m) => m.file == 'b.jpg').date.isBefore(first.date), isTrue);
  });

  LoggedSession logged() => LoggedSession(
        DateTime.now().subtract(const Duration(days: 2)),
        1800,
        [
          LoggedExercise(fit.matchExerciseByName('Barbell Bench Press')!.id, 'Barbell Bench Press', 'chest', [LoggedSet(8, 60)],
              incline: 3, kcal: 120),
        ],
        hrAvg: 130,
        hrMax: 160,
        deload: true,
        route: RouteTrack(const [RoutePoint(42.98, -81.24), RoutePoint(42.99, -81.25)]),
      );

  test('discarding a workout reopened from the history puts the original back', () {
    final old = logged();
    fit.sessions.add(old);
    fit.resumeLoggedSession(old);
    expect(fit.sessions, isEmpty);
    fit.discardSession();
    expect(fit.sessions, [old]);
    expect(fit.session, isNull);
  });

  test('finishing a reopened workout keeps its route, heart rate and deload', () {
    final old = logged();
    fit.sessions.add(old);
    fit.resumeLoggedSession(old);
    fit.finishSession();
    final again = fit.sessions.single;
    expect(identical(again, old), isFalse);
    expect(again.route, same(old.route));
    expect((again.hrAvg, again.hrMax), (130, 160));
    expect(again.deload, isTrue);
    expect(again.exercises.single.incline, 3);
    expect(again.exercises.single.kcal, 120);

    fit.fileHeart((avg: 140, max: 170));
    expect((again.hrAvg, again.hrMax), (140, 170));
    fit.fileHeart((avg: 90, max: 100));
    expect((again.hrAvg, again.hrMax), (140, 170));
  });

  void restart() {
    final data = jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>;
    fit.saveAndExit();
    fit.sessions.clear();
    fit.loadFromStore(data);
  }

  test('QA-002 a reopened workout survives Android closing the app', () {
    final old = logged();
    fit.sessions.add(old);
    fit.resumeLoggedSession(old);
    restart();
    expect(fit.session, isNotNull);
    expect(fit.sessions, isEmpty);
    fit.discardSession();
    expect(jsonEncode(fit.sessions.single.toJson()), jsonEncode(old.toJson()));

    fit.resumeLoggedSession(fit.sessions.single);
    restart();
    fit.finishSession();
    final again = fit.sessions.single;
    expect((again.hrAvg, again.hrMax), (130, 160));
    expect(again.route?.points, hasLength(2));
    expect(again.exercises.single.kcal, 120);
  });

  test('QA-003 finishing a reopened workout without a single set leaves it as it was', () {
    final old = logged();
    fit.sessions.add(old);
    fit.resumeLoggedSession(old);
    for (final st in fit.session!.exercises.single.sets) {
      st.done = false;
    }
    fit.finishSession();
    expect(fit.sessions, [old]);
    fit.continueSession();
    expect(fit.sessions, isEmpty);
    fit.discardSession();
    expect(fit.sessions, [old]);
  });

  test('QA-014 a reopened workout does not move the rotation again', () {
    final ids = [for (final n in ['A', 'B', 'C']) fit.createRoutine(n)];
    final bench = fit.matchExerciseByName('Barbell Bench Press')!;
    for (final id in ids) {
      fit.toggleRoutineExercise(id, bench.id);
    }
    fit.rotation = true;
    fit.rotationIds.addAll([ids[0], ids[1], ids[0], ids[2]]);
    fit.rotationNextId = ids[2];
    final s = LoggedSession(DateTime.now(), 600, [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 40)])],
        routineId: ids[0]);
    fit.sessions.add(s);
    fit.resumeLoggedSession(s);
    fit.finishSession();
    expect(fit.rotationNextId, ids[2]);
  });

  test('QA-019 keep training takes the first part out of Health Connect again', () {
    final app = _Heard();
    app.startWithExercise(app.matchExerciseByName('Barbell Bench Press')!.id);
    app.session!.exercises.single.sets.first.done = true;
    app.finishSession();
    final first = app.sessions.single;
    expect(app.sent, [first]);
    expect(app.gone, isEmpty);
    app.continueSession();
    expect(app.gone, [first]);
    app.finishSession();
    expect(app.sent, hasLength(2));
    app.saveAndExit();
  });

  test('QA-060 "Finish session" tapped twice saves one workout', () async {
    final app = _Heard();
    app.startPicking(on: todayDate());
    app.togglePick(app.matchExerciseByName('Barbell Bench Press')!.id);
    app.startSession();
    app.toggleSet(0, 0);
    app
      ..finishSession()
      ..finishSession();
    expect((app.sessions.length, app.sent.length, app.isSessionComplete), (1, 1, true));
    expect(app.totalSets, 1);
    app
      ..saveAndExit()
      ..saveAndExit();
    expect((app.sessions.length, app.route), (1, 'home'));
    final back = FitState()..loadFromStore(jsonDecode(jsonEncode(app.toJson())) as Map<String, dynamic>);
    expect((back.sessions.length, back.totalSets, back.session), (1, 1, null));
  });

  test('QA-064 changing an old workout keeps the weight picked for next time', () {
    final old = logged(), bench = old.exercises.single.id;
    fit.sessions.add(old);
    fit.setNextKg(bench, 72.5);
    fit.resumeLoggedSession(old);
    fit.finishSession();
    expect(fit.nextKg[bench], 72.5);
    fit.saveAndExit();
    fit.startWithExercise(bench);
    expect(fit.session!.exercises.single.sets.first.weight, 72.5);
    fit.session!.exercises.single.sets.first.done = true;
    fit.finishSession();
    expect(fit.nextKg, isEmpty);
  });

  test('QA-066 a workout written down for today is not dated in the future', () {
    final now = DateTime.now();
    fit.startPicking(on: todayDate());
    fit.togglePick(fit.matchExerciseByName('Barbell Bench Press')!.id);
    fit.startSession();
    expect(fit.session!.loggedAt!.isAfter(DateTime.now()), isFalse);
    fit.toggleSet(0, 0);
    fit.setManualMinutes(5);
    fit.finishSession();
    final s = fit.sessions.single;
    expect((s.durationSec, s.dayKey), (300, todayDate()));
    if (now.hour > 0) {
      expect(s.date.isAfter(DateTime.now()), isFalse);
      expect(fit.muscleRests(), contains('chest'));
    }
    fit.saveAndExit();
    fit.startPicking(on: shiftDays(todayDate(), -3));
    fit.togglePick(fit.matchExerciseByName('Barbell Bench Press')!.id);
    fit.startSession();
    expect(fit.session!.loggedAt, atClock(shiftDays(todayDate(), -3), 12, 0));
  });

  test('QA-069n a changed name, set or rep count of a saved workout reaches Health Connect', () {
    final app = _Heard();
    final bench = app.matchExerciseByName('Barbell Bench Press')!, squat = app.matchExerciseByName('Barbell Squat')!;
    final s = LoggedSession(DateTime.now().subtract(const Duration(days: 1)), 1800, [
      LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60), LoggedSet(8, 60)]),
      LoggedExercise(squat.id, squat.name, 'quads', [LoggedSet(5, 80)]),
    ]);
    app.sessions.addAll([LoggedSession(DateTime.now().subtract(const Duration(days: 9)), 1800, []), s]);
    final e = s.exercises.first;
    int repsOf() => app.healthWorkoutSegments(s).first['reps'] as int;
    expect(repsOf(), 16);
    app
      ..bumpLoggedReps(e, 0, 2)
      ..addLoggedSet(e)
      ..removeLoggedSet(s, e, 0)
      ..renameSession(s, 'Legs');
    expect((app.sent.length, app.sent.toSet().single, app.gone.length), (4, s, 0));
    expect(repsOf(), 16);
    app.deleteSession(s);
    expect((app.sent.length, app.gone.single), (4, s));
  });
}
