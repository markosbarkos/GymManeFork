import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/catalog/turns.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/state/fit_state.dart';

final _day = DateTime(2026, 6, 15, 18);

const _lifts = {
  'dumbbell press': 'SpYC0Kp',
  'light dumbbell raise': 'DsgkuIt',
  'one arm row': 'one-arm-dumbbell-row',
  'dumbbell step up': 'gFyFj9z',
  'kettlebell squat': 'kettlebell-goblet-squat',
  'barbell deadlift': 'wQ2c4XD',
  'machine press': 'WbNq5Xu',
  'leg press': '7zdxRTl',
  'cable row': 'fUBheHs',
  'light cable raise': 'goJ6ezq',
};

void _begin({String spot = 'gym', Set<String>? items, int age = 30, int level = 1, bool bySets = true, String units = 'kg'}) {
  fit
    ..resetAllData()
    ..units = units
    ..setLevel(level)
    ..setBySets(bySets);
  fit.profile
    ..age = age
    ..heightCm = 175
    ..weightKg = 72;
  fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 0, to: 1200)]]));
  fit.toggleSpot(spot);
  fit.gear[spot] = {...?(items ?? kSpotStart[spot]?.toSet())};
  fit.finishSetup();
  fit.course!.step = 27;
}

CourseMove _move(String id, {int seconds = 40, double share = 1}) {
  final e = fit.exerciseById(id)!;
  return CourseMove(e, id, fit.courseSlotOf(e), sets: 2, seconds: seconds, rest: 75, share: share);
}

void _trained(String id, List<LoggedSet> sets, DateTime at, {int? felt, int? step}) {
  final e = fit.exerciseById(id)!;
  fit.sessions.add(LoggedSession(at, 900, [LoggedExercise(id, e.name, e.primary, sets)], course: step ?? fit.course!.step)
    ..felt = felt);
  fit.notifyListeners();
}

CourseResult _said(int? answer, {Map<String, double> did = const {}}) =>
    (answer: answer, share: 1, early: false, badNight: false, hungry: false, did: did);

typedef _Did = ({double kg, int asked, int reps, int felt});

List<_Did> _lift(String id, int times, {required int Function(int) says, double Function(int)? part, double Function(int, double)? own}) {
  final out = <_Did>[];
  final from = fit.sessions.isEmpty
      ? DateTime.now().subtract(const Duration(days: 2))
      : fit.sessions.last.date.add(const Duration(minutes: 10));
  for (var i = 0; i < times; i++) {
    final sets = fit.courseExercise(_move(id)).sets;
    final kg = own?.call(i, sets.first.weight) ?? sets.first.weight, asked = sets.first.weakReps, felt = says(i);
    final did = math.max(1, (asked * (part?.call(i) ?? 1)).floor());
    final at = from.add(Duration(minutes: i * 10));
    _trained(id, [for (final _ in sets) LoggedSet(did, kg)], at, felt: felt);
    fit.course!.finish(
        _said(felt, did: {id: did / asked}),
        pace: 1,
        now: at.add(const Duration(minutes: 1)));
    fit.course!.step = 27;
    out.add((kg: kg, asked: asked, reps: did, felt: felt));
  }
  return out;
}

