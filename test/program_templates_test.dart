import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/catalog/program_templates.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime at = DateTime(2026, 6, 15, 18);

ProgramTemplate plan(String id) => kProgramTemplates.firstWhere((p) => p.id == id);

void fresh() {
  if (fit.session != null) fit.discardSession();
  fit.resetAllData();
  fit.onboarded = true;
}

const spots = <(String, String, List<String>)>[
  ('gym', 'gym', []),
  ('gym and band', 'gym', ['band']),
  ('nothing at home', 'home', []),
  ('dumbbells at home', 'home', ['dumb']),
  ('much at home', 'home', ['dumb', 'bar', 'band', 'bench']),
  ('outdoors', 'outdoors', []),
  ('outdoors with bars', 'outdoors', ['bar', 'dip', 'mat', 'pbench']),
];

void atSpot(String spot, List<String> items) {
  fresh();
  fit.toggleSpot(spot);
  for (final item in items) {
    fit.toggleItem(spot, item);
  }
}

String line(SessionExercise e) => '${e.sets.length}x${e.sets.first.aim}@${e.sets.first.weight}';

void train(Routine r, int Function(String id, int asked) does) {
  fit.startRoutine(r);
  for (var i = 0; fit.session?.complete == false && i < 400; i++) {
    final g = fit.guide!, id = fit.currentExercise!.id;
    at = at.add(Duration(seconds: g.seconds + 1));
    if (g.phase == Phase.work && g.counted) {
      final did = does(id, g.reps!);
      did < 0 ? fit.guidePass() : fit.guideFewer(did);
    } else {
      fit.guideTick();
    }
  }
  fit.saveAndExit();
  at = at.add(const Duration(days: 2));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    TrainReminder.instance.enabled = false;
    guideNow = () => at;
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
  });

  tearDown(() {
    fresh();
    guideNow = DateTime.now;
  });

  test('all calisthenics progression template exercise names resolve in catalog', () {
    final calis = kProgramTemplates
        .where((p) => p.id == 'calis-push' || p.id == 'calis-pull' || p.id == 'calis-squat')
        .toList();
    expect(calis.length, 3);
    for (final tpl in calis) {
      expect(tpl.name.toLowerCase(), isNot(contains('playbook')));
      for (final day in tpl.days) {
        expect(day.name.toLowerCase(), isNot(contains('playbook')));
        for (final entry in day.entries) {
          final found = fit.matchExerciseByName(entry.name);
          expect(found, isNotNull, reason: 'Unresolved exercise "${entry.name}" in ${day.name}');
          expect(entry.note.toLowerCase(), isNot(contains('playbook')));
          expect(entry.note.trim(), isNotEmpty, reason: 'Missing note on ${entry.name} in ${day.name}');
          expect(
            entry.note.codeUnits.every((c) => c >= 32),
            isTrue,
            reason: 'Invalid character in note for ${entry.name}',
          );
        }
      }
    }
  });

  test('applyTemplate populates planned reps, sec, rest, supersets, notes and ladders', () {
    final tpl = kProgramTemplates.firstWhere((p) => p.id == 'calis-pull');
    fit.applyTemplate(tpl);
    final l4 = fit.routines.firstWhere((r) => r.name == 'Pull-ups · Level 4');
    expect(l4.exerciseIds, ['negative-pull-up', 'kiJ4Z2K', 'incline-row', 'dead-hang-hold', 'uTBt1HV']);
    final negPlan = l4.plan['negative-pull-up']!;
    expect(negPlan.length, 5);
    expect(negPlan.first.reps, 1);
    expect(l4.rest, isEmpty);

    final assistPlan = l4.plan['kiJ4Z2K']!;
    expect(assistPlan.length, 3);
    expect(assistPlan.first.reps, 4);
    expect(assistPlan.first.repsMax, 6);
    expect(assistPlan.first.repsLabel, '4-6');

    final hangPlan = l4.plan['dead-hang-hold']!;
    expect(hangPlan.first.sec, 30);

    expect(l4.chained, {'incline-row', 'dead-hang-hold'});
    expect(l4.exerciseNotes['negative-pull-up'], contains('Level 5'));
    expect(l4.ladders.single, [
      'eZyBC3j',
      'dead-hang-hold',
      'uTBt1HV',
      'incline-row',
      'kiJ4Z2K',
      'negative-pull-up',
      'lBDjFxJ',
    ]);
  });

  test('Full Body stays first and all 3 calisthenics progression templates sit at the end', () {
    expect(kProgramTemplates.first.id, 'fullbody');
    final ids = kProgramTemplates.map((p) => p.id).toList();
    expect(ids.sublist(ids.length - 3), ['calis-push', 'calis-pull', 'calis-squat']);

    for (final id in const ['calis-push', 'calis-pull', 'calis-squat']) {
      fit.resetAllData();
      fit.onboarded = true;
      final tpl = kProgramTemplates.firstWhere((p) => p.id == id);
      final made = fit.applyTemplate(tpl);
      final expected = id == 'calis-push' ? 5 : 6;
      expect(made, expected, reason: '$id should create $expected routines');
      expect(fit.routines.length, expected);
      for (var i = 0; i < expected; i++) {
        expect(
          fit.routines[i].exerciseIds.length,
          tpl.days[i].entries.length,
          reason: 'Missing exercise in ${tpl.days[i].name}',
        );
      }
    }
  });

  test('every calisthenics template has its own blurb', () {
    final blurbs = [for (final id in const ['calis-push', 'calis-pull', 'calis-squat']) t.templateBlurb(id)];
    expect(blurbs.toSet().length, 3);
    expect(blurbs.every((b) => b.trim().isNotEmpty), isTrue);
  });

  test('QA-590 every plan keeps all its exercises, wherever you train, with moves that can be done there', () {
    for (final (name, spot, items) in spots) {
      for (final p in kProgramTemplates) {
        atSpot(spot, items);
        fit.applyTemplate(p);
        final has = fit.gear[spot]!;
        for (final day in p.days) {
          final r = day.weekday == null
              ? fit.routines.firstWhere((r) => r.name == day.name)
              : fit.routineById(fit.weeklyPlan[day.weekday]!)!;
          expect(r.exerciseIds.length, day.entries.length, reason: '$name: something of ${p.name} · ${day.name} is gone');
          for (final (i, id) in r.exerciseIds.indexed) {
            final ex = fit.exerciseById(id)!, was = fit.matchExerciseByName(day.entries[i].name)!;
            final where = '$name · ${day.name} · ${was.name} -> ${ex.name}';
            expect(fit.fitsHere(ex), isTrue, reason: where);
            if (ex.id == was.id) continue;
            expect(kStretchIds.contains(id), isFalse, reason: where);
            if (was.difficulty != 'Advanced') expect(ex.difficulty, isNot('Advanced'), reason: where);
            if (!kNeedsKit.contains(id) && id != 'towel-biceps-curl') {
              expect(canDoWith(ex, has, spot), isTrue, reason: where);
            }
          }
        }
      }
    }
  });

  test('QA-590 a pull-up bar you have is used, one you do not have is not', () {
    List<String> pull(List<String> items) {
      atSpot('home', items);
      fit.applyTemplate(plan('ppl'));
      return fit.routines.firstWhere((r) => r.name == 'Pull').exerciseIds;
    }

    expect(pull([]), isNot(contains('lBDjFxJ')));
    expect(pull([]), contains('towel-row'));
    expect(pull(['bar']), contains('lBDjFxJ'));
    fresh();
    fit.setActivePlace(fit.addPlace('Room', equipment: {'Dumbbell'}));
    fit.applyTemplate(plan('ppl'));
    expect(fit.routines.firstWhere((r) => r.name == 'Pull').exerciseIds, contains('one-arm-dumbbell-row'));
  });

  test('QA-590 gear ticked by hand and an own exercise count as well', () {
    atSpot('home', []);
    fit.togglePlaceGear(fit.activePlace!.id, 'Dumbbell');
    fit.applyTemplate(plan('stronglifts'));
    expect(fit.routines.first.exerciseIds, contains('yn8yg1r'));
    atSpot('home', []);
    final own = fit.addCustomExercise(name: 'Barbell Row', primary: 'back', equipment: 'Barbell', difficulty: 'Beginner');
    fit.applyTemplate(plan('stronglifts'));
    expect(fit.routines.first.exerciseIds, contains(own));
  });

  test('QA-591 the progression plans are not three quarters break any more', () {
    for (final (id, most) in [('calis-push', 17), ('calis-pull', 12), ('calis-squat', 14)]) {
      fresh();
      fit.applyTemplate(plan(id));
      final minutes = [for (final r in fit.routines) fit.minutesOf(fit.routinePlan(r))];
      expect(minutes.reduce((a, b) => a + b) / minutes.length, lessThanOrEqualTo(most), reason: '$id $minutes');
      final rests = {for (final r in fit.routines) ...r.rest};
      expect(rests.values, [90]);
    }
  });

  test('QA-592 Home shows the same minutes as the workout itself, for every plan', () {
    for (final p in kProgramTemplates) {
      fresh();
      fit.applyTemplate(p);
      for (final r in fit.routines) {
        final home = fit.minutesOf(fit.routinePlan(r));
        fit.startRoutine(r);
        expect((home - fit.minutesLeft).abs(), lessThanOrEqualTo(1), reason: '${r.name} $home ${fit.minutesLeft}');
        fit.discardSession();
      }
    }
    fresh();
    final id = fit.createRoutine('Own');
    fit.addRoutineSlot(id, 'I4hDWkc');
    fit.setRoutineRest(id, 'I4hDWkc', 240);
    expect(fit.minutesOf(fit.routinePlan(fit.routineById(id)!)), greaterThanOrEqualTo(9));
  });

  test('QA-593 five by five is five by five, at every level, three days a week', () {
    for (var level = 0; level < 3; level++) {
      for (final (id, sets) in [('stronglifts', 5), ('startingstrength', 3)]) {
        fresh();
        fit
          ..setLevel(level)
          ..applyTemplate(plan(id));
        expect(fit.routines, hasLength(2));
        final [a, b] = fit.routines;
        expect(fit.weeklyPlan, {1: a.id, 3: b.id, 5: a.id});
        for (final r in fit.routines) {
          for (final e in fit.routinePlan(r).exercises) {
            expect((e.sets.length, e.sets.first.aim), (e.id == 'ila4NZS' ? 1 : sets, 5), reason: '${r.name} ${e.name}');
          }
        }
      }
    }
  });

  test('QA-594 the written reps hold on the first day, whatever auto progression says', () {
    for (final mode in ['off', 'weight', 'reps']) {
      List<String> day(String id, int at) {
        fresh();
        fit
          ..setAutoProgress(mode)
          ..applyTemplate(plan(id));
        return [for (final e in fit.routinePlan(fit.routines[at]).exercises) '${e.sets.length}x${e.sets.first.aim}'];
      }

      expect(day('calis-push', 4), ['3x1', '5x4', '5x6', '4x5', '4x5'], reason: mode);
      expect(day('calis-pull', 5).first, '5x2', reason: mode);
      expect(day('calis-squat', 5).first, '5x2', reason: mode);
    }
  });

  test('QA-595 a note that says each arm or each leg runs both sides, only in that workout', () {
    for (final (id, move) in [('calis-push', 'A9qxk2F'), ('calis-squat', 'cossack-squat')]) {
      fresh();
      fit.applyTemplate(plan(id));
      for (final r in fit.routines) {
        for (final e in fit.routinePlan(r).exercises) {
          final each = fit.routineExerciseNote(r.id, e.routineSlot)?.startsWith('Each') ?? false;
          expect(fit.sidesInRoutine(r.id, e.routineSlot), each, reason: '${r.name} ${e.name}');
        }
      }
      expect(fit.isSidedReps(move), isFalse);
    }
  });

  test('QA-596 five by five gets heavier when every set is done, and only then', () {
    const squat = 'qXTaZnJ';
    String run(int Function(int n, int asked) does) {
      fresh();
      fit.applyTemplate(plan('stronglifts'));
      final kg = <double>[];
      for (var i = 0; i < 5; i++) {
        final r = fit.routines[i % 2];
        kg.add(fit.routinePlan(r).exercises.first.sets.first.weight);
        train(r, (_, asked) => does(i, asked));
      }
      return kg.join(' ');
    }

    expect(run((_, asked) => asked), '20.0 22.5 25.0 27.5 30.0');
    expect(run((_, _) => 3), '20.0 20.0 20.0 20.0 20.0');
    expect(run((n, asked) => n == 1 ? 4 : asked), '20.0 22.5 22.5 25.0 27.5');
    var left = 0;
    expect(run((n, asked) => n == 0 && left++ > 2 ? -1 : asked), '20.0 20.0 22.5 25.0 27.5');
    expect(fit.nextTarget(squat)!.weightKg, 30);
    train(fit.routines.first, (_, _) => 3);
    final next = fit.nextTarget(squat)!;
    expect((next.weightKg, next.reps, next.up), (30, 5, false));
    fit.setNextKg(squat, 35);
    expect(line(fit.routinePlan(fit.routines.first).exercises.first), '5x5@35.0');
  });

  test('QA-597 one rep short of the level keeps the weight too', () {
    fresh();
    fit.applyTemplate(plan('fullbody'));
    final r = fit.routines.single;
    expect(line(fit.routinePlan(r).exercises.first), '3x9@20.0');
    train(r, (_, asked) => asked - 1);
    expect(line(fit.routinePlan(r).exercises.first), '3x9@20.0');
    expect(fit.nextTarget('qXTaZnJ')!.weightKg, 20);
    train(r, (_, asked) => asked);
    expect(line(fit.routinePlan(r).exercises.first), '3x9@22.5');
  });

  test('QA-598 adding a plan changes no lift that you set up, did or planned before', () {
    const squat = 'qXTaZnJ', bench = 'EIeI8Vf', row = 'eZyBC3j', dead = 'ila4NZS';
    fresh();
    fit
      ..toggleProgress(squat)
      ..bumpProgressStep(squat, 1);
    final step = fit.progressStep[squat];
    fit.sessions.add(LoggedSession(DateTime(2026, 6, 1, 18), 600, [
      LoggedExercise(bench, 'Bench', 'chest', [LoggedSet(5, 60)]),
    ]));
    final own = fit.createRoutine('Own');
    fit.addRoutineSlot(own, row);
    fit.applyTemplate(plan('stronglifts'));
    final press = fit.matchExerciseByName('Barbell Standing Wide Military Press')!.id;
    expect(fit.progressStep.keys, unorderedEquals([squat, dead, press]));
    expect(fit.progressStep[squat], step);
    expect(fit.hasProgress(bench), isFalse);
    expect(fit.hasProgress(row), isFalse);
    for (final mode in ['weight', 'reps']) {
      fresh();
      fit
        ..setAutoProgress(mode)
        ..applyTemplate(plan('stronglifts'));
      expect(fit.progressStep, isEmpty);
    }
    fresh();
    fit.applyTemplate(plan('ppl'));
    expect(fit.progressStep.keys.map((id) => fit.exerciseById(id)!.equipment).toSet(), {'Barbell'});
    expect(fit.hasProgress('25GPyDY'), isFalse);
  });

  test('QA-599 a plan that was added before keeps its long breaks after an update', () {
    fresh();
    final id = fit.createRoutine('Push-ups · Level 1');
    for (final (move, rest) in [('negative-push-up', 120), ('plank-hold', 180)]) {
      fit
        ..addRoutineSlot(id, move)
        ..setRoutineRest(id, move, rest);
    }
    fit.setPlannedSets(id, 'plank-hold', List.filled(4, const PlannedSet(sec: 60)));
    fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);
    fit.applyTemplate(plan('calis-push'));
    final old = fit.routineById(id)!;
    expect(old.rest, {'negative-push-up': 120, 'plank-hold': 180});
    expect([for (final p in fit.plannedSets(old, 'plank-hold')) p.sec], [60, 60, 60, 60]);
  });

  test('QA-600 without a band the warm-up for pull-ups stays light', () {
    for (final (name, spot, items) in spots) {
      atSpot(spot, items);
      fit.applyTemplate(plan('calis-pull'));
      final warm = fit.routines.firstWhere((r) => r.name == 'Pull-ups · Warm-up');
      for (final id in warm.exerciseIds) {
        final ex = fit.exerciseById(id)!;
        expect(['Bodyweight', 'Band', 'Cable'], contains(ex.equipment), reason: '$name ${ex.name}');
        expect(kNeedsKit.contains(id), isFalse, reason: '$name ${ex.name}');
      }
    }
  });

  test('QA-607 a break you set yourself stays, in a set, a workout, an exercise and everywhere', () {
    const bench = 'EIeI8Vf', curl = '25GPyDY';
    List<int> breaks(void Function(String routine) set) {
      fresh();
      final id = fit.createRoutine('Own');
      fit
        ..addRoutineSlot(id, bench)
        ..addRoutineSlot(id, curl);
      set(id);
      fit.startRoutine(fit.routineById(id)!);
      final out = <int>[];
      while (fit.session?.complete == false && out.length < 9) {
        fit.guideFewer(fit.guide!.reps!);
        if (fit.guide?.phase == Phase.rest) out.add(fit.guide!.seconds);
        if (fit.session?.complete == false) fit.guideSkip();
      }
      return out;
    }

    expect(breaks((id) => fit.setRoutineRest(id, bench, 150)).take(3), [150, 150, 150]);
    expect(breaks((_) => fit.setExerciseRest(bench, 120)).take(3), [120, 120, 120]);
    expect(breaks((_) => fit.setRestSeconds(90)), everyElement(90));
    expect(
        breaks((id) => fit
          ..setExerciseRest(bench, 120)
          ..setRoutineRest(id, bench, 150)).take(3),
        [150, 150, 150]);
  });
}
