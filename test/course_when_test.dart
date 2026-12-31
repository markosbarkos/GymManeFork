import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/state/fit_state.dart';

const _evening = [(from: 17 * 60, to: 19 * 60)];
const _night = [(from: 0, to: 60)];

FreeWeek _free(Iterable<int> days) => FreeWeek([for (var d = 0; d < 7; d++) days.contains(d) ? _evening : const []]);

void _begin({int step = 1, int age = 30, int level = 1, Iterable<int> days = const [0, 1, 2, 3, 4, 5, 6]}) {
  fit.resetAllData();
  fit.profile.age = age;
  fit
    ..setLevel(level)
    ..setFreeWeek(_free(days))
    ..toggleSpot('home')
    ..finishSetup();
  fit.course!
    ..step = step
    ..best = step;
}

void _allDone() {
  for (final e in fit.session!.exercises) {
    for (final st in e.sets) {
      st.done = true;
    }
  }
  fit.session!.lastDoneAt = DateTime.now();
}

void _train({int? answer = 0, bool Function(int exercise)? only}) {
  if (fit.courseDay != CourseDay.ready) fit.courseYes(CourseSay.normal);
  fit.startCourse();
  _allDone();
  for (final (i, e) in fit.session!.exercises.indexed) {
    if (only == null || only(i)) continue;
    for (final st in e.sets) {
      st
        ..done = false
        ..passed = true;
    }
  }
  fit
    ..finishSession()
    ..courseAnswer(answer);
}

DateTime? _back(DateTime? d, int days) => d == null
    ? null
    : DateTime(d.year, d.month, d.day - days, d.hour, d.minute, d.second, d.millisecond, d.microsecond);

void _later(int days) {
  final moved = [
    for (final s in fit.sessions) LoggedSession.fromJson({...s.toJson(), 'd': _back(s.date, days)!.toIso8601String()}),
  ];
  fit.sessions
    ..clear()
    ..addAll(moved);
  final c = fit.course!;
  c
    ..due = _back(c.due, days)
    ..saidOn = _back(c.saidOn, days)
    ..askAt = _back(c.askAt, days)
    ..lightUntil = _back(c.lightUntil, days)
    ..easyWeek = _back(c.easyWeek, days)
    ..up = _back(c.up, days)
    ..sick = _back(c.sick, days);
  for (final (i, l) in c.log.indexed) {
    final at = _back(DateTime.fromMillisecondsSinceEpoch((l[0] as int) * 1000), days)!;
    c.log[i] = [at.millisecondsSinceEpoch ~/ 1000, ...l.skip(1)];
  }
  final off = {for (final e in fit.daysOff.entries) e.key: e.value};
  fit.daysOff.clear();
  for (final MapEntry(:key, :value) in off.entries) {
    final p = [for (final x in key.split('-')) int.parse(x)];
    fit.daysOff[fit.dayIdOf(DateTime(p[0], p[1], p[2] - days))] = value;
  }
  fit.persistNow();
  fit
    ..courseTidy()
    ..syncTrainReminder();
}

void _reopen({DateTime? made}) {
  final all = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
  if (made != null) (all['course'] as Map)['made'] = made.toIso8601String();
  fit.resetAllData();
  fit.loadFromStore(all);
}

LoggedSession _own(int ago, {List<String> ids = const ['I4hDWkc'], int minutes = 5, int? sec}) => LoggedSession(
    DateTime.now().subtract(Duration(days: ago)), minutes * 60, [
      for (final id in ids)
        LoggedExercise(id, id, fit.exerciseById(id)!.primary, [LoggedSet(10, 0, sec: sec), LoggedSet(10, 0, sec: sec)]),
    ]);

void _ownWorkout(List<String> ids, {int sets = 5, int reps = 20, bool leaves = true}) {
  fit.session = WorkoutSession()
    ..exercises = [
      for (final e in ids.map((id) => fit.exerciseById(id)!))
        SessionExercise(e.id, e.name, e.primary, [for (var i = 0; i < sets; i++) SessionSet(reps, 0, true)]),
    ]
    ..lastDoneAt = DateTime.now();
  fit.finishSession();
  if (leaves) fit.saveAndExit();
}

const _hardOnes = ['I4hDWkc', 'A9qxk2F', 'towel-row', '6YUfHPL', '9E25EOx', 'single-leg-glute-bridge', 'bodyweight-single-leg-deadlift'];