bool _goesUp(double from, double to) => to > from + 0.01;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('QA-231 the weights over 200 workouts', () {
    void every(void Function(String name, String id) check) {
      for (final units in ['kg', 'lb']) {
        for (final (i, MapEntry(key: name, value: id)) in _lifts.entries.indexed) {
          final bySets = (i + units.length + (units == 'kg' ? 0 : 1)).isEven;
          _begin(units: units, bySets: bySets, level: i % 3);
          check('$name $units ${bySets ? 'by sets' : 'by time'}', id);
        }
      }
    }

    void small(String why, String id, _Did was, _Did now) {
      if (!_goesUp(was.kg, now.kg)) return;
      expect(now.kg, lessThanOrEqualTo(fit.steppedKg(id, was.kg, 1) + 0.01), reason: '$why: one step at a time');
    }

    test('just right: never lower, and heavier over time', () {
      every((why, id) {
        final all = _lift(id, 200, says: (_) => 0);
        for (var i = 1; i < all.length; i++) {
          expect(all[i].kg, greaterThanOrEqualTo(all[i - 1].kg - 0.01), reason: '$why, workout $i');
          small('$why, workout $i', id, all[i - 1], all[i]);
        }
        expect(all.last.kg, greaterThan(all.first.kg * 1.9), reason: why);
        expect(all.map((x) => x.asked), everyElement(inInclusiveRange(4, 25)), reason: why);
      });
    });

    test('too easy: faster, still one step at a time', () {
      every((why, id) {
        final easy = _lift(id, 30, says: (_) => 1);
        for (var i = 1; i < easy.length; i++) {
          expect(easy[i].kg, greaterThanOrEqualTo(easy[i - 1].kg - 0.01), reason: '$why, workout $i');
          small('$why, workout $i', id, easy[i - 1], easy[i]);
        }
        final hard = easy.last.kg;
        fit.sessions.clear();
        fit.course!.last = 0;
        expect(hard, greaterThanOrEqualTo(_lift(id, 30, says: (_) => 0).last.kg), reason: why);
      });
    });

    test('too hard: never higher than the last time', () {
      every((why, id) {
        final all = _lift(id, 200, says: (_) => -1);
        for (var i = 1; i < all.length; i++) {
          expect(all[i].kg, lessThanOrEqualTo(all[i - 1].kg + 0.01), reason: '$why, workout $i');
        }
        final least = id == 'wQ2c4XD' ? (fit.isLbFor(id) ? 45 / 2.20462 : 20) : 0.9;
        expect(all.last.kg, greaterThan(least - 0.01), reason: why);
      });
    });

    test('mixed answers and fewer reps typed in: only down after a miss or too hard', () {
      every((why, id) {
        final dice = math.Random(3);
        final says = [for (var i = 0; i < 200; i++) const [0, 0, 0, 1, -1][dice.nextInt(5)]];
        final part = [for (var i = 0; i < 200; i++) dice.nextInt(6) == 0 ? 0.6 : 1.0];
        final all = _lift(id, 200, says: (i) => says[i], part: (i) => part[i]);
        for (var i = 1; i < all.length; i++) {
          final was = all[i - 1], now = all[i];
          small('$why, workout $i', id, was, now);
          if (was.felt < 0 || was.reps < was.asked) {
            expect(now.kg, lessThanOrEqualTo(was.kg + 0.01), reason: '$why, workout $i');
          } else {
            expect(now.kg, greaterThanOrEqualTo(was.kg - 0.01), reason: '$why, workout $i');
          }
        }
      });
    });
  });

  test('QA-231 every level goes the same way, by sets and by time', () {
    for (final bySets in [true, false]) {
      for (final level in [0, 1, 2]) {
        for (final id in _lifts.values) {
          _begin(bySets: bySets, level: level);
          final all = _lift(id, 24, says: (_) => 0);
          expect([for (var i = 1; i < all.length; i++) if (all[i].kg < all[i - 1].kg - 0.01) i], isEmpty, reason: '$id $level');
          expect(all.last.kg * (1 + all.last.asked / 30), greaterThan(all.first.kg * (1 + all.first.asked / 30) * 1.2));
        }
      }
    }
  });

  test('QA-232 no weight goes up in a light week, after sickness, or on an easy day, and an easy day costs nothing', () {
    const press = 'WbNq5Xu';
    void done(int reps) => _trained(press, [for (var i = 0; i < 2; i++) LoggedSet(reps, 20)], DateTime.now(), felt: 1);
    double kg({double share = 1}) => fit.courseExercise(_move(press, seconds: (40 * share).round(), share: share)).sets.first.weight;
    int reps({double share = 1}) => fit.courseExercise(_move(press, seconds: (40 * share).round(), share: share)).sets.first.reps;
    _begin();
    done(14);
    expect(kg(), 22.5);
    fit.course!.back = 4;
    expect((kg(share: 0.75), reps(share: 0.75)), (20, 11));
    fit.course!
      ..back = 0
      ..lightUntil = DateTime.now().add(const Duration(days: 3));
    expect((kg(), reps()), (20, 14));
    fit.course!.lightUntil = null;
    expect(kg(), 22.5);
    _begin();
    done(10);
    fit.course!.say = CourseSay.easy;
    done(8);
    fit.course!
      ..finish(_said(0, did: {press: 1}), pace: 1, now: DateTime.now())
      ..say = null;
    expect((kg(), reps()), (20, 12), reason: 'ten reps done, one more, one more for too easy');
  });

  test('QA-233 a barbell never weighs less than its bar', () {
    for (final (units, bar) in [('kg', 20.0), ('lb', 45.0)]) {
      _begin(units: units);
      const lift = 'wQ2c4XD';
      double shown() => fit.toDisplayWeight(fit.courseExercise(_move(lift)).sets.first.weight);
      expect(shown(), closeTo(bar, 0.01));
      _trained(lift, [LoggedSet(3, fit.fromDisplayWeight(bar)), LoggedSet(2, fit.fromDisplayWeight(bar))], DateTime.now(), felt: -1);
      expect(shown(), closeTo(bar, 0.01));
      fit.setExerciseBar(lift, 10);
      fit.sessions.clear();
      fit.notifyListeners();
      expect(shown(), closeTo(fit.toDisplayWeight(fit.firstWeight(lift)), 0.01), reason: 'an own bar that is lighter');
    }
  });

  test('QA-234 first weights are half under 16 and from 65 on', () {
    double first(String id, int age, String units) {
      _begin(age: age, units: units);
      return fit.toDisplayWeight(fit.courseExercise(_move(id)).sets.first.weight);
    }

    for (final (id, units, full, half) in [
      ('WbNq5Xu', 'kg', 20.0, 10.0),
      ('NbVPDMW', 'kg', 6.0, 3.0),
      ('goJ6ezq', 'kg', 5.0, 2.5),
      ('one-arm-dumbbell-row', 'lb', 20.0, 10.0),
      ('7zdxRTl', 'lb', 85.0, 40.0),
    ]) {
      expect(first(id, 30, units), closeTo(full, 0.01), reason: id);
      expect([for (final age in [14, 65, 80]) first(id, age, units)], everyElement(closeTo(half, 0.01)), reason: '$id $units');
      expect(first(id, 16, units), closeTo(full, 0.01));
    }
  });

  test('QA-235 plus and minus go to the next weight that exists', () {
    _begin();
    List<double> steps(String id, double from, int dir) {
      final out = <double>[];
      var kg = from;
      for (var i = 0; i < 4; i++) {
        kg = fit.steppedKg(id, kg, dir);
        out.add(kg);
      }
      return out;
    }

    expect(steps('DsgkuIt', 4, 1), [5, 6, 7, 8]);
    expect(steps('DsgkuIt', 9, 1), [10, 12, 14, 16]);
    expect(steps('DsgkuIt', 18, 1), [20, 22.5, 25, 27.5]);
    expect(steps('DsgkuIt', 11, -1), [10, 9, 8, 7]);
    expect(steps('kettlebell-goblet-squat', 12, 1), [14, 16, 18, 20]);
    expect(steps('WbNq5Xu', 21, 1), [22.5, 25, 27.5, 30]);
    expect(steps('WbNq5Xu', 21, -1), [20, 17.5, 15, 12.5]);
    expect(steps('DsgkuIt', 1, -1), everyElement(0));
    fit.setWeightStep(0.5);
    expect(steps('DsgkuIt', 4, 1), [4.5, 5, 5.5, 6]);
  });

  group('QA-236 a weight set by hand', () {
    const squat = 'dumbbell-squat', press = 'WbNq5Xu';

    test('is used, and the course goes on from there', () {
      _begin();
      _lift(press, 3, says: (_) => 0);
      fit.setNextKg(press, 45);
      final set = fit.courseExercise(_move(press)).sets.first;
      expect((set.weight, set.reps), (45, 5), reason: 'far above the last weight there are few reps');
      final up = _lift(press, 6, says: (_) => 0, own: (i, kg) => i == 0 ? 45 : kg);
      expect(up.first.kg, 45);
      fit.nextKg.clear();
      expect(fit.courseExercise(_move(press)).sets.first.weight, greaterThanOrEqualTo(45));
    });

    test('that is lower stays low and grows in small steps', () {
      _begin();
      _lift(squat, 12, says: (_) => 0);
      final all = _lift(squat, 12, says: (_) => 0, own: (i, kg) => i == 0 ? 6 : kg);
      expect(all[1].kg, 6);
      for (var i = 2; i < all.length; i++) {
        expect(all[i].kg, lessThanOrEqualTo(all[i - 1].kg + 1.01));
      }
      expect(all.last.kg, lessThan(9));
    });
  });

  test('QA-237 weights that an older version let sink come back one step at a time', () {
    _begin();
    const press = 'WbNq5Xu';
    final old = DateTime.now().subtract(const Duration(days: 20));
    for (final (i, kg) in [20.0, 17.5, 15.0, 12.5, 10.0, 7.5].indexed) {
      _trained(press, [LoggedSet(10, kg), LoggedSet(10, kg)], old.add(Duration(days: i * 2)), felt: 0);
    }
    fit.course!.exact = old.subtract(const Duration(days: 1));
    expect(_lift(press, 3, says: (_) => 0).map((x) => x.kg), everyElement(7.5), reason: 'a course of this version leaves it');
    fit.sessions.removeRange(6, 9);
    fit.course!.exact = null;
    expect(_lift(press, 7, says: (_) => 0).map((x) => x.kg), [10, 12.5, 15, 17.5, 20, 20, 20]);
  });

  test('QA-238 a move that is new starts with 8 reps or 20 seconds, whatever was answered before', () {
    for (final (spot, items) in [('gym', null), ('home', <String>{}), ('home', {'mat', 'chair', 'band', 'bar'}), ('outdoors', <String>{})]) {
      _begin(spot: spot, items: items);
      final c = fit.course!;
      for (var i = 0; i < 40; i++) {
        c.finish(_said(1), pace: 1, now: DateTime.now());
      }
      for (var n = 1; n <= 200; n += 3) {
        c
          ..step = n
          ..count = n;
        for (final m in fit.courseMoves(tired: const {})) {
          final most = fit.isTimed(m.ex.id) ? 20 : 8 * fit.paceOf(m.ex.id);
          expect(m.seconds, lessThanOrEqualTo(most.ceil()), reason: '$spot $n ${m.ex.name}');
        }
      }
    }
  });

  group('QA-239 from one workout to the next', () {
    CourseMove push() => fit.courseMoves(tired: const {}).firstWhere((m) => m.slot == CourseSlot.push);

    void did(CourseMove m, int reps, {int? felt, int ago = 2}) =>
        _trained(m.ex.id, [for (var i = 0; i < m.sets; i++) LoggedSet(reps, 0)], DateTime.now().subtract(Duration(days: ago)), felt: felt);

    test('a move goes up by two reps at most, from what was really done', () {
      _begin(spot: 'home');
      final c = fit.course!;
      for (var i = 0; i < 9; i++) {
        c.finish(_said(1), pace: 1, now: DateTime.now());
      }
      c
        ..step = 30
        ..learned.addAll([for (final m in fit.courseStepMoves(30)) m.ex.id]);
      final m = push();
      var last = 8;
      did(m, last, ago: 20);
      for (var i = 0; i < 12; i++) {
        final next = (push().seconds / 3).round();
        expect(next, inInclusiveRange(last, last + math.max(2, (last * 0.15).round())));
        last = next;
        did(m, next, ago: 19 - i);
      }
      expect(last, 20);
      did(m, 9, ago: 1);
      c.finish(_said(0, did: {m.ex.id: 0.45}), pace: 1, now: DateTime.now());
      c.step = 30;
      expect((push().seconds / 3).round(), lessThanOrEqualTo(11), reason: 'asked 20, done 9');
    });

    test('nothing done is taken back while it is not too hard', () {
      _begin(spot: 'home');
      final c = fit.course!..step = 30;
      final m = push();
      c.learned.add(m.ex.id);
      did(m, 15);
      expect((push().seconds / 3).round(), greaterThanOrEqualTo(15));
      did(m, 15, felt: -1, ago: 1);
      c.finish(_said(-1), pace: 1, now: DateTime.now());
      expect((push().seconds / 3).round(), lessThan(15));
      c.lightUntil = DateTime.now().add(const Duration(days: 2));
      expect((push().seconds / 3).round(), lessThan(15));
    });

    test('an easy day does not lower the next one', () {
      _begin(spot: 'home');
      final c = fit.course!..step = 30;
      final m = push();
      c.learned.add(m.ex.id);
      did(m, 14, ago: 4);
      c.say = CourseSay.easy;
      did(m, 8);
      c
        ..finish(_said(0), pace: 1, now: DateTime.now().subtract(const Duration(days: 2)))
        ..say = null;
      expect((push().seconds / 3).round(), greaterThanOrEqualTo(14));
    });

    test('after four weeks away it starts small again', () {
      _begin(spot: 'home');
      final c = fit.course!..step = 30;
      final m = push();
      c.learned.add(m.ex.id);
      did(m, 18, ago: 29);
      expect((push().seconds / 3).round(), lessThanOrEqualTo(8));
      final kg = fit.exerciseById('WbNq5Xu')!;
      _begin();
      _trained(kg.id, [LoggedSet(12, 40)], DateTime.now().subtract(const Duration(days: 60)));
      final set = fit.courseExercise(_move(kg.id)).sets.first;
      expect((set.weight, set.reps), (35, 8));
    });
  });

  test('QA-240b on the day of a new move the others stay as they were', () {
    _begin(spot: 'home', items: {'mat', 'chair', 'band', 'bar'});
    final c = fit.course!..step = 27;
    for (final m in fit.courseStepMoves(27)) {
      c.learned.add(m.ex.id);
      _trained(m.ex.id, [LoggedSet(fit.isTimed(m.ex.id) ? 0 : 9, 0, sec: fit.isTimed(m.ex.id) ? 24 : null)],
          DateTime.now().subtract(const Duration(days: 3)));
    }
    int asked(CourseMove m) => fit.isTimed(m.ex.id) ? m.seconds : (m.seconds / fit.paceOf(m.ex.id)).round();
    c.step = 28;
    final moves = fit.courseStepMoves(28), fresh = moves.firstWhere((m) => m.slot == CourseSlot.pull);
    expect(c.learned.contains(fresh.ex.id), isFalse);
    expect([for (final m in moves) if (m != fresh) asked(m)], [9, 9, 9, 24]);
    c.learned.add(fresh.ex.id);
    fit.notifyListeners();
    final next = [for (final m in fit.courseStepMoves(28)) if (m.slot != CourseSlot.pull) asked(m)];
    expect(next, everyElement(greaterThanOrEqualTo(9)));
    expect(next.take(3), contains(greaterThan(9)));
  });

  test('QA-240 every name of a step is true, for every answer given before', () {
    for (final (says, answers) in [('nothing', <int>[]), ('easy', List.filled(12, 1)), ('hard', List.filled(12, -1)), ('mixed', [1, 1, 0, -1, -1, 0, 1])]) {
      final c = Course(made: _day);
      for (final f in answers) {
        c.finish(_said(f), pace: 1, now: _day);
      }
      final kinds = <CourseKind>{};
      for (var n = c.step + 1; n <= 400; n++) {
        final was = c.stepAt(n - 1), step = c.stepAt(n);
        kinds.add(step.kind);
        List<int> seconds(CourseStep s) => [for (final slot in CourseSlot.values) s.secondsOf(slot)];
        List<int> sets(CourseStep s) => [for (final slot in CourseSlot.values) s.setsOf(slot, 5)];
        final reason = '$says $n ${step.kind}';
        switch (step.kind) {
          case CourseKind.longer:
            expect([for (final (i, s) in seconds(step).indexed) s - seconds(was)[i]], contains(greaterThan(0)), reason: reason);
          case CourseKind.shorter:
            expect(c.restAt(n), lessThan(c.restAt(n - 1) + 1), reason: reason);
          case CourseKind.sets:
            expect([for (final (i, s) in sets(step).indexed) s - sets(was)[i]], contains(greaterThan(0)), reason: reason);
          case CourseKind.move:
            for (final slot in CourseSlot.values.where((s) => s != step.fresh)) {
              expect(step.secondsOf(slot), lessThanOrEqualTo(was.secondsOf(slot)), reason: reason);
            }
          default:
        }
      }
      expect(kinds, containsAll([CourseKind.longer, CourseKind.sets, CourseKind.move]));
    }
  });

  test('QA-241 one more set is for two moves, on upper and on lower days', () {
    for (var n = 7; n <= 400; n += 4) {
      final step = courseStep(n);
      expect(step.kind, CourseKind.sets);
      for (final most in [3, 4, 5]) {
        final more = [for (final s in CourseSlot.values) if (step.setsOf(s, most) > courseStep(n - 1).setsOf(s, most)) s];
        expect(more.length, inInclusiveRange(1, 2), reason: '$n $most');
        if (most > 3) {
          expect(more.toSet().intersection({CourseSlot.push, CourseSlot.pull, CourseSlot.core}), isNotEmpty);
          expect(more.toSet().intersection({CourseSlot.legs, CourseSlot.hips, CourseSlot.core}), isNotEmpty);
        }
        for (final s in CourseSlot.values) {
          expect(step.setsOf(s, most), inInclusiveRange(1, most));
        }
      }
    }
  });

  group('QA-242 too hard', () {
    test('no new move while two of the last three answers say so', () {
      final c = Course(made: _day)..step = 23;
      for (final f in [-1, -1, 0, 0]) {
        c.finish(_said(f), pace: 2, now: _day);
      }
      c.step = 23;
      c.felts
        ..clear()
        ..addAll([0, -1, -1]);
      c.good = 2;
      expect(c.stepAt(24).fresh, isNotNull);
      c.finish(_said(0), pace: 2, now: _day);
      expect((c.step, c.good), (23, 3), reason: 'two of the last three');
      c.finish(_said(0), pace: 2, now: _day);
      expect(c.step, 24);
    });

    test('ends at five reps or 15 seconds and 90 seconds of break in the first part', () {
      _begin(spot: 'home', age: 45);
      fit.profile.weightKg = 125;
      final c = fit.course!..step = 1;
      for (var i = 0; i < 40; i++) {
        c.finish(_said(-1), pace: 1, now: DateTime.now());
      }
      c.step = 2;
      for (final m in fit.courseMoves(tired: const {})) {
        expect(m.seconds, greaterThanOrEqualTo(15));
        expect(m.rest, lessThanOrEqualTo(90));
      }
    });

    test('twice under 60 percent goes back to the move before for eight workouts, then tries again', () {
      _begin(spot: 'home', items: {'mat', 'chair', 'band', 'bar'});
      final c = fit.course!..step = 48;
      Exercise main() => fit.courseMoveOf(c.now, CourseSlot.pull)!;
      final hard = main();
      expect(hard.id, 'lBDjFxJ');
      c.finish(_said(0, did: {hard.id: 0.2}), pace: 0, now: DateTime.now());
      expect(main().id, hard.id);
      c.finish(_said(0, did: {hard.id: 0.9}), pace: 0, now: DateTime.now());
      c.finish(_said(0, did: {hard.id: 0.2}), pace: 0, now: DateTime.now());
      expect(main().id, hard.id, reason: 'not twice in a row');
      c.finish(_said(0, did: {hard.id: 0.3}), pace: 0, now: DateTime.now());
      c.step = 48;
      expect(main().id, 'negative-pull-up');
      expect(c.now.fresh, isNull);
      expect(Course.fromJson(jsonDecode(jsonEncode(c.toJson())))!.down, c.down);
      for (var i = 0; i < 8; i++) {
        expect(main().id, isNot(hard.id), reason: 'workout $i');
        c.finish(_said(0), pace: 0, now: DateTime.now());
        c.step = 48;
      }
      expect(main().id, hard.id);
    });
  });

  test('QA-242b two or three reps that are too hard are no workout: back to the easier move', () {
    _begin(spot: 'home');
    final c = fit.course!..step = 4;
    void workout(int reps, int answer) {
      final s = fit.coursePlan();
      final e = s.exercises.firstWhere((e) => e.primary == 'chest');
      expect(e.id, 'incline-push-up');
      for (final st in e.sets) {
        st
          ..reps = reps
          ..done = true;
      }
      c
        ..open = s
        ..finish(_said(answer, did: {e.id: 1}), pace: 0, now: DateTime.now())
        ..step = 4;
    }

    workout(3, -1);
    workout(3, 0);
    workout(6, -1);
    workout(3, -1);
    workout(3, -1);
    expect(fit.courseMoveOf(c.now, CourseSlot.push)!.id, anyOf('wall-push-up', 'knee-push-up'));
  });

  test('QA-243 go easy, go normal and a little harder', () {
    _begin(spot: 'home');
    final c = fit.course!;
    List<CourseMove> plan(CourseSay say) => fit.courseMoves(say: say, tired: const {});
    int sets(CourseSay say) => plan(say).fold(0, (a, m) => a + m.sets);
    int work(CourseSay say) => plan(say).fold(0, (a, m) => a + m.sets * m.seconds);
    for (final (name, change) in <(String, void Function())>[
      ('step 1', () => c.step = 1),
      ('step 7', () => c.step = 7),
      ('sick, first workout', () => c.back = 4),
      ('sick, third workout', () => c.back = 2),
      ('light week', () => c.lightUntil = DateTime.now().add(const Duration(days: 2))),
      ('light week, step 30', () => c.step = 30),
    ]) {
      c
        ..back = 0
        ..lightUntil = null
        ..step = 7;
      final normal = sets(CourseSay.normal), at = c.step;
      change();
      expect(plan(CourseSay.easy).map((m) => m.sets), everyElement(1), reason: name);
      expect(work(CourseSay.easy), lessThan(work(CourseSay.normal)), reason: name);
      expect(sets(CourseSay.hard), greaterThanOrEqualTo(sets(CourseSay.normal)), reason: name);
      if (name.startsWith('sick') || name == 'light week') {
        expect(c.step, at);
        expect(sets(CourseSay.normal), lessThan(normal), reason: name);
        expect(sets(CourseSay.hard), lessThanOrEqualTo(normal), reason: name);
      }
    }
  });

  test('QA-244 too easy after an easy day and too hard after a harder one count half', () {
    for (final (say, answer, by) in [(CourseSay.easy, 1, 0.5), (CourseSay.easy, -1, -1), (CourseSay.hard, -1, -0.5), (CourseSay.hard, 1, 1), (null, 1, 1)]) {
      final c = Course(made: _day)
        ..say = say
        ..finish(_said(answer), pace: 1, now: _day);
      expect(c.easeAt(1), by, reason: '$say $answer');
    }
  });

  test('QA-242c too hard is forgotten slowly while the steps go on, too easy is not', () {
    final hard = Course(made: _day)..step = 45, easy = Course(made: _day)..step = 45;
    for (var i = 0; i < 8; i++) {
      hard.finish(_said(-1), pace: 1, now: _day);
      easy.finish(_said(1), pace: 1, now: _day);
    }
    final from = hard.step, rest = hard.restAt(from + 5);
    expect(rest, 120);
    var last = hard.easeAt(from);
    while (hard.step < from + 25) {
      hard.finish(_said(0), pace: 1, now: _day);
      expect(hard.easeAt(hard.step), greaterThanOrEqualTo(last - 0.001));
      expect(hard.easeAt(hard.step), lessThanOrEqualTo(last + 1.5));
      last = hard.easeAt(hard.step);
    }
    expect(last, greaterThan(-1));
    final now = easy.easeAt(easy.step + 5);
    for (var i = 0; i < 40; i++) {
      easy.finish(_said(0), pace: 1, now: _day);
    }
    expect(easy.easeAt(easy.step + 5), now);
  });

  test('QA-245 answers of a time before a long break do not come back', () {
    final c = Course(made: _day)..step = 6;
    c.finish(_said(-1), pace: 1, now: _day);
    c
      ..missed(200, _day)
      ..finish(_said(0), pace: 1, now: _day);
    expect([for (var n = 1; n < 12; n++) c.easeAt(n)], everyElement(0));
    final often = Course(made: _day)..step = 46;
    for (var i = 0; i < 6; i++) {
      often.finish(_said(-1), pace: 1, now: _day);
    }
    often.missed(40, _day);
    expect(often.easeAt(often.step), lessThan(-3), reason: 'too hard six times stays known');
  });

  test('QA-246 the slow start ends in small parts, also in a course that is running', () {
    final c = Course(made: _day)..startSlow(1);
    expect([for (final n in [1, 20, 21, 31, 41, 51]) c.easeAt(n)], [-1, -1, -0.75, -0.5, -0.25, 0]);
    final old = Course.fromJson({
      'made': _day.toIso8601String(),
      'at': 18,
      'ease': [[1, -2, 20]],
    })!;
    expect([for (final n in [18, 20, 21, 31, 41, 51]) old.easeAt(n)], [-2, -2, -1.5, -1, -0.5, 0]);
  });

  group('QA-247 the minutes', () {
    test('count the pages of new moves and the changes', () {
      _begin(spot: 'home');
      fit.course!.step = 1;
      final plan = fit.coursePlan();
      expect(fit.courseSecondsOf(plan), fit.secondsFor(plan.exercises) - 5 + 5 * 20 + 4 * 10);
      expect(fit.minutesOf(plan), (fit.courseSecondsOf(plan) / 60).round());
      fit.course!.learned.addAll([for (final e in plan.exercises) e.id]);
      expect(fit.courseSecondsOf(plan), fit.secondsFor(plan.exercises) + 4 * 10);
    });

    test('fit into short free times, with three moves or more', () {
      for (final minutes in [5, 8, 10, 15, 20, 30, 45, 60, 90, 120]) {
        for (final (spot, step) in [('home', 1), ('home', 7), ('gym', 30), ('gym', 51), ('home', 91), ('gym', 131)]) {
          _begin(spot: spot);
          fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 0, to: minutes)]]));
          fit.course!.step = step;
          for (final say in CourseSay.values) {
            final moves = fit.courseToday(say: say), took = fit.courseSecondsOf(fit.coursePlan(say: say));
            expect(moves.length, greaterThanOrEqualTo(3));
            if (minutes >= 10) expect(took, lessThanOrEqualTo(minutes * 60), reason: '$spot $step $minutes $say');
            final sets = [for (final m in moves) m.sets];
            if (moves.length < 5) expect(sets, everyElement(1));
          }
        }
      }
    });

    test('take sets from the move with the most', () {
      _begin(spot: 'home');
      fit.course!
        ..step = 7
        ..learned.addAll([for (final m in fit.courseStepMoves(7)) m.ex.id]);
      for (var minutes = 30; minutes >= 6; minutes--) {
        fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 0, to: minutes)]]));
        final sets = [for (final m in fit.courseToday()) m.sets];
        if (sets.reduce(math.max) < 3) expect(sets.reduce(math.max) - sets.reduce(math.min), lessThanOrEqualTo(1), reason: '$minutes');
      }
    });
  });

  test('QA-248 impossible values in the saved course are left out or limited', () {
    final whole = (Course(made: _day)
          ..step = 27
          ..learned.add('a'))
        .toJson();
    for (final key in ['at', 'good', 'cut', 'best', 'quick', 'n', 'last', 'same', 'size', 'once', 'rest', 'back', 'goal', 'wait', 'say', 'ease', 'shift', 'skill', 'skips', 'short', 'down', 'felt', 'soft', 'exact']) {
      for (final bad in <Object?>[-1, 1e308, double.infinity, double.nan, 'x', [], [[1e308, 1e308]], [[1, 1e308, double.infinity]], {'a': double.infinity}, {'a': [1e308, 'x']}, {'push': [1e308, -5]}]) {
        final c = Course.fromJson({...whole, key: bad});
        expect(c, isNotNull, reason: '$key $bad');
        expect(c!.learned, {'a'});
        expect(c.easeAt(c.step).abs(), lessThanOrEqualTo(10));
        expect(c.stepAt(c.step).at, greaterThan(0));
        jsonEncode(c.toJson());
      }
    }
  });

  test('QA-249 moves that change sides have an even number of reps', () {
    _begin(spot: 'home');
    final c = fit.course!;
    for (var n = 21; n < 300; n += 7) {
      c
        ..step = n
        ..count = n;
      for (final m in fit.courseMoves(tired: const {})) {
        c.learned.add(m.ex.id);
        final set = fit.courseExercise(m).sets.first;
        if (kInTurns.contains(m.ex.id)) expect(set.reps.isEven, isTrue, reason: '$n ${m.ex.name} ${set.reps}');
      }
    }
    for (final id in kInTurns) {
      final e = fit.exerciseById(id)!;
      expect(fit.isSidedReps(id) || fit.isEachSide(id), isFalse, reason: e.name);
    }
  });

  test('QA-250 the course still sees a tired chest after 24 times too easy', () {
    _begin(spot: 'home');
    final c = fit.course!..step = 27;
    for (var i = 0; i < 24; i++) {
      c.finish(_said(1), pace: 1, now: DateTime.now());
    }
    c.step = 27;
    final push = fit.exerciseById('I4hDWkc')!;
    fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(hours: 20)), 900, [
      LoggedExercise(push.id, push.name, push.primary, [for (var i = 0; i < 5; i++) LoggedSet(20, 0)]),
    ]));
    fit.notifyListeners();
    expect(fit.courseMoves().map((m) => m.ex.primary), isNot(contains('chest')));
  });
}
