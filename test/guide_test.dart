import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/guide_moves.dart';
import 'package:gymmane/figure/figure_data.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/progression.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/host.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/services/voice_coach.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/guide_art.dart';
import 'package:gymmane/widgets/guide_kit.dart';

const fly = 'yz9nUhF';
const press = 'SpYC0Kp';
const push = 'I4hDWkc';
const plank = 'side-plank-hold';
const rope = 'jump-rope';

DateTime at = DateTime(2026, 6, 15, 18);

void tick(num seconds) {
  for (var i = 0; i < (seconds * 10).round(); i++) {
    at = at.add(const Duration(milliseconds: 100));
    fit.guideTick();
  }
}

void begin(List<String> ids) {
  fit.startPicking();
  ids.forEach(fit.togglePick);
  fit.startSession();
}

Phase get phase => fit.guide!.phase;

String here() => '${phase.name} ${fit.session!.currentIndex}.${fit.guide!.set}.${fit.guide!.side}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TrainReminder.instance.enabled = false;
    guideNow = () => at;
    fit.resetAllData();
    fit.setBySets(false);
  });

  tearDown(() {
    if (fit.session != null) fit.saveAndExit();
    guideNow = DateTime.now;
  });

  group('the difficulty', () {
    test('sets the number of sets and the seconds, by how hard the move is', () {
      expect([for (var l = 0; l < 3; l++) levelSets(MoveKind.reps, l)], [2, 3, 4]);
      expect([for (var l = 0; l < 3; l++) levelSeconds(MoveKind.reps, 'Beginner', l)], [30, 40, 50]);
      expect([for (var l = 0; l < 3; l++) levelSeconds(MoveKind.reps, 'Intermediate', l)], [25, 35, 45]);
      expect([for (var l = 0; l < 3; l++) levelSeconds(MoveKind.reps, 'Advanced', l)], [15, 20, 30]);
      expect([for (var l = 0; l < 3; l++) levelSeconds(MoveKind.hold, 'Beginner', l)], [20, 30, 45]);
      expect(levelSets(MoveKind.cardio, 2), 1);
    });

    test('is remembered', () {
      fit.setLevel(2);
      fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);
      expect(fit.level, 2);
      fit.setLevel(7);
      expect(fit.level, 2);
    });

    test('shows on every row of the picking page', () {
      fit.startPicking();
      [fly, push, plank].forEach(fit.togglePick);
      expect([for (final e in fit.pickPlan.exercises) doseOf(e)],
          ['3 × 40 s · 6 kg', '3 × 35 s', '3 × 30 s each\u00a0side']);
      fit.setLevel(0);
      expect([for (final e in fit.pickPlan.exercises) doseOf(e)],
          ['2 × 30 s · 6 kg', '2 × 25 s', '2 × 20 s each\u00a0side']);
    });
  });

  test('a whole workout runs by itself, start to finish', () {
    begin([fly, push, plank, rope]);
    expect(here(), 'ready 0.0.0');
    final whole = fit.secondsFor(fit.session!.exercises);
    expect(fit.guideProgress.left, whole);
    final seen = <String>[];
    var gone = 0;
    var last = '';
    while (!fit.session!.complete && gone < 4000) {
      if (here() != last) seen.add(last = here());
      tick(1);
      gone++;
    }
    expect(gone, whole);
    expect(seen.take(6), ['ready 0.0.0', 'work 0.0.0', 'rest 0.1.0', 'work 0.1.0', 'rest 0.2.0', 'work 0.2.0']);
    expect(seen, containsAllInOrder(['work 2.0.0', 'turn 2.0.1', 'work 2.0.1', 'rest 2.1.0']));
    expect(seen.last, 'work 3.2.0');
    final done = fit.sessions.single;
    expect([for (final e in done.exercises) e.sets.length], [3, 3, 3, 3]);
    expect(done.exercises[0].sets.first.reps, 10);
    expect(done.exercises[0].sets.first.weight, 6);
    expect(done.exercises[1].sets.first.reps, 12);
    expect(done.exercises[1].sets.first.weight, 0);
    expect(done.exercises[2].sets.first.sec, 30);
    expect(done.exercises[3].sets.first.sec, 40);
  });

  test('every set remembers when it was done', () {
    begin([fly, plank]);
    final began = at;
    for (var i = 0; !fit.session!.complete && i < 4000; i++) {
      tick(1);
    }
    final log = fit.sessions.single;
    final spans = [for (final e in log.exercises) ...e.spans];
    expect(spans.length, [for (final e in log.exercises) ...e.sets].length);
    for (final (i, x) in spans.indexed) {
      expect(x.to.isAfter(x.from), isTrue);
      expect(x.from.isBefore(began), isFalse);
      if (i > 0) expect(x.from.isBefore(spans[i - 1].to), isFalse);
    }
    expect(spans.first.to.difference(spans.first.from).inSeconds, closeTo(40, 1));
    final sided = log.exercises.last.spans.first;
    expect(sided.to.difference(sided.from).inSeconds, greaterThan(60), reason: 'both sides are one set');
  });

  test('a set that is cut short has its time too', () {
    begin([fly]);
    tick(5 + 21);
    fit.guideSkip();
    final st = fit.session!.exercises.first.sets.first;
    expect(st.span!.to, at);
    expect(st.span!.to.difference(st.span!.from).inSeconds, closeTo(21, 1));
  });

  test('the line and the title say what is going on', () {
    begin([fly, plank]);
    String line() => guideLine(fit.guide!, fit.currentExercise!, fit.session!.currentIndex);
    String title() => guideTitle(fit.guide!, fit.currentExercise!);
    expect((title(), line()), ('Dumbbell Fly', 'Get ready'));
    tick(5);
    expect((title(), line()), ('Dumbbell Fly', 'Set 1 of 3'));
    tick(40);
    expect((title(), line()), ('Rest', 'Next: set 2 of 3'));
    tick(45 + 40 + 45 + 40);
    expect((title(), line()), ('Rest', 'Next: Side Plank'));
    tick(30);
    expect((title(), line()), ('Side Plank', 'Set 1 of 3 · Left side'));
    tick(30);
    expect((title(), line()), ('Switch sides', 'Right side next'));
    tick(5);
    expect(line(), 'Set 1 of 3 · Right side');
  });

  test('rest depends on the kind of move, and your own rest wins', () {
    int restAfter(String id) {
      begin([id]);
      tick(5);
      tick(fit.guide!.seconds);
      if (phase == Phase.turn) tick(5 + fit.guide!.seconds + 100);
      final seconds = phase == Phase.rest ? fit.guide!.seconds : 0;
      fit.saveAndExit();
      return seconds;
    }

    expect(restAfter(fly), 45);
    expect(restAfter(press), 60);
    expect(restAfter(push), 45);
    expect(restAfter(rope), 30);
    fit.setRestSeconds(75);
    expect(restAfter(push), 75);
    fit.setExerciseRest(push, 120);
    expect(restAfter(push), 120);
    fit.setExerciseRest(push, 0);
    expect(restAfter(push), 0);
  });

  test('pause stops the clock and the drawing, and goes on from the same second', () {
    begin([fly]);
    tick(15);
    expect(fit.guide!.left, 30);
    fit.toggleSessionPause();
    expect(fit.guide!.running, isFalse);
    at = at.add(const Duration(minutes: 9));
    fit.guideTick();
    expect(fit.guide!.left, 30);
    fit.toggleSessionPause();
    tick(10);
    expect(fit.guide!.left, 20);
  });

  test('skipping a set keeps the reps that were done', () {
    begin([fly]);
    tick(5 + 21);
    fit.guideSkip();
    expect(here(), 'rest 0.1.0');
    expect(fit.session!.exercises.first.sets.first.done, isTrue);
    expect(fit.session!.exercises.first.sets.first.reps, 5);
    fit.guideSkip();
    expect((phase, fit.guide!.left), (Phase.rest, 3));
    fit.guideSkip();
    expect(here(), 'work 0.1.0');
    tick(1);
    fit.guideSkip();
    expect(fit.session!.exercises.first.sets[1].done, isFalse);
    expect(here(), 'rest 0.2.0');
  });

  test('back starts the set again, then goes to the set before', () {
    begin([fly]);
    tick(5 + 40 + 60 + 10);
    expect(here(), 'work 0.1.0');
    fit.guideBack();
    expect((here(), fit.guide!.left), ('work 0.1.0', 40));
    fit.guideBack();
    expect((here(), fit.session!.exercises.first.sets.first.done), ('work 0.0.0', false));
    fit.guideBack();
    expect(here(), 'ready 0.0.0');
    tick(5 + 40);
    expect(here(), 'rest 0.1.0');
    fit.guideBack();
    expect((here(), fit.session!.exercises.first.sets.first.done), ('work 0.0.0', false));
  });

  test('a cut set goes back to its full time when it is done again', () {
    begin([push]);
    tick(5 + 12);
    fit.guideSkip();
    expect(fit.session!.exercises.first.sets.first.reps, 4);
    fit.guideBack();
    tick(35);
    expect(fit.session!.exercises.first.sets.first.reps, 12);
  });

  test('jumping to another exercise comes back to the ones left', () {
    begin([fly, push]);
    tick(5 + 40);
    fit.guideJump(1);
    expect(here(), 'ready 1.0.0');
    tick(5 + 35 + 45 + 35 + 45 + 35);
    expect(here(), 'rest 0.1.0');
  });

  test('tapping a finished exercise adds one more set', () {
    begin([fly, push]);
    tick(5 + 40 + 60 + 40 + 60 + 40);
    expect(here(), 'rest 1.0.0');
    fit.guideJump(0);
    expect((here(), fit.session!.exercises.first.sets.length), ('ready 0.3.0', 4));
  });

  test('swapping changes to a similar move and never repeats one in the workout', () {
    begin([fly, push]);
    final family = moveFamily('Dumbbell Fly');
    fit.guideSwap();
    final first = fit.session!.exercises.first;
    expect(first.id, isNot(fly));
    expect(moveFamily(first.name), family);
    expect(here(), 'ready 0.0.0');
    tick(5 + 40);
    fit.guideSwap();
    expect(fit.session!.exercises.length, 3);
    expect(fit.session!.exercises.first.sets.length, 1);
    expect(here(), 'ready 1.0.0');
    expect({for (final e in fit.session!.exercises) e.id}.length, 3);
    fit.guideBack();
    expect(here(), 'work 0.0.0');
  });

  test('the weight chip changes this set and the next ones', () {
    begin([fly]);
    tick(5 + 40 + 5);
    fit.guideWeigh(1);
    final sets = fit.session!.exercises.first.sets;
    expect([for (final st in sets) st.weight], [6, 7, 7]);
    fit.guideWeigh(-1);
    fit.guideWeigh(-1);
    expect([for (final st in sets) st.weight], [6, 5, 5]);
  });

  test('next time starts from the last weight', () {
    begin([fly]);
    fit.guideWeigh(1);
    tick(900);
    expect(fit.session!.complete, isTrue);
    fit.saveAndExit();
    begin([fly]);
    expect(fit.session!.exercises.first.sets.first.weight, 7);
  });

  test('cardio is one block of minutes that can be made longer', () {
    begin(['running']);
    expect(doseOf(fit.session!.exercises.first), '20 min');
    tick(5 + 60);
    fit.guideWeigh(1);
    expect((fit.guide!.seconds, fit.guide!.left), (1500, 1440));
    tick(1440);
    expect(fit.sessions.single.exercises.single.sets.single.sec, 1500);
    fit.saveAndExit();
    begin(['running']);
    expect(doseOf(fit.session!.exercises.first), '25 min');
    fit.saveAndExit();
    fit.setLevel(2);
    begin(['running']);
    expect(doseOf(fit.session!.exercises.first), '35 min');
  });

  test('an exercise that keeps counting waits for you', () {
    fit.toggleKeepCounting('running');
    begin(['running']);
    tick(5 + 1200 + 90);
    expect((fit.guideOver, fit.guideExtra), (true, 90));
    fit.toggleSessionPause();
    at = at.add(const Duration(minutes: 3));
    fit.toggleSessionPause();
    expect(fit.guideExtra, 90);
    fit.guideSkip();
    expect(fit.sessions.single.exercises.single.sets.single.sec, 1290);
  });

  test('a superset goes from one exercise to the other without rest', () {
    final r = Routine('r', 'R', [fly, push], chained: {fly});
    fit.routines.add(r);
    fit.startRoutine(r);
    tick(5 + 40);
    expect(here(), 'ready 1.0.0');
    tick(5 + 35);
    expect((here(), fit.guide!.seconds), ('rest 0.1.0', 45));
  });

  test('a routine keeps its own sets and reps, turned into time', () {
    final r = Routine('r', 'R', [fly], plan: {
      fly: const [
        PlannedSet(reps: 12, weightKg: 10),
        PlannedSet(reps: 8, weightKg: 12),
        PlannedSet(reps: 8, weightKg: 8, kind: SetKind.drop),
      ],
    });
    fit.routines.add(r);
    fit.startRoutine(r);
    expect([for (final st in fit.session!.exercises.first.sets) (st.work, st.weight)], [(48, 10), (32, 12), (32, 8)]);
    tick(5 + 48 + 45 + 32);
    expect(here(), 'ready 0.2.0');
    tick(5 + 32);
    expect([for (final st in fit.sessions.single.exercises.single.sets) st.reps], [12, 8, 8]);
    expect(fit.sessionRoutineEdits, isEmpty);
  });

  test('leaving waits, coming back goes on', () {
    begin([fly]);
    tick(15);
    fit.parkSession();
    expect((fit.route, fit.sessionPaused), ('home', true));
    at = at.add(const Duration(minutes: 20));
    fit.resumeSession();
    expect((fit.route, fit.sessionPaused, fit.guide!.left), ('session', false, 30));
  });

  test('an app that was closed comes back waiting at the same second', () {
    begin([fly, push]);
    tick(5 + 40 + 45 + 11);
    final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
    fit.saveAndExit();
    at = at.add(const Duration(minutes: 40));
    fit.loadFromStore(saved);
    expect((here(), fit.guide!.left, fit.guide!.running, fit.sessionPaused), ('work 0.1.0', 29, false, true));
    expect(fit.session!.exercises.first.sets.first.done, isTrue);
    fit.toggleSessionPause();
    tick(29);
    expect(here(), 'rest 0.2.0');
    fit.guideBack();
    fit.guideBack();
    expect(here(), 'work 0.0.0');
  });

  test('a workout from the old version goes on too', () {
    begin([fly, push]);
    final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
    final live = saved['live'] as Map<String, dynamic>;
    live.remove('gd');
    for (final e in live['ex'] as List) {
      for (final st in (e as Map)['s'] as List) {
        (st as Map).remove('wk');
      }
    }
    ((live['ex'] as List).first as Map)['s'][0]['d'] = true;
    fit.saveAndExit();
    fit.loadFromStore(saved);
    expect((here(), fit.sessionPaused), ('ready 0.1.0', true));
    expect(fit.session!.exercises.first.sets[1].work, 40);
  });

  test('a phone that slept does not count sets nobody did', () {
    begin([fly]);
    tick(20);
    at = at.add(const Duration(minutes: 30));
    fit.guideTick();
    expect((here(), fit.sessionPaused), ('rest 0.1.0', true));
    expect([for (final st in fit.session!.exercises.first.sets) st.done], [true, false, false]);
  });

  test('ending early keeps what was done, and Keep training goes on from there', () {
    begin([fly, push]);
    tick(5 + 40 + 60 + 40);
    fit.finishSession();
    expect(fit.sessions.single.exercises.single.sets.length, 2);
    fit.continueSession();
    expect(fit.sessions, isEmpty);
    expect(here(), 'ready 0.2.0');
  });

  test('ending in the middle of a set keeps the reps of that set', () {
    begin([fly]);
    tick(5 + 22);
    expect(fit.guideDidWork, isTrue);
    fit.finishSession();
    expect(fit.sessions.single.exercises.single.sets.single.reps, 5);
  });

  test('nothing done means nothing to keep', () {
    begin([fly]);
    tick(5);
    expect(fit.guideDidWork, isFalse);
  });

  test('skipping everything goes home and logs nothing', () {
    begin([fly, plank]);
    for (var i = 0; i < 60 && fit.session != null; i++) {
      fit.guideSkip();
    }
    expect(fit.session, isNull);
    expect(fit.sessions, isEmpty);
    expect(fit.route, 'home');
  });

  test('today\'s workout opened again goes on with the exercise you pick', () {
    begin([fly]);
    tick(5 + 40 + 60 + 40);
    fit.finishSession();
    final logged = fit.sessions.single;
    fit.saveAndExit();
    fit.resumeLoggedSession(logged);
    expect(fit.sessions, isEmpty);
    fit.addExerciseToSession(push);
    expect(here(), 'ready 1.0.0');
    expect(fit.session!.exercises.first.sets.every((st) => st.done), isTrue);
    tick(5 + 35);
    fit.finishSession();
    expect([for (final e in fit.sessions.single.exercises) e.sets.length], [2, 1]);
    fit.saveAndExit();

    fit.resumeLoggedSession(fit.sessions.single);
    fit.addExerciseToSession(fly);
    expect(here(), 'ready 0.2.0', reason: 'one more set of the same exercise');
    fit.discardSession();
    expect([for (final e in fit.sessions.single.exercises) e.sets.length], [2, 1]);
  });

  test('a cut set does not ask to change the routine', () {
    final id = fit.createRoutine('Push');
    fit.toggleRoutineExercise(id, fly);
    fit.setPlannedSets(id, fly, const [PlannedSet(reps: 10), PlannedSet(reps: 10)]);
    fit.startRoutine(fit.routineById(id)!);
    expect(fit.guide!.phase, Phase.ready);
    tick(5 + 20);
    fit.guideSkip();
    tick(60 + 40);
    expect(fit.session!.complete, isTrue);
    expect([for (final st in fit.sessions.single.exercises.single.sets) st.reps], [5, 10]);
    expect(fit.sessionEditedRoutine, isFalse);
  });

  test('a past workout has no clock', () {
    fit.startPicking(on: DateTime(2026, 6, 10));
    fit.togglePick(fly);
    fit.startSession();
    expect((fit.guiding, fit.guide), (false, null));
    expect(fit.session!.exercises.first.sets.first.work, isNull);
  });

  test('warm-ups are short: one set each and a small break', () {
    fit.startWorkout();
    fit.startKindWorkout('warmup');
    fit.startSession();
    expect({for (final e in fit.session!.exercises) e.sets.length}, {1});
    expect(fit.secondsFor(fit.session!.exercises), lessThan(8 * 60));
  });

  test('the voice says the time and the weight, never reps', () {
    final heard = VoiceCoach.heard = [];
    addTearDown(() => VoiceCoach.heard = null);
    fit.voiceCoach = true;
    begin([fly, plank]);
    expect(heard, ['Next: Dumbbell Fly, 40 seconds, 6 kg.']);
    heard.clear();
    tick(5 + 40);
    expect(heard, ['3', '2', '1', "Let's go!", 'Rest 45 seconds. Next: Dumbbell Fly, 40 seconds, 6 kg.']);
    heard.clear();
    fit.guideJump(1);
    tick(5 + 30);
    expect(heard.last, 'Switch sides');
    fit.voiceCoach = false;
  });

  test('QA-166 Pause stops the sentence that is being spoken, "Resume" does not', () {
    final calls = <String>[];
    const channel = MethodChannel('gymmane/voice');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    asAndroid = true;
    addTearDown(() {
      asAndroid = null;
      messenger.setMockMethodCallHandler(channel, null);
    });
    fit.voiceCoach = true;
    begin([fly]);
    expect(calls, ['say']);
    fit.toggleSessionPause();
    expect(calls, ['say', 'stop']);
    fit.toggleSessionPause();
    expect(calls, ['say', 'stop']);
    fit.voiceCoach = false;
  });

  test('automatic weight increases still work', () {
    fit.setProgressRule(fly, const ProgressRule());
    fit.toggleProgress(fly);
    begin([fly]);
    tick(900);
    fit.saveAndExit();
    begin([fly]);
    expect(doseOf(fit.session!.exercises.first), '3 × 40 s · 8.5 kg');
  });

  test('a heavy weight from the old way is made lighter to fit the longer set', () {
    fit.sessions.add(LoggedSession(DateTime(2026, 6, 1), 600, [
      LoggedExercise(fly, 'Dumbbell Fly', 'chest', [LoggedSet(4, 20), LoggedSet(4, 20)]),
    ]));
    begin([fly]);
    expect([for (final st in fit.session!.exercises.first.sets) (st.reps, st.weight)], [(10, 15), (10, 15), (10, 15)]);
  });

  test('automatic picks are different moves, big ones first, and nothing advanced', () {
    for (final muscles in [
      ['chest'], ['back'], ['quads'], ['shoulders'], ['chest', 'abdomen'], ['quads', 'glutes', 'hamstrings'], ['biceps', 'triceps'],
    ]) {
      fit.startWorkout(muscles);
      fit.trainContinue();
      final picks = [for (final id in fit.sessionPicks) fit.exerciseById(id)!];
      expect(picks.length, const [4, 5, 6][muscles.length - 1], reason: '$muscles');
      expect(picks.where((e) => e.difficulty == 'Advanced'), isEmpty, reason: '$muscles');
      expect({for (final m in muscles) if (picks.any((e) => e.primary == m)) m}, muscles.toSet());
      fit.closeTrain();
    }
  });

  test('the swap arrow turns through similar moves and comes back to the first', () {
    fit.startPicking();
    [fly, push].forEach(fit.togglePick);
    final seen = <String>[fly];
    for (var i = 0; i < 20; i++) {
      fit.swapPick(fit.sessionPicks.first);
      if (fit.sessionPicks.first == fly) break;
      seen.add(fit.sessionPicks.first);
    }
    expect(seen.length, greaterThan(5));
    expect(seen.toSet().length, seen.length);
    expect(fit.sessionPicks.toList(), [fly, push]);
  });

  test('every exercise in the app can run at every difficulty', () {
    for (final (ex, sets) in [for (final ex in fit.allExercises) for (final sets in const [false, true]) (ex, sets)]) {
      fit.bySets = sets;
      for (var level = 0; level < 3; level++) {
        fit.level = level;
        begin([ex.id]);
        final e = fit.session!.exercises.single;
        final reason = '${ex.id} ${ex.name} $level';
        expect(e.sets, isNotEmpty, reason: reason);
        for (final st in e.sets) {
          expect(fit.setSeconds(ex.id, st), greaterThan(4), reason: reason);
          expect((st.work == null, st.aim != null), (fit.goesBySets(ex.id), fit.goesBySets(ex.id)), reason: reason);
          expect(st.weight, fit.takesWeight(ex.id) ? greaterThan(0) : 0, reason: reason);
        }
        expect(doseOf(e), isNotEmpty);
        var steps = 0;
        while (!fit.session!.complete && steps++ < 60) {
          final g = fit.guide!;
          for (final holds in const [true, false]) {
            final beat = FigureBeat();
            for (var i = 0; i < 9; i++) {
              beat.move(0.2, left: g.leftMs / 1000 - i * 0.2, own: fit.paceOf(ex.id), holds: holds);
              expect(beat.phase(FigureMode.rep, holds: holds), inInclusiveRange(0, 1), reason: reason);
            }
          }
          expect(guideLine(g, e, 0), isNotEmpty);
          expect(g.counted, g.phase == Phase.work && fit.goesBySets(ex.id), reason: reason);
          if (g.counted) {
            expect(g.reps, greaterThan(0), reason: reason);
            fit.guideSkip();
            continue;
          }
          at = at.add(Duration(milliseconds: g.leftMs));
          fit.guideTick();
        }
        expect(fit.session!.complete, isTrue, reason: reason);
        expect(fit.sessions.last.exercises.single.sets.length, e.sets.length, reason: reason);
        fit.saveAndExit();
      }
      fit.sessions.clear();
    }
  });

  test('any buttons in any order never break it', () {
    final random = math.Random(7);
    for (var round = 0; round < 60; round++) {
      fit.level = random.nextInt(3);
      begin([fly, push, plank, rope]);
      for (var i = 0; i < 400 && fit.session?.complete == false; i++) {
        switch (random.nextInt(12)) {
          case 0:
            fit.guideSkip();
          case 1:
            fit.guideBack();
          case 2:
            fit.toggleSessionPause();
          case 3:
            fit.guideJump(random.nextInt(fit.session!.exercises.length));
          case 4:
            if (random.nextInt(4) == 0) fit.guideSwap();
          case 5:
            fit.guideWeigh(random.nextBool() ? 1 : -1);
          case 6:
            fit.parkSession();
            fit.resumeSession();
          default:
            tick(random.nextInt(50));
        }
        final s = fit.session;
        if (s == null || s.complete) break;
        expect(fit.guide, isNotNull);
        expect(s.currentIndex < s.exercises.length, isTrue);
        expect(fit.guide!.set < fit.currentExercise!.sets.length, isTrue);
        expect(fit.guide!.running, !fit.sessionPaused);
        final p = fit.guideProgress;
        expect(p.left, greaterThan(0));
        expect(p.bars.every((b) => b >= 0 && b <= 1), isTrue);
        expect({for (final e in s.exercises) e.id}.length, s.exercises.length);
        final again = jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>;
        expect(again['gd'], isNotNull);
      }
      if (fit.session?.complete == false) fit.finishSession();
      for (final done in fit.sessions) {
        for (final e in done.exercises) {
          for (final st in e.sets) {
            expect(st.reps > 0 || (st.sec ?? 0) > 0 || st.sided, isTrue);
          }
        }
      }
      fit.saveAndExit();
      fit.sessions.clear();
    }
  });

  test('QA-075 ending while the sides change keeps the side that was done', () {
    begin([plank]);
    tick(5);
    final whole = fit.guide!.seconds;
    tick(whole);
    expect((phase, fit.guide!.side, fit.guideDidWork), (Phase.turn, 1, true));
    tick(2);
    fit.endGuide(EndWhy.just);
    expect((fit.isSessionComplete, fit.session!.summarySets), (true, 1));
    expect([for (final s in fit.sessions) for (final e in s.exercises) for (final st in e.sets) (st.sec, st.span!.to.difference(st.span!.from).inSeconds)],
        [(whole, whole)]);
    fit.saveAndExit();
    fit.sessions.clear();

    begin([push]);
    fit.toggleSidedReps(push);
    expect(fit.sidesOf(fit.currentExercise!), 2);
    tick(5);
    tick(fit.guide!.seconds);
    expect(phase, Phase.turn);
    fit.endGuide(EndWhy.just);
    final st = fit.sessions.single.exercises.single.sets.single;
    expect((st.left! > 0, st.right), (true, 0));
    fit.toggleSidedReps(push);
  });
}
