import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/course_moves.dart';
import 'package:gymmane/catalog/hardness.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/catalog/short_steps.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/state/fit_state.dart';

const _places = {
  'home, nothing': ('home', <String>{}, 90),
  'home, a few things': ('home', {'mat', 'chair', 'band', 'bar'}, 120),
  'dumbbells': ('home', {'mat', 'chair', 'dumb'}, 85),
  'gym': ('gym', null, 110),
  'outdoors, nothing': ('outdoors', <String>{}, 60),
};

const _alone = {'EIeI8Vf', 'qXTaZnJ', '3TZduzM', 'zG0zs85', 'kTbSH9h', 'J6Dx1Mu', 'gfk9kD4'};

void _at(String spot, Set<String> items) {
  fit.resetAllData();
  fit.profile.age = 30;
  fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 0, to: 1200)]]));
  fit.toggleSpot(spot);
  fit.gear[spot] = {...items};
  fit.finishSetup();
}

double _load(CourseMove m) =>
    hardnessToday(own: ownHardness(m.ex.id)!, seconds: m.seconds, sets: m.sets, rest: m.rest);

CourseResult _said(int answer) => (answer: answer, early: false, badNight: false, hungry: false, did: const {});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every move of the course can be shown, counted and done alone', () {
    final all = {
      for (final rungs in kCourseLadder.values)
        for (final ids in rungs) ...ids,
      for (final lists in [kCourseWeights, kCourseLater, kCourseSeconds])
        for (final ids in lists.values) ...ids,
      for (final ids in kCourseExtras.values) ...ids,
      ...kCourseSpares,
    };
    for (final id in all) {
      final e = fit.exerciseById(id);
      expect(e, isNotNull, reason: id);
      expect(shortSteps(e!), hasLength(3), reason: e.name);
      expect(e.art, isNotEmpty, reason: e.name);
      expect(ownHardness(id) != null || fit.takesWeight(id), isTrue, reason: e.name);
      expect(fit.kindOf(e), isNot(anyOf('stretch', 'sport')), reason: e.name);
      expect(fit.modeOf(id), isNot('cardio'), reason: e.name);
      expect(_alone, isNot(contains(id)), reason: '${e.name} needs a second person');
    }
    for (final slot in CourseSlot.values) {
      for (final id in kCourseWeights[slot] ?? const <String>[]) {
        expect(ownHardness(id), isNull, reason: id);
      }
      for (final id in kCourseLater[slot]!) {
        expect(ownHardness(id), isNotNull, reason: id);
      }
    }
  });

  test('a main move stays 20 steps, and only one changes at a time', () {
    for (final (spot, items, _) in _places.values) {
      _at(spot, items ?? kSpotStart[spot]!.toSet());
      final since = {for (final s in CourseSlot.values) s: 1};
      String? id(int n, CourseSlot s) => fit.courseMoveOf(fit.course!.stepAt(n), s)?.id;
      for (var n = 2; n <= 1000; n++) {
        final moved = [for (final s in CourseSlot.values) if (id(n, s) != id(n - 1, s)) s];
        expect(moved.length, lessThanOrEqualTo(1), reason: '$spot $n');
        for (final s in moved) {
          expect(courseStep(n).fresh, s);
          if (n > 100) expect(n - since[s]!, greaterThanOrEqualTo(20), reason: '$spot $n');
          since[s] = n;
        }
      }
    }
  });

  test('1,000 steps bring many exercises, and new ones long after the first parts', () {
    for (final MapEntry(key: name, value: (spot, items, least)) in _places.entries) {
      _at(spot, items ?? kSpotStart[spot]!.toSet());
      final seen = <String>{};
      var last = 0;
      for (var n = 1; n <= 1000; n++) {
        for (var k = 0; k < 4; k++) {
          fit.course!
            ..step = n
            ..count = n * 4 + k;
          for (final m in fit.courseMoves(tired: const {})) {
            if (seen.add(m.ex.id)) last = n;
          }
        }
      }
      expect(seen.length, greaterThanOrEqualTo(least), reason: name);
      expect(last, greaterThan(100), reason: name);
    }
  });

  test('no part is clearly easier than the one before, and the end stays doable', () {
    for (final MapEntry(key: name, value: (spot, items, _)) in _places.entries) {
      _at(spot, items ?? kSpotStart[spot]!.toSet());
      final parts = [
        for (var p = 0; p < 50; p++)
          {
            for (final slot in CourseSlot.values)
              slot: [
                for (var n = p * kPartSteps + 1; n <= (p + 1) * kPartSteps; n++)
                  for (final m in fit.courseStepMoves(n))
                    if (m.slot == slot && ownHardness(m.ex.id) != null) _load(m),
              ],
          },
      ];
      double mean(List<double> l) => l.reduce((a, b) => a + b) / l.length;
      for (final slot in CourseSlot.values) {
        final loads = [for (final p in parts) if (p[slot]!.isNotEmpty) mean(p[slot]!)];
        var best = 0.0;
        for (final (i, l) in loads.indexed) {
          expect(l, greaterThan(best * 0.76), reason: '$name $slot, part $i: ${l.toStringAsFixed(1)} after $best');
          best = math.max(best, l);
        }
        if (loads.length == 50) {
          expect(mean(loads.sublist(40)), greaterThan(mean(loads.sublist(5, 10)) * 1.04), reason: '$name $slot');
        }
      }
      for (final n in [100, 300, 600, 1000]) {
        for (final m in fit.courseStepMoves(n)) {
          final own = ownHardness(m.ex.id);
          if (own == null) continue;
          expect(m.seconds, lessThanOrEqualTo(longestSet(own,
              hold: fit.isTimed(m.ex.id), sided: fit.isEachSide(m.ex.id) || fit.isSidedReps(m.ex.id))), reason: m.ex.name);
          if (own > 8) expect(m.seconds, lessThan(47), reason: '${m.ex.name} is no move for a minute');
        }
      }
    }
  });

  test('QA-488 nor with the days on which another main move has its turn', () {
    for (final MapEntry(key: name, value: (spot, items, _)) in _places.entries) {
      _at(spot, items ?? kSpotStart[spot]!.toSet());
      final c = fit.course!, loads = <double>[];
      for (var part = 0; part < 50; part++) {
        final all = <double>[];
        for (var n = part * kPartSteps + 1; n <= (part + 1) * kPartSteps; n++) {
          c.step = n;
          final now = c.now;
          c.learned.addAll([for (final slot in CourseSlot.values) fit.courseMoveOf(now, slot)!.id]);
          for (var k = 0; k < 4; k++) {
            c.count = n * 4 + k;
            final moves = fit.courseMoves(tired: const {}), seen = <CourseSlot>{};
            for (final m in moves) {
              final own = ownHardness(m.ex.id);
              if (m.slot == CourseSlot.core || !seen.add(m.slot) || own == null) continue;
              final long = longestSet(own, hold: fit.isTimed(m.ex.id), sided: fit.isEachSide(m.ex.id) || fit.isSidedReps(m.ex.id));
              all.add(hardnessToday(own: own, seconds: math.min(long, now.secondsOf(m.slot)), sets: m.sets, rest: m.rest));
            }
          }
        }
        if (all.isNotEmpty) loads.add(all.reduce((a, b) => a + b) / all.length);
      }
      for (var p = 1; p < kCourseRungs; p++) {
        expect(loads[p], greaterThan(loads[p - 1] * 0.95), reason: '$name, part $p: $loads');
      }
      if (items == null || items.contains('dumb')) continue;
      for (var p = kCourseRungs; p < 50; p++) {
        expect(loads[p], greaterThan(loads[p - 1] * 0.88), reason: '$name, part $p: $loads');
      }
      final five = [for (var p = 0; p < 50; p += 5) loads.sublist(p, p + 5).reduce((a, b) => a + b)];
      for (var i = 1; i < five.length; i++) {
        expect(five[i], greaterThan(five[i - 1] * 0.95), reason: '$name, parts ${i * 5} to ${i * 5 + 4}: $five');
      }
    }
  });

  group('the weights', () {
    double kg(String id, List<(double, int)> last, {int? felt, int ago = 3}) {
      _at('gym', kSpotStart['gym']!.toSet());
      final e = fit.exerciseById(id)!;
      if (last.isNotEmpty) {
        fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: ago)), 900, [
          LoggedExercise(id, e.name, e.primary, [for (final (w, r) in last) LoggedSet(r, w)]),
        ])
          ..felt = felt);
      }
      final m = CourseMove(e, id, fit.courseSlotOf(e), sets: 3, seconds: 40, rest: 75);
      final sets = fit.courseExercise(m).sets;
      expect(sets.map((s) => (s.weight, s.reps)).toSet(), hasLength(1));
      return sets.first.weight + sets.first.reps / 100;
    }

    const press = 'WbNq5Xu', raise = 'DsgkuIt';

    test('stay when done, two more reps, then the next weight', () {
      expect(kg(press, const []), closeTo(20.08, 1e-9));
      expect(kg(press, const [(20, 8), (20, 8), (20, 8)]), closeTo(20.10, 1e-9));
      expect(kg(press, const [(20, 10), (20, 10), (20, 10)]), closeTo(22.57, 1e-9));
      expect(kg(press, const [(20, 8), (20, 8)], felt: 1), closeTo(22.57, 1e-9));
      expect(kg(press, const [(20, 10), (20, 10)], felt: -1), closeTo(20.10, 1e-9));
      expect(kg(press, const [(20, 4), (20, 3)]), closeTo(17.58, 1e-9));
      expect(kg(press, const [(80, 14), (80, 14)]), closeTo(80.15, 1e-9), reason: 'the course stops adding weight there');
      expect(kg(raise, const [(4, 10), (4, 10)]), closeTo(4.12, 1e-9));
      expect(kg(raise, const [(4, 17), (4, 17)]), closeTo(5.09, 1e-9), reason: 'light dumbbells go up by one');
    });

    test('never fall while everything is done, on every level, by sets and by time', () {
      for (final bySets in [true, false]) {
        for (final level in [0, 1, 2]) {
          _at('gym', kSpotStart['gym']!.toSet());
          fit
            ..setLevel(level)
            ..setBySets(bySets);
          final e = fit.exerciseById(press)!;
          final m = CourseMove(e, press, CourseSlot.push, sets: 2, seconds: 40, rest: 75);
          var best = 0.0;
          for (var i = 0; i < 30; i++) {
            final x = fit.courseExercise(m);
            final one = x.sets.first.weight * (1 + x.sets.first.reps / 30);
            expect(one, greaterThanOrEqualTo(best * 0.97), reason: 'workout $i');
            expect(one, lessThanOrEqualTo(best == 0 ? 100 : best * 1.12));
            best = math.max(best, one);
            fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(minutes: 600 - i)), 900, [
              LoggedExercise(press, e.name, e.primary, [for (final s in x.sets) s.logged]),
            ]));
            fit.notifyListeners();
          }
          expect(best, greaterThan(40));
        }
      }
    });
  });

  test('after a hundred equal answers four the other way are felt', () {
    for (final f in [1, -1]) {
      final c = Course(made: DateTime(2026));
      for (var i = 0; i < 100; i++) {
        c.finish(_said(f), pace: 1, now: DateTime(2026));
      }
      expect(c.eases.length, lessThan(8));
      expect(c.easeAt(c.step + 5).abs(), lessThanOrEqualTo(kEaseMost));
      final was = c.secondsAt(c.step + 1, CourseSlot.legs);
      for (var i = 0; i < 5; i++) {
        c.finish(_said(-f), pace: 1, now: DateTime(2026));
      }
      expect(c.secondsAt(c.step + 1, CourseSlot.legs), f > 0 ? lessThan(was) : greaterThan(was));
    }
  });

  test('too hard again and again goes back a step and never piles up the same step', () {
    final c = Course(made: DateTime(2026))..step = 27;
    for (var i = 0; i < 30; i++) {
      c.finish(_said(-1), pace: 1, now: DateTime(2026));
      final next = [for (var n = c.step; n < c.step + 4; n++) c.stepAt(n).at];
      expect(next.toSet().length, greaterThanOrEqualTo(2), reason: 'after ${i + 1}');
    }
    expect(c.step, lessThan(27));
    expect(c.step, greaterThan(10));
  });
}
