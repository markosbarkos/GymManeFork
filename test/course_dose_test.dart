import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/course_moves.dart';
import 'package:gymmane/catalog/hardness.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/catalog/short_steps.dart';
import 'package:gymmane/catalog/turns.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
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

int _plain(WorkoutSession plan) {
  final work = plan.exercises.fold(0, (n, e) => n + fit.setSeconds(e.id, e.sets.single) * fit.sidesOf(e));
  return kReadySeconds + work + 15 + 15 + 20 + 20;
}

CourseMove _move(String id, {int seconds = 40, double share = 1}) {
  final e = fit.exerciseById(id)!;
  return CourseMove(e, id, fit.courseSlotOf(e), sets: 2, seconds: seconds, rest: 75, share: share);
}

void _trained(String id, List<LoggedSet> sets, DateTime at, {int? felt, int? step}) {
  final e = fit.exerciseById(id)!;
  fit.sessions.add(LoggedSession(at, 60, [LoggedExercise(id, e.name, e.primary, sets)], course: step ?? fit.course!.step)
    ..felt = felt);
  fit.notifyListeners();
}

CourseResult _said(int? answer, {Map<String, double> did = const {}}) =>
    (answer: answer, early: false, did: did);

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

(double, int) _next(String id) {
  final set = fit.courseExercise(_move(id)).sets.first;
  return (set.weight, set.weakReps);
}