List<Object?> _notes() => [for (final l in fit.course!.log) l[1]];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('time without training', () {
    test('QA-361 a course whose workouts are gone from the history goes on where it was', () {
      for (final idle in [2, 12, 60]) {
        _begin(step: 45);
        _train();
        _later(idle);
        fit.sessions.clear();
        _reopen(made: _back(DateTime.now(), 300));
        expect(fit.course!.step, idle > 40 ? 25 : 45, reason: '$idle days');
        expect(_notes().contains('missed'), idle > 7, reason: '$idle days');
      }
      _begin(step: 45);
      _train();
      fit.course!.log.clear();
      fit.sessions.clear();
      _reopen(made: _back(DateTime.now(), 300));
      expect(fit.course!.step, 45, reason: 'an old course without notes');
    });

    test('QA-399 a break is noticed without a history too, whatever button is pressed', () {
      for (final paused in [true, false]) {
        _begin(step: 82);
        _train();
        final far = fit.course!.step;
        fit.sessions.clear();
        if (paused) {
          fit.setCourseOff(true);
          _later(365);
          fit.setCourseOff(false);
        } else {
          for (var i = 0; i < 40; i++) {
            fit.courseWait(CourseWait.busy);
            _later(1);
          }
        }
        expect(fit.course!.step, paused ? 1 : far - 20, reason: 'paused $paused');
        expect(fit.courseLight, isTrue);
      }
    });

    test('QA-286 a pause counts like any other break', () {
      for (final (days, step, light) in [(5, 85, false), (20, 85, true), (60, 65, true), (200, 1, true)]) {
        for (final paused in [true, false]) {
          _begin(step: 85);
          _train();
          if (paused) fit.setCourseOff(true);
          _later(days);
          if (paused) fit.setCourseOff(false);
          final c = fit.course!;
          expect((c.step, fit.courseDay), (step, CourseDay.ask), reason: '$days days, paused $paused');
          expect(c.lightUntil != null, light, reason: '$days days, paused $paused');
          expect(c.quick, days > 28 ? 85 : 0);
          _reopen();
          expect((fit.course!.step, fit.course!.lightUntil != null), (step, light));
        }
      }
    });

    test('QA-287 after being sick the plan is the same before and after the app was closed', () {
      for (final (days, step) in [(12, 85), (28, 85), (40, 65), (120, 1)]) {
        _begin(step: 85);
        _train();
        _later(2);
        fit.courseSick();
        _later(days);
        fit.courseBetter();
        String plan() => [for (final m in fit.courseToday()) '${m.ex.id} ${m.sets}x${m.seconds}'].join(' ');
        final before = plan();
        expect((fit.course!.step, fit.course!.back, fit.courseDay), (step, 4, CourseDay.ready), reason: '$days days');
        expect(fit.course!.lightUntil == null, days <= 28);
        _reopen();
        fit.courseTidy();
        expect((fit.course!.step, plan(), fit.courseDay), (step, before, CourseDay.ready), reason: '$days days');
      }
    });

    test('QA-288 putting it off every day is a break too, and each length counts once', () {
      _begin(step: 85);
      _train();
      final steps = <int>[];
      for (var day = 1; day <= 100; day++) {
        _later(1);
        fit.courseWait(day.isEven ? CourseWait.tired : CourseWait.busy);
        steps.add(fit.course!.step);
      }
      expect((steps[27], steps[28], steps[89], steps[90]), (85, 65, 65, 1));
      expect(_notes().where((n) => n == 'missed'), hasLength(3));
      expect(fit.courseLight, isTrue, reason: 'the light week waits for the first workout');
      _train();
      expect(fit.course!.lightUntil!.isAfter(DateTime.now()), isTrue);
      _later(8);
      expect(fit.course!.lightUntil!.isAfter(DateTime.now()), isTrue, reason: 'eight more days away');
      expect(fit.course!.step, lessThan(5));
    });

    test('QA-288b a short break right after a long one is a new break', () {
      _begin(step: 85);
      _train();
      _later(60);
      expect(fit.course!.step, 65);
      _train();
      final step = fit.course!.step;
      _later(40);
      expect(fit.course!.step, step - 20);
    });

    test('QA-289 a workout of your own is training, a stretch or a walk is not', () {
      for (final (id, sec, step) in [('I4hDWkc', null, 85), ('childs-pose', 60, 65), ('walking', 1200, 65)]) {
        _begin(step: 85);
        _train();
        _later(44);
        fit.course!
          ..step = 85
          ..quick = 0
          ..lightUntil = null
          ..log.clear();
        for (var ago = 42; ago > 0; ago -= 3) {
          fit.sessions.add(_own(ago, ids: [id], sec: sec));
        }
        fit.persistNow();
        fit.courseTidy();
        expect(fit.course!.step, step, reason: id);
      }
    });
  });

  group('a wrong clock', () {
    Map<String, dynamic> state(int ahead) {
      _begin(step: 46);
      _train();
      final j = jsonDecode(jsonEncode(fit.course!.toJson())) as Map<String, dynamic>, wrong = DateTime.now().add(Duration(days: ahead));
      final c = Course.fromJson(j)!..missed(ahead, wrong);
      c.easyWeek = shiftDays(todayDate(), ahead);
      return jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>;
    }

    test('QA-290 that ran ahead leaves nothing behind once it is right again', () {
      for (final ahead in [10, 40, 365]) {
        fit.loadCourse(state(ahead));
        final c = fit.course!;
        expect((c.step, c.quick, c.good, c.lightUntil, c.easyWeek), (46, 0, 1, null, null), reason: '$ahead days');
        expect(daysBetween(todayDate(), fit.courseNext), lessThanOrEqualTo(4));
        expect(_notes(), isNot(contains('missed')));
      }
    });

    test('QA-290b a workout done while it was wrong does not stop or restart the course', () {
      for (final wrong in [400, 10, -365]) {
        _begin(step: 46);
        _train();
        _later(2);
        _train();
        final s = fit.sessions.removeLast().toJson(), due = shiftDays(todayDate(), wrong + 2);
        fit.sessions.add(LoggedSession.fromJson(
            {...s, 'd': DateTime.now().add(Duration(days: wrong)).toIso8601String()}));
        fit.course!.due = due;
        fit.persistNow();
        _reopen();
        expect(fit.course!.step, 46, reason: '$wrong');
        expect(daysBetween(todayDate(), fit.courseNext), lessThanOrEqualTo(kNextMost), reason: '$wrong');
      }
    });

    test('QA-290c a real break that was counted stays counted when the clock runs behind for a moment', () {
      _begin(step: 46);
      _train();
      _later(60);
      expect(fit.course!.step, 26);
      _train();
      final step = fit.course!.step;
      fit.course!.setRight(DateTime.now().subtract(const Duration(days: 30)));
      expect(fit.course!.step, step);
    });

    test('QA-303 impossible values are left out, the rest of the course stays', () {
      _begin(step: 46);
      _train();
      final good = fit.course!.toJson();
      for (final (key, value) in [
        ('at', 1e308), ('at', double.infinity), ('quick', double.infinity), ('good', double.infinity),
        ('n', double.infinity), ('last', double.infinity), ('wait', -1), ('say', -1), ('say', 99),
        ('due', '9999-01-01T00:00:00.000'), ('sick', '0001-01-01T00:00:00.000'),
        ('ease', [[1, 1e308], [double.infinity, 1], [1, -1e308, 4]]), ('shift', [[double.infinity, 1], [1, 7]]),
        ('skips', {'a': double.infinity}), ('skill', {'a': double.infinity}),
      ]) {
        final c = Course.fromJson({...good, key: value});
        expect(c, isNotNull, reason: '$key $value');
        fit.course = c;
        final watch = Stopwatch()..start();
        fit.courseTidy();
        if (c!.sick != null) fit.courseBetter();
        expect(fit.courseMoves(tired: const {}), isNotEmpty, reason: '$key $value');
        expect(daysBetween(todayDate(), fit.courseNext), lessThanOrEqualTo(kNextMost), reason: '$key $value');
        c.partStart(c.now.part);
        expect(watch.elapsedMilliseconds, lessThan(4000), reason: '$key $value');
        expect(fit.daysOff.length, lessThanOrEqualTo(400));
        fit.daysOff.clear();
      }
    });
  });

  group('ending and counting', () {
    test('QA-291 an ending before the first set changes nothing', () {
      for (final why in [EndWhy.just, EndWhy.hard, EndWhy.sick]) {
        _begin(step: 7);
        _train();
        _later(4);
        final c = fit.course!, was = (c.count, c.step, c.good, '${c.left}', c.due);
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse()
          ..endGuide(why);
        expect((c.count, c.step, c.good, '${c.left}'), (was.$1, was.$2, was.$3, was.$4), reason: why.name);
        expect((fit.session, fit.sessions.length), (null, 1));
        expect(fit.courseDay, why == EndWhy.sick ? CourseDay.sick : CourseDay.ready);
        expect(c.last, why == EndWhy.hard ? -1 : 0);
      }
    });

    test('QA-292 a workout without most of its main moves is no step forward', () {
      _begin(step: 6);
      _train(only: (i) => i < 2);
      expect((fit.course!.count, fit.course!.good), (1, 0));
      _later(4);
      _train();
      expect((fit.course!.count, fit.course!.good), (2, 1));
      _later(4);
      fit.courseYes(CourseSay.normal);
      fit.startCourse();
      final first = fit.session!.exercises.first;
      fit.session!.exercises.removeRange(1, fit.session!.exercises.length);
      final plan = WorkoutSession()
        ..exercises = [first]
        ..course = CourseRun(6, first.sets.length, todayDate(), bases: {first.id: first.id});
      fit.session = plan;
      _allDone();
      fit
        ..finishSession()
        ..courseAnswer(0);
      expect((fit.course!.count, fit.course!.good), (3, 1), reason: 'one of five moves, though all of that plan');
    });

    test('QA-292b one rep of a main move is not that move', () {
      for (final (weak, good) in [(2, 1), (3, 0)]) {
        _begin(step: 6);
        fit.startCourse();
        _allDone();
        for (final e in fit.session!.exercises.take(weak)) {
          for (final st in e.sets) {
            st.sec == null ? st.reps = 1 : st.sec = 2;
          }
        }
        fit
          ..finishSession()
          ..courseAnswer(0);
        expect((fit.course!.count, fit.course!.good), (1, good), reason: '$weak of five');
      }
    });

    test('QA-397 a main move that is always left out gets easier, and the course goes on', () {
      for (final from in [1, 24, 48]) {
        for (final slot in [CourseSlot.push, CourseSlot.pull]) {
          _begin(step: from);
          var wasDown = false;
          for (var i = 0; i < 16; i++) {
            final c = fit.course!, main = fit.courseMoveOf(c.now, slot)!;
            wasDown = wasDown || c.down.containsKey(slot);
            _train(only: (at) => fit.exerciseById(fit.session!.exercises[at].id)!.primary != main.primary);
            _later(4);
          }
          if (from > 1) expect(wasDown, isTrue, reason: 'step $from $slot');
          expect(fit.course!.step, greaterThan(from + 2), reason: 'step $from $slot');
        }
      }
    });

    test('QA-397b no rep at all twice gives the easier move before another hard one', () {
      _begin(step: 48);
      final c = fit.course!, hard = fit.courseMoveOf(c.now, CourseSlot.push)!;
      for (var i = 0; i < 2; i++) {
        expect(fit.courseMoves().map((m) => m.ex.id), contains(hard.id));
        _train(only: (at) => fit.session!.exercises[at].id != hard.id);
        _later(4);
      }
      expect((c.down.containsKey(CourseSlot.push), c.skips[hard.id] ?? 0), (true, 0));
      final now = fit.courseMoveOf(c.now, CourseSlot.push)!;
      expect(fit.hardnessOf(now)!, lessThan(fit.hardnessOf(hard)!));
      expect(fit.courseMoves().map((m) => m.ex.id), contains(now.id));
    });

    test('QA-398 a small workout before its time leaves the named day where it is', () {
      _begin(step: 25);
      _train();
      _later(1);
      final named = fit.courseNext;
      expect(named.isAfter(todayDate()), isTrue);
      fit.courseYes(CourseSay.normal);
      _train(only: (at) => fit.session!.exercises[at].sets.any((st) => !st.counts) || at == 3);
      expect((fit.course!.count, fit.courseNext, fit.courseDay), (2, named, CourseDay.done));
      _later(1);
      expect((fit.courseNext, fit.courseDay), (shiftDays(named, -1), named == shiftDays(todayDate(), 1) ? CourseDay.ask : CourseDay.rest));
    });

    test('QA-398b "Train anyway" that is never done leaves the named day too', () {
      _begin(step: 25);
      _train();
      _later(1);
      final named = fit.courseNext;
      fit.courseYes(CourseSay.normal);
      expect(fit.courseNext, todayDate());
      _later(1);
      expect(fit.courseNext, shiftDays(named, -1));
    });

    test('QA-300 "Keep training" after "Just stopping" counts when all is done', () {
      _begin(step: 6);
      fit.startCourse();
      fit.session!.exercises.first.sets.first.done = true;
      fit.endGuide(EndWhy.just);
      expect(fit.session!.ended, EndWhy.just);
      fit.continueSession();
      _allDone();
      fit.finishSession();
      expect(fit.session!.ended, isNull);
      fit.courseAnswer(0);
      expect((fit.course!.count, fit.course!.good), (1, 1));
    });

    test('QA-301 "How was it?" comes back when the workout ended a moment ago, after midnight too', () {
      _begin();
      fit.startCourse();
      _allDone();
      fit.finishSession();
      final data = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      final open = (data['course'] as Map)['open'] as Map;
      (open['cr'] as Map)['d'] = shiftDays(todayDate(), -1).toIso8601String();
      fit.resetAllData();
      fit.loadFromStore(data);
      expect((fit.isSessionComplete, fit.course!.count), (true, 0));
      fit.courseAnswer(1);
      expect((fit.course!.count, fit.course!.last, fit.session), (1, 1, null));
    });

    test('QA-302 "Start over" leaves a waiting workout out of the new course', () {
      _begin(step: 45);
      fit.startCourse();
      fit.session!.exercises.first.sets.first.done = true;
      fit
        ..parkSession()
        ..restartCourse()
        ..resumeSession();
      _allDone();
      fit
        ..finishSession()
        ..saveAndExit();
      final c = fit.course!;
      expect((c.step, c.count, c.good, c.skill.length, c.learned.length), (1, 0, 0, 0, 0));
      expect((fit.sessions.length, fit.sessions.single.course), (1, null));
    });

    test('QA-304 the log has a line for every decision', () {
      _begin(step: 6);
      _train();
      expect(_notes(), ['good']);
      fit
        ..setCourseOff(true)
        ..setCourseOff(false)
        ..toggleSpot('outdoors')
        ..setCourseSpot('outdoors');
      expect(_notes(), ['good', 'off', 'on', 'spot']);
      _later(40);
      expect(fit.course!.log.last.sublist(1), ['missed', 40, 6, 1, 0, 0]);
    });
  });

  group('the days', () {
    test('QA-296 the days a week that are shown fit the rest the muscles need', () {
      void check(int age, Iterable<int> free, int step, List<int> days, {double kg = 70}) {
        _begin(step: step, age: age, days: free);
        fit.profile
          ..heightCm = 175
          ..weightKg = kg;
        expect([for (final x in fit.trainTimes(fit.trainDays)) x.day], days, reason: '$age $free $step');
        expect(fit.courseDaysIn(fit.course!.now), days.length);
      }

      check(25, [0, 2, 4], 1, [0, 4]);
      check(25, [0, 2, 4], 21, [0, 2, 4]);
      check(45, [0, 2, 4], 21, [0, 4]);
      check(45, [0, 2, 4], 31, [0, 2, 4]);
      check(64, [0, 2, 4], 31, [0, 2, 4]);
      check(30, [0, 2, 4], 21, [0, 2, 4], kg: 85);
      check(45, [0, 2, 4], 31, [0, 4], kg: 95);
      check(70, [0, 2, 4], 21, [0, 4]);
      check(25, [1, 5], 21, [1, 5]);
      check(70, [1, 5], 61, [1, 5]);
      check(45, [2], 41, [2]);
      check(25, [5, 6], 21, [5]);
      for (final age in [25, 45, 70]) {
        for (var step = 1; step < 130; step += 5) {
          _begin(step: step, age: age);
          final n = fit.courseDaysAWeek;
          expect(n, age == 70 ? 2 : (step < (age == 45 ? 31 : 21) ? 2 : (step < 51 ? 3 : 4)), reason: '$age $step');
        }
      }
    });

    test('QA-307 three days a week from step 5 for the young and for Hard, in a new course', () {
      int days(int step, {required int age, int level = 1}) {
        _begin(step: step, age: age, level: level);
        return fit.courseDaysAWeek;
      }

      expect([days(4, age: 15), days(5, age: 15), days(5, age: 25), days(5, age: 25, level: 2)], [2, 3, 2, 3]);
      expect(days(5, age: 45, level: 2), 2);
      expect([for (final step in [15, 25, 35, 65]) days(step, age: 45)], [2, 2, 3, 4], reason: 'the week grows by one day');
      days(5, age: 15);
      final old = fit.course!.toJson()..remove('brisk');
      fit.course = Course.fromJson(old);
      expect(fit.courseDaysAWeek, 2, reason: 'a course of an older version does not change under way');

      for (final (age, now, next) in [(25, 3, 4), (45, 3, 4), (70, 2, 2)]) {
        days(80, age: age);
        fit.course = Course.fromJson(fit.course!.toJson()..remove('brisk')..remove('goal'));
        expect((fit.courseDaysAWeek, fit.courseDaysIn(fit.course!.stepAt(81))), (now, next), reason: '$age');
        fit.course!
          ..good = 20
          ..count = 9;
        _train();
        expect((fit.course!.step, fit.course!.brisk, fit.courseDaysAWeek), (81, true, next), reason: '$age');
      }
    });

    test('QA-400 a course of the last version keeps its days and the day it named', () {
      _begin(step: 75, age: 50);
      expect(fit.courseDaysAWeek, 4);
      _train();
      _later(1);
      final old = fit.course!.toJson()..remove('brisk')..remove('exact');
      final due = shiftDays(todayDate(), 1);
      fit.course = Course.fromJson({...old, 'goal': 4, 'due': due.toIso8601String()});
      expect((fit.courseDaysAWeek, fit.courseNext), (4, due));
      fit.course = Course.fromJson({...old, 'goal': 3});
      expect(fit.courseDaysAWeek, 3);
    });

    test('QA-400b two days after a whole-body workout is enough below 65, and all of it is offered', () {
      for (final (age, kg, asks) in [(25, 70.0, true), (45, 70.0, true), (64, 70.0, true), (30, 88.0, true), (70, 70.0, false)]) {
        _begin(step: 25, age: age);
        fit.profile
          ..heightCm = 175
          ..weightKg = kg;
        _train(answer: -1);
        final at = DateTime.now().add(const Duration(hours: 45)), tired = fit.courseTired(now: at.add(const Duration(hours: 4)));
        expect(tired.isEmpty, asks, reason: '$age $kg');
        _later(2);
        fit.course!.due = todayDate();
        fit.persistNow();
        if (DateTime.now().hour >= 20) continue;
        final soon = DateTime.now().hour < 17;
        expect(fit.courseDay, asks ? CourseDay.ask : (soon ? isNot(CourseDay.ready) : anything), reason: '$age $kg');
      }
    });

    test('QA-401 a walk or a few curls every day never keep the course away', () {
      for (final (ids, sec) in [(['walking'], 1800), (['I4hDWkc'], null)]) {
        _begin(step: 45);
        _train();
        _later(6);
        fit.course!.due = shiftDays(todayDate(), -4);
        for (final ago in [2, 1, 0]) {
          fit.sessions.add(_own(ago, ids: ids, minutes: 0, sec: sec));
        }
        fit.persistNow();
        expect((fit.courseNext, fit.courseDay), (todayDate(), CourseDay.ask), reason: '$ids');
      }
    });

    test('QA-402 after "Start over" a tired body waits for the first planned day', () {
      if (DateTime.now().hour >= 20) return;
      final day = (todayDate().weekday - 1) % 7;
      _begin(step: 45, days: [(day + 2) % 7]);
      expect(fit.courseDay, CourseDay.ready, reason: 'a new person is ready at once');
      _train();
      fit.restartCourse();
      expect((fit.courseDay, fit.courseNext, fit.today.kind), (CourseDay.done, shiftDays(todayDate(), 2), TodayKind.done));
      _later(1);
      fit.setFreeWeek(_free([(day + 1) % 7]));
      expect((fit.courseDay, fit.courseNext, fit.today.kind), (CourseDay.rest, shiftDays(todayDate(), 1), TodayKind.rest));
      expect(fit.today.line, isNotNull);
      _later(1);
      fit.setFreeWeek(_free([day]));
      expect(fit.courseDay, DateTime.now().hour < 15 ? isIn([CourseDay.later, CourseDay.ready]) : CourseDay.ready);
      expect(fit.coursePlan().exercises.length, 5);
    });

    test('QA-453 after "Start over" the named day is the day', () {
      final day = (todayDate().weekday - 1) % 7;
      void lived(int days) {
        final made = _back(fit.course!.made, days);
        _later(days);
        _reopen(made: made);
      }

      for (final far in [2, 3, 5, 6]) {
        if (far == 2 && DateTime.now().hour >= 20) continue;
        _begin(step: 45);
        _train();
        fit.restartCourse();
        for (var left = far; left > 0; left--) {
          if (left < far) lived(1);
          fit.setFreeWeek(_free([(day + left) % 7]));
          expect((fit.courseDay, fit.courseNext, fit.isCourseDay(todayDate())),
              (left == far ? CourseDay.done : CourseDay.rest, shiftDays(todayDate(), left), false),
              reason: 'named $far days ahead, $left left');
        }
        lived(1);
        fit.setFreeWeek(_free([day]));
        if (far > 2 || DateTime.now().hour >= 15) {
          expect((fit.courseDay, fit.courseNext), (CourseDay.ready, todayDate()), reason: '$far');
        }
      }
    });

    test('QA-453b a new person with workouts of long ago is ready at once, whatever days are free', () {
      final day = (todayDate().weekday - 1) % 7;
      for (final ago in [4, 40, 400]) {
        _begin(days: [(day + 3) % 7]);
        fit.sessions.add(_own(ago));
        fit.persistNow();
        expect((fit.courseDay, fit.course!.count), (CourseDay.ready, 0), reason: '$ago');
      }
    });

    test('QA-450 a hard own workout ends the yes and the wait, a small one does not', () {
      for (final how in ['yes', 'wait']) {
        if (how == 'wait' && DateTime.now().hour >= 20) continue;
        for (final hard in [true, false]) {
          _begin(step: 25);
          _train();
          _later(4);
          how == 'yes' ? fit.courseYes(CourseSay.normal) : fit.courseWait(CourseWait.later);
          final c = fit.course!, was = (c.say, c.saidOn, c.askAt, fit.courseDay, fit.courseNext);
          _ownWorkout(hard ? _hardOnes : ['cross-body-crunch'], sets: hard ? 5 : 1);
          final why = '$how, hard $hard';
          expect(fit.sessions.last.course, isNull, reason: why);
          if (!hard) {
            expect((c.say, c.saidOn, c.askAt, fit.courseDay, fit.courseNext), was, reason: why);
            continue;
          }
          expect((c.say, c.saidOn, c.askAt, c.wait), (null, null, null, null), reason: why);
          expect((fit.courseDay, fit.courseNext.isAfter(todayDate()), fit.isCourseDay(todayDate())),
              (CourseDay.rest, true, false), reason: why);
          expect(fit.today.kind, TodayKind.done, reason: why);
          _reopen();
          expect((fit.courseDay, fit.course!.askAt), (CourseDay.rest, null), reason: why);
        }
      }
    });

    test('QA-450b also when the app is closed on the last page of the own workout', () {
      for (final how in ['yes', 'wait']) {
        if (how == 'wait' && DateTime.now().hour >= 20) continue;
        _begin(step: 25);
        _train();
        _later(4);
        how == 'yes' ? fit.courseYes(CourseSay.normal) : fit.courseWait(CourseWait.later);
        _ownWorkout(_hardOnes, leaves: false);
        expect((fit.course!.saidOn, fit.course!.askAt, fit.isCourseDay(todayDate())), (null, null, false), reason: how);
        _reopen();
        expect((fit.courseDay, fit.course!.askAt), (CourseDay.rest, null), reason: how);
      }
    });

    test('QA-462 a yes that was given although the body was tired stays after a stretch', () {
      _begin(step: 45);
      _train();
      _later(4);
      _ownWorkout(_hardOnes.where((id) => id != 'towel-row').toList());
      expect(fit.courseDay, CourseDay.rest);
      fit.courseYes(CourseSay.normal);
      expect(fit.courseDay, CourseDay.ready);
      _ownWorkout(['childs-pose'], sets: 1);
      expect((fit.courseDay, fit.course!.saidOn), (CourseDay.ready, todayDate()));
    });

    test('QA-463 a day off marked after "A few more hours" takes the time back', () {
      if (DateTime.now().hour >= 20) return;
      _begin(step: 25);
      _train();
      _later(4);
      fit.courseWait(CourseWait.later);
      expect(fit.remindsOn(todayDate()), isTrue);
      fit.setDayOff(todayDate(), 'sick');
      expect((fit.course!.askAt, fit.remindsOn(todayDate())), (null, false));
    });

    test('QA-468 "Start over" while sick keeps the streak, like "I am better"', () {
      for (final over in [false, true]) {
        _begin(step: 25);
        for (var i = 0; i < 3; i++) {
          _train();
          _later(2);
        }
        _train();
        _later(1);
        final streak = fit.currentStreak;
        expect(streak, greaterThan(3));
        fit.courseSick();
        _later(9);
        over ? fit.restartCourse() : fit.courseBetter();
        fit.persistNow();
        expect(fit.currentStreak, greaterThanOrEqualTo(streak), reason: 'start over $over');
      }
    });

    test('QA-469 a small own workout that goes on as a hard one ends the yes', () {
      _begin(step: 25);
      _train();
      _later(4);
      fit.courseYes(CourseSay.normal);
      _ownWorkout(['cross-body-crunch'], sets: 1, leaves: false);
      expect(fit.course!.saidOn, todayDate());
      fit.continueSession();
      fit.session!
        ..exercises.addAll([
          for (final e in _hardOnes.map((id) => fit.exerciseById(id)!))
            SessionExercise(e.id, e.name, e.primary, [for (var i = 0; i < 5; i++) SessionSet(20, 0, true)]),
        ])
        ..lastDoneAt = DateTime.now();
      fit
        ..finishSession()
        ..saveAndExit();
      expect((fit.course!.saidOn, fit.courseDay), (null, CourseDay.rest));
    });

    test('QA-473 a course that is days late does not ask right after a hard own workout in the evening', () {
      if (DateTime.now().hour < 5) return;
      _begin(step: 25);
      _train();
      _later(8);
      fit.setFreeWeek(const FreeWeek([_night, _night, _night, _night, _night, _night, _night]));
      fit.course!.due = shiftDays(todayDate(), -4);
      fit.persistNow();
      expect(fit.courseNext, todayDate());
      _ownWorkout(_hardOnes);
      expect((fit.courseDay, fit.courseNext.isAfter(todayDate())), (CourseDay.rest, true));
    });

    test('QA-464 a new person with a stretch of yesterday starts at once', () {
      final day = (todayDate().weekday - 1) % 7;
      _begin(days: [(day + 3) % 7]);
      final e = fit.exerciseById('childs-pose')!;
      fit.sessions.add(LoggedSession(shiftDays(todayDate(), -1), 300, [
        LoggedExercise(e.id, e.name, e.primary, [LoggedSet(0, 0, sec: 30)]),
      ]));
      fit.persistNow();
      expect(fit.courseDay, CourseDay.ready);
    });

    test('QA-450c a hard own workout long after the free time of today moves the course on too', () {
      if (DateTime.now().hour < 5) return;
      _begin(step: 25);
      _train();
      _later(4);
      fit.setFreeWeek(const FreeWeek([_night, _night, _night, _night, _night, _night, _night]));
      expect((fit.courseDay, fit.courseNext), (CourseDay.ask, todayDate()));
      _ownWorkout(_hardOnes);
      expect((fit.courseDay, fit.courseNext.isAfter(todayDate()), fit.isCourseDay(todayDate())), (CourseDay.rest, true, false));
    });

    test('QA-403 the goal of the week follows the weight, the height and the birthday', () {
      _begin(step: 65, age: 45);
      fit.courseTidy();
      expect((fit.profile.weeklyGoal, fit.courseDaysAWeek), (4, 4));
      fit.updateProfile(birthday: DateTime(DateTime.now().year - 70));
      expect((fit.profile.weeklyGoal, fit.courseDaysAWeek), (2, 2));
      fit.updateProfile(birthday: DateTime(DateTime.now().year - 45));
      expect((fit.profile.weeklyGoal, fit.courseDaysAWeek), (4, 4));
      fit.addBodyweight(130);
      expect((fit.profile.weeklyGoal, fit.courseDaysAWeek), (2, 2));
      fit.updateProfile(heightDelta: 60);
      expect((fit.profile.weeklyGoal, fit.courseDaysAWeek), (4, 4));
      fit.course!.goal = 3;
      fit.addBodyweight(131);
      expect(fit.profile.weeklyGoal, 4, reason: 'an own goal stays');
    });

    test('QA-404 a part that is reached by "Count for your course" gives the new days too', () {
      _begin(step: 80);
      fit.course = Course.fromJson(fit.course!.toJson()..remove('brisk')..remove('goal'));
      expect(fit.courseDaysAWeek, 3);
      fit.course!.finish((answer: null, early: false, did: const {}),
          pace: 1, now: DateTime.now());
      fit.course!
        ..good = 20
        ..finish((answer: null, early: false, did: const {}),
            pace: 1, now: DateTime.now());
      expect((fit.course!.step, fit.course!.brisk, fit.courseDaysAWeek), (81, true, 4));
    });

    test('QA-299 the day on the button is the day it moves to', () {
      if (DateTime.now().hour < 8) return;
      _begin(step: 25, age: 70);
      _train();
      _later(1);
      fit.courseYes(CourseSay.normal);
      final named = fit.courseFree;
      expect(named.isAfter(shiftDays(todayDate(), 1)), isTrue, reason: 'the muscles rest tomorrow too');
      fit.courseWait(CourseWait.busy);
      expect((fit.courseNext, fit.courseDay), (named, CourseDay.moved));
    });

    test('QA-299b "A few more hours" asks again at that time, on Home and on the phone', () {
      if (DateTime.now().hour >= 20) return;
      _begin(step: 25);
      _train();
      _later(1);
      fit
        ..courseYes(CourseSay.normal)
        ..courseWait(CourseWait.later);
      final at = fit.course!.askAt!;
      expect((at.second, at.millisecond, fit.courseDay), (0, 0, CourseDay.later));
      expect((fit.courseTurns, fit.isCourseDay(todayDate()), fit.courseMinute(todayDate())),
          (at, true, at.hour * 60 + at.minute));
      fit.course!.askAt = DateTime.now().subtract(const Duration(minutes: 1));
      if (dayOf(fit.course!.askAt!) != todayDate()) return;
      expect((fit.courseDay, fit.isCourseDay(todayDate())), (CourseDay.ask, true));
    });

    test('QA-306 who trains alone every day is still asked after three days', () {
      _begin(step: 7);
      _train();
      _later(3);
      final due = fit.course!.due = shiftDays(todayDate(), -2);
      for (final ago in [2, 1]) {
        fit.sessions.add(_own(ago, ids: ['I4hDWkc', '6YUfHPL', 'plank-hold'], sec: null));
        for (final e in fit.sessions.last.exercises) {
          e.sets.addAll([for (var i = 0; i < 4; i++) LoggedSet(25, 0, sec: e.id == 'plank-hold' ? 90 : null)]);
        }
      }
      fit.persistNow();
      expect(fit.courseNext.isAfter(todayDate()), isTrue);
      fit.course!.due = shiftDays(due, -1);
      fit.persistNow();
      expect((fit.courseNext, fit.courseDay), (todayDate(), CourseDay.ask));
    });

    test('QA-311, QA-573 "Train anyway" while every muscle rests starts the whole workout', () {
      _begin(step: 2);
      _train();
      final all = _own(0, minutes: 0, ids: [
        for (final m in kMuscles)
          fit.allExercises.firstWhere((e) => e.primary == m.id && fit.kindOf(e) != 'stretch' && !fit.isCardio(e.id)).id,
      ]);
      for (final e in all.exercises) {
        e.sets.addAll([for (var i = 0; i < 6; i++) LoggedSet(40, 20, sec: fit.modeOf(e.id).isNotEmpty ? 90 : null)]);
      }
      fit.sessions.add(all);
      _later(1);
      expect((fit.courseDay, fit.today.kind), (CourseDay.rest, TodayKind.rest));
      final whole = [for (final m in fit.courseMoves()) (m.ex.id, m.sets)];
      expect(whole.length, greaterThan(4));
      fit.trainAnyway();
      expect(fit.route, 'session');
      expect([
        for (final e in fit.session!.exercises)
          if (e.sets.any((st) => st.counts)) (e.id, e.sets.where((st) => st.counts).length),
      ], whole);
    });

    test('QA-312 "A little harder" is for the day it was said', () {
      _begin(step: 7);
      fit.courseYes(CourseSay.hard);
      _later(1);
      expect((fit.course!.say, fit.courseDay), (null, CourseDay.ready));
    });

    test('QA-309, QA-571 a night of three hours moves no workout, on Home and on the phone', () {
      _begin(step: 7);
      _train();
      _later(4);
      expect((fit.courseDay, fit.isCourseDay(todayDate())), (CourseDay.ask, true));
      for (var i = 0; i <= 40; i++) {
        final day = shiftDays(todayDate(), -i), end = day.add(const Duration(hours: 7));
        final start = end.subtract(Duration(hours: i == 0 ? 3 : 8));
        fit.healthNights[HealthMetrics.dayKey(end)] =
            SleepNight(start: start, end: end, parts: [(stage: SleepStage.light, start: start, end: end)]);
        (fit.healthByDay[HealthMetric.hrv] ??= {})[HealthMetrics.dayKey(day)] = [50.0 + i % 3];
      }
      fit.persistNow();
      expect((fit.courseDay, fit.isCourseDay(todayDate())), (CourseDay.ask, true));
      expect(fit.courseNext, todayDate());
    });

    test('QA-298 a light week comes every five weeks with two workouts each', () {
      _begin(step: 25, age: 45);
      fit.course = Course(made: shiftDays(todayDate(), -80))
        ..step = 25
        ..best = 25
        ..count = 20
        ..up = shiftDays(todayDate(), -2)
        ..due = todayDate();
      final into = daysBetween(fit.weekStartOf(todayDate()), todayDate());
      for (var week = 5; week > 0; week--) {
        for (final day in [6, 2]) {
          fit.sessions.add(_own(into + week * 7 - 6 + day)..course = 25);
        }
      }
      fit.persistNow();
      fit.courseTidy();
      expect(fit.course!.easyWeek, fit.weekStartOf(todayDate()));
    });
  });

  group('the streak', () {
    int gap() => daysBetween(todayDate(), fit.courseNext);

    test('QA-293 stays when every named day was kept, whatever the course named', () {
      _begin(step: 25, days: [0, 1, 2, 3, 4, 5, 6]);
      for (var i = 1; i <= 8; i++) {
        _train();
        expect(fit.currentStreak, i);
        if (i.isEven) {
          fit.course!.due = shiftDays(todayDate(), 6);
          fit.syncTrainReminder();
        }
        final days = gap();
        for (var d = 0; d < days; d++) {
          _later(1);
          expect(fit.currentStreak, i, reason: 'workout $i, $d days after');
        }
      }
    });

    test('QA-293b a day moved with the buttons keeps it, a named day that was missed does not', () {
      for (final moved in [true, false]) {
        _begin(step: 25);
        _train();
        for (var turn = 0; turn < 3; turn++) {
          _later(gap());
          if (moved) fit.courseWait(CourseWait.busy);
        }
        _later(moved ? gap() : 3);
        expect(fit.currentStreak, moved ? 1 : 0);
      }
    });

    test('QA-293d after "I\'m better" the next free day is early enough', () {
      _begin(step: 25);
      _train();
      _later(1);
      fit.courseSick();
      _later(6);
      fit.courseBetter();
      expect((fit.currentStreak, fit.courseDay), (1, CourseDay.ready));
      _later(1);
      expect((fit.currentStreak, fit.courseDay), (1, CourseDay.ask));
      _later(1);
      expect(fit.currentStreak, 1, reason: 'today can still come');
      _later(3);
      expect(fit.currentStreak, 0);
    });

    test('QA-293c a pause and "Start over" leave the past as it was', () {
      for (final restart in [true, false]) {
        _begin(step: 25);
        for (var i = 0; i < 6; i++) {
          _train();
          _later(gap());
        }
        for (final s in fit.sessions.take(3)) {
          s.next = null;
        }
        fit.persistNow();
        expect(fit.currentStreak, 6);
        restart ? fit.restartCourse() : fit.setCourseOff(true);
        expect(fit.currentStreak, 6, reason: restart ? 'start over' : 'pause');
        _reopen();
        expect(fit.currentStreak, 6);
      }
    });

    test('QA-294 a stretch keeps it alive, but is no workout anywhere', () {
      _begin();
      _train();
      final done = fit.daysDoneThisWeek, records = fit.personalRecords.length;
      _later(1);
      fit.startStretch();
      _allDone();
      fit
        ..finishSession()
        ..saveAndExit();
      expect(fit.sessions, hasLength(2));
      expect((fit.currentStreak, fit.totalSessions, fit.trainedOver(7).workouts), (2, 1, 1));
      expect(fit.sessionsThisWeek, fit.workoutsFrom(fit.weekStartDate, todayDate()));
      expect(fit.daysDoneThisWeek, lessThanOrEqualTo(done));
      expect(fit.personalRecords.length, records);
      expect(fit.isDayDone(fit.todayIndex), isFalse);
      expect([for (final s in fit.sessions) fit.recordsIn(s)].last, 0);
    });

    test('QA-310 by weekly goal, weeks before the course asked for more stay good', () {
      _begin(step: 25, days: [0, 2, 4], age: 25);
      fit.streakByGoal = true;
      addTearDown(() => fit.streakByGoal = false);
      fit.course!.goal = fit.profile.weeklyGoal = 3;
      final week = fit.weekStartOf(todayDate());
      for (final (weeks, step) in [(4, 18), (3, 19), (2, 20), (1, 21)]) {
        for (final day in [0, 2, if (step > 20) 4]) {
          fit.sessions.add(_own(daysBetween(shiftDays(week, day - 7 * weeks), todayDate()))..course = step);
        }
      }
      fit.persistNow();
      expect(fit.currentStreak, 9);
    });

    test('QA-458 does not drop when a new part begins, whatever the course was before', () {
      void check(int age, int step, int goal, int every, {int? named}) {
        _begin(step: step, age: age);
        fit.profile
          ..heightCm = 175
          ..weightKg = 70;
        fit.course = Course.fromJson(fit.course!.toJson()
          ..remove('brisk')
          ..remove('row')
          ..['goal'] = goal);
        fit.profile.weeklyGoal = goal;
        for (var i = 10; i > 0; i--) {
          fit.sessions.add(_own(i * every)
            ..course = step - 1
            ..next = named);
        }
        fit.persistNow();
        final part = fit.course!.part, days = fit.courseDaysAWeek, why = '$age, step $step, goal $goal, named $named';
        expect(fit.currentStreak, 10, reason: why);
        fit.course!.good = 20;
        _train();
        expect((fit.course!.part, fit.course!.brisk), (part + 1, true), reason: why);
        expect(fit.courseDaysAWeek, greaterThanOrEqualTo(days), reason: why);
        expect(fit.currentStreak, 11, reason: why);
        fit.persistNow();
        expect(fit.currentStreak, 11, reason: why);
        _reopen();
        expect(fit.currentStreak, 11, reason: why);
      }

      for (final named in [null, 2]) {
        check(15, 20, 2, 5, named: named);
        check(25, 80, 3, 4, named: named);
        check(45, 100, 3, 4, named: named);
      }
    });

    test('QA-458b by weekly goal it does not drop either', () {
      addTearDown(() => fit.streakByGoal = false);
      for (final named in [null, 2]) {
        _begin(step: 80, age: 25);
        fit.streakByGoal = true;
        fit.course = Course.fromJson(fit.course!.toJson()
          ..remove('brisk')
          ..remove('row')
          ..['goal'] = 3);
        fit.profile.weeklyGoal = 3;
        final into = daysBetween(fit.weekStartOf(todayDate()), todayDate());
        for (var week = 5; week > 0; week--) {
          for (final day in [0, 2, 4]) {
            fit.sessions.add(_own(into + week * 7 - day)
              ..course = 79
              ..next = named);
          }
        }
        fit.persistNow();
        expect((fit.currentStreak, fit.courseDaysAWeek), (15, 3));
        fit.course!.good = 20;
        _train();
        expect((fit.course!.step, fit.courseDaysAWeek, fit.profile.weeklyGoal), (81, 4, 4));
        expect(fit.currentStreak, 16);
        _reopen();
        expect(fit.currentStreak, 16);
      }
    });

    test('QA-308 is quick with 1,500 workouts', () {
      _begin(step: 25);
      for (var i = 1500; i > 0; i--) {
        fit.sessions.add(_own(i * 2)..course = 1 + i % 90);
      }
      fit.persistNow();
      final watch = Stopwatch()..start();
      expect(fit.currentStreak, 1500);
      expect(watch.elapsedMilliseconds, lessThan(700));
    });
  });

  test('QA-305 the first workout of a new part shows its achievement', () {
    _begin(step: 20);
    _train();
    _later(4);
    fit.course!
      ..step = 21
      ..best = 21;
    fit.courseYes(CourseSay.normal);
    fit.startCourse();
    _allDone();
    fit.finishSession();
    expect(fit.featsJustNow, contains('course:1'));
    fit.courseAnswer(0);
    _later(4);
    fit.courseYes(CourseSay.normal);
    fit.startCourse();
    _allDone();
    fit.finishSession();
    expect(fit.featsJustNow, isNot(contains('course:1')));
    fit.courseAnswer(0);
  });
}
