import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/route_track.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'storage_rig.dart';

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

  test('QA-169b a start later than now is not taken for a workout of today', () {
    fit.startPicking(on: todayDate());
    fit.togglePick(fit.matchExerciseByName('Barbell Bench Press')!.id);
    fit.startSession();
    fit.setManualStart(23 * 60 + 55);
    final now = DateTime.now(), late = now.hour == 23 && now.minute >= 55;
    expect(late || !fit.session!.loggedAt!.isAfter(now), isTrue);
    expect(dayOf(fit.manualStart!), todayDate());
    fit.setManualStart(0);
    expect(fit.manualStart, todayDate());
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

  test('QA-230 two workouts written down for the same time both stay when one is opened again', () async {
    LoggedSession at(String id, double kg) => LoggedSession(
        atClock(shiftDays(todayDate(), -3), 12, 0), 1800, [LoggedExercise(id, fit.exerciseById(id)!.name, 'chest', [LoggedSet(5, kg)])]);
    List<double> kept() => [for (final s in fit.sessions) s.exercises.single.sets.single.weight]..sort();
    for (final leave in [fit.finishSession, fit.discardSession]) {
      for (final restore in [false, true]) {
        for (final again in [false, true]) {
          fit.sessions
            ..clear()
            ..addAll([at('EIeI8Vf', 60), at('EIeI8Vf', 70)]);
          final backup = jsonDecode(jsonEncode(fit.backupState())) as Map<String, dynamic>;
          fit.resumeLoggedSession(fit.sessions.first);
          if (again) {
            fit
              ..finishSession()
              ..continueSession();
          }
          if (restore) fit.applyBackup(backup);
          leave();
          fit.saveAndExit();
          expect(kept(), [60, 70], reason: 'restore $restore, again $again');
        }
      }
    }
  });

  test('QA-070 "Keep training" after "Continue" in the history can still be thrown away without losing the workout', () {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!;
    final ids = [for (final n in ['A', 'B', 'C']) app.createRoutine(n)];
    for (final id in ids) {
      app.toggleRoutineExercise(id, bench.id);
    }
    app.rotation = true;
    app.rotationIds.addAll(ids);
    app.rotationNextId = ids[0];
    final old = LoggedSession(DateTime.now().subtract(const Duration(days: 3)), 1800,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])], routineId: ids[1]);
    app
      ..sessions.add(old)
      ..resumeLoggedSession(old)
      ..finishSession()
      ..continueSession()
      ..finishSession();
    expect((app.sessions.length, app.rotationNextId), (1, ids[0]));
    app
      ..continueSession()
      ..discardSession();
    expect((app.sessions.length, app.sessions.single.date, app.totalSets), (1, old.date, 1));
    expect(app.gone, isEmpty);
  });

  test('QA-071 a workout of last night that ended after midnight opens as a page to change, not as finished', () {
    final today = todayDate(), bench = fit.matchExerciseByName('Barbell Bench Press')!;
    final late = LoggedSession(DateTime(today.year, today.month, today.day, 0, 0, 1), 1800,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])]);
    fit.sessions.add(late);
    fit.resumeLoggedSession(late);
    expect((fit.session!.manual, fit.guiding, fit.manualMinutes), (true, false, 30));
    expect(fit.manualStart, late.day);
    fit.finishSession();
    expect((fit.sessions.single.date, fit.sessions.single.dayKey), (late.date, shiftDays(today, -1)));
  });

  test('QA-072 a workout of today that goes on ends when it really ends', () {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!, squat = app.matchExerciseByName('Barbell Squat')!;
    LoggedSession old() => LoggedSession(DateTime.now().subtract(const Duration(seconds: 3)), 1,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])]);
    final first = old();
    app
      ..sessions.add(first)
      ..resumeLoggedSession(first)
      ..finishSession();
    expect((app.sessions.single.date, app.gone.length), (first.date, 0));
    app
      ..saveAndExit()
      ..sessions.clear();
    final again = old();
    app
      ..sessions.add(again)
      ..resumeLoggedSession(again)
      ..addExerciseToSession(squat.id)
      ..guideSkip()
      ..finishSession();
    final s = app.sessions.single;
    expect(s.exercises.map((e) => e.sets.length), [1, 1]);
    expect(DateTime.now().difference(s.date).inMilliseconds, lessThan(1500));
    expect(s.date.isAfter(again.date), isTrue);
    expect((app.gone.single, app.sent.last), (again, s));
    app.saveAndExit();
  });

  test('QA-160 a workout of today that went on keeps its new end after "Keep training"', () async {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!, squat = app.matchExerciseByName('Barbell Squat')!;
    final old = LoggedSession(DateTime.now().subtract(const Duration(minutes: 1)), 1,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])]);
    app
      ..sessions.add(old)
      ..resumeLoggedSession(old)
      ..addExerciseToSession(squat.id)
      ..guideSkip()
      ..finishSession();
    final end = app.sessions.single.date;
    expect(end.isAfter(old.date), isTrue);
    app.continueSession();
    await app.persistNow();
    final back = FitState()..loadFromStore(Store.instance.load());
    addTearDown(back.saveAndExit);
    for (final a in [app, back]) {
      a.finishSession();
      expect(a.sessions.single.date.difference(end).inSeconds.abs(), lessThan(1));
      expect(a.sessions.single.exercises.map((e) => e.sets.length), [1, 1]);
    }
    app.saveAndExit();
  });

  test('QA-160b opening a workout of today only to change it does not make it longer', () async {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!;
    final old = LoggedSession(DateTime.now().subtract(const Duration(seconds: 5)), 2,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])]);
    app
      ..sessions.add(old)
      ..resumeLoggedSession(old)
      ..setSessionWeight(0, 0, 65);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    app.finishSession();
    final s = app.sessions.single;
    expect((s.date, s.durationSec, s.exercises.single.sets.single.weight), (old.date, 2, 65.0));
    expect((app.session!.summaryDuration, app.gone.length), (2, 0));
    app
      ..continueSession()
      ..finishSession();
    expect((app.sessions.single.date, app.sessions.single.durationSec), (old.date, 2));
    app.saveAndExit();
  });

  test('QA-160d opening a workout of today only to change it keeps the numbers of the band', () {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!;
    final old = LoggedSession(DateTime.now().subtract(const Duration(seconds: 5)), 2,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])],
        hrAvg: 120, hrMax: 150, kcal: 80, oxygen: 97, split: true, band: BandHeart.all);
    app
      ..sessions.add(old)
      ..resumeLoggedSession(old)
      ..setSessionWeight(0, 0, 65)
      ..finishSession();
    final s = app.sessions.single;
    expect((s.hrAvg, s.hrMax, s.kcal, s.oxygen, s.split, s.band), (120, 150, 80, 97, true, BandHeart.all));
    app.saveAndExit();
  });

  test('QA-202 opening a workout of today only to look at it leaves its muscle rest alone', () {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!;
    for (final level in [0, 1, 2]) {
      app
        ..level = level
        ..sessions.clear()
        ..sessions.add(LoggedSession(DateTime.now().subtract(const Duration(hours: 2)), 1800, [
          LoggedExercise(bench.id, bench.name, 'chest', [for (var i = 0; i < 5; i++) LoggedSet(8, 60, rpe: 9.5)]),
        ]));
      final before = app.muscleRests()['chest']!;
      app.resumeLoggedSession(app.sessions.single);
      app.finishSession();
      final after = app.muscleRests()['chest']!;
      expect((app.sessions.single.level, after.effort, after.ready), (null, before.effort, before.ready));
      app
        ..continueSession()
        ..finishSession();
      expect(app.muscleRests()['chest']!.ready, before.ready);
      app.saveAndExit();
    }
  });

  test('QA-203 a folder sync at the end of a workout that went on does not move its end', () async {
    final app = _Heard(), bench = app.matchExerciseByName('Barbell Bench Press')!, squat = app.matchExerciseByName('Barbell Squat')!;
    app.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(minutes: 1)), 1,
        [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])]));
    app
      ..resumeLoggedSession(app.sessions.single)
      ..addExerciseToSession(squat.id)
      ..guideSkip()
      ..finishSession();
    final end = app.sessions.single.date;
    app.applyBackup(jsonDecode(jsonEncode(app.backupState())) as Map<String, dynamic>);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    app
      ..continueSession()
      ..finishSession();
    expect(app.sessions.single.date, end);
    app
      ..continueSession()
      ..addExerciseToSession(app.matchExerciseByName('Pull-up')!.id)
      ..guideSkip()
      ..finishSession();
    expect(app.sessions.single.date.difference(end).inMilliseconds, greaterThan(1100), reason: 'a new set is a new end');
    app.saveAndExit();
  });

  test('QA-160c a workout that Health Connect refused still gets there after "Continue" and throwing that away', () async {
    final rig = StorageRig();
    await rig.open();
    addTearDown(rig.close);
    fit.hcWrite = true;
    final bench = fit.matchExerciseByName('Barbell Bench Press')!;
    for (final keepSets in [true, false]) {
      final s = LoggedSession(DateTime.now().subtract(Duration(minutes: keepSets ? 90 : 9)), 60,
          [LoggedExercise(bench.id, bench.name, 'chest', [LoggedSet(8, 60)])]);
      fit.sessions.add(s);
      rig.refuseHealth = true;
      fit.healthSave(s);
      await rig.settle();
      rig.refuseHealth = false;
      fit.resumeLoggedSession(s);
      await fit.refreshHealth();
      if (keepSets) {
        fit.discardSession();
      } else {
        fit
          ..toggleSet(0, 0)
          ..finishSession()
          ..saveAndExit();
      }
      await fit.refreshHealth();
      await rig.settle();
      expect(fit.sessions.length, keepSets ? 1 : 2);
      expect(rig.workouts.length, fit.sessions.length);
    }
  });

  test('QA-073 a forgotten workout of an earlier day leaves the next weight and the rotation alone', () {
    final bench = fit.matchExerciseByName('Barbell Bench Press')!.id;
    final ids = [for (final n in ['A', 'B', 'C']) fit.createRoutine(n)];
    for (final id in ids) {
      fit.toggleRoutineExercise(id, bench);
    }
    fit.rotation = true;
    fit.rotationIds.addAll(ids);
    fit.rotationNextId = ids[1];
    fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(days: 1)), 600,
        [LoggedExercise(bench, 'Barbell Bench Press', 'chest', [LoggedSet(8, 70)])], routineId: ids[0]));
    fit.setNextKg(bench, 72.5);
    void write(int daysAgo) {
      fit.startRoutine(fit.routineById(ids[2])!, on: shiftDays(todayDate(), -daysAgo));
      fit.toggleSet(0, 0);
      fit.finishSession();
      fit.saveAndExit();
    }

    write(5);
    expect((fit.sessions.length, fit.nextKg[bench], fit.rotationNextId), (2, 72.5, ids[1]));
    write(0);
    expect((fit.sessions.length, fit.nextKg[bench], fit.rotationNextId), (3, null, ids[0]));
  });

  test('QA-074 opening an old workout by time again does not make the next one lighter', () {
    fit.setBySets(false);
    final press = fit.matchExerciseByName('Dumbbell Bench Press')!.id;
    List<double> next() {
      fit.startWithExercise(press);
      final kg = [for (final st in fit.session!.exercises.single.sets) st.weight];
      fit.discardSession();
      return kg;
    }

    fit.startWithExercise(press);
    for (final st in fit.session!.exercises.single.sets) {
      st
        ..reps = st.reps - 4
        ..done = true;
    }
    fit.finishSession();
    fit.saveAndExit();
    final before = next(), was = jsonEncode(fit.sessions.single.exercises.single.toJson());
    fit.resumeLoggedSession(fit.sessions.single);
    fit.finishSession();
    fit.saveAndExit();
    expect(jsonEncode(fit.sessions.single.exercises.single.toJson()), was);
    expect(next(), before);
    fit.setBySets(true);
  });

  test('QA-076 a workout being written down does not get longer while the app is closed', () {
    fit.startPicking(on: shiftDays(todayDate(), -2));
    fit.togglePick(fit.matchExerciseByName('Barbell Bench Press')!.id);
    fit.startSession();
    fit.setManualMinutes(30);
    fit.toggleSet(0, 0);
    final data = jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>;
    if (data['liveStart'] != null) data['liveStart'] = DateTime.now().subtract(const Duration(hours: 7)).toIso8601String();
    fit.loadFromStore(data);
    expect(fit.manualMinutes, 30);
    fit.finishSession();
    expect(fit.sessions.single.durationSec, 1800);
  });

  test('QA-183 a finished workout that is only opened again keeps its length when the app stays closed for hours', () {
    final guided = fit.guided;
    addTearDown(() => fit.guided = guided);
    for (final (mode, back) in [(false, 1), (false, 0), (true, 1), (true, 0)]) {
      fit.guided = mode;
      fit.sessions
        ..clear()
        ..add(LoggedSession(DateTime.now().subtract(Duration(days: back, minutes: 1)), 60, [
          LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(8, 60)]),
        ]));
      fit.resumeLoggedSession(fit.sessions.single);
      final data = jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>;
      data['liveStart'] = DateTime.now().subtract(const Duration(hours: 7)).toIso8601String();
      fit.loadFromStore(data);
      expect(fit.route, 'home', reason: '$mode $back');
      fit.finishSession();
      expect(fit.sessions.single.durationSec, 60, reason: '$mode $back');
      fit.saveAndExit();
    }
  });

  test('QA-077 a workout of the band that gets a name or another length is not sent to Health Connect as a second one', () {
    LoggedSession imported(_Heard app) {
      final from = DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000 * 1000.0;
      app.hcWorkouts = true;
      app.importWatchWorkouts([[from, from + 1800000, 0]]);
      expect(app.isWatchImport(app.sessions.single), isTrue);
      return app.sessions.single;
    }

    for (final change in <void Function(_Heard, LoggedSession)>[
      (app, s) => app.renameSession(s, 'Park'),
      (app, s) => app.setSessionDuration(s, 1500),
      (app, s) => app.bumpLoggedSec(s.exercises.single, 0, 1),
      (app, s) => app.addLoggedSet(s.exercises.single),
    ]) {
      final app = _Heard();
      change(app, imported(app));
      expect(app.sent, isEmpty);
    }
  });
}
