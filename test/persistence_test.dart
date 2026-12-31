import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/note.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/profile.dart';
import 'package:gymmane/models/route_track.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  SharedPreferences? kept;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    kept ??= await SharedPreferences.getInstance();
    fit.saveAndExit();
    fit.sessions.clear();
    fit.bodyweight.clear();
    fit.favorites.clear();
    fit.notes.clear();
    fit.checkins.clear();
    fit.routines.clear();
    fit.weeklyPlan.clear();
    fit.customExercises.clear();
    fit.profile = Profile();
    fit.setUnits('kg');
    fit.progressStep.clear();
    fit.autoWarmup.clear();
    fit.logRpe = false;
    fit.showFocus = true;
    fit.smartReminder = false;
    fit.trainReminderMin = null;
  });

  void fillEverything() {
    fit.updateProfile(name: 'Alex', sex: 'male');
    fit.setRestSeconds(120);
    fit.setUnits('lb');
    fit.toggleFavorite(kFirstId);
    fit.saveNote(
        exerciseId: kFirstId,
        date: DateTime.now(),
        kind: NoteKind.plan,
        text: 'Subir 2.5 kg la próxima');
    fit.addBodyweight(74.5, note: 'Tras la semana de descarga');
    fit.setMiniRest(25);
    fit.setExerciseUnits(kFirstId, 'kg');
    final r = fit.createRoutine('Empuje');
    fit.toggleRoutineExercise(r, kFirstId);
    fit.assignRoutineToDay(1, r);
    fit.addCustomExercise(name: 'Mi ejercicio', primary: 'chest', equipment: 'Other');
    fit.toggleProgress(kFirstId);
    fit.toggleAutoWarmup(kFirstId);
    fit.toggleLogRpe();
    fit.setLevel(2);
    fit.toggleFocusCard();
    fit.setBgDim(0.72);
    fit.setTrainReminder(7 * 60 + 45);
    fit.setSmartReminder(true);
    fit.toggleChain(r, kFirstId);
    fit.setRoutineGroup(r, 'PPL');
    fit.bumpRoutineSets(r, kFirstId, 2);

    fit.startWorkout();
    fit.toggleMuscle('chest');
    fit.trainContinue();
    fit.startSession();
    fit.setSessionReps(0, 0, 10);
    fit.setSessionWeight(0, 0, 60);
    fit.toggleSet(0, 0);
    fit.finishSession();
    fit.saveAndExit();
  }

  void expectEverythingIsThere() {
    expect(fit.profile.name, 'Alex');
    expect(fit.restSeconds, 120);
    expect(fit.units, 'lb');
    expect(fit.favorites[kFirstId], true);
    expect(fit.notesFor(kFirstId).first.text, 'Subir 2.5 kg la próxima');
    expect(fit.notesFor(kFirstId).first.kind, NoteKind.plan);
    expect(fit.latestBodyweight!.kg, closeTo(74.5, 0.001));
    expect(fit.latestBodyweight!.note, 'Tras la semana de descarga');
    expect(fit.miniRestSeconds, 25);
    expect(fit.unitsFor(kFirstId), 'kg', reason: 'la app va en lb y este ejercicio en kg');
    expect(fit.routines.single.name, 'Empuje');
    expect(fit.routines.single.exerciseIds, [kFirstId]);
    expect(fit.weeklyPlan[1], fit.routines.single.id);
    expect(fit.customExercises.single.name, 'Mi ejercicio');
    expect(fit.sessions.single.exercises.single.sets.single.reps, 10);
    expect(fit.hasProgress(kFirstId), isTrue);
    expect(fit.warmsUp(kFirstId), isTrue);
    expect(fit.logRpe, isTrue);
    expect(fit.level, 2);
    expect(fit.showFocus, isFalse);
    expect(fit.bgDim, 0.72);
    expect(fit.trainReminderMin, 7 * 60 + 45);
    expect(fit.smartReminder, isTrue);
    expect(fit.routines.single.chained, contains(kFirstId));
    expect(fit.routines.single.group, 'PPL');
    expect(fit.routineSets(fit.routines.single, kFirstId), 5);
  }

  test('everything survives a restart', () async {
    fillEverything();
    await pumpEventQueue();
    fit.loadFromStore();
    expectEverythingIsThere();
  });

  test('a backup round-trips through export and import', () {
    fillEverything();
    final backup = fit.exportJson();

    fit.sessions.clear();
    fit.favorites.clear();
    fit.routines.clear();
    fit.profile = Profile();

    expect(fit.importJson(backup), true);
    expectEverythingIsThere();
  });

  test('rubbish input is refused instead of wiping your data', () {
    fillEverything();
    for (final junk in ['', 'nope', '[]', '{oops', '{"a":1']) {
      expect(fit.importJson(junk), false, reason: 'con "$junk"');
    }
    expectEverythingIsThere();
  });

  test('a backup from an empty install imports without blowing up', () {
    final empty = fit.exportJson();
    expect(fit.importJson(empty), true);
    expect(fit.sessions, isEmpty);
    expect(fit.profile.name, kDefaultName);
  });

  test('one damaged part does not stop the app from opening, and a copy is kept', () async {
    fillEverything();
    fit.persistNow();
    final data = Store.instance.load();
    expect(data['sessions'], isNotEmpty);
    final bad = jsonEncode({...data, 'routines': [5], 'weeklyPlan': {'x': 3}});
    await kept!.setString('gymmane_v1', bad);
    fit.sessions.clear();
    fit.openStore();
    expect(fit.dataLost, isTrue);
    expect(fit.sessions.length, (data['sessions'] as List).length);
    expect(fit.restSeconds, 120);
    expect(fit.routines, isEmpty);
    expect(Store.instance.aside, bad);
    fit.dataLost = false;
  });

  test('data that cannot be read at all is set aside before starting again', () async {
    await kept!.setString('gymmane_v1', '{"sessions":[{"d":');
    expect(Store.instance.unreadable, isTrue);
    fit.openStore();
    expect(fit.dataLost, isTrue);
    expect(Store.instance.aside, '{"sessions":[{"d":');
    fit.dataLost = false;
  });

  test('a healthy start says nothing', () {
    fillEverything();
    fit.persistNow();
    fit.openStore();
    expect(fit.dataLost, isFalse);
    expect(fit.restSeconds, 120);
  });

  test('old backups with the previous notes format still load', () {

    const old = '{"notes":{"abc":"vieja nota"},"profile":{"name":"Legacy"},"sessions":[]}';
    expect(fit.importJson(old), true);
    expect(fit.profile.name, 'Legacy');
    expect(fit.notesFor('abc').single.text, 'vieja nota');
  });

  test('a session is only stored once it has a completed set', () {
    fit.startWorkout();
    fit.toggleMuscle('chest');
    fit.trainContinue();
    fit.startSession();
    fit.finishSession();
    expect(fit.sessions, isEmpty, reason: 'nada marcado = nada que guardar');

    fit.startSession();
    fit.toggleSet(0, 0);
    fit.finishSession();
    expect(fit.sessions.length, 1);
    fit.saveAndExit();
  });

  test('deleting a custom exercise cleans it out of routines and favourites', () {
    final id = fit.addCustomExercise(name: 'Temporal', primary: 'chest', equipment: 'Other');
    final r = fit.createRoutine('R');
    fit.toggleRoutineExercise(r, id);
    fit.toggleFavorite(id);

    fit.deleteCustomExercise(id);
    expect(fit.customExercises, isEmpty);
    expect(fit.routines.single.exerciseIds, isEmpty, reason: 'no debe quedar un id fantasma');
    expect(fit.favorites.containsKey(id), false);
  });

  test('deleting a routine unassigns it from the week', () {
    final r = fit.createRoutine('R');
    fit.assignRoutineToDay(3, r);
    fit.deleteRoutine(r);
    expect(fit.weeklyPlan[3], isNull);
    expect(fit.todayRoutine, isNull);
  });

  group('#265 guardado con caché', () {
    Map<String, dynamic> stored() {
      final raw = jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>;
      return raw;
    }

    void same() {
      fit.persistNow();
      expect(jsonEncode(Store.instance.load()), jsonEncode(stored()));
    }

    test('lo guardado es igual que toJson, también tras editar entrenos y comidas', () {
      for (var i = 0; i < 5; i++) {
        fit.sessions.add(LoggedSession(DateTime(2026, 3, 1 + i, 18), 3600, [
          LoggedExercise(kFirstId, 'Bench', 'chest', [LoggedSet(8, 60), LoggedSet(6, 70)]),
        ]));
      }
      final food = fit.saveFood(name: 'Avena', macros: const Macros(kcal: 380, protein: 13, carbs: 60, fat: 7));
      fit.logFood(food, meal: Meal.breakfast);
      same();

      fit.sessions[1].name = 'Pierna';
      same();
      fit.sessions[2].durationSec = 100;
      same();
      fit.sessions[3].exercises.first.sets[0] = LoggedSet(10, 65, rpe: 8);
      same();
      fit.sessions[3].exercises.first.sets.add(LoggedSet(5, 75));
      same();
      fit.sessions[4].exercises.first.incline = 3;
      same();
      fit.sessions[0].exercises.add(LoggedExercise(kFirstId, 'Bench', 'chest', [LoggedSet(1, 1)]));
      same();
      fit.sessions.removeAt(2);
      same();
      fit.logFood(food, servings: 2, meal: Meal.lunch);
      same();
      fit.foodLog.removeAt(0);
      same();
    });

    test('stars, strain and a route added after the first save are stored too', () {
      fit.sessions.add(LoggedSession(DateTime(2026, 3, 1, 18), 1800, [
        LoggedExercise(kFirstId, 'Bench', 'chest', [LoggedSet(8, 60)]),
      ]));
      same();
      final s = fit.sessions.single;
      fit.feelSession(s, stars: true, value: 4.5);
      same();
      fit.feelSession(s, stars: false, value: 3);
      same();
      s.route = RouteTrack(const [RoutePoint(42.98, -81.24), RoutePoint(42.99, -81.25)]);
      same();

      final back = LoggedSession.fromJson((Store.instance.load()['sessions'] as List).single as Map<String, dynamic>);
      expect(back.stars, 4.5);
      expect(back.strain, 3);
      expect(back.route, isNotNull);
    });

    test('un NaN no rompe el guardado', () {
      fit.sessions.add(LoggedSession(DateTime(2026, 3, 1, 18), 60, [
        LoggedExercise(kFirstId, 'Bench', 'chest', [LoggedSet(8, double.nan)]),
      ]));
      fit.persistNow();
      final back = Store.instance.load();
      expect(((back['sessions'] as List).single as Map)['ex'], isNotEmpty);
    });
  });

  test('QA-004 every later change of a saved workout is saved, not only the first version', () async {
    LoggedSession fresh() => LoggedSession(DateTime(2026, 6, 1, 10), 1800, [
          LoggedExercise(kFirstId, 'x', 'chest', [LoggedSet(5, 50)]),
        ]);
    final changes = <String, void Function(LoggedSession)>{
      'date': (s) => s.date = DateTime(2026, 6, 2, 10),
      'length': (s) => s.durationSec = 60,
      'name': (s) => s.name = 'N',
      'heart': (s) => s.hrAvg = 120,
      'peak': (s) => s.hrMax = 150,
      'calories': (s) => s.kcal = 200,
      'oxygen': (s) => s.oxygen = 97,
      'split': (s) => s.split = true,
      'course': (s) => s.course = 3,
      'felt': (s) => s.felt = 1,
      'band': (s) => s.band = BandHeart.all,
      'sleep': (s) => s.sleep = 3,
      'energy': (s) => s.energy = 4,
      'stars': (s) => s.stars = 4.5,
      'strain': (s) => s.strain = 2,
      'incline': (s) => s.exercises.single.incline = 3,
      'calories of an exercise': (s) => s.exercises.single.kcal = 80,
      'heart of an exercise': (s) => s.exercises.single.heart = 130,
      'peak of an exercise': (s) => s.exercises.single.peak = 160,
      'oxygen of an exercise': (s) => s.exercises.single.oxygen = 96,
      'a set': (s) => s.exercises.single.sets.add(LoggedSet(6, 50)),
    };
    for (final MapEntry(key: what, value: change) in changes.entries) {
      final s = fresh();
      fit.sessions
        ..clear()
        ..add(s);
      await fit.persistNow();
      final before = jsonEncode(s.toJson());
      change(s);
      expect(jsonEncode(s.toJson()), isNot(before), reason: what);
      await fit.persistNow();
      final saved = (Store.instance.load()['sessions'] as List).single;
      expect(jsonEncode(saved), jsonEncode(s.toJson()), reason: what);
    }
  });

  test('QA-475 the old switch for Christmas is forgotten, everything else of that data stays', () async {
    fit.sessions.add(LoggedSession(DateTime(2026, 12, 24, 10), 900, [
      LoggedExercise(kFirstId, 'x', 'chest', [LoggedSet(5, 50)]),
    ]));
    await fit.persistNow();
    final old = {...Store.instance.load(), 'festiveOff': true};
    fit.resetAllData();
    fit.loadFromStore(old);
    expect(fit.sessions.single.exercises.single.id, kFirstId);
    await fit.persistNow();
    expect(Store.instance.load().containsKey('festiveOff'), isFalse);
  });
}

final kFirstId = fit.allExercises.first.id;
