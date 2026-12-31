import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/exercise_match.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/guide_kit.dart';

const fly = 'yz9nUhF';
const push = 'I4hDWkc';
const bench = 'EIeI8Vf';
const plank = 'plank-hold';
const sidePlank = 'side-plank-hold';
const knees = 'high-knees';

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

String here() => '${fit.guide!.phase.name} ${fit.session!.currentIndex}.${fit.guide!.set}.${fit.guide!.side}';

void reload() => fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TrainReminder.instance.enabled = false;
    guideNow = () => at;
    fit.resetAllData();
  });

  tearDown(() {
    if (fit.session != null) fit.saveAndExit();
    guideNow = DateTime.now;
  });

  test('sets are picked by themselves, holds and cardio go by time, a barbell always goes by sets', () {
    expect(fit.bySets, isTrue);
    expect([for (final id in [push, fly, bench, plank, 'running', knees]) fit.goesBySets(id)],
        [true, true, true, false, false, false]);
    expect([for (final id in [push, fly, bench, plank, 'running', knees]) fit.canPickSets(id)],
        [true, true, false, false, false, false]);
    fit.setBySets(false);
    expect([for (final id in [push, fly, bench, plank]) fit.goesBySets(id)], [false, false, true, false]);
    fit.setGoesBySets(push, true);
    expect(fit.goesBySets(push), isTrue);
    reload();
    expect((fit.bySets, fit.goesBySets(push), fit.goesBySets(fly)), (false, true, false));
    fit.setBySets(true);
    expect(fit.ownBySets, isEmpty);
  });

  test('a set has no timer and waits for Continue, then the break runs by itself', () {
    begin([push]);
    expect(here(), 'work 0.0.0');
    expect((fit.guide!.counted, fit.guide!.reps), (true, 12));
    tick(900);
    expect(here(), 'work 0.0.0');
    expect(fit.session!.exercises.first.sets.first.done, isFalse);
    fit.guideSkip();
    expect(here(), 'rest 0.1.0');
    expect(fit.guide!.seconds, 45);
    tick(45);
    expect(here(), 'work 0.1.0');
    fit.guideSkip();
    fit.guideSkip();
    expect(here(), 'work 0.2.0');
    fit.guideSkip();
    expect(fit.session!.complete, isTrue);
    final done = fit.sessions.single.exercises.single.sets;
    expect([for (final s in done) (s.reps, s.work)], [(12, null), (12, null), (12, null)]);
  });

  test('the time of a set runs from its start until Continue, both sides together', () {
    final id = [for (final e in fit.allExercises) if (fit.isSidedReps(e.id) && fit.goesBySets(e.id)) e.id].first;
    begin([push, id]);
    final began = at;
    tick(33);
    fit.guideSkip();
    final first = fit.session!.exercises.first.sets.first.span!;
    expect((first.from, first.to), (began, at));
    while (fit.session!.currentIndex == 0) {
      tick(5);
      fit.guideSkip();
    }
    while (fit.guide!.phase != Phase.work) {
      tick(1);
    }
    final side = at;
    tick(30);
    fit.guideSkip();
    while (fit.guide!.phase != Phase.work) {
      tick(1);
    }
    tick(30);
    fit.guideSkip();
    final both = fit.session!.exercises.last.sets.first.span!;
    expect(both.from.difference(side).inSeconds.abs(), lessThan(2));
    expect(both.to, at);
    reload();
    final back = fit.session!.exercises.first.sets.first.span!;
    expect(back.to.difference(back.from).inSeconds, 33);
  });

  test('both sides follow each other, and each keeps its reps', () {
    final id = [for (final e in fit.allExercises) if (fit.isSidedReps(e.id) && fit.goesBySets(e.id)) e.id].first;
    begin([id]);
    final reps = fit.guide!.reps!;
    expect(guideLine(fit.guide!, fit.currentExercise!, 0), 'Set 1 of 3 · Left side');
    fit.guideSkip();
    expect(here(), 'work 0.0.1');
    fit.guideFewer(reps - 1);
    expect(here(), 'rest 0.1.0');
    final set = fit.session!.exercises.single.sets.first;
    expect((set.reps, set.repsR, set.done), (reps, reps - 1, true));
    fit.setSideRest(10);
    fit.guideSkip();
    fit.guideSkip();
    expect(here(), 'turn 0.1.1');
    tick(10);
    expect((here(), fit.guide!.reps), ('work 0.1.1', reps));
  });

  test('fewer reps are saved, and doing the set again asks for all of them', () {
    begin([fly]);
    final reps = fit.guide!.reps!;
    fit.guideFewer(reps - 3);
    expect(fit.session!.exercises.single.sets.first.reps, reps - 3);
    fit.guideBack();
    expect((here(), fit.guide!.reps), ('work 0.0.0', reps));
    fit.guideFewer(0);
    expect((here(), fit.session!.exercises.single.sets.first.done), ('work 0.1.0', false));
  });

  test('a set can be skipped without counting it', () {
    begin([push, fly]);
    fit.guidePass();
    expect(here(), 'work 0.1.0');
    fit.guideSkip();
    expect(here(), 'rest 0.2.0');
    fit.guidePass();
    expect(here(), 'work 1.0.0');
    fit.finishSession();
    expect(fit.sessions.single.exercises.single.sets.length, 1);
  });

  test('a hold in the same workout keeps its timer', () {
    begin([push, plank]);
    for (var i = 0; i < 5; i++) {
      fit.guideSkip();
    }
    expect(here(), 'rest 1.0.0');
    fit.guideSkip();
    expect((fit.guide!.phase, fit.guide!.left), (Phase.rest, 3));
    tick(3);
    expect((here(), fit.guide!.counted), ('work 1.0.0', false));
    tick(8);
    fit.guideSkip();
    expect(fit.session!.exercises[1].sets.first.sec, 8);
  });

  test('sets, reps, time and rest of your own stay', () {
    expect((fit.setsOf(push), fit.repsOf(push)), (3, 12));
    fit
      ..setOwnSets(push, 5)
      ..setOwnReps(push, 20)
      ..setOwnSeconds(plank, 75);
    reload();
    begin([push, plank]);
    expect([for (final s in fit.session!.exercises[0].sets) s.reps], [20, 20, 20, 20, 20]);
    expect([for (final s in fit.session!.exercises[1].sets) s.sec], [75, 75, 75]);
    expect(doseOf(fit.session!.exercises[0]), '5 × 20 reps');
    fit.discardSession();
    fit
      ..setOwnSets(push, 3)
      ..setOwnReps(push, 12);
    expect(fit.ownSets, isEmpty);
    expect(fit.ownReps, isEmpty);
    fit.setLevel(2);
    expect((fit.setsOf(push), fit.repsOf(push)), (4, 15));
  });

  test('a weight picked for next time is used once, then the logged one counts', () {
    fit.setNextKg(bench, 42.5);
    reload();
    begin([bench]);
    expect(fit.session!.exercises.single.sets.map((s) => s.weight).toSet(), {42.5});
    for (var i = 0; i < 5; i++) {
      fit.guideSkip();
    }
    expect(fit.session!.complete, isTrue);
    fit.saveAndExit();
    expect(fit.nextKg, isEmpty);
    begin([bench]);
    expect(fit.session!.exercises.single.sets.first.weight, 42.5);
  });

  test('QA-069o a typed weight stays inside what a workout can hold', () {
    for (final (typed, kept) in [(99999999.0, 1000.0), (-5.0, 0.0), (42.5, 42.5), (double.infinity, 42.5), (double.nan, 42.5)]) {
      fit.setNextKg(bench, typed);
      expect(fit.nextKg[bench], kept, reason: '$typed');
    }
  });

  test('tired last sets do not make the next workout lighter', () {
    fit.setNextKg(bench, 60);
    begin([bench]);
    final reps = fit.guide!.reps!;
    fit
      ..guideSkip()
      ..guideSkip()
      ..guideFewer(reps - 2)
      ..guideSkip()
      ..guideFewer(reps - 4);
    fit.saveAndExit();
    begin([bench]);
    expect([for (final s in fit.session!.exercises.single.sets) (s.reps, s.weight)], [(reps, 60.0), (reps, 60.0), (reps, 60.0)]);
  });

  test('pausing, closing the app and coming back keep the set', () {
    begin([push]);
    fit.guideSkip();
    tick(45);
    fit.toggleSessionPause();
    expect(fit.guide!.running, isFalse);
    reload();
    expect((here(), fit.guide!.reps, fit.sessionPaused), ('work 0.1.0', 12, true));
    fit.guideSkip();
    expect((here(), fit.sessionPaused), ('rest 0.2.0', false));
  });

  test('a routine with its own reps asks for exactly those', () {
    final id = fit.createRoutine('Mine');
    final slot = fit.addRoutineSlot(id, push);
    fit.setPlannedSets(id, slot, const [PlannedSet(reps: 6), PlannedSet(reps: 8)]);
    fit.startRoutine(fit.routineById(id)!);
    expect((fit.guide!.reps, fit.session!.exercises.single.sets.length), (6, 2));
    fit
      ..guideSkip()
      ..guideSkip();
    expect(fit.guide!.reps, 8);
  });

  group('ending a workout', () {
    test('keeps what was done and the reason', () {
      begin([push]);
      fit.guideSkip();
      fit.endGuide(EndWhy.hard);
      expect((fit.session!.complete, fit.session!.ended, fit.sessions.length), (true, EndWhy.hard, 1));
    });

    test('when sick saves it and closes the workout', () {
      begin([push]);
      fit.guideSkip();
      fit.endGuide(EndWhy.sick);
      expect((fit.session, fit.sessions.length), (null, 1));
    });

    test('saves nothing when no set was done', () {
      begin([push]);
      tick(200);
      fit.endGuide(EndWhy.just);
      expect((fit.session, fit.sessions.length), (null, 0));
    });
  });

  test('the search finds a muscle by the words people use', () {
    Set<String> found(String q) => {for (final e in fit.allExercises.where(exerciseSearch(q))) e.primary};
    expect(found('abs'), contains('abdomen'));
    expect(found('traps'), contains('trapezius'));
    expect(found('legs'), containsAll({'quads', 'glutes', 'hamstrings', 'calves'}));
    expect(found('arms'), containsAll({'biceps', 'triceps', 'forearm'}));
  });

  test('the tabs show one group, and a search looks everywhere', () {
    fit.setFamily('legs');
    expect({for (final e in fit.exercisesFiltered) e.primary}, {'quads', 'glutes', 'hamstrings', 'calves'});
    fit.setExSearch('bench press');
    expect(fit.exercisesFiltered, isNotEmpty);
    fit.clearExFilters();
    expect(fit.exFamily, isNull);
  });

  test('any buttons in any order never break it', () {
    final random = math.Random(11);
    for (var round = 0; round < 80; round++) {
      fit.level = random.nextInt(3);
      begin([fly, push, plank, bench, sidePlank]);
      for (var i = 0; i < 300 && fit.session?.complete == false; i++) {
        switch (random.nextInt(13)) {
          case 0 || 1 || 2:
            fit.guideSkip();
          case 3:
            fit.guideBack();
          case 4:
            fit.toggleSessionPause();
          case 5:
            fit.guideJump(random.nextInt(fit.session!.exercises.length));
          case 6:
            if (random.nextInt(4) == 0) fit.guideSwap();
          case 7:
            fit.guideWeigh(random.nextBool() ? 1 : -1);
          case 8:
            fit.guidePass();
          case 9:
            fit.guideFewer(random.nextInt(14));
          case 10:
            if (random.nextInt(6) == 0) fit.setBySets(!fit.bySets);
          default:
            tick(random.nextInt(50));
        }
        if (fit.session?.complete != false) break;
        final g = fit.guide, e = fit.currentExercise;
        expect(g, isNotNull);
        expect(g!.set < e!.sets.length, isTrue);
        expect(g.running, !fit.sessionPaused);
        expect(e.sets[g.set].open || g.phase == Phase.work, isTrue);
        final p = fit.guideProgress;
        expect(p.left, greaterThanOrEqualTo(0));
        expect(p.bars.every((b) => b >= 0 && b <= 1), isTrue);
        expect(fit.guideSetBars.every((b) => b >= 0 && b <= 1), isTrue);
        expect(guideLine(g, e, fit.session!.currentIndex), isNotEmpty);
      }
      if (fit.session != null) fit.saveAndExit();
      for (final s in fit.sessions) {
        for (final e in s.exercises) {
          expect(e.sets, isNotEmpty);
          expect(e.sets.every((x) => x.reps > 0 || (x.sec ?? 0) > 0 || x.sided), isTrue);
        }
      }
      fit.sessions.clear();
      fit.bySets = true;
    }
  });

  test('QA-601 a pull-up starts low and follows what you manage', () {
    const pullUp = 'lBDjFxJ';
    final id = fit.createRoutine('Bar');
    fit.addRoutineSlot(id, pullUp);
    final r = fit.routineById(id)!;
    int asked() => fit.routinePlan(r).exercises.single.sets.first.aim!;
    void does(List<int> reps) {
      fit.startRoutine(r);
      for (final n in reps) {
        fit.guideFewer(n);
        if (fit.session?.complete == false) fit.guideSkip();
      }
      at = at.add(const Duration(days: 2));
      fit.saveAndExit();
    }

    expect([
      for (var level = 0; level < 3; level++) (fit..setLevel(level)).openingSets(pullUp).first.aim,
    ], [4, 6, 8]);
    fit.setLevel(1);
    does([1, 1, 1]);
    expect(asked(), 2);
    does([3, 2, 2]);
    expect(asked(), 3);
    does([3, 3, 3]);
    expect(asked(), 4);
    does([12, 12, 12]);
    expect(asked(), 12);
    fit.setLevel(0);
    expect(asked(), 8);
    fit.setLevel(1);
    does([5, 5, 5]);
    fit.setOwnReps(pullUp, 12);
    reload();
    expect(fit.openingSets(pullUp).first.aim, 12);
    expect(fit.openingSets('A9qxk2F').first.aim, 6);
    expect(fit.openingSets('one-arm-push-up').first.aim, 4);
    expect(fit.openingSets(push).first.aim, 12);
  });

  test('the bars show the sets that are done', () {
    begin([push]);
    expect(fit.guideSetBars, [0, 0, 0]);
    fit.guideSkip();
    expect(fit.guideSetBars, [1, 0, 0]);
    fit.addExerciseToSession(sidePlank);
    expect(fit.guideSetBars.length, 2);
  });
}
