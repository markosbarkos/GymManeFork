import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/live_workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => fit.guided = false);
  tearDown(() => fit.guided = true);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.saveAndExit();
    fit.sessions.clear();
  });

  tearDown(() {
    fit.saveAndExit();
    fit.sessions.clear();
  });

  void startAndLog() {
    fit.startWorkout();
    fit.toggleMuscle('chest');
    fit.trainContinue();
    fit.startSession();
    fit.setSessionReps(0, 0, 8);
    fit.setSessionWeight(0, 0, 72.5);
    fit.toggleSet(0, 0);
    fit.nextExercise();
  }

  void killAndReopen() {
    fit.persistNow();
    fit.session = null;
    fit.route = 'home';
    fit.loadFromStore();
  }

  test('a workout in progress survives the app being killed', () {
    startAndLog();
    killAndReopen();

    expect(fit.session, isNotNull, reason: 'el entreno no puede evaporarse');
    expect(fit.route, 'session', reason: 'vuelves justo donde estabas');
    expect(fit.session!.currentIndex, 1, reason: 'y en el ejercicio en el que ibas');

    final firstSet = fit.session!.exercises[0].sets[0];
    expect(firstSet.reps, 8);
    expect(firstSet.weight, 72.5);
    expect(firstSet.done, true, reason: 'la serie marcada sigue marcada');
  });

  test('the clock keeps counting real time while the app is dead', () {
    startAndLog();

    fit.persistNow();
    final raw = Store.instance.load();
    raw['liveStart'] = DateTime.now().subtract(const Duration(minutes: 10)).toIso8601String();
    Store.instance.save(raw);

    fit.session = null;
    fit.loadFromStore();

    expect(fit.sessionElapsed, greaterThanOrEqualTo(600),
        reason: 'los 10 minutos pasaron aunque la app estuviera muerta');
    expect(fit.sessionPaused, false);
  });

  test('QA-069m a workout paused since yesterday waits on Home, one paused just now is opened', () {
    fit.guided = true;
    fit.startPicking();
    fit.togglePick('I4hDWkc');
    fit.startSession();
    fit.guideSkip();
    fit.parkSession();
    killAndReopen();
    expect((fit.route, fit.sessionPaused), ('session', true));
    fit.session!.lastDoneAt = DateTime.now().subtract(const Duration(hours: 20));
    killAndReopen();
    expect((fit.route, fit.sessionParked, fit.today.kind), ('home', true, TodayKind.parked));
    fit.resumeSession();
    expect((fit.route, fit.sessionSetCount.done), ('session', 1));
  });

  test('a paused workout comes back paused, not silently running', () {
    startAndLog();
    fit.toggleSessionPause();
    final frozen = fit.sessionElapsed;

    killAndReopen();

    expect(fit.sessionPaused, true);
    expect(fit.sessionElapsed, frozen, reason: 'en pausa el reloj no corre ni estando muerta');
  });

  test('a rest still running comes back with the time it really has left', () {
    startAndLog();
    fit.startRest();
    final left = fit.session!.restRemaining!;

    killAndReopen();

    expect(fit.session!.restRemaining, isNotNull,
        reason: 'la alarma sigue programada, así que la cuenta tiene que seguir en pantalla');
    expect(fit.session!.restRemaining, lessThanOrEqualTo(left),
        reason: 'el descanso cuenta por reloj, no se reinicia');
  });

  test('a rest whose time already passed is not resurrected', () {
    startAndLog();
    fit.startRest();
    fit.session!.restEndsAt = DateTime.now().subtract(const Duration(seconds: 1));

    killAndReopen();
    expect(fit.session!.restRemaining, isNull);
  });

  test('finishing clears the rescue copy so it does not reappear', () {
    startAndLog();
    fit.finishSession();
    fit.saveAndExit();

    expect(Store.instance.load().containsKey('live'), false);
    fit.loadFromStore();
    expect(fit.session, isNull);
    expect(fit.route, 'home');
  });

  test('discarding a workout leaves nothing to come back to', () {
    startAndLog();
    fit.discardSession();
    expect(Store.instance.load().containsKey('live'), false);
    fit.loadFromStore();
    expect(fit.session, isNull);
  });

  test('a finished-but-unsaved summary is not treated as live', () {
    startAndLog();
    fit.finishSession();
    fit.persistNow();
    expect(Store.instance.load().containsKey('live'), false,
        reason: 'la sesión completa ya está en el historial');
  });

  int position() {
    final s = fit.session!;
    var p = 0;
    for (var i = 0; i < s.currentIndex; i++) {
      p += s.exercises[i].sets.length;
    }
    return p + s.exercises[s.currentIndex].sets.indexWhere((st) => !st.done);
  }

  group('taps on the notification', () {
    setUp(() {
      fit.guided = true;
      fit.setBySets(false);
      fit.startPicking();
      fit.togglePick('I4hDWkc');
      fit.startSession();
    });

    tearDown(() => fit.setBySets(true));

    test('Continue logs a set when the app was killed before it could act', () {
      fit.discardSession();
      fit.setBySets(true);
      fit.startPicking();
      fit.togglePick('I4hDWkc');
      fit.startSession();
      killAndReopen();
      final first = fit.session!.exercises.first.sets.first;
      expect((fit.guide!.phase, first.done), (Phase.work, false));

      LiveWorkout.replayPending({'index': 0, 'progress': position(), 'ids': ['skip']});

      expect((fit.guide!.phase, fit.session!.exercises.first.sets.first.done), (Phase.rest, true));
      expect(fit.sessionPaused, false);
    });

    test('QA-069e two quick taps on Continue in the notification log one set', () async {
      fit.discardSession();
      fit.setBySets(true);
      fit.startPicking();
      fit.togglePick('I4hDWkc');
      fit.startSession();
      LiveWorkout.tapped('skip');
      LiveWorkout.tapped('skip');
      expect((fit.guide!.phase, fit.sessionSetCount.done), (Phase.rest, 1));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      LiveWorkout.tapped('skip');
      expect((fit.guide!.phase, fit.guide!.set), (Phase.work, 1));
    });

    test('skip counts when the app was killed before it could act', () {
      killAndReopen();
      final g = fit.guide!;
      expect(g.phase, Phase.ready);

      LiveWorkout.replayPending({'index': 0, 'progress': position(), 'ids': ['skip']});

      expect(fit.guide!.leftMs, lessThanOrEqualTo(kLeadMs), reason: 'three seconds and it starts');
      expect(fit.sessionPaused, false, reason: 'skip also goes on');
    });

    test('taps from an older point of the workout are dropped', () {
      killAndReopen();
      final at = position(), left = fit.guide!.left;

      LiveWorkout.replayPending({'index': 0, 'progress': at + 1, 'ids': ['skip']});
      LiveWorkout.replayPending({'index': 1, 'progress': at, 'ids': ['skip']});

      expect(fit.guide!.left, left, reason: 'the workout moved on since the tap');
      expect(fit.sessionPaused, true);
    });

    test('a button from the old notification does nothing', () {
      killAndReopen();
      final left = fit.guide!.left;
      LiveWorkout.replayPending({'index': 0, 'progress': position(), 'ids': ['done', 'add', 'next']});
      expect(fit.guide!.left, left);
      expect(fit.session!.exercises.every((e) => e.sets.every((st) => !st.done)), true);
    });
  });

  test('QA-416 the notification counts the exercises like the page, without the warm-up', () {
    final s = fit.session = WorkoutSession()
      ..exercises = [
        for (final (id, warm) in [('marching-in-place', true), ('arm-circles', true), ('I4hDWkc', false), ('x6KpKpq', false)])
          SessionExercise(id, id, 'chest', [
            for (var i = 0; i < 2; i++) SessionSet(8, 0, false, kind: warm ? SetKind.warmup : SetKind.normal),
          ]),
      ];
    (int, int, int) at(int ex) {
      s.currentIndex = ex;
      final (:index, :total, :position) = LiveWorkout.where(s);
      return (index + 1, total, position);
    }

    expect([at(0), at(1), at(2), at(3)], [(1, 0, 0), (2, 0, 2), (1, 2, 4), (2, 2, 6)]);
    s.exercises.removeRange(2, 4);
    expect(at(1), (2, 2, 2), reason: 'a workout of warm-ups only counts them');
    s.exercises.clear();
    expect(at(0), (1, 0, 0));
    fit.session = null;
  });

  test('pause and resume from the notification never flip the wrong way', () {
    startAndLog();
    killAndReopen();
    final at = position();

    LiveWorkout.replayPending({'index': 1, 'progress': at, 'ids': ['pause', 'pause']});
    expect(fit.sessionPaused, true, reason: 'a second pause tap is not a resume');

    LiveWorkout.replayPending({'index': 1, 'progress': at, 'ids': ['resume', 'resume']});
    expect(fit.sessionPaused, false, reason: 'a second resume tap is not a pause');

    LiveWorkout.replayPending({'index': 1, 'progress': at, 'ids': ['pause', 'resume']});
    expect(fit.sessionPaused, false, reason: 'a pause and resume queued while killed both count');
  });
}
