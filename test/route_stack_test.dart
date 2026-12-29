import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.notes.clear();
    fit.sessions.clear();
    fit.resetRoute('home');
  });

  String exId() => fit.allExercises.first.id;

  test('going back from an exercise returns to where you came from', () {
    fit.goExercises();
    fit.openExercise(exId());
    expect(fit.handleBack(), isTrue);
    expect(fit.route, 'exercises');
  });

  test('a similar exercise opens on top and back returns to the first one', () {
    final a = fit.allExercises[0].id;
    final b = fit.allExercises[1].id;
    final c = fit.allExercises[2].id;
    fit.goExercises();
    fit.openExercise(a);
    fit.openExercise(b);
    fit.openExercise(c);
    expect(fit.activeExerciseId, c);
    fit.handleBack();
    expect((fit.route, fit.activeExerciseId), ('exercise-detail', b));
    fit.handleBack();
    expect((fit.route, fit.activeExerciseId), ('exercise-detail', a));
    fit.handleBack();
    expect(fit.route, 'exercises');
    fit.openExercise(c);
    fit.handleBack();
    expect(fit.route, 'exercises');
  });



  test('a routine opened from home goes back home', () {
    fit.goHome();
    fit.openRoutine(fit.createRoutine());
    fit.handleBack();
    expect(fit.route, 'home');
  });

  test('a routine opened from the routines list goes back to the list', () {
    fit.goHome();
    fit.goRoutines();
    final id = fit.createRoutine();
    fit.openRoutine(id);
    fit.openRoutine(fit.duplicateRoutine(id));
    fit.closeRoutineEdit();
    expect(fit.route, 'routines');
    fit.handleBack();
    expect(fit.route, 'home');
  });

  test('a route never comes back to itself', () {
    fit.goSettings();
    fit.goPlaces();
    fit.goPlaces();
    fit.backFromPlaces();
    expect(fit.route, 'settings');
  });

  test('back opens the page before, not home', () {
    fit.goExercises();
    fit.goProgress();
    fit.goSettings();
    for (final before in ['progress', 'exercises', 'home']) {
      expect(fit.handleBack(), isTrue);
      expect(fit.route, before);
    }
    expect(fit.handleBack(), isFalse, reason: 'nothing before it, so the app closes');
  });

  test('going home by its tab still goes back to the last page', () {
    fit.goProgress();
    fit.goHome();
    expect(fit.handleBack(), isTrue);
    expect(fit.route, 'progress');
    expect(fit.handleBack(), isTrue);
    expect(fit.route, 'home');
    expect(fit.handleBack(), isFalse);
  });

  test('going between two tabs many times is not a long way back', () {
    for (var i = 0; i < 40; i++) {
      fit.goExercises();
      fit.goProgress();
    }
    var steps = 0;
    while (fit.handleBack()) {
      steps++;
    }
    expect((fit.route, steps), ('home', 2));
  });

  test('back opens the same exercise again after other pages', () {
    final a = fit.allExercises[0].id;
    final b = fit.allExercises[1].id;
    fit.goExercises();
    fit.openExercise(a);
    fit.goProgress();
    fit.goHistory();
    fit.openExercise(b);
    fit.handleBack();
    expect(fit.route, 'history');
    fit.handleBack();
    expect(fit.route, 'progress');
    fit.handleBack();
    expect((fit.route, fit.activeExerciseId), ('exercise-detail', a));
    fit.handleBack();
    expect(fit.route, 'exercises');
  });

  test('back leaves out what is gone', () {
    fit.goHistory();
    final s = LoggedSession(DateTime.now(), 600, [
      LoggedExercise(exId(), 'x', 'chest', [LoggedSet(8, 40)]),
    ]);
    fit.sessions.add(s);
    fit.openWorkout(s);
    fit.goExercises();
    fit.sessions.clear();
    fit.handleBack();
    expect(fit.route, 'history');

    fit.goRoutines();
    final id = fit.createRoutine();
    fit.openRoutine(id);
    fit.goProgress();
    fit.deleteRoutine(id);
    fit.handleBack();
    expect(fit.route, 'routines');
  });

  test('a workout goes back to where it was started', () {
    fit.goExercises();
    fit.openExercise(exId());
    fit.startWithExercise(exId());
    expect(fit.route, 'session');
    fit.parkSession();
    expect((fit.route, fit.activeExerciseId, fit.sessionParked), ('exercise-detail', exId(), true));
    fit.startWithExercise(exId());
    expect(fit.route, 'session');
    fit.saveAndExit();
    expect(fit.route, 'exercise-detail');
    fit.handleBack();
    expect(fit.route, 'exercises');
  });

  test('picking exercises for a workout is not a page to go back to', () {
    fit.goProgress();
    fit.startPicking();
    expect(fit.route, 'train');
    fit.startWithExercise(exId());
    expect(fit.route, 'session');
    fit.saveAndExit();
    expect(fit.route, 'progress');
  });

  test('a look at an exercise in a workout comes back to the workout', () {
    fit.startWithExercise(exId());
    fit.openExercise(fit.allExercises[1].id);
    fit.handleBack();
    expect(fit.route, 'session');
    fit.openExercise(fit.allExercises[1].id);
    fit.resumeSession();
    fit.saveAndExit();
    expect(fit.route, 'exercise-detail');
    fit.handleBack();
    expect(fit.route, 'home');
    expect(fit.handleBack(), isFalse);
  });

  test('an exercise opened from another exercise still leaves', () {
    fit.goExercises();
    fit.openExercise(exId());
    fit.openExercise(fit.allExercises[1].id);
    fit.handleBack();
    fit.handleBack();
    expect(fit.route, 'exercises');
  });

  test('every screen you can open knows how to come back', () {
    for (final open in <(String, void Function())>[
      ('preferences', fit.goPreferences),
      ('moments', fit.goMoments),
      ('awards', fit.goAwards),
    ]) {
      fit.goSettings();
      open.$2();
      expect(fit.route, open.$1);
      expect(fit.handleBack(), isTrue, reason: 'leaving ${open.$1} must not close the app');
      expect(fit.route, 'settings');
    }
  });

  test('back from home with nothing before it leaves the app', () {
    expect(fit.handleBack(), isFalse);
  });
}