List<(double, int)> _owner(String id, int times, double Function(double) uses, {int says = 0, double part = 1, CourseSay? say}) {
  final out = <(double, int)>[];
  for (var i = 0; i < times; i++) {
    final e = fit.courseExercise(_move(id)), asked = _next(id), last = fit.sessions.lastOrNull?.date;
    out.add(asked);
    for (final st in e.sets) {
      st
        ..done = true
        ..weight = uses(st.weight)
        ..reps = (st.reps * part).floor();
      if (st.repsR != null) st.repsR = st.reps;
    }
    fit
      ..session = (WorkoutSession()
        ..exercises = [e]
        ..loggedAt = last?.add(const Duration(minutes: 1)) ?? DateTime.now().subtract(const Duration(hours: 3))
        ..course = CourseRun(27, e.sets.length, todayDate(), bases: {id: id}, kg: {id: asked.$1}))
      ..course!.say = say
      ..finishSession()
      ..courseAnswer(says);
    fit.course!.step = 27;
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
    expect((kg(), reps()), (22.5, 9), reason: 'ten reps done and too easy: the next weight');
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
      expect(all.last.kg, lessThan(11));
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
    expect(_lift(press, 7, says: (_) => 0).map((x) => x.kg), [10, 12.5, 15, 17.5, 20, 20, 22.5]);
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
        ..count = 0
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
      c
        ..step = 30
        ..count = 0;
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
        ..count = 0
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
      expect((c.step, c.good), (23, 2), reason: 'two of the last three');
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
      expect(fit.courseSecondsOf(plan), _plain(plan) - 5 + 20 + 2 * 5, reason: 'the pages of the other moves are the breaks');
      expect(fit.minutesOf(plan), (fit.courseSecondsOf(plan) / 60).round());
      fit.course!.learned.addAll([for (final e in plan.exercises) e.id]);
      expect(fit.courseSecondsOf(plan), _plain(plan) + 4 * 5);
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
    for (final key in ['at', 'good', 'cut', 'best', 'quick', 'n', 'last', 'same', 'size', 'once', 'rest', 'back', 'goal', 'wait', 'say', 'ease', 'shift', 'skill', 'skips', 'short', 'down', 'felt', 'soft', 'exact', 'names', 'waited']) {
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
    expect(fit.courseMoves(tired: fit.courseTired()).map((m) => m.ex.primary), isNot(contains('chest')));
  });

  group('QA-362 the weights really grow', () {
    const press = 'WbNq5Xu';

    (double, int) next(String id) {
      final set = fit.courseExercise(_move(id)).sets.first;
      return (set.weight, set.weakReps);
    }

    test('too hard with every rep done holds, only a move that was short goes down', () {
      _begin();
      _lift(press, 5, says: (_) => 0);
      final (kg, reps) = next(press);
      _lift(press, 1, says: (_) => -1);
      expect(next(press), (kg, reps));
      _lift(press, 1, says: (_) => -1, part: (_) => 0.7);
      final (after, few) = next(press);
      expect(after * (1 + few / 30), lessThan(kg * (1 + reps / 30)));
      expect(few, lessThanOrEqualTo(math.max(8, reps + 2)));
    });

    test('five uses of a lift that takes turns with others are enough for more weight', () {
      for (final units in ['kg', 'lb']) {
        for (final id in _lifts.values) {
          _begin(units: units);
          final first = _lift(id, 5, says: (_) => 0).first.kg;
          if (fit.steppedKg(id, first, 1) > first * 1.36) continue;
          expect(next(id).$1, greaterThan(first * 1.1), reason: '$id $units');
        }
      }
    });

    test('too easy is one weight step at once', () {
      _begin();
      _lift(press, 6, says: (_) => 0);
      final kg = fit.sessions.last.exercises.first.sets.first.weight;
      _lift(press, 1, says: (_) => 1);
      expect(next(press).$1, greaterThan(kg));
      expect(next(press).$2, greaterThanOrEqualTo(6));
    });

    test('the first three times find the weight, not under 16, from 65 on, or after too hard', () {
      for (final (age, says, finds) in [(30, 0, true), (15, 0, false), (66, 0, false), (30, -1, false)]) {
        _begin(age: age);
        final all = _lift(press, 4, says: (_) => says);
        expect(all[3].kg - all[0].kg, finds ? greaterThanOrEqualTo(7.4) : lessThan(5), reason: '$age $says');
        if (says < 0) expect(all[3].kg, all[0].kg);
      }
    });

    test('QA-436 how heavy a lift may get grows with the parts, and nothing falls', () {
      for (final age in [14, 30, 70]) {
        _begin(age: age);
        final c = fit.course!..step = 10;
        final first = _lift('one-arm-dumbbell-row', 1, says: (_) => 0).first.kg;
        c.step = 10;
        final all = <double>[];
        for (var i = 0; i < 30; i++) {
          c.step = 10;
          all.add(_lift('one-arm-dumbbell-row', 1, says: (_) => 1).last.kg);
        }
        expect(all.last, inInclusiveRange(first, first * 1.5 + 0.01), reason: '$age');
        c.step = 45;
        for (var i = 0; i < 30; i++) {
          c.step = 45;
          all.add(_lift('one-arm-dumbbell-row', 1, says: (_) => 1).last.kg);
        }
        expect(all.last, greaterThan(first * 1.5), reason: '$age');
        c.step = 10;
        expect(next('one-arm-dumbbell-row').$1, all.last, reason: '$age');
      }
    });

    test('an assisted machine helps less over time, and more after too few reps', () {
      _begin();
      final id = fit.allExercises.firstWhere((e) => fit.isAssisted(e.id) && fit.takesWeight(e.id)).id;
      final all = _lift(id, 12, says: (_) => 0);
      for (var i = 1; i < all.length; i++) {
        expect(all[i].kg, lessThanOrEqualTo(all[i - 1].kg));
      }
      expect(all.last.kg, lessThan(all.first.kg));
      final (kg, _) = next(id);
      _lift(id, 1, says: (_) => -1, part: (_) => 0.4);
      expect(next(id).$1, greaterThan(kg));
    });

    test('QA-439 under 16 and from 65 on the next weight waits until about 8 reps of it fit', () {
      for (final (age, least) in [(14, 7), (30, 6), (72, 7)]) {
        final asked = <int>{};
        for (final id in [press, 'one-arm-dumbbell-row']) {
          _begin(age: age);
          final all = _lift(id, 16, says: (_) => 0);
          expect(all.last.kg, greaterThan(all.first.kg), reason: '$age $id');
          asked.addAll([for (var i = 4; i < all.length; i++) if (all[i].kg > all[i - 1].kg) all[i].asked]);
        }
        expect(asked.reduce(math.min), least, reason: '$age');
      }
    });

    test('no set is longer than 60 seconds', () {
      for (final id in _lifts.values) {
        for (final says in [0, -1]) {
          _begin(units: 'lb');
          fit.profile.age = 66;
          final all = _lift(id, 40, says: (i) => i.isEven ? 0 : says, part: (i) => i % 5 == 4 ? 0.7 : 1);
          expect([for (final x in all) x.asked * fit.paceOf(id)], everyElement(lessThanOrEqualTo(60)), reason: id);
        }
      }
    });
  });

  test('QA-446 under 18 and from 65 on too easy counts like just right for the weights', () {
    for (final (age, same) in [(14, true), (17, true), (18, false), (30, false), (64, false), (65, true), (80, true)]) {
      for (final id in ['WbNq5Xu', 'one-arm-dumbbell-row']) {
        final after = <(double, int)>[];
        for (final says in [0, 1]) {
          _begin(age: age);
          final kg = _lift(id, 4, says: (_) => 0).last.kg;
          _trained(id, [LoggedSet(8, kg)], fit.sessions.last.date.add(const Duration(minutes: 10)), felt: 0);
          fit.sessions.last.felt = says;
          fit.notifyListeners();
          after.add(_next(id));
        }
        expect(after[0].$1 <= after[1].$1, isTrue, reason: '$age $id $after');
        if (same) expect(after[1], after[0], reason: '$age $id');
      }
    }
    for (final (age, up) in [(14, false), (30, true), (70, false)]) {
      _begin(age: age);
      final now = _lift('one-arm-dumbbell-row', 3, says: (_) => 0).last.kg;
      for (var i = 0; i < 2; i++) {
        _trained('one-arm-dumbbell-row', [LoggedSet(5, now)], fit.sessions.last.date.add(const Duration(minutes: 10)), felt: 1);
      }
      final (kg, reps) = _next('one-arm-dumbbell-row');
      expect((kg > now, reps), up ? (true, 6) : (false, 7), reason: '$age');
    }
  });

  test('QA-447 a lift not used for more than 28 days starts with its last weight, then goes on', () {
    for (final id in ['WbNq5Xu', 'one-arm-dumbbell-row', 'kettlebell-goblet-squat']) {
      for (final says in [0, 1]) {
        for (final (days, rests) in [(5, false), (28, false), (29, true), (90, true)]) {
          _begin();
          final kg = fit.firstWeight(id), today = DateTime.now().subtract(const Duration(minutes: 5));
          DateTime ago(int n) => DateTime(today.year, today.month, today.day - n, today.hour, today.minute);
          for (var n = days + 9; n > 0; n -= 3) {
            if (n > days) _trained(id, [LoggedSet(10, kg), LoggedSet(10, kg)], ago(days + (n - days)), felt: 0);
            if (n <= days) _trained('7zdxRTl', [LoggedSet(10, 40)], ago(n), felt: says);
          }
          fit.sessions
            ..removeWhere((s) => s.exercises.first.id == id)
            ..sort((a, b) => a.date.compareTo(b.date));
          _trained(id, [LoggedSet(10, kg), LoggedSet(10, kg)], ago(days), felt: says);
          fit.sessions.sort((a, b) => a.date.compareTo(b.date));
          fit.notifyListeners();
          final (now, reps) = _next(id);
          if (rests) {
            expect((now, reps), (kg, 10), reason: '$id $says $days');
            _trained(id, [LoggedSet(reps, now)], today, felt: says);
          }
          final (after, more) = _next(id);
          expect(after > kg || more > 10, isTrue, reason: '$id $says $days');
        }
      }
    }
  });

  test('QA-465 a lift that only comes every five to seven weeks still grows, slowly', () {
    for (final age in [14, 30, 70]) {
      _begin(age: age);
      const id = 'one-arm-dumbbell-row';
      final today = DateTime.now().subtract(const Duration(hours: 1));
      DateTime ago(int n) => DateTime(today.year, today.month, today.day - n, today.hour, today.minute);
      final first = fit.courseExercise(_move(id)).sets.first;
      var last = (first.weight, first.weakReps);
      final start = last.$1 * (1 + last.$2 / 30);
      for (var use = 0; use < 6; use++) {
        final all = [...fit.sessions];
        fit.sessions.clear();
        for (final s in all) {
          final d = s.date;
          fit.sessions.add(LoggedSession.fromJson(
              {...s.toJson(), 'd': DateTime(d.year, d.month, d.day - 35, d.hour, d.minute).toIso8601String()}));
        }
        for (var n = 32; n > 0; n -= 7) {
          _trained('7zdxRTl', [LoggedSet(10, 40)], ago(n), felt: 0);
        }
        final (kg, reps) = use == 0 ? last : _next(id);
        expect(kg, lessThanOrEqualTo(last.$1 * 1.35), reason: '$age, use $use');
        _trained(id, [LoggedSet(reps, kg), LoggedSet(reps, kg)], today, felt: 0);
        last = (kg, reps);
      }
      expect(last.$1 * (1 + last.$2 / 30), greaterThan(start * 1.08), reason: '$age');
    }
  });

  test('QA-470 "Too hard" asks for less also when the new move of the step was left out', () {
    var seen = 0;
    for (var step = 5; step < 60; step++) {
      _begin(spot: 'home');
      final c = fit.course!..step = step, fresh = fit.courseNewMove(step);
      if (fresh == null) continue;
      c.learned.addAll([for (final m in fit.courseStepMoves(step)) if (m.ex.id != fresh.id) m.ex.id]);
      final ids = [for (final m in fit.courseStepMoves(step)) if (m.ex.id != fresh.id && !fit.takesWeight(m.ex.id)) m.ex.id];
      for (final id in ids) {
        final timed = fit.modeOf(id).isNotEmpty;
        _trained(id, [for (var i = 0; i < 2; i++) timed ? LoggedSet(0, 0, sec: 40) : LoggedSet(14, 0)],
            DateTime.now().subtract(const Duration(days: 3)), felt: -1);
      }
      for (final m in fit.courseMoves(tired: const {}).where((m) => ids.contains(m.ex.id))) {
        final had = fit.modeOf(m.ex.id).isNotEmpty ? 40 : 14 * fit.paceOf(m.ex.id);
        seen++;
        expect(m.seconds, lessThan(had), reason: '$step ${m.ex.name}');
      }
    }
    expect(seen, greaterThan(20));
  });

  test('QA-471 the first time with a long hold in each rep is not longer than a minute', () {
    var seen = 0;
    for (final (spot, items) in [('gym', null), ('home', {'mat', 'chair', 'dumb'})]) {
      _begin(spot: spot, items: items);
      for (final e in fit.allExercises.where((e) => fit.takesWeight(e.id))) {
        while (fit.repHoldFor(e.id) < 10) {
          fit.cycleRepHold(e.id, 1);
        }
      }
      for (var step = 8; step < 80; step += 6) {
        fit.course!.step = step;
        for (final m in fit.courseMoves(tired: const {}).where((m) => fit.takesWeight(m.ex.id))) {
          seen++;
          expect(fit.courseExercise(m).sets.first.weakReps * fit.paceOf(m.ex.id), lessThanOrEqualTo(60),
              reason: '$spot $step ${m.ex.name}');
        }
      }
    }
    expect(seen, greaterThan(20));
  });

  test('QA-472 "Too hard" in a light week holds the weight in the next normal workout', () {
    const id = 'one-arm-dumbbell-row';
    for (final (felt, rises) in [(0, true), (-1, false)]) {
      _begin();
      final c = fit.course!, today = todayDate(), kg = fit.firstWeight(id);
      DateTime ago(int n) => DateTime.now().subtract(Duration(days: n));
      for (final n in [21, 18]) {
        _trained(id, [LoggedSet(12, kg), LoggedSet(12, kg)], ago(n), felt: 0);
      }
      c.lightUntil = DateTime(today.year, today.month, today.day - 5);
      _trained(id, [LoggedSet(12, kg)], ago(9), felt: felt);
      fit.sessions.add(LoggedSession.fromJson({...fit.sessions.removeLast().toJson(), 'dl': true}));
      _trained('7zdxRTl', [LoggedSet(10, 40)], ago(3), felt: 0);
      final (now, reps) = _next(id);
      expect(now > kg || reps > 12, rises, reason: '$felt: $now x $reps');
    }
  });

  test('QA-466 at 16 and 17 the next weight waits until eight reps of it fit', () {
    for (final (age, waits) in [(16, true), (17, true), (18, false)]) {
      _begin(age: age);
      const id = 'one-arm-dumbbell-row';
      final kg = _lift(id, 5, says: (_) => 0).last.kg;
      _trained(id, [LoggedSet(9, kg)], fit.sessions.last.date.add(const Duration(minutes: 10)), felt: 0);
      final (now, reps) = _next(id);
      if (waits) {
        expect(now == kg || reps >= 8, isTrue, reason: '$age: $kg x 9, then $now x $reps');
      } else {
        expect(now, greaterThan(kg), reason: '$age: $kg x 9, then $now x $reps');
      }
    }
  });

  test('QA-467 after "Too hard" in the first workouts after sickness the sets stay fewer until another answer', () {
    _begin();
    final c = fit.course!..step = 45;
    c.learned.addAll([for (final m in fit.courseStepMoves(45)) m.ex.id]);
    int sets() => fit.courseMoves(tired: const {}).fold(0, (n, m) => n + m.sets);
    final usual = sets();
    for (final (i, says) in [-1, -1, -1].indexed) {
      final at = DateTime.now().subtract(Duration(days: 20 - i * 3));
      if (i == 0) c.soft.add(at.add(const Duration(minutes: 20)));
      _trained('7zdxRTl', [LoggedSet(10, 40)], at, felt: says);
      expect(sets(), lessThan(usual), reason: '$i');
    }
    _trained('7zdxRTl', [LoggedSet(10, 40)], DateTime.now().subtract(const Duration(days: 9)), felt: 0);
    expect(sets(), usual);
  });

  group('QA-448 one kettlebell or one pair of dumbbells', () {
    const bell = 'kettlebell-goblet-squat', row = 'one-arm-dumbbell-row';

    test('reps go up to the longest set, and the next weight is asked twice, not at every use', () {
      for (final (id, has) in [(bell, 12.0), (bell, 8.0), (row, 5.0), (row, 10.0)]) {
        for (final (age, says) in [(30, 0), (30, 1), (16, 1), (70, 0)]) {
          _begin(age: age);
          fit.course!.owned.clear();
          _owner(id, 1, (_) => has);
          final all = _owner(id, 30, (kg) => math.min(kg, has), says: says), why = '$id $has $age $says $all';
          final asks = [for (final (i, x) in all.indexed) if (x.$1 > has + 0.01) i];
          expect(asks.length, inInclusiveRange(1, 2), reason: why);
          expect(all.last, (has, 15), reason: why);
          expect([for (final x in all.skip(asks.last + 1)) x], everyElement((has, 15)), reason: why);
          final own = [for (final x in all) if (x.$1 < has + 0.01) x.$2];
          for (var i = 1; i < own.length; i++) {
            expect(own[i] - own[i - 1], inInclusiveRange(0, 2), reason: why);
          }
        }
      }
    });

    test('more weight ends it at once, in the course and in an own workout', () {
      for (final own in [false, true]) {
        _begin();
        _owner(bell, 12, (kg) => math.min(kg, 12));
        expect(_next(bell), (12, 15));
        if (own) {
          _trained(bell, [LoggedSet(8, 16)], DateTime.now().add(const Duration(seconds: 1)));
          fit.sessions.last.course = null;
          fit.notifyListeners();
        } else {
          _owner(bell, 1, (_) => 16);
          expect(fit.course!.owned, isEmpty);
        }
        expect(_next(bell).$1, greaterThanOrEqualTo(16), reason: '$own');
      }
    });

    test('other things at the same place end it, things of another place do not', () {
      _begin(spot: 'home', items: {'mat', 'kettle'});
      _owner(bell, 12, (kg) => math.min(kg, 12));
      expect((_next(bell), fit.course!.owned[bell]?.spot), ((12.0, 15), 'home'));
      fit
        ..toggleSpot('outdoors')
        ..toggleItem('outdoors', 'mat');
      expect(_next(bell), (12, 15));
      fit.toggleSpot('gym');
      fit.setCourseSpot('gym');
      expect(_next(bell).$1, greaterThan(12));
      fit.setCourseSpot('home');
      expect(_next(bell), (12, 15));
      fit.toggleItem('home', 'dumb');
      expect(fit.course!.owned, isEmpty);
      expect(_next(bell).$1, greaterThan(12));
    });

    test('after twelve weeks it asks once more', () {
      _begin();
      _owner(bell, 12, (kg) => math.min(kg, 12));
      final c = fit.course!, most = c.owned[bell]!;
      for (final (days, asks) in [(84, false), (85, true)]) {
        final today = todayDate();
        c.owned[bell] = (kg: most.kg, reps: most.reps, at: DateTime(today.year, today.month, today.day - days, 12), spot: most.spot);
        fit.notifyListeners();
        expect(_next(bell).$1 > 12, asks, reason: '$days');
      }
      expect(_owner(bell, 6, (kg) => math.min(kg, 12)).skip(1), everyElement((12.0, 15)));
    });

    test('is not remembered for what was planned, missing reps, an easy day or a lighter day after a heavier one', () {
      _begin();
      _owner(bell, 6, (kg) => kg);
      expect(fit.course!.owned, isEmpty);
      final (kg, _) = _next(bell);
      _owner(bell, 1, (_) => fit.steppedKg(bell, fit.steppedKg(bell, kg, -1), -1));
      expect(fit.course!.owned, isEmpty);
      _begin();
      _owner(bell, 1, (_) => 4, part: 0.6);
      expect(fit.course!.owned, isEmpty);
      _begin();
      _owner(bell, 1, (_) => 4, say: CourseSay.easy);
      expect(fit.course!.owned, isEmpty);
    });

    test('a real workout: planned kg are kept, also after a restart, and changed for a swap', () {
      _begin(spot: 'home', items: {'mat', 'kettle'});
      fit.startCourse();
      var s = fit.session!;
      final weights = {for (final e in s.exercises) if (e.sets.first.counts && e.sets.first.weight > 0) e.id: e.sets.first.weight};
      expect(weights, isNotEmpty);
      expect(s.course!.kg, weights);
      final id = weights.keys.first, at = s.exercises.indexWhere((e) => e.id == id);
      s = WorkoutSession.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(s.course!.kg, weights);
      fit
        ..session = s
        ..setSessionWeight(at, 0, 2);
      for (final e in s.exercises) {
        for (final st in e.sets) {
          st.done = true;
        }
      }
      fit
        ..finishSession()
        ..courseAnswer(0);
      final most = fit.course!.owned[id]!;
      expect((most.kg, most.reps, most.spot), (2, s.exercises[at].sets.first.weakReps, 'home'));
      expect(fit.course!.owned.keys, [id]);

      _begin(spot: 'home', items: {'mat', 'dumb', 'kettle'});
      fit.startCourse();
      final run = fit.session!, from = run.exercises.indexWhere((e) => e.sets.first.counts && e.sets.first.weight > 0);
      final to = run.exercises[from].id == bell ? row : bell;
      fit.swapSessionExercise(from, to);
      expect(run.course!.kg[to], run.exercises[from].sets.first.weight);
    });

    test('is saved, and old, damaged or too many values do no harm', () {
      _begin();
      _owner(bell, 12, (kg) => math.min(kg, 12));
      final json = jsonDecode(jsonEncode(fit.course!.toJson())) as Map<String, dynamic>, at = json['made'];
      expect(Course.fromJson(json)!.owned, fit.course!.owned);
      Map<String, CourseOwned> read(Object? raw) => Course.fromJson({...json, 'owned': raw})!.owned;
      expect(Course.fromJson({...json}..remove('owned'))!.owned, isEmpty);
      for (final raw in [null, 7, 'x', [1], {'a': 1}, {'a': []}]) {
        expect(read(raw), isEmpty, reason: '$raw');
      }
      expect(
          read({
            'none': [0, 5, at, 'gym'],
            'below': [-4, 5, at, 'gym'],
            'text': ['12', 5, at, 'gym'],
            'endless': [double.infinity, 5, at, 'gym'],
            'day': [12, 5, 'x', 'gym'],
            'ahead': [12, 5, '2999-01-01T00:00:00.000', 'gym'],
            'place': [12, 5, at, 3],
            'large': [1e9, 1e9, at, 'gym'],
          }),
          {'large': (kg: 1000.0, reps: 30, at: DateTime.parse('$at'), spot: 'gym')});
      expect(read({for (var i = 0; i < 500; i++) 'e$i': [12, 5, at, 'gym']}).length, 60);
      final c = Course(made: _day);
      for (var i = 0; i < 90; i++) {
        c.owns('e$i', (kg: 5, reps: 8, at: _day, spot: 'gym'));
      }
      expect((c.owned.length, c.owned.keys.first, c.owned.keys.last), (60, 'e30', 'e89'));
      c
        ..owns('late', (kg: 5, reps: 8, at: _day.add(const Duration(days: 3)), spot: 'gym'))
        ..setRight(_day);
      expect(c.owned.keys, isNot(contains('late')));
    });
  });

  test('QA-363 after a set that was short never more is asked than the last time', () {
    _begin(spot: 'home');
    final c = fit.course!..step = 14;
    c.learned.addAll([for (final m in fit.courseStepMoves(14)) m.ex.id]);
    c.eases.add(const CourseEase(1, 6));
    for (final (slot, asked, did) in [(CourseSlot.core, 55, [54, 54]), (CourseSlot.push, 10, [9, 9]), (CourseSlot.push, 10, [10, 8])]) {
      final m = fit.courseStepMoves(14).firstWhere((m) => m.slot == slot), timed = fit.isTimed(m.ex.id);
      final at = DateTime.now().subtract(const Duration(days: 2));
      fit.sessions.clear();
      _trained(m.ex.id, [for (final n in did) timed ? LoggedSet(0, 0, sec: n) : LoggedSet(n, 0)], at, felt: 0);
      c
        ..finish(_said(0, did: {m.ex.id: did.reduce((a, b) => a + b) / asked / 2}), pace: 0, now: at)
        ..step = 14;
      final now = fit.courseStepMoves(14).firstWhere((m) => m.slot == slot);
      expect(timed ? now.seconds : fit.repsIn(m.ex.id, now.seconds), lessThanOrEqualTo(asked), reason: '$asked $did');
    }
  });

  test('QA-364 the second too hard of a step counts too, also with a just right between', () {
    final c = Course(made: _day)
      ..step = 14
      ..finish(_said(-1), pace: 0, now: _day);
    final (ease, rest) = (c.easeAt(14), c.restAt(14));
    c.finish(_said(0), pace: 0, now: _day);
    c.finish(_said(-1), pace: 0, now: _day);
    expect(c.easeAt(14), lessThan(ease));
    expect(c.restAt(14), greaterThan(rest));
    for (var i = 0; i < 4; i++) {
      c
        ..finish(_said(0), pace: 0, now: _day)
        ..step = 14
        ..good = 0
        ..finish(_said(-1), pace: 0, now: _day);
    }
    expect(c.easeAt(14), greaterThanOrEqualTo(-2.0));
  });

  test('QA-365 too hard with one short move eases that one fully and the others half', () {
    double seconds(Course c, String id) => c.secondsAt(14, CourseSlot.legs, id: id);
    final all = Course(made: _day)..step = 14, one = Course(made: _day)..step = 14, none = seconds(all, 'legs');
    all.finish(_said(-1, did: {'legs': 1, 'core': 1}), pace: 0, now: _day);
    one.finish(_said(-1, did: {'legs': 1, 'core': 0.9}), pace: 0, now: _day);
    expect(seconds(one, 'legs'), greaterThan(seconds(all, 'legs')));
    expect(seconds(one, 'legs'), lessThan(none));
    expect(seconds(one, 'core'), lessThanOrEqualTo(seconds(all, 'core')));
  });

  test('QA-366 after too hard in a light week the sets do not come back in the next workout', () {
    _begin(spot: 'home');
    final c = fit.course!..step = 14, today = todayDate();
    int sets(CourseSay say) => fit.courseMoves(say: say, tired: const {}).fold(0, (n, m) => n + m.sets);
    final usual = sets(CourseSay.normal);
    for (final (light, felt) in [(true, -1), (true, 0), (false, -1)]) {
      fit.sessions.clear();
      c.lightUntil = light ? today : null;
      _trained('6YUfHPL', [LoggedSet(8, 0)], DateTime.now().subtract(const Duration(days: 3)), felt: felt);
      expect(fit.courseLight, isFalse);
      if (light && felt < 0) {
        expect(sets(CourseSay.normal), lessThan(usual));
        expect(sets(CourseSay.hard), lessThanOrEqualTo(usual));
      } else {
        expect(sets(CourseSay.normal), usual);
      }
    }
  });

  test('QA-367 no plan has a handful of seconds or one to three reps', () {
    for (final (spot, step) in [('home', 14), ('home', 30), ('gym', 50), ('outdoors', 70)]) {
      _begin(spot: spot);
      final c = fit.course!..step = step;
      final at = DateTime.now().subtract(const Duration(days: 2));
      for (final m in fit.courseMoves(tired: const {})) {
        c.learned.add(m.ex.id);
        _trained(m.ex.id, [fit.isTimed(m.ex.id) ? LoggedSet(0, 0, sec: 4) : LoggedSet(1, 0)], at, felt: -1);
      }
      for (final back in [0, 4]) {
        c.back = back;
        for (final say in CourseSay.values) {
          for (final m in fit.courseMoves(say: say, tired: const {})) {
            final set = fit.courseExercise(m).sets.first;
            final reason = '$spot $step $back $say ${m.ex.name}';
            fit.modeOf(m.ex.id).isNotEmpty
                ? expect(set.sec, greaterThanOrEqualTo(10), reason: reason)
                : expect(set.weakReps, greaterThanOrEqualTo(3), reason: reason);
          }
        }
      }
    }
  });

  test('QA-368 a move that comes back after eight easier workouts starts like a new move', () {
    _begin(spot: 'home');
    final c = fit.course!..step = 27;
    final hard = fit.courseMoveOf(c.now, CourseSlot.push)!.id;
    c.learned.add(hard);
    for (var i = 0; i < 2; i++) {
      _trained(hard, [LoggedSet(2, 0)], DateTime.now().subtract(Duration(days: 4 - i)), felt: 0);
      c
        ..finish(_said(0, did: {hard: 0.4}), pace: 0, now: DateTime.now())
        ..step = 27;
    }
    expect(fit.courseMoveOf(c.now, CourseSlot.push)!.id, isNot(hard));
    for (var i = 0; i < 8; i++) {
      c
        ..finish(_said(0), pace: 0, now: DateTime.now())
        ..step = 27;
    }
    final m = fit.courseMoves(tired: const {}).firstWhere((m) => m.slot == CourseSlot.push);
    expect((m.ex.id, m.sets), (hard, 2));
    expect(fit.repsIn(hard, m.seconds), inInclusiveRange(5, 8));
  });

  group('QA-369 the name of a step', () {
    test('is true for the free time, the things and the answers', () {
      for (final (spot, items) in [('home', <String>{}), ('home', {'mat', 'chair', 'dumb'}), ('gym', null), ('outdoors', <String>{})]) {
        for (final minutes in [5, 10, 15, 20, 30, 60]) {
          for (final answer in [0, -1, 1]) {
            _begin(spot: spot, items: items);
            fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 0, to: minutes)]]));
            final c = fit.course!..step = 1;
            for (var i = 0; i < 4; i++) {
              c.finish(_said(answer), pace: 0, now: DateTime.now());
            }
            for (var n = c.step + 1; n < 130; n++) {
              final step = c.stepAt(n), why = '$spot $items $minutes min, $answer, step $n';
              int sets(int n) => fit.courseStepSets(n).fold(0, (a, b) => a + b);
              switch (step.kind) {
                case CourseKind.shorter:
                  expect(c.restAt(n), lessThanOrEqualTo(c.restAt(n - 1) - 5), reason: why);
                case CourseKind.sets || CourseKind.second:
                  expect(sets(n), greaterThan(sets(n - 1)), reason: why);
                case CourseKind.move:
                  expect(fit.courseNewMove(n), isNotNull, reason: why);
                default:
              }
            }
          }
        }
      }
    });

    test('the small moves of a step are counted as they fit the free time', () {
      for (final (spot, age) in [('home', 30), ('gym', 30), ('home', 70)]) {
        for (final minutes in [5, 10, 15, 20, 25, 90]) {
          for (final step in [18, 26, 34, 50, 70]) {
            _begin(spot: spot, age: age);
            fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 0, to: minutes)]]));
            final c = fit.course!..step = step;
            for (final count in [0, 1]) {
              c.count = count;
              c.learned.addAll([for (final m in fit.courseMoves(tired: const {})) m.ex.id]);
            }
            c.count = 0;
            final all = fit.courseMoves(tired: const {}), mains = <String>{};
            for (final m in fit.courseStepMoves(step)) {
              final same = all.where((x) => x.slot == m.slot && !kCourseBalance.contains(x.ex.id));
              if (same.isEmpty) continue;
              mains.add((m.slot == CourseSlot.core ? same.last : same.first).ex.id);
            }
            final real = fit.courseToday().where((m) => !mains.contains(m.ex.id)).length;
            expect(fit.courseExtras(step) - real, inInclusiveRange(-2, 2),
                reason: '$spot $age $minutes min, step $step');
          }
        }
      }
    });

    test('grows like longer sets when the rung keeps the move', () {
      _begin(spot: 'home', items: {});
      final c = fit.course!, step = c.stepAt(28);
      expect(step.kind, CourseKind.longer);
      expect(step.more, greaterThan(0));
      expect(step.fresh, isNull);
    });

    test('stays the same while the step runs, also after a restart', () {
      for (var from = 4; from < 30; from++) {
        final c = Course(made: _day)..step = from;
        for (var i = 0; i < 9 && c.step == from; i++) {
          c.finish(_said(0), pace: 2, now: _day);
        }
        final step = c.step, name = c.now.kind;
        for (final f in [-1, -1, 0, -1, -1, 0, 1]) {
          c
            ..finish(_said(f), pace: 0, now: _day)
            ..good = 0;
          if (c.step != step) break;
          expect(c.now.kind, name, reason: 'step $step');
          expect(Course.fromJson(jsonDecode(jsonEncode(c.toJson())))!.now.kind, name, reason: 'step $step');
        }
      }
    });
  });

  test('QA-370 the same steps wait with and without a restart, and only one of them', () {
    for (final answer in [-1, 1]) {
      final c = Course(made: _day)..step = 7;
      for (var i = 0; i < 30; i++) {
        c.finish(_said(answer), pace: 0, now: _day);
        final again = Course.fromJson(jsonDecode(jsonEncode(c.toJson())))!;
        final kinds = [for (var n = c.step; n < c.step + 20; n++) c.stepAt(n).kind];
        expect([for (var n = c.step; n < c.step + 20; n++) again.stepAt(n).kind], kinds, reason: '$answer $i');
        expect(kinds.skip(1).where((k) => k == CourseKind.again).length, lessThan(2), reason: '$answer $i');
      }
    }
  });

  test('QA-371 a second set is never left out', () {
    for (final pace in [0, 1, 2]) {
      final c = Course(made: _day), kinds = <int, CourseKind>{};
      for (var i = 0; i < 12; i++) {
        c.finish(_said(1), pace: pace, now: _day);
        kinds[c.step] = c.now.kind;
      }
      expect(kinds.values, contains(CourseKind.second), reason: '$pace');
      final at = kinds.entries.firstWhere((e) => e.value == CourseKind.second).key;
      expect(c.stepAt(at).fresh, isNull);
    }
  });

  test('QA-372 the page never says that all workouts of a step are done while the step stays', () {
    final c = Course(made: _day)
      ..step = 23
      ..felts.addAll([-1, -1, 0]);
    for (var i = 0; i < 12; i++) {
      c.finish((answer: 0, early: false, did: const {}), pace: 1, now: _day);
      expect(c.good, lessThan(c.needed(1)), reason: '$i');
    }
    expect(c.step, greaterThan(24));
  });

  test('QA-373 a step needs one good workout less when every main move is at its longest set', () {
    int workouts(int step, int pace, {required bool longest, int answer = 0}) {
      final c = Course(made: _day)..step = step;
      var n = 0;
      while (c.step == step) {
        c.finish(_said(answer), pace: pace, now: _day, longest: longest);
        n++;
      }
      return n;
    }

    for (final (step, pace) in [(10, 0), (10, 1), (10, 2), (30, 0), (30, 1), (30, 2)]) {
      final usual = workouts(step, pace, longest: false);
      expect(workouts(step, pace, longest: true), math.max(2, usual - 1), reason: '$step $pace');
    }
    _begin(spot: 'home');
    final c = fit.course!..step = 14;
    for (final (part, cut) in [(1.0, 1), (0.9, 0)]) {
      c
        ..step = 14
        ..good = 0
        ..cut = 0;
      fit.sessions.clear();
      final s = fit.coursePlan();
      for (final e in s.exercises) {
        final seconds = fit.isEachSide(e.id) || fit.isSidedReps(e.id) ? 45 : 60;
        for (final st in e.sets) {
          st.done = true;
          if (fit.modeOf(e.id).isNotEmpty) {
            st
              ..work = seconds
              ..sec = (seconds * part).round();
          } else {
            st
              ..aim = fit.repsIn(e.id, seconds)
              ..reps = (fit.repsIn(e.id, seconds) * part).round();
          }
        }
      }
      fit
        ..session = s
        ..finishSession()
        ..courseAnswer(0);
      expect((c.good, c.cut), (1, cut));
    }
  });

  test('QA-374 with five free minutes every part of the body comes in two workouts', () {
    for (final (spot, age, step) in [('home', 30, 5), ('home', 30, 15), ('gym', 30, 30), ('home', 70, 15), ('home', 88, 35)]) {
      _begin(spot: spot, age: age);
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 600, to: 605)]]));
      final c = fit.course!..step = step;
      final all = <Set<CourseSlot>>[];
      for (var i = 0; i < 6; i++) {
        c.count = i;
        final moves = fit.courseToday();
        for (final m in moves) {
          c.learned.add(m.ex.id);
        }
        all.add({for (final m in fit.courseToday()) if (m.ex.id != 'one-leg-stand' && m.ex.id != 'heel-to-toe-walk') m.slot});
        expect(moves.map((m) => m.sets), everyElement(lessThanOrEqualTo(2)));
        expect(moves.map((m) => m.rest), everyElement(lessThanOrEqualTo(45)));
        expect(fit.courseRests(step), everyElement(lessThanOrEqualTo(45)), reason: '$spot $age $step');
        expect(fit.courseSecondsOf(fit.coursePlan()), lessThanOrEqualTo(400), reason: '$spot $age $step');
      }
      for (var i = 1; i < all.length; i++) {
        expect({...all[i - 1], ...all[i]}, CourseSlot.values.toSet(), reason: '$spot $age $step, workout $i');
      }
    }
  });

  test('QA-437 a new day in the week comes with shorter days, so the week grows in small parts', () {
    for (final (age, items, days) in [(28, null, [0, 2, 4]), (45, null, [0, 2, 4]), (28, null, [0, 1, 3, 4]), (28, {'mat'}, [0, 1, 2, 3, 4, 5, 6])]) {
      _begin(spot: items == null ? 'gym' : 'home', age: age, items: items);
      fit.setFreeWeek(FreeWeek([
        for (var d = 0; d < 7; d++) days.contains(d) ? const [(from: 1080, to: 1200)] : const [],
      ]));
      final c = fit.course!, weeks = <int>[];
      c.learned.addAll(fit.allExercises.map((e) => e.id));
      for (var n = 12; n <= 80; n++) {
        c.step = n;
        var sets = 0;
        for (final count in [100, 101]) {
          c.count = count;
          sets += fit.courseMoves(tired: {}).fold(0, (all, m) => all + m.sets);
        }
        weeks.add(sets * fit.courseDaysIn(c.now) ~/ 2);
      }
      for (var i = 5; i < weeks.length; i++) {
        final most = weeks.sublist(i - 5, i).reduce(math.max);
        expect(weeks[i], lessThanOrEqualTo(most * 1.35), reason: '$age $days step ${i + 12}: $weeks');
      }
    }
  });

  test('QA-438 with five free minutes the new move of a step is there on its first day', () {
    for (final age in [30, 70]) {
      for (final n in [4, 8, 12, 16, 20]) {
        for (final count in [6, 7]) {
          _begin(spot: 'home', age: age);
          fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 600, to: 605)]]));
          fit.course!
            ..step = n
            ..count = count;
          final fresh = fit.courseNewMove(n);
          if (fresh == null) continue;
          expect(fit.courseToday().map((m) => m.ex.id), contains(fresh.id), reason: '$age step $n, $count');
        }
      }
    }
  });

  test('QA-436 a lift in the running step never sends the course round in circles', () {
    for (final items in [{'mat', 'chair', 'dumb'}, {'mat', 'kettle'}]) {
      _begin(spot: 'home', items: items);
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 1080, to: 1110)]]));
      final c = fit.course!;
      for (var n = 8; n < 30; n++) {
        c
          ..step = n
          ..learned.addAll([for (final m in fit.courseMoves(tired: {})) m.ex.id]);
        for (final m in fit.courseMoves(tired: {})) {
          final sets = fit.courseExercise(m).sets;
          _trained(m.ex.id, [for (final x in sets) LoggedSet(x.weakReps, x.weight, sec: x.sec)], DateTime.now(), felt: 0);
        }
        c.names.clear();
        expect(() => [c.now, fit.courseStepMoves(n + 1)], returnsNormally, reason: '$n');
      }
    }
  });

  test('QA-375 a stand-in that is a small move and a move never done have two sets at most', () {
    for (final spot in ['home', 'gym']) {
      for (var n = 40; n < 200; n += 3) {
        _begin(spot: spot);
        final c = fit.course!..step = n;
        for (final tired in <Map<String, double>>[
          {},
          {'chest': 2, 'back': 2},
          {'quads': 2, 'glutes': 2, 'hamstrings': 2},
          {'chest': 2, 'back': 2, 'quads': 2},
        ]) {
          for (final m in fit.courseMoves(tired: tired)) {
            if (!c.learned.contains(m.ex.id)) expect(m.sets, lessThanOrEqualTo(2), reason: '$spot $n ${m.ex.name}');
          }
          c.learned.addAll([for (final m in fit.courseMoves(tired: tired)) m.ex.id]);
          for (final m in fit.courseMoves(tired: tired)) {
            if (const {'biceps', 'triceps', 'shoulders', 'calves', 'forearm', 'trapezius', 'lowerback'}.contains(m.ex.primary) || m.ex.id == 'cross-body-crunch') {
              expect(m.sets, lessThanOrEqualTo(2), reason: '$spot $n ${m.ex.name}');
            }
          }
        }
      }
    }
  });

  test('QA-376 a second or small move goes to another muscle when its own had 20 sets in seven days', () {
    for (final n in [30, 50, 70, 90, 110]) {
      _begin();
      final c = fit.course!..step = n, before = fit.courseMoves(tired: const {}).length;
      final mains = {for (final slot in CourseSlot.values) fit.courseMoveOf(c.now, slot)?.id};
      final more = [for (final m in fit.courseMoves(tired: const {})) if (!mains.contains(m.ex.id)) m.ex];
      expect(more, isNotEmpty);
      final at = DateTime.now().subtract(const Duration(days: 5));
      for (final e in more) {
        _trained(e.id, [for (var i = 0; i < 20; i++) LoggedSet(8, 5)], at);
      }
      final full = {for (final e in more) e.primary}, now = fit.courseMoves(tired: const {});
      final still = [for (final m in now) if (!mains.contains(m.ex.id) && full.contains(m.ex.primary)) m.ex.name];
      expect(now, hasLength(before), reason: '$n: QA-582, never a move less');
      expect(still.length, lessThan(more.length), reason: '$n $still');
      expect({for (final m in now) m.ex.id}.intersection(mains), isNotEmpty);
    }
  });

  test('QA-377 every move that says switch and has one count for both sides is known as such', () {
    _begin();
    final missing = [
      for (final e in fit.allExercises)
        if (!kInTurns.contains(e.id) && fit.countable(e.id) && !fit.isSidedReps(e.id) && !fit.isEachSide(e.id))
          if (shortSteps(e).any((s) => s.toLowerCase().contains('switch'))) '${e.id} ${e.name}: ${shortSteps(e).join(' ')}',
    ];
    expect(missing, isEmpty);
  });

  group('QA-441 a long hold in every rep', () {
    test('never stops the course, and no set gets longer than 60 seconds', () {
      _begin();
      final ids = [
        for (final e in fit.allExercises)
          if (fit.takesWeight(e.id) && (kInTurns.contains(e.id) || fit.isAssisted(e.id) || _lifts.containsValue(e.id))) e.id,
        'kettlebell-turkish-get-up',
      ];
      expect(ids.where(kInTurns.contains).length, greaterThan(10));
      for (final id in ids) {
        for (final says in [-1, 0, 1]) {
          _begin();
          while (fit.repHoldFor(id) < 10) {
            fit.cycleRepHold(id, 1);
          }
          final all = _lift(id, 10, says: (_) => says, part: (i) => i == 6 ? 0.5 : 1);
          expect([for (final x in all) x.asked * fit.paceOf(id)], everyElement(lessThanOrEqualTo(60)), reason: '$id $says');
          expect(all.map((x) => x.asked), everyElement(greaterThan(0)), reason: '$id $says');
        }
      }
    });

    test('keeps the weight and the reps after too hard', () {
      _begin();
      const lunge = 'reverse-lunge';
      expect(kInTurns, contains(lunge));
      while (fit.repHoldFor(lunge) < 10) {
        fit.cycleRepHold(lunge, 1);
      }
      _trained(lunge, [LoggedSet(4, 8), LoggedSet(4, 8)], DateTime.now().subtract(const Duration(days: 2)), felt: -1);
      final set = fit.courseExercise(_move(lunge)).sets.first;
      expect((set.weight, set.reps), (8, 4));
    });
  });

  test('QA-442 a next weight of 0 counts as not set', () {
    const press = 'WbNq5Xu';
    (double, int) next() {
      final set = fit.courseExercise(_move(press)).sets.first;
      return (set.weight, set.weakReps);
    }

    for (final times in [3, 0]) {
      _begin();
      if (times > 0) _lift(press, times, says: (_) => 0);
      fit.nextKg.clear();
      final usual = next();
      expect(usual.$1, greaterThan(0));
      fit.setNextKg(press, 0);
      expect(next(), usual, reason: '$times');
      final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      fit
        ..resetAllData()
        ..loadFromStore(saved);
      expect(fit.nextKg, {press: 0});
      expect(next(), usual, reason: '$times, opened again');
    }
    fit.setNextKg(press, 5);
    expect(next().$1, 5, reason: 'a real one is used');
  });

  test('QA-443 from 65 on with 5 to 7 free minutes every workout done counts', () {
    var seen = 0;
    for (final minutes in [5, 6, 7]) {
      for (final step in [15, 24, 45, 66]) {
        for (final leave in ['nothing', 'balance', 'main']) {
          for (var turn = 0; turn < 2; turn++) {
            _begin(spot: 'home', age: 70);
            fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 600, to: 600 + minutes)]]));
            final c = fit.course!
              ..step = step
              ..count = turn
              ..learned.addAll(fit.allExercises.map((e) => e.id));
            fit.notifyListeners();
            final s = fit.coursePlan();
            final work = [for (final e in s.exercises) if (e.sets.any((st) => st.counts)) e];
            final steady = work.where((e) => kCourseBalance.contains(e.id)).firstOrNull;
            final few = steady != null && work.length < 5;
            if (few) seen++;
            if (leave != 'nothing' && !few) continue;
            final passed = switch (leave) { 'balance' => steady, 'main' => work.first, _ => null };
            for (final e in s.exercises) {
              for (final st in e.sets) {
                identical(e, passed) ? st.passed = true : st.done = true;
              }
            }
            fit
              ..session = s
              ..finishSession()
              ..courseAnswer(0);
            expect(c.good, passed == null || work.length > 3 ? 1 : 0, reason: '$minutes minutes, step $step, turn $turn, left out: $leave');
          }
        }
      }
    }
    expect(seen, greaterThan(0), reason: 'short lists with a balance move');
  });

  test('QA-444 workouts without an answer end the wait after two times too hard', () {
    Course tired() {
      final c = Course(made: _day)..step = 23;
      for (var i = 0; i < 2; i++) {
        c.finish(_said(-1), pace: 1, now: _day);
      }
      return c;
    }

    int workouts(int? answer) {
      final c = tired();
      var n = 0;
      while (c.step == 23 && n < 40) {
        c.finish(_said(answer), pace: 1, now: _day);
        n++;
      }
      return n;
    }

    final c = tired();
    expect(c.stepAt(24).fresh, isNotNull);
    expect(workouts(null), workouts(0));
    expect(workouts(null), lessThan(8));
    for (var i = 0; i < 3; i++) {
      c.finish((answer: null, early: true, did: const {}), pace: 1, now: _day);
    }
    expect(c.felts, [-1, -1], reason: 'a workout that was ended early says nothing');
  });

  test('QA-451 too hard asks for less the next time, also at the longest sets', () {
    final seen = <String>{};
    for (final (spot, items) in [('home', <String>{}), ('home', {'mat', 'chair', 'band', 'bar'}), ('outdoors', {'bar', 'bench'})]) {
      for (var n = 14; n < 120; n += 3) {
        _begin(spot: spot, items: items);
        final c = fit.course!..step = n;
        c.eases.add(const CourseEase(1, 8));
        c.learned.addAll(fit.allExercises.map((e) => e.id));
        for (final m in fit.courseStepMoves(n)) {
          final id = m.ex.id, timed = fit.isTimed(id);
          if (fit.takesWeight(id) || !seen.add(id)) continue;
          int next(int did, int? felt) {
            fit.sessions.clear();
            _trained(id, [for (var i = 0; i < 2; i++) timed ? LoggedSet(0, 0, sec: did) : LoggedSet(did, 0)],
                DateTime.now().subtract(const Duration(days: 2)), felt: felt);
            final now = fit.courseStepMoves(n).firstWhere((x) => x.ex.id == id).seconds;
            return timed ? now : fit.repsIn(id, now);
          }

          final longest = next(timed ? 60 : 30, 0), least = timed ? 15 : 5;
          for (final did in [longest, math.max(least, longest ~/ 4 * 2)]) {
            final reason = '$spot $n ${m.ex.name} $did of $longest';
            expect(next(did, 0), greaterThanOrEqualTo(did), reason: reason);
            expect(next(did, -1), did > least ? lessThan(did) : lessThanOrEqualTo(did), reason: reason);
          }
        }
      }
    }
    expect(seen.length, greaterThan(15));
  });

  test('QA-456 after a light week the numbers wait one workout', () {
    const press = 'WbNq5Xu';
    final today = todayDate();
    DateTime ago(int days) => DateTime(today.year, today.month, today.day - days, 12);
    for (final light in ['time off', 'none']) {
      _begin(spot: 'home');
      final c = fit.course!..step = 30;
      c.eases.add(const CourseEase(1, 6));
      final m = fit.courseMoves(tired: const {}).firstWhere((m) => m.slot == CourseSlot.push);
      c.learned.addAll([for (final m in fit.courseStepMoves(30)) m.ex.id]);
      int asked() => fit.repsIn(m.ex.id, fit.courseMoves(tired: const {}).firstWhere((x) => x.ex.id == m.ex.id).seconds);
      (double, int) lift() {
        final set = fit.courseExercise(_move(press)).sets.first;
        return (set.weight, set.weakReps);
      }

      void both(int days) {
        fit.sessions.add(LoggedSession(ago(days), 900, [
          LoggedExercise(m.ex.id, m.ex.name, m.ex.primary, [LoggedSet(9, 0)]),
          LoggedExercise(press, press, 'chest', [LoggedSet(10, 20)]),
        ], course: 30)
          ..felt = 0);
        fit.notifyListeners();
      }

      if (light == 'time off') c.lightUntil = ago(2);
      both(4);
      expect(fit.courseLight, isFalse);
      if (light == 'none') {
        expect(asked(), greaterThan(9));
        expect(lift().$1, greaterThan(20));
        continue;
      }
      expect((asked(), lift()), (9, (20, 10)), reason: light);
      both(1);
      expect(asked(), greaterThan(9), reason: light);
      expect(lift().$1, greaterThan(20), reason: light);
    }
  });

  test('QA-457 a set that was short after sickness is remembered', () {
    const press = 'WbNq5Xu';
    _begin(spot: 'home');
    final c = fit.course!..step = 30;
    c.eases.add(const CourseEase(1, 6));
    final push = fit.courseMoves(tired: const {}).firstWhere((m) => m.slot == CourseSlot.push).ex.id;
    c.learned.addAll([for (final m in fit.courseStepMoves(30)) m.ex.id]);
    int asked() => fit.repsIn(push, fit.courseMoves(tired: const {}).firstWhere((m) => m.ex.id == push).seconds);
    double lift() {
      final set = fit.courseExercise(_move(press)).sets.first;
      return set.weight * (1 + set.weakReps / 30);
    }

    void workout(int days, int reps, double part) {
      final at = DateTime.now().subtract(Duration(days: days));
      fit.sessions.add(LoggedSession(at, 900, [
        LoggedExercise(push, push, 'chest', [LoggedSet(reps, 0)]),
        LoggedExercise(press, press, 'chest', [LoggedSet(reps, 40)]),
      ], course: 30)
        ..felt = 0);
      c
        ..finish(_said(0, did: {push: part, press: part}), pace: 0, now: at.add(const Duration(minutes: 1)))
        ..count = 0
        ..step = 30;
      fit.notifyListeners();
    }

    workout(20, 16, 1);
    expect(asked(), greaterThanOrEqualTo(16));
    c.back = kBackWorkouts;
    workout(8, 7, 0.6);
    workout(5, 5, 1);
    c.back = 0;
    expect(lift(), lessThanOrEqualTo(40 * (1 + 7 / 30)));
    expect(asked(), lessThanOrEqualTo(7), reason: 'not the 16 of the time before');
    expect(Course.fromJson(jsonDecode(jsonEncode(c.toJson())))!.short.keys, containsAll([push, press]));
    workout(2, 7, 1);
    expect(c.short, isEmpty);
    expect(asked(), inInclusiveRange(8, 9), reason: 'and then it goes up again');
  });

  test('QA-460 a balance move never done before is one set of 20 seconds', () {
    for (final age in [65, 70, 88]) {
      for (final (step, later) in [(3, (1, 20)), (24, (2, 25)), (45, (2, 30)), (90, (2, 30))]) {
        _begin(spot: 'home', age: age);
        final c = fit.course!..step = step;
        CourseMove steady() => fit.courseMoves(tired: const {}).singleWhere((m) => kCourseBalance.contains(m.ex.id));
        final first = steady(), reason = '$age $step';
        expect((first.sets, first.seconds), (1, 20), reason: reason);
        c.learned.add(first.ex.id);
        expect((steady().sets, steady().seconds), later, reason: reason);
        final other = fit.courseSwaps(first.ex).single;
        fit.swapCourse(first, other.id);
        final next = steady();
        expect((next.ex.id, next.sets, next.seconds), (other.id, 1, 20), reason: '$reason, the other one is new');
      }
    }
  });

  group('the first weight of a new lift', () {
    const squat = 'dumbbell-squat', goblet = 'yn8yg1r', hack = 'hack-squat-machine', legPress = '7zdxRTl';
    const lunge = 'reverse-lunge', stepUp = 'gFyFj9z', row = 'fUBheHs';

    DateTime ago(int days) {
      final now = DateTime.now().subtract(const Duration(minutes: 5));
      return DateTime(now.year, now.month, now.day - days, now.hour, now.minute);
    }

    void did(List<(String, int, double, int, int)> lifts, {bool steady = true}) {
      fit.sessions.clear();
      for (final (id, days, kg, reps, felt) in lifts) {
        _trained(id, [LoggedSet(reps, kg), LoggedSet(reps, kg)], ago(days), felt: felt);
      }
      for (var n = 4; steady && n < 120; n += 7) {
        _trained(row, [LoggedSet(10, 40)], ago(n), felt: 0);
      }
      fit.sessions.sort((a, b) => a.date.compareTo(b.date));
      fit.notifyListeners();
    }

    double first(String id) => _next(id).$1;

    test('QA-519 is a safe part of what similar lifts have shown, and as before without them', () {
      for (final (from, kg, reps, felt, to, want, why) in [
        (goblet, 24.0, 8, 0, squat, 16.0, '24 x 0.7 = 16.8'),
        (goblet, 24.0, 12, 0, squat, 18.0, '24 x 1.4 / 1.267 x 0.7 = 18.6'),
        (goblet, 24.0, 20, 0, squat, 18.0, 'no more than twelve reps count'),
        (goblet, 24.0, 8, -1, squat, 14.0, '16.8 x 0.95 = 15.96'),
        (goblet, 12.0, 8, 0, squat, 10.0, '8.4 is under the usual 10'),
        (goblet, 60.0, 8, 0, squat, 25.0, '42 is over the top of this part, 2.5 x 10'),
        (hack, 60.0, 8, 0, 'NNoHCEA', 40.0, '60 x 0.7 = 42'),
        (hack, 60.0, 8, 0, squat, 16.0, '3 x 0.55 x 10 = 16.5, a freer tool'),
        (legPress, 100.0, 8, 0, squat, 12.0, '2.5 x 0.55 x 10 = 13.75, another family'),
        (hack, 60.0, 8, 0, lunge, 9.0, '3 x 0.4 x 8 = 9.6, one leg at a time'),
        (lunge, 16.0, 8, 0, stepUp, 10.0, '2 x 0.7 x 8 = 11.2'),
        ('dG5Smob', 90.0, 8, 0, 'dumbbell-sumo-deadlift', 25.0, '3 x 0.7 x 12 = 25.2, a rack pull is a hip lift'),
        ('dG5Smob', 90.0, 8, 0, squat, 10.0, 'and no squat'),
      ]) {
        _begin();
        did([(from, 3, kg, reps, felt)]);
        final (now, asked) = _next(to);
        expect(now, closeTo(want, 0.01), reason: '$from $kg x $reps, $to: $why');
        expect(asked, lessThanOrEqualTo(8), reason: to);
        fit.sessions.clear();
        fit.notifyListeners();
        expect(first(to), fit.firstWeight(to), reason: 'without a history: $to');
      }
    });

    test('QA-519 goes by weights the person has, in pounds too, and by the age', () {
      _begin();
      did([(goblet, 3, 24, 8, 0)]);
      final place = fit.addPlace('Home', equipment: {'Dumbbell'});
      fit.setActivePlace(place);
      for (final kg in [5.0, 10.0, 15.0, 20.0, 30.0]) {
        fit.toggleDumbbell(place, kg);
      }
      expect(first(squat), 15);
      _begin(units: 'lb');
      did([(goblet, 3, fit.fromDisplayWeight(55), 8, 0)]);
      expect(fit.toDisplayWeight(first(squat)), closeTo(35, 0.01), reason: '55 x 0.7 = 38.5');
      for (final age in [14, 68]) {
        _begin(age: age);
        expect(first(squat), 5);
        did([(goblet, 3, 16, 8, 0)]);
        expect(first(squat), 10, reason: '16 x 0.7 = 11.2 at $age');
        did([(goblet, 3, 40, 8, 0)]);
        expect(first(squat), lessThanOrEqualTo(12.5), reason: '2.5 times its own first weight is the top at $age');
      }
    });

    test('QA-519 leaves out what is old, and what says nothing about strength', () {
      for (final (days, steady, want) in [(84, true, 16.0), (85, true, 10.0), (40, false, 12.0), (100, false, 10.0)]) {
        _begin();
        did([(goblet, days, 24, 8, 0)], steady: steady);
        expect(first(squat), want, reason: '$days days, $steady');
      }
      _begin();
      did([(goblet, 3, 24, 8, 0), ('BJ0Hz5L', 3, 90, 8, 0), ('0lQnxMZ', 3, 20, 8, 0)]);
      expect(first(squat), 16);
      expect(first('GWoKnIm'), fit.firstWeight('GWoKnIm'), reason: 'a belt with a plate');
      final help = first('7OeHptV');
      fit.sessions.clear();
      fit.notifyListeners();
      expect(first('7OeHptV'), help, reason: 'a machine that helps');
      for (final id in ['0lQnxMZ', 'deep-squat']) {
        _begin();
        did([(id, 3, 40, 8, 0)]);
        expect(first(squat), 10, reason: id);
      }
    });

    test('QA-520 an own exercise helps when its name says what it is, and never harms', () {
      for (final (name, equipment, mode, want) in [
        ('Own Box Squat', 'Dumbbell', '', 16.0),
        ('Own Box Squat', 'Machine', '', 10.0),
        ('Own Box Squat', 'Bodyweight', '', 10.0),
        ('Own Box Squat', 'Weighted', '', 10.0),
        ('Own Box Squat', 'Dumbbell', 'cardio', 10.0),
        ('Leg Day Thing', 'Dumbbell', '', 10.0),
        ('Own Row', 'Dumbbell', '', 10.0),
      ]) {
        _begin();
        final id = fit.addCustomExercise(name: name, primary: 'quads', equipment: equipment, mode: mode);
        did([(id, 3, 24, 8, 0)]);
        final why = '$name, $equipment, $mode';
        expect(first(squat), want, reason: why);
        expect(fit.courseMoves(tired: const {}), isNotEmpty, reason: why);
        fit.deleteCustomExercise(id);
        expect(first(squat), 10, reason: '$why, deleted');
      }
      _begin();
      did([(goblet, 3, 24, 8, 0)]);
      for (final (name, equipment, want) in [
        ('Own Box Squat', 'Dumbbell', 16.0),
        ('Own Box Squat', 'Machine', 32.5),
        ('Own Box Squat', 'Weighted', 5.0),
        ('Own Box Squat', 'Bodyweight', 0.0),
        ('Leg Day Thing', 'Dumbbell', 6.0),
      ]) {
        final id = fit.addCustomExercise(name: name, primary: 'quads', equipment: equipment);
        expect(first(id), want, reason: '$name, $equipment is the new one');
      }
    });

    test('QA-528 the curtsy lunge, filed under hips, follows squats and lunges too, with the smaller part', () {
      const curtsy = 'dumbbell-curtsy-lunge';
      _begin();
      final plain = first(curtsy);
      did([(goblet, 3, 40, 8, 0)]);
      expect(first(curtsy), greaterThan(plain));
      expect(first(curtsy), lessThan(40 * 0.56));
    });

    test('QA-523 follows at once when the similar lift changes', () {
      _begin();
      expect(first(squat), 10);
      _owner(goblet, 1, (_) => 24);
      expect(fit.sessions.single.exercises.single.sets.first.reps, 8);
      expect(first(squat), 16, reason: 'a workout was finished');
      final done = fit.sessions.single, lift = done.exercises.single;
      for (var i = 0; i < lift.sets.length; i++) {
        fit.setLoggedWeight(lift, i, 18);
      }
      expect(first(squat), 12, reason: 'its weight was changed: 18 x 0.7 = 12.6');
      fit.deleteSession(done);
      expect(first(squat), 10, reason: 'it was deleted');
    });

    test('QA-521 a lift that comes back after more than 28 days follows the similar ones, with eight reps', () {
      void before({int days = 30, int felt = 0, int reps = 10, bool steady = true}) {
        _begin();
        did([(squat, days, 10, reps, felt), (goblet, 3, 24, 8, 0)], steady: steady);
      }

      before();
      expect(_next(squat), (16, 8));
      for (final (why, change) in <(String, void Function())>[
        ('too hard the last time', () => before(felt: -1)),
        ('a short set the last time', () => before(reps: 4)),
        ('28 days', () => before(days: 28)),
        ('light week', () => fit.course!.lightUntil = DateTime.now().add(const Duration(days: 3))),
        ('the workout after a light week', () => fit.course!.lightUntil = ago(2)),
        ('after sickness', () => fit.course!.back = 4),
        ('the last workout was too hard', () => fit.sessions.last.felt = -1),
        ('a new move today', () => fit.course!.step = 28),
        ('one pair that is owned', () => fit.course!.owned[squat] = (kg: 10, reps: 10, at: ago(30), spot: 'gym')),
      ]) {
        before();
        change();
        fit.notifyListeners();
        expect(first(squat), lessThanOrEqualTo(12), reason: why);
        if (!const {'28 days', 'a short set the last time'}.contains(why)) expect(first(squat), 10, reason: why);
      }
      before();
      fit.sessions.removeWhere((s) => s.date.isAfter(ago(29)));
      fit.notifyListeners();
      expect(first(squat), lessThanOrEqualTo(10), reason: 'nothing was trained since');
    });

    test('QA-522 a lift that fell back from a heavier weight does not jump up to it again', () {
      for (final (heavier, want) in [(0.0, 16.0), (16.0, 10.0), (12.0, 10.0)]) {
        _begin();
        did([
          if (heavier > 0) (squat, 50, heavier, 1, 0),
          (squat, 30, 10, 10, 0),
          (goblet, 3, 24, 8, 0),
        ]);
        expect(first(squat), want, reason: 'once done with $heavier kg');
      }
    });
  });

  test('QA-525 small moves in turns have at least six reps, hard ones keep their own lower limit', () {
    const small = {'bicycle-crunch', 'plank-hip-dips', 'squat-side-leg-lift'};
    final seen = <String>{}, hard = <String>{}, at = DateTime.now().subtract(const Duration(days: 2));
    for (final items in [<String>{}, {'mat', 'chair', 'band', 'bar'}]) {
      for (final says in [0, -1]) {
        for (var n = 21; n < 260; n += 7) {
          for (var k = 0; k < 4; k++) {
            _begin(spot: 'home', items: items);
            final c = fit.course!
              ..step = n
              ..count = n * 4 + k
              ..learned.addAll(fit.allExercises.map((e) => e.id));
            fit.notifyListeners();
            final list = fit.courseMoves(tired: const {});
            for (final m in list) {
              _trained(m.ex.id, [LoggedSet(4, 0), LoggedSet(4, 0)], at, felt: says);
            }
            c.count = n * 4 + k;
            fit.notifyListeners();
            for (final m in fit.courseMoves(tired: const {})) {
              if (!kInTurns.contains(m.ex.id) || fit.isTimed(m.ex.id)) continue;
              final reps = fit.repsIn(m.ex.id, m.seconds), why = 'step $n, day $k, $says: ${m.ex.name}';
              expect(reps, greaterThanOrEqualTo(4), reason: why);
              final above = ownHardness(m.ex.id)! > ownHardness(fit.courseMoveOf(c.now, m.slot)!.id)!;
              if (small.contains(m.ex.id) && !above) {
                seen.add(m.ex.id);
                expect(reps, greaterThanOrEqualTo(6), reason: why);
              } else if (reps < 6) {
                hard.add(m.ex.id);
              }
            }
          }
        }
      }
    }
    expect(seen, small);
    expect(hard, isNotEmpty);
  });
}
