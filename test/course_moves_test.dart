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
      expect(Course.fromJson(old)!.likedAt, {'lBDjFxJ': 67}, reason: 'an old course keeps its swap for a part');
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
}

const kKeepsMoving = {'hip-switch', 'lying-knee-rolls', 'shoulder-rolls', 'heel-to-toe-walk'};
