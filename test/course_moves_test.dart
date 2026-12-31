import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/course_moves.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/catalog/guide_moves.dart';
import 'package:gymmane/catalog/hardness.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/catalog/short_steps.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/state/fit_state.dart';

const _home = {'mat', 'chair'};
const _things = {'mat', 'chair', 'pack', 'band', 'dumb', 'bar', 'bigtable'};
const _people = [(30, 23.0), (13, 18.0), (15, 33.0), (45, 25.0), (28, 42.0), (68, 24.0), (82, 31.0), (90, 50.0)];

void _person({int age = 30, double bmi = 23, String spot = 'home', Set<String> items = _home, int step = 1}) {
  fit.resetAllData();
  fit.profile
    ..birthday = null
    ..heightCm = 175
    ..weightKg = bmi * 1.75 * 1.75
    ..age = age;
  fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 0, to: 1200)]]));
  fit.toggleSpot(spot);
  fit.gear[spot] = {...items};
  fit.finishSetup();
  _at(step);
}

void _at(int step) {
  fit.course!
    ..step = step
    ..best = step;
  fit.notifyListeners();
}

List<CourseMove> _today({Map<String, double> tired = const {}}) => fit.courseMoves(tired: tired);

double _own(Exercise e) => ownHardness(e.id) ?? 0;

