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
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/state/fit_state.dart';

const _places = {
  'home, nothing': ('home', <String>{}),
  'home, bands and bar': ('home', {'mat', 'chair', 'band', 'bar'}),
  'dumbbells': ('home', {'mat', 'chair', 'dumb'}),
  'kettlebell': ('home', {'mat', 'chair', 'kettle'}),
  'gym': ('gym', null),
  'outdoors': ('outdoors', <String>{}),
};

const _big = [CourseSlot.push, CourseSlot.pull, CourseSlot.legs, CourseSlot.hips];

void _person(String place, {int age = 30, double bmi = 23, int level = 1, int minutes = 1200, String units = 'kg'}) {
  final (spot, items) = _places[place]!;
  fit
    ..resetAllData()
    ..units = units
    ..setLevel(level);
  fit.profile
    ..birthday = null
    ..heightCm = 175
    ..weightKg = bmi * 1.75 * 1.75
    ..age = age;
  fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 0, to: minutes)]]));
  fit.toggleSpot(spot);
  fit.gear[spot] = {...(items ?? kSpotStart[spot]!)};
  fit.finishSetup();
}

void _at(int step, int count) {
  final c = fit.course!
    ..step = step
    ..best = step
    ..count = count
    ..good = 0;
  c.nameStep();
  c.learned.addAll([for (final slot in CourseSlot.values) _main(slot).id]);
  fit.notifyListeners();
}

Exercise _main(CourseSlot slot) => fit.courseMoveOf(fit.course!.now, slot)!;

List<CourseSlot> get _slots => switch (fit.courseSplit) {
      CourseSplit.whole => CourseSlot.values,
      CourseSplit.upper => const [CourseSlot.push, CourseSlot.pull, CourseSlot.core],
      CourseSplit.lower => const [CourseSlot.legs, CourseSlot.hips, CourseSlot.core],
    };

List<CourseMove> _list() =>
    [for (final m in fit.courseMoves(tired: const {})) if (!kCourseBalance.contains(m.base)) m];

CourseMove _lead(CourseSlot slot, [List<CourseMove>? list]) {
  final all = (list ?? _list()).where((m) => m.slot == slot);
  return slot == CourseSlot.core ? all.last : all.first;
}

List<String> _train({int? answer = 0, Map<String, int> reps = const {}}) {
  fit.startCourse();
  final work = [for (final e in fit.session!.exercises) if (e.sets.any((st) => st.counts)) e];
  for (final e in work) {
    for (final st in e.sets) {
      if (reps[e.id] case final n?) st.sec == null ? st.reps = n : st.sec = n;
      st.done = true;
    }
  }
  fit
    ..finishSession()
    ..courseAnswer(answer);
  return [for (final e in work) e.id];
}

void _back(int days) {
  DateTime ago(DateTime d) => DateTime(d.year, d.month, d.day - days, d.hour, d.minute, d.second);
  for (final s in fit.sessions) {
    s.date = ago(s.date);
  }
  final c = fit.course!;
  for (final MapEntry(key: id, value: (at, times)) in [...c.short.entries]) {
    c.short[id] = (ago(at), times);
  }
  c
    ..due = todayDate()
    ..exact = ago(c.exact!)
    ..up = c.up == null ? null : ago(c.up!);
  fit.notifyListeners();
}

typedef _Day = ({int step, int part, CourseSplit split, List<CourseMove> moves, Map<String, (double, int)> kg});

List<_Day> _live(String place, int workouts) {
  _person(place);
  final out = <_Day>[];
  for (var i = 0; i < workouts; i++) {
    final c = fit.course!, moves = fit.courseToday();
    final kg = {
      for (final m in moves)
        if (fit.courseExercise(m).sets.first case final st when st.weight > 0) m.ex.id: (st.weight, st.weakReps),
    };
    out.add((step: c.step, part: c.now.part, split: fit.courseSplit, moves: moves, kg: kg));
    _train(answer: i % 9 == 8 ? 1 : 0);
    _back(fit.courseSplit == CourseSplit.whole ? 2 : 1 + i % 2);
  }
  return out;
}