LoggedSession _did(Duration ago, Map<String, int> sets) => LoggedSession(DateTime.now().subtract(ago), 900, [
      for (final MapEntry(key: id, value: n) in sets.entries)
        LoggedExercise(id, id, fit.exerciseById(id)!.primary, [for (var i = 0; i < n; i++) LoggedSet(8, 0)]),
    ]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final gym = kSpotStart['gym']!.toSet();

  group('swaps', () {
    test('QA-256 a swap is never clearly harder, and loaded body weight moves wait', () {
      for (final (age, bmi) in _people) {
        for (final (spot, items) in [('home', _home), ('home', _things), ('gym', gym), ('home', kItems.toSet())]) {
          for (final step in [1, 4, 8, 21, 35, 48, 85, 130]) {
            _person(age: age, bmi: bmi, spot: spot, items: items, step: step);
            final mains = {for (final m in fit.courseStepMoves(step)) m.slot: m.ex};
            for (final m in _today()) {
              final main = mains[m.slot]!;
              for (final e in fit.courseSwaps(m.ex)) {
                final why = '$age years, $spot, step $step: ${m.ex.name} to ${e.name}';
                final top = kCourseLadder[m.slot]!.map((ids) => ownHardness(ids.first)!).lastWhere(
                    (own) => own <= (ownHardness(main.id) ?? 10) || main.id == e.id,
                    orElse: () => ownHardness(kCourseLadder[m.slot]!.first.first)!);
                if (step < 20 && !kCourseLadder[m.slot]!.any((ids) => ids.contains(m.ex.id) && ids.contains(e.id))) {
                  expect(_own(e), lessThanOrEqualTo([_own(m.ex), top * 1.15, _own(main) * 1.15].reduce((a, b) => a > b ? a : b)),
                      reason: why);
                }
                if (step <= 40) {
                  expect(kPlainOf.keys, isNot(contains(e.id)), reason: why);
                  expect(e.equipment, isNot('Barbell'), reason: why);
                }
                if (age >= 65 || bmi >= 30) expect(e.equipment, isNot('Barbell'), reason: why);
              }
            }
          }
        }
      }
    });

    test('QA-256b the first day with a backpack offers nothing with a weight on the back', () {
      _person(items: {..._home, 'pack'});
      for (final m in _today()) {
        expect(fit.courseSwaps(m.ex).where((e) => e.equipment == 'Weighted'), isEmpty, reason: m.ex.name);
      }
      final chest = fit.courseSwaps(fit.exerciseById('wall-push-up')!);
      expect(chest.map((e) => e.id), ['knee-push-up'], reason: 'the other first push of the ladder');
    });

    test('QA-257 no jumps and no handstands as a swap or in the plan', () {
      for (final (age, bmi) in _people) {
        for (final step in [1, 12, 30, 62, 90]) {
          _person(age: age, bmi: bmi, spot: 'gym', items: kItems.toSet(), step: step);
          for (final m in _today()) {
            for (final e in [m.ex, ...fit.courseSwaps(m.ex)]) {
              expect(kJumps, isNot(contains(e.id)), reason: e.name);
              if (step < 80 || age >= 40 || bmi >= 30) expect(kSkillMoves, isNot(contains(e.id)), reason: e.name);
            }
          }
        }
      }
    });

    test('QA-269 a swapped move is wanted again when the next rung comes', () {
      _person(items: {..._things, 'bench'}, step: 3);
      final wall = _today().firstWhere((m) => m.base == 'wall-push-up');
      expect(fit.courseSwaps(wall.ex).map((e) => e.id), contains('SpYC0Kp'));
      fit.swapCourse(wall, 'SpYC0Kp');
      _at(4);
      final next = _today().firstWhere((m) => m.base == 'incline-push-up');
      expect(next.ex.id, 'SpYC0Kp');
      expect(fit.courseNewMove(4), isNull, reason: 'the bench press goes on');
      fit.swapCourse(next, 'incline-push-up');
      expect(_today().first.ex.id, 'incline-push-up');
      expect(fit.courseSwaps(_today().first.ex).first.id, 'SpYC0Kp', reason: 'offered first');
      final back = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      fit.loadFromStore(back);
      expect(_today().first.ex.id, 'incline-push-up');
    });

    test('QA-270 an easier swap lasts for a part, then the harder move is tried again', () {
      _person(items: _things, step: 48);
      final row = _today().firstWhere((m) => m.slot == CourseSlot.pull);
      expect(row.ex.id, 'lBDjFxJ');
      fit.swapCourse(row, 'mExgrF9');
      expect(_today().firstWhere((m) => m.base == 'lBDjFxJ').ex.id, 'mExgrF9');
      _at(67);
      expect(fit.courseMoveOf(fit.course!.now, CourseSlot.pull)!.id, 'mExgrF9');
      fit.course!.likedAt['lBDjFxJ'] = 40;
      expect(fit.courseMoveOf(fit.course!.now, CourseSlot.pull)!.id, 'lBDjFxJ');
      fit.swapCourse(_today().firstWhere((m) => m.base == 'lBDjFxJ'), 'mExgrF9');
      expect(_today().firstWhere((m) => m.base == 'lBDjFxJ').ex.id, 'mExgrF9', reason: 'asked again, it counts again');
      final old = jsonDecode(jsonEncode(fit.course!.toJson())) as Map<String, dynamic>..remove('likedAt');
      expect(Course.fromJson(old)!.likedAt, {'lBDjFxJ': -67},
          reason: 'an old course keeps its swap for a part, only for its own move');
    });

    test('QA-271 a swap of a stand-in changes the list of today', () {
      _person(spot: 'gym', items: gym, step: 24);
      const tired = {'quads': 0.9, 'glutes': 0.9, 'hamstrings': 0.9};
      final other = _today(tired: tired).firstWhere((m) => m.ex.primary == 'calves');
      expect(other.base, other.ex.id);
      const to = 'bJYHBIN';
      expect(other.ex.id, isNot(to));
      fit.swapCourse(other, to);
      final now = _today(tired: tired);
      expect(now.map((m) => m.ex.id), contains(to));
      expect(now.map((m) => m.ex.id), isNot(contains(other.ex.id)));
    });

    test('QA-271b what is offered is fresh and not in the list already', () {
      _person(spot: 'gym', items: gym, step: 24);
      final ids = {for (final m in fit.courseMoves()) m.ex.id};
      for (final m in fit.courseMoves()) {
        final offers = fit.courseSwaps(m.ex);
        expect(offers, isNotEmpty, reason: m.ex.name);
        expect(offers.map((e) => e.id).toSet().intersection(ids), isEmpty, reason: m.ex.name);
        fit.swapCourse(m, offers.first.id);
        expect(fit.courseMoves().map((m) => m.ex.id), contains(offers.first.id));
        fit.swapCourse(m, m.base);
      }
    });
  });

  group('for whom', () {
    test('QA-258 the ladder has a top for older and heavy people', () {
      for (final (age, bmi, top) in [(30, 23.0, 4), (45, 23.0, 3), (28, 42.0, 3), (68, 23.0, 2), (55, 34.0, 2)]) {
        _person(age: age, bmi: bmi, items: kItems.toSet());
        for (final step in [44, 65, 72, 76, 90, 130, 260, 600]) {
          _at(step);
          for (final m in fit.courseStepMoves(step)) {
            final most = ownHardness(kCourseLadder[m.slot]![top].first)! * (top == 4 ? 1 + (step ~/ 20) / 100 : 1.1);
            expect(_own(m.ex), lessThanOrEqualTo(most), reason: '$age years, BMI $bmi, step $step: ${m.ex.name}');
          }
          expect(fit.courseStepMoves(step).length, 5);
        }
      }
    });

    test('QA-258b with a top the main moves still change', () {
      for (final (spot, items) in [('home', _home), ('gym', gym), ('outdoors', <String>{})]) {
        _person(age: 70, spot: spot, items: items);
        for (final slot in [CourseSlot.push, CourseSlot.legs, CourseSlot.hips]) {
          final seen = {for (var n = 41; n < 260; n++) fit.courseMoveOf(fit.course!.stepAt(n), slot)!.id};
          expect(seen.length, greaterThanOrEqualTo(4), reason: '$spot $slot $seen');
        }
      }
    });

    test('QA-264 a small extra is easier than the main move, and calm for whom it must be', () {
      final small = {for (final ids in kCourseExtras.values) ...ids};
      for (final (age, bmi) in _people) {
        for (final step in [11, 28, 48, 72, 100]) {
          _person(age: age, bmi: bmi, items: {..._things, 'box'}, step: step);
          for (var k = 0; k < 12; k++) {
            fit.course!.count = k;
            for (final m in _today()) {
              if (age >= 65 || bmi >= 30) {
                expect({...kHeadLow, ...kDips}, isNot(contains(m.ex.id)), reason: '$age, BMI $bmi: ${m.ex.name}');
              }
              if (!small.contains(m.ex.id) || m.slot == CourseSlot.core) continue;
              if (kCourseSeconds.values.any((ids) => ids.contains(m.ex.id))) continue;
              final rungs = kCourseLadder[m.slot]!.map((ids) => ownHardness(ids.first)!);
              expect(_own(m.ex), lessThanOrEqualTo(rungs.elementAt((step ~/ 20 + 1).clamp(0, 4)) * 0.9), reason: m.ex.name);
            }
          }
        }
      }
    });

    test('QA-266 from 65 every workout has one balance move', () {
      for (final (spot, items) in [('home', _home), ('outdoors', <String>{}), ('gym', gym)]) {
        for (final step in [1, 21, 62]) {
          _person(age: 65, spot: spot, items: items, step: step);
          final seen = <String>{};
          for (var k = 0; k < 4; k++) {
            fit.course!.count = k;
            final steady = _today().where((m) => kCourseBalance.contains(m.ex.id));
            expect(steady.length, 1);
            expect(steady.single.seconds, inInclusiveRange(20, 30));
            seen.add(steady.single.ex.id);
          }
          expect(seen, kCourseBalance.toSet());
          fit.profile.age = 64;
          expect(_today().where((m) => kCourseBalance.contains(m.ex.id)), isEmpty);
        }
      }
    });

    test('QA-267 no barbell for beginners, the young, the old, or outside a gym', () {
      Iterable<Exercise> all() sync* {
        for (final step in [22, 31, 45, 62, 84, 100]) {
          _at(step);
          for (var k = 0; k < 7; k++) {
            fit.course!.count = k;
            for (final m in _today()) {
              yield m.ex;
              if (k == 0) yield* fit.courseSwaps(m.ex);
            }
          }
        }
      }

      Set<String> bars() => {for (final e in all()) if (e.equipment == 'Barbell') e.id};
      _person(spot: 'gym', items: gym);
      expect(bars(), contains('EIeI8Vf'), reason: 'a grown-up in the gym can choose it, later');
      _at(22);
      expect([for (final m in _today()) ...fit.courseSwaps(m.ex)].where((e) => e.equipment == 'Barbell'), isEmpty);
      for (final (age, spot, bmi) in [(15, 'gym', 24.0), (70, 'gym', 24.0), (30, 'home', 24.0), (30, 'gym', 34.0), (45, 'gym', 34.0)]) {
        _person(age: age, spot: spot, bmi: bmi, items: {...gym, 'chair'});
        expect(bars(), isEmpty, reason: '$age years, $spot, $bmi');
      }
      _person(age: 45, spot: 'gym', items: {...gym, 'chair'});
      expect(bars(), contains('EIeI8Vf'), reason: 'being 45 alone is no reason to keep it from someone');
    });

    test('QA-272 a very heavy or very light teenager starts gently too', () {
      double ease(int age, double bmi) {
        _person(age: age, bmi: bmi);
        return fit.course!.easeAt(1);
      }

      expect([ease(15, 42), ease(15, 14), ease(15, 24), ease(15, 17)], [-1, -1, 0, 0]);
      expect([ease(30, 42), ease(30, 17), ease(30, 24)], [-1, -1, 0]);
    });
  });

  group('what you have', () {
    test('QA-259 hanging under a table needs a table that was ticked', () {
      const under = {'mExgrF9', 'incline-row', 'wide-row', 'weighted-inverted-row'};
      Set<String> rows(Set<String> items, [String spot = 'home']) {
        _person(spot: spot, items: items);
        return {
          for (var n = 1; n <= 130; n++)
            if (fit.courseMoveOf(fit.course!.stepAt(n), CourseSlot.pull) case final e?) e.id,
        };
      }

      expect(rows(_home).intersection(under), isEmpty);
      expect(rows(_home), containsAll(['vertical-row', 'towel-row']));
      expect(rows({..._home, 'barbell'}).intersection(under), isEmpty, reason: 'a bar on the floor is no low bar');
      expect(rows({..._home, 'bigtable'}), containsAll(['incline-row', 'mExgrF9']));
      expect(rows(gym, 'gym'), containsAll(['incline-row']));
      expect(rows({'barbell'}, 'gym'), containsAll(['incline-row', 'mExgrF9']));
      expect(canDoWith(fit.exerciseById('incline-push-up')!, const {}, 'home'), isTrue, reason: 'pushing is fine');
      expect(kSpotStart['home'], isNot(contains('bigtable')));
      expect(kSpotItems['home'], contains('bigtable'));
      fit.toggleSpot('gym');
      expect(fit.itemsToShow('home', 'table'), ['bigtable']);
      expect(fit.itemsToShow('gym', 'table'), isEmpty);
      expect(t.itemName('bigtable'), 'Heavy table that can’t tip');
    });

    test('QA-275 every move fits the things, the age and the weight, in every place', () {
      for (final (age, bmi) in _people) {
        for (final spot in kSpots) {
          for (final items in [<String>{}, kSpotStart[spot]!.toSet(), kItems.toSet()]) {
            _person(age: age, bmi: bmi, spot: spot, items: items);
            for (final step in [1, 7, 21, 35, 48, 85, 130]) {
              _at(step);
              for (var k = 0; k < 3; k++) {
                fit.course!.count = step + k;
                final moves = _today(), why = '$age years, BMI $bmi, $spot, ${items.length} things, step $step';
                expect(moves.length, inInclusiveRange(5, 9), reason: why);
                expect({for (final m in moves) m.ex.id}.length, moves.length, reason: why);
                expect(moves.last.slot, CourseSlot.core, reason: why);
                final hung = moves.where((m) => needsOf(m.ex).split(' ').contains('bar'));
                if (age >= 65) expect(hung, isEmpty, reason: why);
                for (final m in moves) {
                  expect(canDoWith(m.ex, items, spot), isTrue, reason: '$why ${m.ex.name}');
                  if (age >= 65) expect(kUnsteady, isNot(contains(m.ex.id)), reason: '$why ${m.ex.name}');
                }
              }
            }
          }
        }
      }
    });
  });

  group('the list of today', () {
    test('QA-261 the same move on the next rung is not new and goes on where it was', () {
      _person(spot: 'outdoors', items: const {});
      expect(fit.courseMoveOf(fit.course!.stepAt(8), CourseSlot.pull)!.id, 'vertical-row');
      expect(fit.courseNewMove(8), isNull);
      expect(fit.courseMoveOf(fit.course!.stepAt(1), CourseSlot.push)!.id, 'wall-push-up', reason: 'at a tree or a post');
      expect(fit.courseNewMove(12)!.id, '6YUfHPL');
      int row(int n) => fit.courseStepMoves(n).firstWhere((m) => m.slot == CourseSlot.pull).seconds;
      for (var n = 2; n < 60; n++) {
        expect(row(n), greaterThanOrEqualTo(row(n - 1)), reason: 'step $n');
      }
      _person();
      final fresh = [for (var n = 1; n <= 80; n++) ?fit.courseNewMove(n)?.id];
      expect({...fresh}.length, fresh.length, reason: 'nothing is new twice');
      expect(fit.courseNewMove(28), isNull, reason: 'the towel row since step 8');
      final own = [for (final n in [8, 28, 48]) fit.courseStepMoves(n).firstWhere((m) => m.slot == CourseSlot.pull)];
      expect(own.map((m) => m.ex.id).toSet(), {'towel-row'});
    });

    test('QA-265 tired hips get a leg or hip move, or one set less after two days, never a stomach move', () {
      _person(age: 68, step: 3);
      const tired = {'glutes': 0.5, 'hamstrings': 0.3};
      fit.sessions.add(_did(const Duration(hours: 30), {'glute-bridge': 2}));
      fit.notifyListeners();
      final soon = _today(tired: tired);
      expect(soon.map((m) => m.ex.id), isNot(contains('glute-bridge')));
      expect(soon.where((m) => m.slot == CourseSlot.core).length, 1, reason: 'only the plank');
      fit.sessions.clear();
      fit.sessions.add(_did(const Duration(hours: 70), {'glute-bridge': 2}));
      fit.notifyListeners();
      final later = _today(tired: tired).firstWhere((m) => m.ex.id == 'glute-bridge');
      expect((later.sets, _today().firstWhere((m) => m.ex.id == 'glute-bridge').sets), (1, 2));
    });

    test('QA-273 never two curls, and never a small move first', () {
      const big = {'chest', 'back', 'quads', 'glutes', 'hamstrings'};
      for (final step in [25, 50, 90]) {
        for (final tired in [const <String, double>{}, const {'chest': 0.9}, const {'chest': 0.9, 'back': 0.9}]) {
          _person(spot: 'gym', items: gym, step: step);
          for (var k = 0; k < 14; k++) {
            fit.course!.count = k;
            final muscles = [for (final m in _today(tired: tired)) m.ex.primary];
            expect(muscles.where((m) => m == 'biceps').length, lessThan(2), reason: '$step $k $muscles');
            if (muscles.any(big.contains)) expect(big, contains(muscles.first), reason: '$step $k $muscles');
          }
        }
      }
    });
  });

  group('the warm-up', () {
    late DateTime at;
    setUp(() {
      at = DateTime.now();
      guideNow = () => at;
    });
    tearDown(() {
      if (fit.session != null) fit.discardSession();
      guideNow = DateTime.now;
    });

    test('QA-268 from the second part on easy moves come first, and never count', () {
      _person(step: 20);
      expect(fit.coursePlan().exercises.every((e) => e.sets.every((s) => s.counts)), isTrue);
      for (final (age, bmi) in _people) {
        for (final spot in kSpots) {
          for (final step in [21, 48, 63, 64]) {
            _person(age: age, bmi: bmi, spot: spot, items: const {}, step: step);
            for (var k = 0; k < 6; k++) {
              fit.course!.count = k;
              final plan = fit.coursePlan(), moves = fit.courseToday();
              final warm = [for (final e in plan.exercises) if (e.sets.every((s) => !s.counts)) e];
              expect(warm.length, inInclusiveRange(2, 3));
              expect(plan.exercises.take(warm.length), warm, reason: 'first of all');
              expect({for (final e in plan.exercises) e.id}.length, plan.exercises.length);
              expect(plan.course!.sets, moves.fold(0, (n, m) => n + m.sets));
              expect(plan.exercises.length - warm.length, moves.length);
              for (final e in warm) {
                final ex = fit.exerciseById(e.id)!;
                expect((needsOf(ex), isOnFloor(e.id), e.sets.length), ('', false, 1), reason: ex.name);
                expect(fit.setSeconds(e.id, e.sets.single), inInclusiveRange(24, 40), reason: ex.name);
                expect(ownHardness(e.id) ?? 0, lessThan(4), reason: ex.name);
              }
            }
          }
        }
      }
    });

    test('QA-268b it fits the free time and starts without the pages of a new move', () {
      _person(step: 47);
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 600, to: 620)]]));
      final plan = fit.coursePlan();
      expect(plan.exercises.where((e) => !e.sets.first.counts).length, 2);
      expect(fit.secondsFor(plan.exercises), lessThanOrEqualTo(1200));
      expect(fit.today.line, contains(t.exerciseCount(fit.courseToday().length)));
      fit.startCourse();
      expect(fit.guide!.phase, isNot(Phase.learn));
      expect(fit.guideSwapTo, isNull);
      expect(fit.guideDidWork, isFalse);
    });

    test('QA-268c ending inside the warm-up leaves no workout behind', () {
      _person(step: 24);
      fit.startCourse();
      for (var i = 0; i < 60 && fit.session!.currentIndex == 0; i++) {
        at = at.add(const Duration(seconds: 5));
        fit.guideTick();
      }
      expect(fit.session!.exercises.first.sets.single.done, isTrue);
      expect(fit.guideDidWork, isFalse);
      fit.guideEnd();
      expect((fit.session, fit.sessions.length, fit.course!.count), (null, 0, 0));
    });

    test('QA-268d a whole workout is saved with it, and it teaches the course nothing', () {
      _person(step: 24);
      fit.startCourse();
      final sets = fit.session!.course!.sets;
      for (var i = 0; i < 4000 && !fit.session!.complete; i++) {
        final g = fit.guide!;
        if (g.counted || g.phase != Phase.work) fit.guideSkip();
        at = at.add(const Duration(seconds: 1));
        if (!fit.session!.complete) fit.guideTick();
      }
      expect(fit.session!.summarySets, sets);
      fit.courseAnswer(0);
      expect((fit.course!.good, fit.course!.count), (1, 1));
      final done = fit.sessions.single;
      expect(done.exercises.first.workingSets, isEmpty);
      expect(fit.course!.skill.keys.toSet(), {for (final e in done.exercises) if (e.workingSets.isNotEmpty) e.id});
      final warm = {for (final e in done.exercises) if (e.workingSets.isEmpty) e.id};
      expect(warm.length, inInclusiveRange(2, 3));
      expect(warm.where((id) => fit.recordsBySession().values.any((r) => '$r'.contains(id))), isEmpty);
      final back = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      fit.loadFromStore(back);
      expect(fit.sessions.single.exercises.first.workingSets, isEmpty);
    });

    test('QA-268f by time, in pounds, on every level, and after a restart in the middle', () {
      for (final bySets in [true, false]) {
        for (final level in [0, 1, 2]) {
          _person(spot: 'gym', items: gym, step: 24);
          fit
            ..setUnits('lb')
            ..setLevel(level)
            ..setBySets(bySets);
          fit.startCourse();
          final json = jsonEncode(fit.toJson());
          fit.resetAllData();
          fit.loadFromStore(jsonDecode(json) as Map<String, dynamic>);
          final s = fit.session!;
          expect(s.exercises.first.sets.single.counts, isFalse);
          expect(fit.setSeconds(s.exercises.first.id, s.exercises.first.sets.single), 40);
          if (fit.sessionPaused) fit.toggleSessionPause();
          for (var i = 0; i < 6000 && !fit.session!.complete; i++) {
            final g = fit.guide!;
            if (g.counted || g.phase != Phase.work) fit.guideSkip();
            at = at.add(const Duration(seconds: 1));
            if (!fit.session!.complete) fit.guideTick();
          }
          expect(fit.session!.complete, isTrue, reason: 'by sets $bySets, level $level');
          expect(fit.session!.summarySets, fit.session!.course!.sets);
          fit.courseAnswer(0);
        }
      }
    });

    test('QA-268e the first exercise that goes badly is the first real one', () {
      _person(step: 27);
      fit.startCourse();
      final sets = fit.session!.exercises.last.sets.length;
      for (var i = 0; i < 600; i++) {
        final s = fit.session!, g = fit.guide!, real = s.exercises[s.currentIndex].sets.first.counts;
        if (real && s.currentIndex > 3) break;
        if (g.counted) {
          fit.guideFewer(real ? 1 : g.reps!);
        } else if (g.phase == Phase.work) {
          at = at.add(Duration(seconds: g.seconds + 1));
          fit.guideTick();
        } else {
          fit.guideSkip();
          at = at.add(const Duration(seconds: 1));
          if (!(fit.guide?.counted ?? true)) fit.guideTick();
        }
      }
      expect(fit.session!.course!.eased, isTrue);
      expect(fit.session!.exercises.last.sets.length, sets - 1);
    });
  });

  group('words and sides', () {
    test('QA-262 a timed move that says switch sides has two sides', () {
      _person();
      for (final e in kExercises) {
        if (!fit.isTimed(e.id) || kKeepsMoving.contains(e.id)) continue;
        final says = [...shortSteps(e), ...e.steps].any((s) =>
            RegExp(r'(switch|swap|change) (sides|legs|arms)|and repeat').hasMatch(s.toLowerCase()) &&
            !s.contains('next set'));
        if (says) expect(fit.isEachSide(e.id), isTrue, reason: e.name);
      }
      fit.toggleEachSide('knee-side-plank');
      expect(fit.isEachSide('knee-side-plank'), isFalse, reason: 'by hand it can still be changed');
      fit.toggleEachSide('knee-side-plank');
      expect(fit.isEachSide('knee-side-plank'), isTrue);
      expect(fit.eachSide.union(fit.eachSideOff), isEmpty);
    });

    test('QA-263 Easy stretch takes about the minutes it says, with both sides', () {
      _person();
      fit.sessions.add(_did(const Duration(hours: 3), {'I4hDWkc': 3, '6YUfHPL': 3, 'glute-bridge': 3, 'towel-row': 3}));
      fit.notifyListeners();
      final plan = fit.stretchPlan;
      expect(fit.secondsFor(plan.exercises), inInclusiveRange(170, 240));
      expect(fit.minutesOf(plan), inInclusiveRange(3, 4));
      expect(plan.exercises.where((e) => fit.sidesOf(e) == 2), isNotEmpty);
    });

    test('QA-260 the three steps say with what, and what to watch', () {
      List<String> of(String id) => shortSteps(fit.exerciseById(id)!);
      expect(of('towel-row').first, allOf(contains('door'), contains('post')));
      expect(of('vertical-row').first, allOf(contains('door frame'), contains('pole')));
      for (final id in ['incline-row', 'mExgrF9', 'incline-push-up']) {
        expect(of(id).first, contains('heavy table'), reason: id);
      }
      for (final id in ['pike-push-up', 'feet-elevated-pike-push-up']) {
        expect(of(id)[1], contains('gently'), reason: id);
      }
      expect(of('nordic-curl')[1], contains('hands ready'));
      expect(of('negative-pull-up').first, contains('sturdy chair'));
      expect(of('chair-dip'), [contains('against a wall'), contains('no deeper'), anything]);
      for (final id in ['pistol-squat', 'bodyweight-single-leg-deadlift', 'one-leg-stand']) {
        expect(of(id).first, contains('something you can hold'), reason: id);
      }
      for (final id in ['banded-lat-pulldown', 'banded-face-pull', 'banded-woodchop', 'banded-pallof-press', 'band-chest-fly']) {
        expect(of(id).first, allOf(startsWith('Fix the band'), contains('door'), contains('post')), reason: id);
      }
      for (final id in ['EIeI8Vf', 'qXTaZnJ']) {
        expect(of(id).first.toLowerCase(), contains('safety bars'), reason: id);
      }
      for (final id in ['reverse-lunge', 'kettlebell-reverse-lunge', 'RRWFUcw']) {
        expect(of(id).last, contains('switch legs'), reason: id);
      }
      final archer = fit.exerciseById('A9qxk2F')!.steps.join(' ');
      expect(archer, allOf(contains('very wide'), contains('on the floor'), isNot(contains('parallel'))));
    });
  });

  group('the second round', () {
    Set<String> offers(String id) => {for (final e in fit.courseSwaps(fit.exerciseById(id)!)) e.id};
    Exercise main(CourseSlot slot) => fit.courseMoveOf(fit.course!.now, slot)!;
    LoggedSession lived(int ago, String id, int reps, {int step = 1}) =>
        LoggedSession(DateTime.now().subtract(Duration(days: ago)), 900, [
          LoggedExercise(id, id, fit.exerciseById(id)!.primary, [for (var i = 0; i < 2; i++) LoggedSet(reps, 0)]),
        ])
          ..course = step;

    test('QA-380 who has something to row with rows with it from the second rung on', () {
      for (final (thing, id) in [('dumb', 'one-arm-dumbbell-row'), ('kettle', 'kettlebell-single-arm-row'), ('band', 'banded-row')]) {
        for (final (age, bmi) in [(30, 23.0), (13, 18.0), (68, 24.0)]) {
          _person(age: age, bmi: bmi, items: {..._home, thing});
          expect(main(CourseSlot.pull).id, 'vertical-row');
          for (final step in [8, 15, 28, 47]) {
            _at(step);
            expect(main(CourseSlot.pull).id, id, reason: '$age years, step $step');
          }
          _at(8);
          final row = _today().firstWhere((m) => m.slot == CourseSlot.pull);
          expect(fit.courseExercise(row).sets.first.reps, lessThanOrEqualTo(8));
        }
      }
      _person(items: {..._home, 'dumb', 'bar'}, step: 28);
      expect(main(CourseSlot.pull).id, 'negative-pull-up', reason: 'the bar comes first');
      _person(items: {..._home, 'dumb', 'bigtable'}, step: 10);
      expect(main(CourseSlot.pull).id, 'incline-row', reason: 'the heavy table too');
    });

    test('QA-380b a running course changes the row only with the next rung or part, also after a restart', () {
      for (final (step, next) in [(3, 8), (10, 21), (21, 28), (30, 41)]) {
        _person(items: {..._home, 'dumb', 'band'}, step: step);
        final old = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
        (old['course'] as Map).remove('row');
        fit.loadFromStore(old);
        String row(int n) => fit.courseMoveOf(fit.course!.stepAt(n), CourseSlot.pull)!.id;
        for (var n = step; n < next; n++) {
          expect(row(n), n < 8 ? 'vertical-row' : 'towel-row', reason: 'from $step, step $n');
        }
        expect(row(next), 'one-arm-dumbbell-row', reason: 'from $step');
        fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);
        expect(row(next - 1), next == 8 ? 'vertical-row' : 'towel-row');
        expect(row(next), 'one-arm-dumbbell-row');
      }
    });

    test('QA-381 two second lifts take turns for 30 days each, then two others come', () {
      for (final (spot, items) in [('gym', gym), ('home', {..._home, 'dumb'})]) {
        _person(spot: spot, items: items);
        for (final step in [70, 150]) {
          for (final (slots, from) in [([CourseSlot.push, CourseSlot.pull], 0), ([CourseSlot.legs, CourseSlot.hips], 1)]) {
            for (final slot in slots) {
              final lifts = [
                for (var day = 0; day < 240; day++)
                  (_later(step + day ~/ 30 * 15, day * 2 + from))._list().where((m) => m.slot == slot).elementAt(1).ex.id,
              ];
              final all = <String>{};
              for (var block = 0; block < 240; block += 30) {
                _at(step + block ~/ 2);
                final now = lifts.sublist(block, block + 30), why = '$spot, step $step, ${slot.name}, day $block: $now';
                for (final turn in [0, 1]) {
                  final same = {for (var i = turn; i < 30; i += 2) now[i]};
                  expect(same.where(fit.takesWeight).length, lessThanOrEqualTo(1), reason: why);
                  all.addAll(same);
                }
                final known = {for (var i = slot.index % 2; i < 30; i += 2) now[i]}.single;
                final other = kCourseWeights[slot]!.map((id) => fit.exerciseById(id)!).any((e) =>
                    canDoWith(e, items, spot) && moveFamily(e.name) != moveFamily(main(slot).name));
                if (other) expect(kCourseWeights[slot], contains(known), reason: why);
              }
              if (spot == 'home' && slot == CourseSlot.push) continue;
              final many = spot == 'gym' ? all.where(fit.takesWeight) : all;
              expect(many.length, greaterThanOrEqualTo(4), reason: '$spot ${slot.name} $all');
            }
          }
        }
      }
    });

    test('QA-382 from step 5 on every main move takes turns with another one that is not harder', () {
      final seen = <String>{};
      for (final (age, bmi) in _people) {
        _person(age: age, bmi: bmi);
        final c = fit.course!..learned.addAll(['wall-push-up', 'vertical-row', 'assisted-squat', 'glute-bridge', 'knee-plank']);
        CourseMove lead(int count, CourseSlot slot) {
          final now = (fit..course!.count = count)._list().where((m) => m.slot == slot && !kCourseBalance.contains(m.ex.id));
          return slot == CourseSlot.core ? now.last : now.first;
        }

        for (var step = 2; step <= 20; step++) {
          _at(step);
          final most = step == 6 || step == 14 ? 160 : 40;
          for (final slot in CourseSlot.values) {
            final base = main(slot), begins = const {CourseKind.longer, CourseKind.shorter}.contains(c.now.kind);
            c.learned.add(base.id);
            for (var k = 0; k < most; k++) {
              final m = lead(k, slot), why = '$age, BMI $bmi, step $step, workout $k: ${m.ex.name}';
              if (step < 5 || (k + slot.index).isEven || c.now.fresh == slot) {
                expect(m.ex.id, base.id, reason: why);
                continue;
              }
              if (m.ex.id == base.id) continue;
              seen.add(m.ex.id);
              expect(_own(m.ex), inInclusiveRange(_own(base) * 0.55, _own(base) * 1.1), reason: why);
              expect((m.ex.primary, fit.isTimed(m.ex.id)), (base.primary, false), reason: why);
              if (!c.learned.contains(m.ex.id)) {
                expect(begins, isTrue, reason: '$why, no day for a first time');
                expect(m.seconds, lessThanOrEqualTo((8 * fit.paceOf(m.ex.id)).ceil()), reason: '$why is new');
              }
              if (slot == CourseSlot.pull || slot == CourseSlot.core || kCourseTwins[base.id] == m.ex.id) continue;
              expect(kCompound, contains(moveFamily(m.ex.name)), reason: why);
            }
          }
        }
        _at(6);
        final legs = {for (var k = 0; k < 40; k += 2) lead(k, CourseSlot.legs).ex.id};
        expect(legs, {'assisted-squat'}, reason: 'the main move has its own days');
        expect({for (var k = 0; k < 40; k++) lead(k, CourseSlot.hips).ex.id}, hasLength(greaterThan(1)), reason: '$age');
        expect({for (var k = 0; k < 40; k++) lead(k, CourseSlot.core).ex.id}, hasLength(greaterThan(1)), reason: '$age');
      }
      expect(seen, containsAll(kCourseTwins.values));
    });

    test('QA-382b a swap of the main move ends the turns, and a turn counts for the step', () {
      _person(step: 6);
      fit.course!
        ..learned.addAll(['glute-bridge', 'knee-plank'])
        ..count = 0;
      final core = _today().last;
      final other = (fit..course!.count = 1)._list().last;
      expect(core.ex.id, 'knee-plank');
      expect(other.ex.id, isNot('knee-plank'));
      fit.startCourse();
      expect(fit.session!.exercises.last.id, other.ex.id);
      for (final e in fit.session!.exercises) {
        for (final st in e.sets) {
          st.done = true;
        }
      }
      fit.finishSession();
      fit.courseAnswer(0);
      expect(fit.course!.good + (fit.course!.step - 6), 1);
      _at(6);
      fit.course!
        ..liked['knee-plank'] = 'lying-knee-raise'
        ..likedAt['knee-plank'] = 6;
      for (var k = 0; k < 4; k++) {
        fit.course!.count = k;
        expect(_today().last.ex.id, 'lying-knee-raise');
      }
    });

    test('QA-383 the small extra of the first part may take light dumbbells, not for whom it must be calm', () {
      Set<String> lifted(int step, {int age = 30, double bmi = 23, Set<String> items = const {'mat', 'chair', 'dumb'}, String spot = 'home'}) {
        _person(age: age, bmi: bmi, spot: spot, items: items, step: step);
        final out = <String>{};
        for (var k = 0; k < 14; k++) {
          fit.course!.count = k;
          final mains = {for (final m in fit.courseStepMoves(step)) m.ex.id};
          final small = [for (final m in _today()) if (fit.takesWeight(m.ex.id) && !mains.contains(m.ex.id)) m];
          expect(small.length, lessThanOrEqualTo(1));
          for (final m in small) {
            expect(kOverheadLifts, isNot(contains(m.ex.id)));
            expect(fit.courseExercise(m).sets.first.reps, lessThanOrEqualTo(8));
            out.add(m.ex.id);
          }
        }
        return out;
      }

      expect(lifted(10), isEmpty);
      expect(lifted(15), isNotEmpty);
      expect(lifted(15, age: 68), isEmpty);
      expect(lifted(15, items: {'mat', 'chair'}), isEmpty);
      for (final id in lifted(15, spot: 'gym', items: gym)) {
        expect(fit.exerciseById(id)!.equipment, anyOf('Dumbbell', 'Kettlebell'));
      }
    });

    test('QA-384 every swap that is offered is what comes, also the swap of a swap', () {
      for (final (age, bmi) in [(30, 23.0), (68, 24.0), (28, 42.0)]) {
        for (final (spot, items) in [('gym', gym), ('home', _things), ('outdoors', <String>{})]) {
          for (final step in [1, 2, 3, 6, 9, 30, 47, 90]) {
            _person(age: age, bmi: bmi, spot: spot, items: items, step: step);
            fit.course!.learned.addAll(kCourseTwins.keys);
            for (var i = 0; i < _today().length; i++) {
              fit.course!.liked.clear();
              fit.course!.likedAt.clear();
              final m = fit.courseMoves()[i];
              for (final e in fit.courseSwaps(m.ex)) {
                fit.course!.liked.clear();
                fit.course!.likedAt.clear();
                fit.swapCourse(m, e.id);
                final now = fit.courseMoves().where((x) => x.base == m.base).firstOrNull;
                expect(now?.ex.id, e.id, reason: '$age $spot $step ${m.ex.name} to ${e.name}');
                for (final next in fit.courseSwaps(e)) {
                  final (was, at) = ({...fit.course!.liked}, {...fit.course!.likedAt});
                  fit.swapCourse(now!, next.id);
                  expect(fit.courseMoves().map((x) => x.ex.id), contains(next.id),
                      reason: '$age $spot $step ${m.ex.name} to ${e.name} to ${next.name}');
                  fit.course!.liked..clear()..addAll(was);
                  fit.course!.likedAt..clear()..addAll(at);
                }
              }
            }
          }
        }
      }
    });

    test('QA-385 the easy and near swaps come first, then machines, then free weights', () {
      _person(spot: 'gym', items: gym);
      final wall = fit.courseSwaps(fit.exerciseById('wall-push-up')!);
      expect([for (final e in wall.take(2)) e.id], ['knee-push-up', 'WbNq5Xu'], reason: 'then the chest press machine');
      expect(wall.map((e) => e.id), isNot(contains('PAgTVaK')), reason: 'a dip comes last');
      int rank(Exercise e) => switch (e.equipment) { 'Machine' || 'Cable' => 1, 'Dumbbell' || 'Barbell' || 'Kettlebell' => 2, _ => 0 };
      final ranks = [for (final e in wall) rank(e)];
      expect(ranks, [...ranks]..sort());
      for (final (age, bmi) in [(68, 24.0), (45, 24.0), (28, 42.0)]) {
        for (final spot in ['home', 'gym']) {
          _person(age: age, bmi: bmi, spot: spot, items: spot == 'gym' ? gym : _home);
          expect(offers('wall-push-up'), isNot(contains('knee-push-up')), reason: '$age, $bmi');
          if (age != 45) expect(offers('wall-push-up'), isNot(contains('PAgTVaK')), reason: 'a dip is a dip');
        }
      }
    });

    test('QA-386 a squat is not swapped for a lying thigh raise, a row not for a push-up hold', () {
      for (final (spot, items) in [('gym', gym), ('home', _things), ('home', _home), ('outdoors', <String>{})]) {
        for (final step in [1, 9, 13, 25, 45]) {
          _person(spot: spot, items: items, step: step);
          final all = {for (final m in fit.courseStepMoves(step)) if (m.slot != CourseSlot.core) ...offers(m.ex.id)};
          expect(all.intersection({'side-lying-inner-thigh-raise', 'scapular-push-up'}), isEmpty, reason: '$spot $step');
        }
      }
      _person();
      expect(offers('assisted-squat'), contains('chair-squat'));
    });

    test('QA-387 assisted machines help with about half the body weight, at least 40 kg', () {
      double help(double bmi) {
        _person(bmi: bmi, spot: 'gym', items: gym, step: 24);
        final e = fit.exerciseById('7OeHptV')!;
        final m = CourseMove(e, e.id, CourseSlot.pull, sets: 2, seconds: 30, rest: 75);
        return fit.courseExercise(m).sets.first.weight;
      }

      expect(help(20), closeTo(40, 3));
      expect(help(29), closeTo(44, 4));
      expect(help(40), closeTo(61, 4));
    });

    test('QA-388 a wish never beats the easier move after two workouts that went badly', () {
      _person(step: 50);
      final push = _today().firstWhere((m) => m.slot == CourseSlot.push);
      expect(push.ex.id, 'decline-push-up');
      expect(offers(push.ex.id), contains('spiderman-push-up'));
      fit.swapCourse(push, 'spiderman-push-up');
      fit.course!.down[CourseSlot.push] = (fit.course!.count + 8, 2);
      expect(_today().firstWhere((m) => m.slot == CourseSlot.push).ex.id, 'I4hDWkc');
      expect(offers('I4hDWkc').map((id) => _own(fit.exerciseById(id)!)), everyElement(lessThanOrEqualTo(6.4)));
      fit.course!.down.clear();
      expect(_today().firstWhere((m) => m.slot == CourseSlot.push).ex.id, 'spiderman-push-up', reason: 'tried again');
    });

    test('QA-388b a wish that came along from an easier rung goes down too when it goes badly', () {
      _person(items: {..._things, 'bench'}, step: 3);
      fit.swapCourse(_today().first, 'SpYC0Kp');
      _at(30);
      expect(_today().first.ex.id, 'SpYC0Kp');
      for (var k = 0; k < 2; k++) {
        fit.startCourse();
        for (final e in fit.session!.exercises) {
          for (final st in e.sets) {
            if (e.id == 'SpYC0Kp') st.reps = 2;
            st.done = true;
          }
        }
        fit.finishSession();
        fit.courseAnswer(0);
        fit.sessions.clear();
        fit.notifyListeners();
      }
      expect(fit.course!.down[CourseSlot.push]?.$2, 1);
      expect(main(CourseSlot.push).id, 'incline-push-up');
    });

    test('QA-388c a row that went badly twice makes room for an easier one, not for itself', () {
      for (final (things, id) in [(_home, 'towel-row'), ({..._home, 'dumb'}, 'one-arm-dumbbell-row')]) {
        for (final step in [9, 30, 50]) {
          _person(items: things, step: step);
          expect(main(CourseSlot.pull).id, id);
          for (var k = 0; k < 2; k++) {
            fit.course!.count = 3;
            fit.startCourse();
            for (final e in fit.session!.exercises) {
              for (final st in e.sets) {
                if (e.id == id) st.reps = 1;
                st.done = true;
              }
            }
            fit.finishSession();
            fit.courseAnswer(0);
            fit.sessions.clear();
            fit.notifyListeners();
          }
          expect(fit.course!.down.keys, contains(CourseSlot.pull));
          final easier = step == 9 || id == 'towel-row' ? 'vertical-row' : 'towel-row';
          expect(main(CourseSlot.pull).id, easier, reason: '$id at step $step');
          fit.course!.count += 9;
          expect(main(CourseSlot.pull).id, id, reason: 'then it is tried again');
        }
      }
    });

    test('QA-384b a swap inside the workout is there again next time', () {
      for (final (spot, items) in [('gym', gym), ('home', _things)]) {
        for (final step in [1, 9, 30, 90]) {
          _person(spot: spot, items: items, step: step);
          fit.startCourse();
          final s = fit.session!, at = s.exercises.indexWhere((e) => e.sets.first.counts);
          s.currentIndex = at;
          final to = fit.guideSwapTo;
          if (to == null) continue;
          final from = s.exercises[at].id, base = s.course!.bases[from];
          fit.swapSessionExercise(at, to.id);
          for (final e in s.exercises) {
            for (final st in e.sets) {
              st.done = true;
            }
          }
          fit.finishSession();
          fit.courseAnswer(null);
          fit.course!.count--;
          final next = fit.courseMoves(tired: const {});
          if (fit.course!.step == step) {
            expect(next.where((m) => m.base == base).map((m) => m.ex.id), [to.id], reason: '$spot $step: $from to ${to.name}');
          }
        }
      }
    });

    test('QA-389 an old course does not bring back a swap of long ago, and keeps what is done now', () {
      _person(items: {..._things, 'bench'}, step: 30);
      final fresh = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      Map<String, dynamic> old(Map<String, String> liked) {
        final all = jsonDecode(jsonEncode(fresh)) as Map<String, dynamic>;
        (all['course'] as Map)
          ..['liked'] = liked
          ..remove('likedAt');
        return all;
      }

      fit.loadFromStore(old({'wall-push-up': 'SpYC0Kp'}));
      expect(main(CourseSlot.push).id, 'I4hDWkc');
      fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);
      expect(main(CourseSlot.push).id, 'I4hDWkc', reason: 'also after it was saved again');
      fit.loadFromStore(old({'I4hDWkc': 'SpYC0Kp'}));
      expect(main(CourseSlot.push).id, 'SpYC0Kp', reason: 'for its own move it counts');

      fit.loadFromStore(old({'incline-push-up': 'negative-push-up'}));
      _at(10);
      expect(main(CourseSlot.push).id, 'incline-push-up', reason: 'too hard and never done');
      for (final ago in [6, 3]) {
        fit.sessions.add(lived(ago, 'negative-push-up', 8, step: 9));
      }
      fit.sessions.sort((a, b) => a.date.compareTo(b.date));
      fit.notifyListeners();
      expect(main(CourseSlot.push).id, 'negative-push-up', reason: 'done well three days ago');
      fit.course!.short['negative-push-up'] = (DateTime.now(), 1);
      fit.notifyListeners();
      expect(main(CourseSlot.push).id, 'incline-push-up', reason: 'not after it went badly');
    });

    test('QA-459 a row that was chosen instead of rows under a table stays after the update', () {
      Exercise after(Map<String, String> liked, Set<String> items, int step) {
        _person(items: {'mat', 'chair', ...items}, step: step);
        final all = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
        (all['course'] as Map)
          ..['liked'] = liked
          ..remove('likedAt')
          ..remove('row');
        fit.loadFromStore(all);
        final now = fit.courseMoveOf(fit.course!.now, CourseSlot.pull)!;
        fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);
        expect(fit.courseMoveOf(fit.course!.now, CourseSlot.pull)!.id, now.id, reason: 'opened again');
        return now;
      }

      for (final (item, row, step) in [('dumb', 'BJ0Hz5L', 36), ('kettle', 'kettlebell-single-arm-row', 48)]) {
        expect(after(const {}, {item}, step).id, isNot(row));
        expect(after({'mExgrF9': row}, {item}, step).id, row, reason: '$item, no heavy table');
        expect(after({'wall-push-up': 'SpYC0Kp'}, {item}, step).id, after(const {}, {item}, step).id);
      }
      final table = after(const {}, {'dumb', 'bigtable'}, 36).id;
      expect(after({'incline-row': 'BJ0Hz5L'}, {'dumb', 'bigtable'}, 36).id, table,
          reason: 'a swap of long ago whose own move can still be done stays away');
    });

    test('QA-454 a course workout saved as an own one comes without the warm-up', () {
      _person(step: 45);
      fit.startCourse();
      for (final e in fit.session!.exercises) {
        for (final st in e.sets) {
          st.done = true;
        }
      }
      fit
        ..finishSession()
        ..courseAnswer(0);
      final done = fit.sessions.single;
      final warm = [for (final e in done.exercises) if (e.workingSets.isEmpty) e.id];
      expect(warm, isNotEmpty);
      final id = fit.routineFromLogged(done, 'Mine'), r = fit.routines.firstWhere((r) => r.id == id);
      final work = [for (final e in done.exercises) if (e.workingSets.isNotEmpty) e];
      expect(r.exerciseIds, [for (final e in work) e.id]);
      expect([for (final slot in r.exerciseIds) fit.plannedSets(r, slot).length], [for (final e in work) e.sets.length]);
    });

    test('QA-454b the same when it is saved on the last page', () {
      _person(step: 45);
      fit.startCourse();
      final work = [for (final e in fit.session!.exercises) if (e.sets.any((st) => st.counts)) e.id];
      expect(work.length, lessThan(fit.session!.exercises.length));
      for (final e in fit.session!.exercises) {
        for (final st in e.sets) {
          st.done = true;
        }
      }
      fit.finishSession();
      final id = fit.saveSessionAsRoutine('Mine');
      expect(fit.routines.firstWhere((r) => r.id == id).exerciseIds, work);
      expect(fit.sessionEditedRoutine, isFalse);
    });

    test('QA-390 a warm-up teaches nothing and is never skipped for good', () {
      _person(step: 24);
      fit.startCourse();
      final warm = [for (final e in fit.session!.exercises) if (e.sets.every((st) => !st.counts)) e];
      expect(warm.length, greaterThan(1));
      for (final e in fit.session!.exercises) {
        for (final st in e.sets) {
          st.counts || e != warm.first ? st.done = true : st.passed = true;
        }
      }
      fit.finishSession();
      fit.courseAnswer(0);
      expect(fit.course!.learned.intersection({for (final e in warm) e.id}), isEmpty);
      expect(fit.course!.skips, isEmpty);
      expect(fit.course!.learned, isNotEmpty);
    });

    test('QA-391 no second or small move with fewer than 5 reps', () {
      for (final (spot, items) in [('home', _home), ('home', _things), ('outdoors', <String>{})]) {
        for (final skill in [0.7, 0.85, 1.0]) {
          for (var step = 21; step <= 100; step += 3) {
            _person(spot: spot, items: items, step: step);
            fit.course!.skill.addAll({for (final m in fit.allExercises) m.id: skill});
            final mains = {for (final m in fit.courseStepMoves(step)) m.ex.id};
            for (var k = 0; k < 4; k++) {
              fit.course!.count = k;
              for (final m in _today()) {
                if (mains.contains(m.ex.id) || fit.isTimed(m.ex.id)) continue;
                expect(fit.repsIn(m.ex.id, m.seconds), greaterThanOrEqualTo(5), reason: '$spot $step $skill ${m.ex.name}');
              }
            }
          }
        }
      }
    });

    test('QA-392 from 65 leg moves say to hold on, and none fills both hands', () {
      for (final id in ['9E25EOx', 'bodyweight-step-up', 'bodyweight-reverse-lunge', 'bodyweight-forward-lunge', 'W31mMjd']) {
        expect(shortSteps(fit.exerciseById(id)!).first, contains('you can hold'), reason: id);
      }
      final full = {
        'reverse-lunge', 'kettlebell-reverse-lunge', 'qx4fgX7', 'RRWFUcw', 'dumbbell-lateral-lunge', 'ecl28tP',
        'barbell-lunge', 'barbell-reverse-lunge', 'gGNQmVt', 'GWoKnIm', 'kettlebell-lunge-pass-through',
      };
      for (final (spot, items) in [('gym', gym), ('home', kItems.toSet())]) {
        for (var step = 21; step <= 200; step += 7) {
          _person(age: 68, spot: spot, items: items, step: step);
          for (var k = 0; k < 4; k++) {
            fit.course!.count = k;
            for (final m in _today()) {
              expect(full, isNot(contains(m.ex.id)), reason: 'step $step');
              expect(offers(m.ex.id).intersection(full), isEmpty);
            }
          }
        }
      }
    });
  });
}

FitState _later(int step, int count) {
  fit.course!
    ..step = step
    ..count = count;
  return fit;
}

extension on FitState {
  List<CourseMove> _list() => courseMoves(tired: const {});
}


const kKeepsMoving = {'hip-switch', 'lying-knee-rolls', 'shoulder-rolls', 'heel-to-toe-walk'};