bool _alike(Exercise a, Exercise b) {
  final family = moveFamily(a.name);
  const free = {'Dumbbell', 'Kettlebell', 'Barbell'}, fixed = {'Machine', 'Cable'};
  final same = [free, fixed].any((k) => k.contains(a.equipment) && k.contains(b.equipment)) || a.equipment == b.equipment;
  return family.isNotEmpty && family == moveFamily(b.name) && a.primary == b.primary && same;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('QA-480 every strength exercise has a place in the course or a reason to stay out', () {
    final placed = {for (final ids in [...fit.coursePools.values, ...fit.courseHeavy.values]) ...ids};
    final named = {...kNeedsHelper, ...kSameMove, ...kOddMoves, ...kSkillMoves, ...kJumps};
    for (final e in kExercises) {
      if (const {'cardio', 'stretch', 'sport'}.contains(fit.kindOf(e))) continue;
      expect(placed.contains(e.id) != named.contains(e.id), isTrue, reason: '${e.name} (${e.id})');
    }
    for (final id in placed) {
      final e = fit.exerciseById(id)!;
      expect(e.art, isNotEmpty, reason: e.name);
      expect(shortSteps(e), hasLength(3), reason: e.name);
      expect(ownHardness(id) != null || fit.takesWeight(id), isTrue, reason: e.name);
      expect(kExerciseModes[id], isNot('cardio'), reason: e.name);
    }
    for (final id in {...named, ...kOnlyWithoutWeights, ...kBendsBack, ...kNeverMain}) {
      expect(fit.exerciseById(id), isNotNull, reason: id);
    }
    for (final id in fit.coursePools[CourseSlot.core]!) {
      expect(fit.exerciseById(id)!.primary, anyOf('abdomen', 'obliques'), reason: 'a new muscle needs its own place');
    }
    _person('gym');
    fit.repsOnly.addAll(['wQ2c4XD', '25GPyDY']);
    fit.notifyListeners();
    _at(60, 1);
    expect(_list(), isNotEmpty, reason: 'a lift that the person counts without weight');
  });

  test('QA-481 nothing comes that is not for this age, this weight or a person alone', () {
    final odd = kOddMoves.difference(kCourseBalance.toSet());
    for (final place in _places.keys) {
      for (final age in [14, 30, 45, 68]) {
        for (final bmi in [16.0, 24.0, 32.0, 42.0]) {
          _person(place, age: age, bmi: bmi, level: age % 3);
          final old = age >= 65, thin = bmi < (age < 18 ? 15 : 18.5);
          for (var n = 3; n <= 1000; n += n < 120 ? 7 : 61) {
            for (var k = 0; k < 4; k++) {
              _at(n, n * 3 + k);
              for (final m in fit.courseMoves(tired: const {})) {
                final id = m.ex.id, why = '$place, $age years, BMI $bmi, step $n: ${m.ex.name}';
                expect({...kNeedsHelper, ...kJumps, ...odd}, isNot(contains(id)), reason: why);
                expect(m.sets, lessThanOrEqualTo(age < 18 || old ? 3 : 5), reason: why);
                if (kSkillMoves.contains(id)) fail(why);
                if (old || age < 16) expect(m.ex.equipment, isNot('Barbell'), reason: why);
                if (old) expect({...kBendsBack, ...kUnsteady}, isNot(contains(id)), reason: why);
                if (old || bmi >= 30) expect({...kHeadLow, ...kDips}, isNot(contains(id)), reason: why);
                if (n <= 40) expect({...kOverheadLifts, ...fit.courseHeavy.values.expand((x) => x)}, isNot(contains(id)), reason: why);
                if (n <= 40 && fit.takesWeight(id)) expect(m.ex.difficulty, isNot('Advanced'), reason: why);
                if (thin && age >= 40) expect(kBendsBack, isNot(contains(id)), reason: why);
              }
            }
          }
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('QA-482 a workout done in full counts on every day, also with a move that was begun before', () {
    for (final place in _places.keys) {
      _person(place);
      var turns = 0, begun = 0;
      for (final step in [6, 14, 33, 58, 90, 124]) {
        for (var k = 0; k < 4; k++) {
          fit.sessions.clear();
          _at(step, k);
          turns += _slots.where((slot) => _lead(slot).base != _main(slot).id).length;
          _train();
          expect((fit.course!.step - step) * 9 + fit.course!.good, greaterThan(0), reason: '$place, step $step, day $k');
          _at(step, k);
          final others = [
            for (final slot in _slots)
              if (fit.coursePools[slot] case final ids?) ...ids.where((id) => fit.takesWeight(id)).take(12),
          ];
          for (final id in others) {
            fit.sessions.clear();
            _at(step, k);
            final e = fit.exerciseById(id)!, slot = fit.courseSlotOf(e);
            fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(days: 10)), 900, [
              LoggedExercise(id, e.name, e.primary, [LoggedSet(8, 10), LoggedSet(8, 10)]),
            ]));
            fit.notifyListeners();
            if (_lead(slot).ex.id != id || _main(slot).id == id) continue;
            begun++;
            _train();
            expect((fit.course!.step - step) * 9 + fit.course!.good, greaterThan(0), reason: '$place $step $k ${e.name}');
          }
        }
      }
      expect(turns, greaterThan(20), reason: place);
      if (place == 'gym') expect(begun, greaterThan(10));
    }
  });

  test('QA-483 only the main move itself takes its place a step down', () {
    for (final place in ['gym', 'dumbbells', 'home, bands and bar']) {
      for (final step in [34, 70, 105, 130]) {
        for (final slot in _big) {
          for (final what in ['main', 'turn', 'second']) {
            _person(place);
            String? id;
            for (var k = 0; k < 8 && id == null; k++) {
              _at(step, k);
              if (!_slots.contains(slot)) continue;
              final list = _list().where((m) => m.slot == slot).toList();
              id = switch (what) {
                'main' => list.first.base == _main(slot).id ? list.first.ex.id : null,
                'turn' => list.first.base != _main(slot).id ? list.first.ex.id : null,
                _ => list.length > 1 && fit.takesWeight(list[1].ex.id) ? list[1].ex.id : null,
              };
            }
            if (id == null) continue;
            final count = fit.course!.count;
            for (var i = 0; i < 2; i++) {
              fit.sessions.clear();
              fit.course!.count = count;
              fit.notifyListeners();
              _train(reps: {id: 1});
            }
            expect(fit.course!.down.keys, what == 'main' ? [slot] : isEmpty, reason: '$place, step $step, $what: $id');
          }
        }
      }
    }
  });

  test('QA-484 Home names the day and shows a move of it, whichever move has its turn', () {
    for (final place in _places.keys) {
      _person(place);
      for (final step in [6, 25, 47, 63, 90, 131]) {
        for (var k = 0; k < 6; k++) {
          _at(step, k);
          fit.course!
            ..saidOn = null
            ..wait = null
            ..due = todayDate();
          final name = [t.fullBody, t.upperBody, t.lowerBody][fit.courseSplit.index];
          expect(fit.courseTitle(fit.coursePlan()), name, reason: '$place, step $step, day $k');
          final ids = [for (final m in _list()) m.ex.id];
          fit.courseWait(CourseWait.busy);
          expect((fit.today.kind, ids.contains(fit.today.exercise?.id)), (TodayKind.wait, true), reason: '$place $step $k');
        }
      }
    }
  });

  group('a course that is lived', () {
    test('QA-485 no two days of a kind in a row are the same', () {
      for (final place in ['home, nothing', 'home, bands and bar']) {
        final last = <CourseSplit, Set<String>>{};
        final seen = <String>{};
        for (final day in _live(place, 200)) {
          final now = {for (final m in day.moves) m.ex.id};
          seen.addAll(now);
          if (day.step > 20) expect(now, isNot(last[day.split]), reason: '$place, step ${day.step}');
          last[day.split] = now;
        }
        expect(seen.length, greaterThan(60), reason: place);
      }
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('QA-487 a lift stays long enough to get heavier, and comes back with its weight', () {
      final days = _live('gym', 330), uses = <String, List<int>>{};
      final last = <CourseSplit, Set<String>>{};
      for (final (i, day) in days.indexed) {
        final now = {for (final m in day.moves) m.ex.id};
        if (day.step > 20) expect(now, isNot(last[day.split]), reason: 'step ${day.step}');
        last[day.split] = now;
        for (final m in day.moves.where((m) => _big.contains(m.slot) && fit.coursePools[m.slot]!.contains(m.base))) {
          if (day.kg.containsKey(m.ex.id) && !fit.isAssisted(m.ex.id)) (uses[m.ex.id] ??= []).add(i);
        }
      }
      var blocks = 0, short = 0, long = 0, grown = 0;
      for (final MapEntry(key: id, value: at) in uses.entries) {
        var from = 0;
        for (var i = 1; i <= at.length; i++) {
          final before = days[at[i - 1]].kg[id]!;
          if (i < at.length) {
            final (kg, _) = days[at[i]].kg[id]!;
            expect(kg, greaterThanOrEqualTo(before.$1 - 0.01), reason: '${fit.exerciseById(id)!.name}, workout ${at[i]}');
            if (at[i] - at[i - 1] <= 8) continue;
          }
          if (at[i - 1] < days.length - 9) {
            blocks++;
            if (i - from < 8) short++;
            if (i - from >= 8) {
              long++;
              if (before.$1 > days[at[from]].kg[id]!.$1 + 0.01) grown++;
            }
          }
          from = i;
        }
      }
      expect(blocks, greaterThan(20));
      expect(short / blocks, lessThanOrEqualTo(0.1), reason: '$short of $blocks');
      expect(grown / long, greaterThan(0.9), reason: '$grown of $long');
    }, timeout: const Timeout(Duration(minutes: 3)));
  });

  test('QA-486 no two nearly equal moves in one workout with weights', () {
    for (final place in ['gym', 'dumbbells']) {
      _person(place);
      for (var n = 41; n <= 700; n += n < 200 ? 2 : 9) {
        for (var k = 0; k < 4; k++) {
          _at(n, n * 4 + k);
          final all = [for (final m in _list()) m.ex];
          for (final (i, a) in all.indexed) {
            for (final b in all.skip(i + 1)) {
              expect(_alike(a, b), isFalse, reason: '$place, step $n: ${a.name} and ${b.name}');
            }
          }
        }
      }
    }
  });

  test('QA-489 no small, odd or helped move is a main move', () {
    for (final place in _places.keys) {
      _person(place);
      for (var n = 5; n <= 600; n += n < 130 ? 3 : 17) {
        for (var k = 0; k < 6; k++) {
          _at(n, n * 7 + k);
          final list = _list();
          if (place == 'gym') {
            for (final m in list) {
              expect(kOnlyWithoutWeights, isNot(contains(m.ex.id)), reason: 'step $n: ${m.ex.name} in a gym');
            }
          }
          for (final slot in _slots) {
            final e = _lead(slot, list).ex, family = moveFamily(e.name), why = '$place, step $n: ${e.name}';
            expect(fit.courseSlotOf(e), slot, reason: why);
            expect(kNeverMain, isNot(contains(e.id)), reason: why);
            expect((fit.isAssisted(e.id), family == 'side bend'), (false, false), reason: why);
            if (n <= 20) expect(const {'clamshell', 'standing-leg-kickback', 'fire-hydrant'}, isNot(contains(e.id)), reason: why);
          }
        }
      }
    }
  });

  test('QA-490 what is left out, swapped or put away does not come back as a turn', () {
    _person('gym');
    for (final step in [34, 70, 130]) {
      for (final slot in _big) {
        final from = slot.index < 2 ? 0 : 1;
        int count(int day) => step < 60 ? day : day * 2 + from;
        List<CourseMove> mine() => _list().where((m) => m.slot == slot).toList();
        for (final at in [0, 1, 2]) {
          fit
            ..archived.clear()
            ..course!.skips.clear();
          _at(step, count((slot.index + 1) % 2));
          final ids = [for (final m in mine()) m.ex.id];
          if (at >= ids.length) continue;
          fit.toggleArchived(ids[at]);
          expect([for (final m in _list()) m.ex.id], isNot(contains(ids[at])), reason: 'step $step, ${ids[at]} at $at');
          fit.toggleArchived(ids[at]);
        }
        final turn = mine().first;
        expect(turn.base, isNot(_main(slot).id));
        fit.course!.skips[turn.base] = 2;
        fit.notifyListeners();
        expect(mine().first.ex.id, isNot(turn.ex.id));
        fit.course!.skips.clear();
        final other = fit.courseSwaps(_main(slot)).first, base = _main(slot).id;
        fit.course!
          ..liked[base] = other.id
          ..likedAt[base] = step;
        fit.notifyListeners();
        for (var day = 0; day < 4; day++) {
          _at(step, count(day));
          expect(mine().first.ex.id, other.id, reason: 'step $step, day $day');
        }
        fit.course!
          ..liked.clear()
          ..likedAt.clear();
      }
    }
  });

  test('QA-491 a running course goes on after the update at the same step, with nothing suddenly harder', () {
    const later = ['parts', 'names', 'waited', 'row', 'down', 'short', 'felt', 'soft', 'exact', 'brisk', 'owned'];
    for (final version in ['1.1.2', '1.1.3']) {
      for (final place in _places.keys) {
        for (final step in [6, 30, 63, 124]) {
          for (var k = 0; k < 4; k++) {
            _person(place);
            _at(step, 40 + k);
            final c = fit.course!..good = 1;
            for (var i = 8; i > 0; i--) {
              fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: i * 2 + 1)), 1800, [
                for (final m in fit.courseStepMoves(step))
                  LoggedExercise(m.ex.id, m.ex.name, m.ex.primary, [for (final st in fit.courseExercise(m).sets) st.logged]),
              ])
                ..course = step
                ..felt = 0);
            }
            final json = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
            if (version == '1.1.2') later.forEach((json['course'] as Map).remove);
            fit
              ..resetAllData()
              ..loadFromStore(json);
            final now = fit.course!, why = '$version, $place, step $step, day $k';
            expect((now.step, now.good, now.count), (step, 1, 40 + k), reason: why);
            expect(now.learned, c.learned, reason: why);
            for (final m in fit.courseMoves(tired: const {})) {
              final slot = m.slot, main = fit.courseStepMoves(step).firstWhere((x) => x.slot == slot).ex;
              final rung = kCourseLadder[slot]![(step ~/ 20 + 1).clamp(0, 4)].map((id) => ownHardness(id) ?? 0);
              final top = [ownHardness(main.id) ?? 0, ...rung].reduce((a, b) => a > b ? a : b);
              expect(ownHardness(m.ex.id) ?? 0, lessThanOrEqualTo(top * 1.1), reason: '$why: ${m.ex.name}');
              if (now.learned.contains(m.ex.id)) continue;
              final first = fit.courseExercise(m).sets;
              expect(first.length, lessThanOrEqualTo(2), reason: '$why: ${m.ex.name}');
              final many = first.first.sec ?? first.first.weakReps;
              expect(many, lessThanOrEqualTo(first.first.sec == null ? 8 : 20), reason: '$why: ${m.ex.name}');
            }
            now.learned.clear();
            fit
              ..notifyListeners()
              ..startCourse();
            for (final e in fit.session!.exercises) {
              e.sets.first.done = true;
            }
            now.learned.addAll(c.learned);
            fit.loadFromStore(jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>);
            for (final e in fit.session!.exercises) {
              for (final st in e.sets) {
                st.done = true;
              }
            }
            fit
              ..finishSession()
              ..courseAnswer(0);
            expect((fit.course!.step - step) * 9 + fit.course!.good, greaterThan(1), reason: '$why: the open workout counts');
          }
        }
      }
    }
  });

  group('QA-492 the turns', () {
    void counts(String why) {
      final was = (fit.course!.step, fit.course!.good);
      final ids = _train();
      expect(ids.toSet().length, ids.length, reason: why);
      final c = fit.course!;
      expect(c.step > was.$1 || c.good > was.$2, isTrue, reason: '$why: $ids');
    }

    test('count on short days, after sickness, in a light week and in pounds', () {
      for (final place in _places.keys) {
        for (final step in [6, 34, 70, 124]) {
          for (var k = 0; k < 4; k++) {
            for (final minutes in [5, 10, 20]) {
              _person(place, minutes: minutes);
              _at(step, k);
              counts('$place, step $step, day $k, $minutes min');
            }
            _person(place, units: 'lb');
            _at(step, k);
            fit.course!.back = kBackWorkouts;
            counts('$place, step $step, day $k, after sickness');
            _person(place);
            _at(step, k);
            fit.course!.lightUntil = DateTime.now().add(const Duration(days: 3));
            counts('$place, step $step, day $k, light week');
          }
        }
      }
    });

    test('an own workout with the moves of the day can count for the course', () {
      for (final place in _places.keys) {
        for (final step in [14, 70]) {
          for (var k = 0; k < 4; k++) {
            _person(place);
            _at(step, k);
            final ids = [for (final slot in _slots) _lead(slot).ex.id];
            fit.startPicking();
            ids.forEach(fit.togglePick);
            fit.startSession();
            for (final e in fit.session!.exercises) {
              while (e.sets.length < 2) {
                e.sets.add(SessionSet(8, 0, false));
              }
              for (final st in e.sets) {
                st.done = true;
              }
            }
            fit.finishSession();
            expect(fit.couldCount, isTrue, reason: '$place, step $step, day $k: $ids');
            fit.countForCourse();
            expect((fit.course!.step - step) * 9 + fit.course!.good, greaterThan(0));
            fit.saveAndExit();
          }
        }
      }
    });

    test('follow another place at once', () {
      _person('gym');
      fit.toggleSpot('home');
      fit.gear['home'] = {'mat'};
      for (final step in [34, 70, 124]) {
        for (var k = 0; k < 4; k++) {
          _at(step, 15 + k);
          fit.setCourseSpot('gym');
          expect(_list().any((m) => fit.takesWeight(m.ex.id)), isTrue);
          fit.setCourseSpot('home');
          for (final m in _list()) {
            expect(canDoWith(m.ex, const {'mat'}, 'home'), isTrue, reason: 'step $step, day $k: ${m.ex.name}');
          }
          _at(step, 15 + k);
          fit.sessions.clear();
          counts('step $step, day $k');
        }
      }
    });
  });

  group('what a trainer would not do', () {
    const hips = {'deadlift', 'hinge'}, rack = 'dG5Smob';

    test('QA-517 a rack pull is a hip lift, and no workout has three heavy deadlifts and hinges', () {
      _person('gym');
      final pull = fit.exerciseById(rack)!;
      expect(fit.courseSlotOf(pull), CourseSlot.hips);
      var seen = 0;
      for (var n = 1; n <= 1000; n += n < 400 ? 1 : 5) {
        for (var k = 0; k < 4; k++) {
          _at(n, n * 4 + k);
          final list = _list(), why = 'step $n, day $k: ${[for (final m in list) m.ex.name]}';
          bool bends(CourseMove m) => fit.takesWeight(m.ex.id) && hips.contains(moveFamily(m.ex.name));
          expect(list.where(bends).length, lessThan(3), reason: why);
          expect(list.where((m) => m.slot == CourseSlot.legs).where(bends), isEmpty, reason: why);
          if (list.any((m) => m.ex.id == rack)) seen++;
        }
      }
      expect(seen, greaterThan(0));
      _at(130, 520);
      final swaps = fit.courseSwaps(pull);
      expect(swaps, isNotEmpty);
      expect({for (final e in swaps) e.primary}, {'glutes'});
      expect(fit.courseSwaps(fit.exerciseById('7zdxRTl')!), isNot(contains(pull)));
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('QA-517 another hip move stands in for a rack pull when a muscle of it is tired', () {
      _person('gym');
      final pull = fit.exerciseById(rack)!;
      final helps = [for (final m in muscleShares(pull).keys) if (m != 'quads' && m != 'glutes') m];
      var seen = 0;
      for (var n = 101; n <= 700 && seen < 12; n++) {
        for (var k = 0; k < 4; k++) {
          _at(n, n * 4 + k);
          final was = _list();
          if (was.every((m) => m.ex.id != rack)) continue;
          int legs(List<CourseMove> all) => all.where((m) => m.ex.primary == 'quads' && m.ex.id != rack).length;
          for (final tired in helps) {
            final now = fit.courseMoves(tired: {tired: 2});
            final why = 'step $n, day $k, $tired: ${[for (final m in now) m.ex.name]}';
            expect([for (final m in now) m.ex.id], isNot(contains(rack)), reason: why);
            expect(legs(now), lessThanOrEqualTo(legs(was)), reason: why);
            seen++;
          }
        }
      }
      expect(seen, greaterThan(5));
    });

    test('QA-518 barbell squats, deadlifts, hinges and lunges wait until step 101', () {
      const early = 'wQ2c4XD';
      for (final age in [30, 45]) {
        _person('gym', age: age);
        final late = <String>{}, before = <int>{};
        for (var n = 1; n <= 400; n += n < 100 ? 3 : 10) {
          for (var k = 0; k < 4; k++) {
            _at(n, n * 4 + k);
            for (final e in [for (final m in _list()) m.ex]) {
              if (e.equipment != 'Barbell' || !kHeavyFirst.contains(moveFamily(e.name))) continue;
              if (e.id == early) {
                before.add(n);
                continue;
              }
              late.add(e.id);
              expect(n, greaterThan(100), reason: '$age years, day $k: ${e.name}');
            }
          }
        }
        expect(late, isNotEmpty, reason: '$age');
        expect(before.reduce((a, b) => a < b ? a : b), inInclusiveRange(41, 100), reason: '$age');
      }
    });

    test('QA-524 the core move changes on upper days too', () {
      final days = _live('gym', 260), last = <CourseSplit, Set<String>>{};
      String? was;
      var row = 0, most = 0, upper = 0;
      for (final day in days) {
        final now = {for (final m in day.moves) m.ex.id};
        if (day.step > 20) expect(now, isNot(last[day.split]), reason: 'step ${day.step}');
        last[day.split] = now;
        if (day.split != CourseSplit.upper) continue;
        final id = _lead(CourseSlot.core, day.moves).ex.id;
        row = id == was ? row + 1 : 1;
        was = id;
        upper++;
        if (row > most) most = row;
      }
      expect(upper, greaterThan(40));
      expect(most, lessThanOrEqualTo(4));
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('QA-526 no move comes twice from 65 on, whatever is left out', () {
      for (final place in ['gym', 'home, nothing', 'home, bands and bar']) {
        _person(place, age: 67, bmi: place == 'gym' ? 44 : 24);
        for (var n = 5; n <= 800; n += n < 100 ? 9 : 53) {
          for (var k = 0; k < 2; k++) {
            _at(n, n * 4 + k);
            fit.course!.skips.clear();
            fit.notifyListeners();
            final bases = [for (final m in fit.courseMoves(tired: const {})) m.base];
            for (final out in [...bases.map((id) => {id}), {...kCourseBalance}, {...bases, ...kCourseBalance}]) {
              fit.course!.skips
                ..clear()
                ..addAll({for (final id in out) id: 2});
              fit.notifyListeners();
              final ids = [for (final m in fit.courseMoves(tired: const {})) m.ex.id];
              expect(ids.toSet().length, ids.length, reason: '$place, step $n, day $k, without $out: $ids');
            }
            fit.course!.skips.clear();
            for (final base in bases) {
              for (final [steady, other] in [kCourseBalance, kCourseBalance.reversed.toList()]) {
                fit.course!.liked
                  ..clear()
                  ..addAll({base: steady, other: steady});
                fit.notifyListeners();
                final ids = [for (final m in fit.courseMoves(tired: const {})) m.ex.id];
                expect(ids.toSet().length, ids.length, reason: '$place, step $n, day $k, $steady for $base: $ids');
              }
            }
            fit.course!.liked.clear();
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('QA-527 no three kinds of push-up with a kettlebell', () {
      _person('kettlebell');
      for (var n = 5; n <= 1000; n += n < 300 ? 1 : 7) {
        for (var k = 0; k < 4; k++) {
          _at(n, n * 4 + k);
          final all = [for (final m in _list()) if (moveFamily(m.ex.name) == 'push-up') m.ex.name];
          expect(all.length, lessThan(3), reason: 'step $n, day $k: $all');
        }
      }
    });
  });
}
