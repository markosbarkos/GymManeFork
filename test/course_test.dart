import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/course_moves.dart';
import 'package:gymmane/catalog/guide_moves.dart';
import 'package:gymmane/catalog/hardness.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/state/fit_state.dart';

final _noon = DateTime(2026, 6, 15, 12);

CourseResult result({int? answer = 0, bool early = false, bool badNight = false, bool hungry = false, Map<String, double> did = const {}}) =>
    (answer: answer, early: early, badNight: badNight, hungry: hungry, did: did);

Course fresh() => Course(made: _noon);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the steps', () {
    test('start with one set of every first move, and one new move comes every 4th step', () {
      final one = courseStep(1);
      expect((one.kind, one.sets, one.part), (CourseKind.learn, 1, 0));
      expect(one.rungs, [0, 0, 0, 0, 0]);
      expect([for (var n = 1; n <= 8; n++) courseStep(n).kind], [
        CourseKind.learn,
        CourseKind.shorter,
        CourseKind.second,
        CourseKind.move,
        CourseKind.longer,
        CourseKind.shorter,
        CourseKind.sets,
        CourseKind.move,
      ]);
      expect([for (var n = 1; n <= 8; n++) courseStep(n).sets], [1, 1, 2, 2, 2, 2, 2, 2]);
      expect([for (final slot in CourseSlot.values) courseStep(7).setsOf(slot, 5)], [2, 3, 2, 3, 2]);
      expect([for (var n = 4; n <= 20; n += 4) courseStep(n).fresh], CourseSlot.values);
      expect(courseStep(20).rungs, [1, 1, 1, 1, 1]);
      expect((courseStep(21).kind, courseStep(21).part), (CourseKind.all, 1));
      final seen = <(CourseSlot, int)>{for (final s in CourseSlot.values) (s, 0)};
      for (var n = 2; n <= 400; n++) {
        final s = courseStep(n);
        if (s.fresh case final slot?) {
          expect(s.first != null, seen.add((slot, s.rungOf(slot))), reason: 'step $n: only a move you never had is new');
        }
      }
    });

    test('go on for ever, one small change at a time', () {
      for (var n = 2; n <= 600; n++) {
        final was = courseStep(n - 1), now = courseStep(n);
        final moved = [for (final s in CourseSlot.values) if (was.rungOf(s) != now.rungOf(s)) s];
        if (now.part < kCourseRungs) expect([for (final s in CourseSlot.values) if ((was.rungOf(s), was.lapOf(s)) != (now.rungOf(s), now.lapOf(s))) s].length, now.fresh == null ? 0 : 1, reason: 'step $n');
        for (final s in CourseSlot.values) {
          expect(now.secondsOf(s), inInclusiveRange(20, 60));
          expect(now.rungOf(s), inInclusiveRange(0, 4));
          if (moved.contains(s) && now.part < kCourseRungs) expect(now.secondsOf(s), 20, reason: 'a new move starts short');
        }
        expect(now.sets, inInclusiveRange(1, 4));
        expect(now.rest, inInclusiveRange(60, 75));
      }
    });

    test('days a week follow the part and the days you have', () {
      expect([for (final n in [1, 21, 41, 51, 61, 81, 91]) courseDays(courseStep(n), 7)], [2, 3, 3, 4, 4, 4, 4]);
      expect(courseDays(courseStep(81), 2), 2);
      expect(courseDays(courseStep(1), 0), 1);
    });
  });

  group('the hardness', () {
    test('is the board’s formula', () {
      expect(hardnessToday(own: 4.2, seconds: 20, sets: 2, rest: 75), closeTo(4.2, 1e-9));
      expect(hardnessToday(own: 4.2, seconds: 30, sets: 2, rest: 75), closeTo(5.14, 0.005));
      expect(hardnessToday(own: 4.2, seconds: 30, sets: 3, rest: 60), closeTo(6.07, 0.005));
      expect(5 * kEaseStep, closeTo(5.23, 0.001));
      expect(5 / kEaseStep, closeTo(4.78, 0.001));
    });

    test('every exercise without weights has its own number, in the right order', () {
      for (final MapEntry(key: slot, value: rungs) in kCourseLadder.entries) {
        final own = [for (final ids in rungs) ownHardness(ids.first)!];
        for (var i = 1; i < own.length; i++) {
          expect(own[i], greaterThan(own[i - 1]), reason: '$slot $i');
        }
      }
      final missing = <String>[];
      for (final e in fit.allExercises) {
        final kind = fit.kindOf(e);
        final counts = kind != 'stretch' && kind != 'cardio' && kind != 'sport' && !fit.takesWeight(e.id);
        if (counts && ownHardness(e.id) == null) missing.add(e.id);
        if (ownHardness(e.id) case final own?) expect(own, inInclusiveRange(1, 10), reason: e.name);
        final shares = muscleShares(e);
        expect(shares[e.primary], 1);
        expect(shares.values.every((v) => v == 1 || v == 0.5 || v == 0.2), isTrue);
      }
      expect(missing, isEmpty);
    });

    test('a level is remembered to the ninth decimal', () {
      final c = fresh()..finish(result(answer: 1, did: {'x': 1}), pace: 1, now: _noon);
      expect(c.skill['x'], 1.015);
      c.finish(result(did: {'x': 0.61}), pace: 1, now: _noon);
      expect('${c.skill['x']}'.split('.').last.length, inInclusiveRange(7, 9));
      expect(c.skill['x'], lessThan(1));
      final back = Course.fromJson(jsonDecode(jsonEncode(c.toJson())))!;
      expect(back.skill['x'], c.skill['x']);
    });
  });

  group('your answer', () {
    test('once changes the next few steps', () {
      final c = fresh()..finish(result(answer: 1), pace: 0, now: _noon);
      expect([for (var n = 1; n <= 6; n++) c.easeAt(n)], [1, 0.75, 0.5, 0.25, 0, 0]);
      expect(c.restAt(1), 65);
      expect(c.secondsAt(1, CourseSlot.push), closeTo(21.9, 0.05));
    });

    test('twice changes the whole course, and more', () {
      final c = fresh()
        ..finish(result(answer: -1), pace: 0, now: _noon)
        ..finish(result(answer: -1), pace: 0, now: _noon);
      expect([for (final n in [1, 4, 5, 300]) c.easeAt(n)], [-2.5, -1.75, -1.5, -1.5]);
      expect(c.restAt(1), 90, reason: 'the first part has no longer breaks');
      expect(c.restAt(45), 90);
    });

    test('the other way counts half, and only for the next workout', () {
      final c = fresh()
        ..finish(result(answer: 1), pace: 0, now: _noon)
        ..finish(result(answer: -1), pace: 0, now: _noon);
      expect(c.easeAt(c.step), 0.5);
      expect(c.easeAt(c.step + 1), 0.75);
      c.finish(result(), pace: 0, now: _noon);
      expect(c.easeAt(c.step), 1);
    });

    test('three times in a row adds a step or takes one out, never a new move', () {
      final hard = fresh()..step = 5;
      for (var i = 0; i < 3; i++) {
        hard.finish(result(answer: -1), pace: 1, now: _noon);
      }
      expect(hard.step, 5);
      expect((hard.stepAt(6).kind, hard.stepAt(6).at), (CourseKind.again, 5));
      expect(hard.stepAt(7).at, 6);
      final easy = fresh()..step = 2;
      for (var i = 0; i < 3; i++) {
        easy.finish(result(answer: 1), pace: 0, now: _noon);
      }
      final seen = [for (var n = 1; n <= 30; n++) easy.stepAt(n).at];
      expect({for (var m = 1; m <= 30; m++) m}.difference(seen.toSet()), hasLength(1));
      expect(seen.where((m) => courseStep(m).fresh != null), containsAll([4, 8, 12, 16, 20]));
      expect(easy.partStart(1), 20);
    });

    test('after a bad night too hard counts half, too easy does not', () {
      final c = fresh()..finish(result(answer: -1, badNight: true), pace: 0, now: _noon);
      expect(c.easeAt(1), -0.5);
      final d = fresh()..finish(result(answer: 1, badNight: true), pace: 0, now: _noon);
      expect(d.easeAt(1), 1);
    });

    test('rest and sets never leave the safe limits', () {
      for (final f in [1, -1]) {
        final c = fresh();
        for (var i = 0; i < 80; i++) {
          c.finish(result(answer: f), pace: 1, now: _noon);
          for (final n in [c.step, c.step + 7, c.step + 90]) {
            expect(c.restAt(n), inInclusiveRange(60, 120));
            for (final slot in CourseSlot.values) {
              expect(c.secondsAt(n, slot), inInclusiveRange(10, 60));
            }
          }
        }
      }
    });
  });

  group('moving on', () {
    test('age and weight only set a gentler start and the most', () {
      expect([
        for (final (age, bmi) in [(30, 22.0), (30, 0.0), (45, 22.0), (45, 32.0), (70, 22.0), (70, 35.0), (25, 31.0), (25, 17.0)])
          courseGentle(age: age, bmi: bmi),
      ], [0, 0, 1, 2, 2, 2, 1, 1]);
      expect([for (final (age, gentle) in [(30, 0), (45, 1), (70, 2), (16, 0)]) courseMost(age: age, gentle: gentle)],
          [5, 4, 3, 3]);
      final slow = fresh()..startSlow(2), plain = fresh()..startSlow(0);
      expect(plain.eases, isEmpty);
      expect((slow.restAt(1), plain.restAt(1)), (90, 75));
      expect(slow.secondsAt(1, CourseSlot.push), closeTo(20 * math.pow(1.046, -4), 0.001));
      expect([for (final n in [20, 21, 31, 41, 51]) slow.easeAt(n)], [-2, -1.5, -1, -0.5, 0]);
      expect(slow.secondsAt(51, CourseSlot.push), plain.secondsAt(51, CourseSlot.push));
    });

    test('takes 4, 3 or 2 good workouts in the first part, 6, 4 or 3 later', () {
      for (final (from, pace, need) in [(1, 0, 4), (1, 1, 3), (1, 2, 2), (25, 0, 6), (25, 1, 4), (25, 2, 3)]) {
        final c = fresh()..step = from;
        for (var i = 1; i < need; i++) {
          c.finish(result(), pace: pace, now: _noon);
          expect((c.step, c.good), (from, i));
        }
        c.finish(result(), pace: pace, now: _noon);
        expect((c.step, c.good, c.best), (from + 1, 0, from + 1));
      }
      final c = fresh()..quick = 10;
      expect([for (final n in [5, 15, 25]) c.neededAt(n, 1)], [1, 3, 4]);
    });

    test('too hard, ended early or half done does not count, too easy needs fewer', () {
      final c = fresh()
        ..finish(result(answer: -1), pace: 1, now: _noon)
        ..finish(result(early: true), pace: 1, now: _noon)
        ..finish(result(early: true), pace: 1, now: _noon);
      expect((c.step, c.good), (1, 0));
      c.finish(result(answer: 1), pace: 1, now: _noon);
      expect((c.good, c.needed(1)), (1, 2));
      c.finish(result(answer: 1), pace: 1, now: _noon);
      expect(c.step, 2);
    });

    test('a week with too little food moves up slower', () {
      final c = fresh();
      for (var i = 0; i < 3; i++) {
        c.finish(result(hungry: true), pace: 1, now: _noon);
      }
      expect(c.step, 1);
      c.finish(result(hungry: true), pace: 1, now: _noon);
      expect(c.step, 2);
    });

    test('time off: a week changes nothing, a month is lighter, three months go back, more starts again', () {
      Course at(int step) => fresh()
        ..step = step
        ..best = step;
      expect((at(30)..missed(7, _noon)).lightUntil, isNull);
      final month = at(30)..missed(20, _noon);
      expect((month.step, month.lightUntil != null), (30, true));
      final long = at(30)..missed(60, _noon);
      expect((long.step, long.quick, long.best), (10, 30, 30));
      for (var i = 0; i < 20; i++) {
        long.finish(result(), pace: 0, now: _noon);
      }
      expect((long.step, long.quick), (30, 0), reason: 'one workout per step on the way back');
      final all = at(30)..missed(120, _noon);
      expect((all.step, all.quick), (1, 30));
    });

    test('2,000 made-up people that are up to 30% off find their level in a few workouts', () {
      final dice = math.Random(7);
      var found = 0;
      for (var i = 0; i < 2000; i++) {
        final real = 0.7 + dice.nextDouble() * 0.6;
        final c = fresh()..step = 5;
        double felt() {
          final own = ownHardness(kCourseLadder[CourseSlot.legs]!.first.first)!;
          final base = courseStep(5);
          final able = hardnessToday(own: own, seconds: base.secondsOf(CourseSlot.legs), sets: 2, rest: 75) / kJustRight * real;
          return hardnessToday(own: own, seconds: c.secondsAt(c.step, CourseSlot.legs), sets: 2, rest: c.restAt(c.step)) / able;
        }

        for (var w = 0; w < 4; w++) {
          final f = felt() + (dice.nextDouble() - 0.5) * 0.04;
          c.finish(result(answer: f < 0.7 ? 1 : (f > 0.88 ? -1 : 0), early: true), pace: 1, now: _noon);
        }
        if ((felt() - kJustRight).abs() < 0.12) found++;
      }
      expect(found / 2000, greaterThan(0.95));
    });

    test('everything is saved, and broken data never breaks it', () {
      final c = fresh()
        ..step = 27
        ..quick = 30
        ..spot = 'gym'
        ..due = DateTime(2026, 6, 18)
        ..sick = _noon
        ..wait = CourseWait.busy
        ..say = CourseSay.hard
        ..saidOn = DateTime(2026, 6, 15)
        ..left = ['a']
        ..back = 3
        ..off = true;
      c.liked['a'] = 'b';
      c.likedAt['a'] = c.step;
      c.skips['x'] = 2;
      c.learned.add('y');
      for (final f in [1, 1, 1, -1, 0]) {
        c.finish(result(answer: f, did: {'a': 0.8}), pace: 1, now: _noon);
      }
      final json = jsonEncode(c.toJson());
      expect(jsonEncode(Course.fromJson(jsonDecode(json))!.toJson()), json);
      expect(Course.fromJson(null), isNull);
      expect(Course.fromJson({'at': 4}), isNull);
      final odd = Course.fromJson({
        'made': _noon.toIso8601String(),
        'at': -4,
        'good': 'x',
        'ease': [1, [1], ['a', 'b']],
        'shift': [[0, 5], [3, -1]],
        'skill': {'a': 99, 'b': 'c'},
        'wait': 77,
        'log': 5,
        'liked': [1],
        'due': 'never',
      })!;
      expect((odd.step, odd.good, odd.eases.length, odd.shifts.length, odd.skill['a'], odd.wait, odd.due),
          (1, 0, 0, 1, 1.4, null, null));
    });

    test('the log of what changed stays small', () {
      final c = fresh();
      for (var i = 0; i < 600; i++) {
        c.finish(result(answer: i % 3 - 1), pace: 2, now: _noon);
      }
      expect(c.log.length, 400);
      expect(c.log.last.length, greaterThan(1));
    });
  });

  group('in the app', () {
    late DateTime at;

    void tick(num seconds) {
      for (var i = 0; i < (seconds * 2).round(); i++) {
        at = at.add(const Duration(milliseconds: 500));
        fit.guideTick();
      }
    }

    setUp(() {
      at = DateTime.now();
      guideNow = () => at;
      fit.resetAllData();
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 17 * 60, to: 19 * 60)]]));
      fit.toggleSpot('home');
    });

    tearDown(() {
      if (fit.session != null) fit.saveAndExit();
      guideNow = DateTime.now;
    });

    void later(int days) {
      DateTime? back(DateTime? d) => d == null ? null : DateTime(d.year, d.month, d.day - days, d.hour, d.minute, d.second, d.millisecond, d.microsecond);
      final moved = [
        for (final s in fit.sessions)
          LoggedSession.fromJson({...s.toJson(), 'd': back(s.date)!.toIso8601String()}),
      ];
      fit.sessions
        ..clear()
        ..addAll(moved);
      final c = fit.course!;
      c
        ..due = back(c.due)
        ..saidOn = back(c.saidOn)
        ..askAt = back(c.askAt)
        ..lightUntil = back(c.lightUntil)
        ..easyWeek = back(c.easyWeek)
        ..sick = back(c.sick);
      fit.notifyListeners();
      fit.courseTidy();
    }

    void play({int? answer, double part = 1}) {
      if (fit.courseDay != CourseDay.ready) fit.courseYes(CourseSay.normal);
      fit.startCourse();
      expect(fit.session!.course, isNotNull);
      for (var i = 0; i < 4000 && !fit.session!.complete; i++) {
        final g = fit.guide!;
        if (g.counted && part < 1) {
          fit.guideFewer((g.reps! * part).floor());
        } else if (g.counted || g.phase != Phase.work) {
          fit.guideSkip();
          if (!fit.session!.complete && identical(fit.guide, g)) tick(3);
        } else {
          tick(part < 1 ? g.seconds * part : g.seconds + 1);
          if (part < 1 && identical(fit.guide, g)) fit.guideSkip();
        }
      }
      expect(fit.session!.complete, isTrue);
      fit.courseAnswer(answer);
    }

    void reopen() {
      final json = jsonEncode(fit.toJson());
      fit.resetAllData();
      fit.loadFromStore(jsonDecode(json) as Map<String, dynamic>);
    }

    void walk() {
      while (fit.session?.complete == false) {
        final g = fit.guide!;
        g.counted || g.phase != Phase.work ? fit.guideSkip() : tick(g.seconds + 1);
        if (fit.session?.complete == false && identical(fit.guide, g)) tick(4);
      }
    }

    test('is made right after the introduction, with the first workout ready', () {
      expect((fit.course, fit.courseOn), (null, false));
      fit.finishSetup();
      expect((fit.course!.step, fit.courseDay), (1, CourseDay.ready));
      final today = fit.today;
      expect((today.kind, today.title), (TodayKind.course, 'Full body'));
      expect([for (final e in today.plan!.exercises) (e.id, e.sets.length)], [
        ('wall-push-up', 1),
        ('vertical-row', 1),
        ('assisted-squat', 1),
        ('glute-bridge', 1),
        ('knee-plank', 1),
      ]);
      expect(fit.profile.weeklyGoal, 2);
    });

    test('a workout runs from start to end, asks once, and rests until the next day', () {
      fit.finishSetup();
      play(answer: 0);
      final log = fit.sessions.single;
      expect((log.course, log.felt, log.exercises.length), (1, 0, 5));
      expect((fit.course!.good, fit.courseDay, fit.route), (1, CourseDay.done, 'home'));
      expect(fit.today.kind, TodayKind.done);
      expect(daysBetween(todayDate(), fit.course!.due!), inInclusiveRange(2, 4));
      expect(fit.sessionTitle(log), 'Course workout');
      later(1);
      expect((fit.courseDay, fit.today.kind), (CourseDay.rest, TodayKind.rest));
      later(daysBetween(todayDate(), fit.course!.due!));
      expect((fit.courseDay, fit.today.title), (CourseDay.ask, 'Ready to train again?'));
    });

    test('every new move shows its three steps first, and a new exercise asks if you are ready', () {
      fit
        ..finishSetup()
        ..startCourse();
      expect((fit.guide!.phase, fit.guide!.seconds), (Phase.learn, 20));
      fit.guideSkip();
      expect((fit.guide!.phase, fit.guide!.counted), (Phase.work, true));
      fit.guideSkip();
      expect((fit.guide!.phase, fit.guide!.seconds), (Phase.rest, 75));
      tick(75);
      expect((fit.guide!.phase, fit.guide!.left), (Phase.again, 10));
      fit.guideWait(30);
      expect((fit.guide!.phase, fit.guide!.seconds), (Phase.rest, 30));
      tick(30);
      expect(fit.guide!.phase, Phase.again);
      tick(10);
      expect(fit.guide!.phase, Phase.learn);
      tick(20);
      expect((fit.guide!.phase, fit.currentExercise!.id), (Phase.work, 'vertical-row'));
      fit.guideSkip();
      fit.guideSkip();
      expect(fit.guide!.phase, Phase.learn, reason: 'who skips the break is ready');
      expect(fit.session!.course!.tough, {'vertical-row': 1});
    });

    test('make it easier leaves one set of the rest, stopping early asks nothing', () {
      fit.finishSetup();
      fit.course!
        ..step = 7
        ..learned.addAll([for (final m in fit.courseStepMoves(7)) m.ex.id]);
      fit.startCourse();
      expect([for (final e in fit.session!.exercises) e.sets.length], [2, 3, 2, 3, 2]);
      while (fit.guide!.phase != Phase.again) {
        fit.guide!.phase == Phase.work && fit.guide!.counted ? fit.guideSkip() : tick(5);
      }
      fit.courseEasier();
      expect([for (final e in fit.session!.exercises) e.sets.length], [2, 1, 1, 1, 1]);
      fit.endGuide(EndWhy.hard);
      expect(fit.session!.complete, isTrue);
      fit.saveAndExit();
      expect((fit.course!.good, fit.course!.last, fit.sessions.single.felt), (0, -1, -1));
    });

    test('when the first exercise goes badly, the others get a set less', () {
      fit.finishSetup();
      fit.course!
        ..step = 7
        ..learned.addAll([for (final m in fit.courseStepMoves(7)) m.ex.id]);
      fit.startCourse();
      for (var i = 0; i < 3; i++) {
        while (fit.guide!.phase != Phase.work) {
          tick(5);
        }
        fit.guideFewer(1);
      }
      expect([for (final e in fit.session!.exercises) e.sets.length], [2, 2, 1, 2, 1]);
    });

    test('sick pauses, better starts at half and builds up', () {
      fit
        ..setLevel(0)
        ..finishSetup();
      fit.course!
        ..step = 7
        ..learned.addAll([for (final m in fit.courseStepMoves(7)) m.ex.id]);
      fit.startCourse();
      fit.guideSkip();
      fit.endGuide(EndWhy.sick);
      expect((fit.session, fit.courseDay, fit.today.kind), (null, CourseDay.sick, TodayKind.sick));
      later(12);
      expect(fit.courseDay, CourseDay.sick);
      fit.courseBetter();
      expect(fit.courseDay, CourseDay.ready);
      final sets = <int>[];
      for (var i = 0; i < 5; i++) {
        sets.add(fit.coursePlan().exercises.first.sets.length);
        play(answer: 0);
        later(4);
        fit.courseYes(CourseSay.normal);
      }
      expect(sets, [1, 1, 1, 1, 2]);
      expect(fit.course!.lightUntil, isNull, reason: 'being sick is not time off');
    });

    test('sick before the first set still pauses the course', () {
      fit
        ..finishSetup()
        ..startCourse()
        ..endGuide(EndWhy.sick);
      expect((fit.session, fit.sessions.length, fit.courseDay), (null, 0, CourseDay.sick));
    });

    test('a workout left halfway is saved the next day, and what was left comes first', () {
      fit.finishSetup();
      fit.startCourse();
      fit.guideSkip();
      fit.guideSkip();
      fit.parkSession();
      expect(fit.today.kind, TodayKind.parked);
      final run = fit.session!.course!;
      final old = WorkoutSession.fromJson(jsonDecode(jsonEncode(fit.session!.toJson())) as Map<String, dynamic>);
      expect(old.course!.toJson(), run.toJson());
      final json = fit.session!.toJson();
      (json['cr'] as Map)['d'] = shiftDays(todayDate(), -1).toIso8601String();
      fit.session = WorkoutSession.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>);
      fit.courseTidy();
      expect((fit.session, fit.sessions.length, fit.course!.good), (null, 1, 0));
      expect(fit.sessions.single.exercises.single.id, 'wall-push-up');
      expect(fit.course!.left, ['vertical-row', 'assisted-squat', 'glute-bridge', 'knee-plank']);
      later(1);
      fit.courseYes(CourseSay.normal);
      expect([for (final m in fit.courseMoves(tired: const {})) m.ex.id],
          ['vertical-row', 'assisted-squat', 'glute-bridge', 'knee-plank', 'wall-push-up']);
    });

    test('yes and not yet', () {
      fit.finishSetup();
      play(answer: 0);
      later(4);
      fit.course!.step = 7;
      fit.course!.learned.addAll([for (final m in fit.courseStepMoves(7)) m.ex.id]);
      expect(fit.courseDay, CourseDay.ask);
      fit.courseYes(CourseSay.easy);
      expect([for (final m in fit.courseToday()) m.sets], everyElement(1));
      fit.courseYes(CourseSay.hard);
      expect([for (final m in fit.courseToday()) m.sets], [3, 4, 3, 4, 3]);
      fit.courseYes(CourseSay.normal);
      expect([for (final m in fit.courseToday()) m.sets], [2, 3, 2, 3, 2]);
      fit.courseWait(CourseWait.later);
      if (DateTime.now().hour < 21) {
        expect((fit.courseDay, fit.today.kind), (CourseDay.later, TodayKind.wait));
      } else {
        expect(fit.courseDay, CourseDay.moved, reason: 'three hours from now is tomorrow');
      }
      fit.course!
        ..due = todayDate()
        ..askAt = DateTime.now().subtract(const Duration(minutes: 1));
      expect(fit.courseDay, CourseDay.ask);
      fit.courseWait(CourseWait.tired);
      expect((fit.courseDay, fit.today.title), (CourseDay.tired, 'One more rest day'));
      fit.courseWait(CourseWait.busy);
      expect((fit.courseDay, fit.today.title), (CourseDay.moved, 'Moved to tomorrow'));
      later(1);
      expect(fit.courseDay, CourseDay.ask);
      fit.courseSick();
      expect(fit.courseDay, CourseDay.sick);
    });

    test('free days decide when, and a missed day waits for the next one', () {
      void only(int day) => fit.setFreeWeek(FreeWeek([
            for (var d = 0; d < 7; d++) d == day ? const [(from: 600, to: 660)] : const [],
          ]));
      only(todayDate().weekday - 1);
      fit.finishSetup();
      play(answer: 0);
      expect(daysBetween(todayDate(), fit.course!.due!), 7);
      later(8);
      expect((fit.courseDay, fit.courseNext), (CourseDay.ask, todayDate()));
      only(shiftDays(todayDate(), -1).weekday - 1);
      expect((fit.courseDay, daysBetween(todayDate(), fit.courseNext)), (CourseDay.rest, 6));
      expect(fit.isCourseDay(shiftDays(todayDate(), 6)), isTrue);
      expect(fit.restOn(shiftDays(todayDate(), 3)), isTrue);
    });

    test('QA-038 the next day is one on which the muscles have rested', () {
      if (DateTime.now().hour < 8) return;
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 0, to: 24 * 60)]]));
      fit.finishSetup();
      play(answer: 0);
      void sleptBadly() {
        for (var i = 0; i < 4; i++) {
          final end = shiftDays(todayDate(), -i).add(const Duration(hours: 7));
          final start = end.subtract(const Duration(hours: 4));
          fit.healthNights[HealthMetrics.dayKey(end)] =
              SleepNight(start: start, end: end, parts: [(stage: SleepStage.light, start: start, end: end)]);
        }
        fit.notifyListeners();
      }

      sleptBadly();
      later(2);
      sleptBadly();
      fit.course!.due = todayDate();
      expect(fit.courseDay, CourseDay.rest);
      expect(fit.courseNext.isAfter(todayDate()), isTrue, reason: 'a rest day is never its own next day');
      expect(fit.isCourseDay(todayDate()), isFalse, reason: 'no reminder on a rest day');
      final next = daysBetween(todayDate(), fit.courseNext);
      expect(next, inInclusiveRange(1, 3));
      later(next);
      expect((fit.courseDay, fit.courseNext), (CourseDay.ask, todayDate()), reason: 'and on that day it does ask');
      expect(fit.courseNextLine, contains(t.noteToday));
    });

    test('QA-038 rested by the free time of today means later today, not a rest day', () {
      final now = DateTime.now();
      if (now.hour >= 22) return;
      final from = now.hour * 60 + now.minute + 90;
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: from, to: 24 * 60)]]));
      fit.finishSetup();
      play(answer: 0);
      final done = fit.sessions.removeLast().toJson();
      final seen = <CourseDay>{};
      for (var hours = 100.0; hours > 20; hours -= 0.5) {
        final at = now.subtract(Duration(minutes: (hours * 60).round()));
        fit.sessions
          ..clear()
          ..add(LoggedSession.fromJson({...done, 'd': at.toIso8601String()}));
        fit.course!.due = todayDate();
        fit.notifyListeners();
        final day = fit.courseDay, today = fit.today;
        seen.add(day);
        expect(day == CourseDay.rest, fit.courseNext.isAfter(todayDate()), reason: '$hours h after the workout');
        if (day != CourseDay.later) continue;
        expect((today.kind, today.title), (TodayKind.wait, 'Later today'));
        expect(today.line, contains(t.clockTime(atClock(todayDate(), from ~/ 60, from % 60))));
        expect(fit.isCourseDay(todayDate()), isTrue, reason: 'the reminder of today stays');
      }
      expect(seen, {CourseDay.ask, CourseDay.later, CourseDay.rest});
    });

    test('a short free time gets a shorter workout', () {
      fit.finishSetup();
      fit.course!.step = 47;
      final long = fit.secondsFor(fit.coursePlan().exercises);
      expect(long, greaterThan(1500));
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 600, to: 620)]]));
      final short = fit.coursePlan();
      expect(fit.secondsFor(short.exercises), lessThanOrEqualTo(1200));
      expect(short.exercises.length, greaterThanOrEqualTo(5));
    });

    test('tired abs: nothing that uses them, even a little, and the rest stays', () {
      fit
        ..toggleItem('home', 'bigtable')
        ..finishSetup();
      fit.course!.step = 22;
      final normal = [for (final m in fit.courseMoves()) m.ex.id];
      expect(normal, containsAll(['incline-push-up', 'plank-hold', '6YUfHPL']));
      final now = DateTime.now().subtract(const Duration(hours: 3));
      fit.sessions.add(LoggedSession(now, 2400, [
        for (final id in ['TFqbd8t', 'RqOtqD7', 'curl-up'])
          LoggedExercise(id, id, 'abdomen', [for (var i = 0; i < 5; i++) LoggedSet(20, 0)]),
      ]));
      final moves = fit.courseMoves();
      for (final m in moves) {
        expect(muscleShares(m.ex).keys, isNot(contains('abdomen')), reason: m.ex.name);
      }
      expect([for (final m in moves) m.ex.id], containsAll(['incline-row', '6YUfHPL', 'single-leg-glute-bridge']));
      expect(moves.length, greaterThanOrEqualTo(4));
      expect({for (final m in moves) m.ex.id}.length, moves.length);
    });

    test('skipped twice means another one, a swap stays, and can be undone', () {
      fit.finishSetup();
      final c = fit.course!..step = 22;
      expect([for (final m in fit.courseMoves()) m.ex.id], contains('plank-hold'));
      c.skips['plank-hold'] = 2;
      final other = fit.courseMoves().last;
      expect((other.ex.id != 'plank-hold', other.ex.primary), (true, 'abdomen'));
      c.skips.clear();
      final squat = fit.courseMoves().firstWhere((m) => m.slot == CourseSlot.legs);
      final to = fit.courseSwaps(squat.ex).first;
      expect(to.primary, 'quads');
      fit.swapCourse(squat, to.id);
      final now = fit.courseMoves().firstWhere((m) => m.base == squat.base);
      expect(now.ex.id, to.id);
      fit.swapCourse(now, squat.base);
      expect(fit.courseMoves().firstWhere((m) => m.slot == CourseSlot.legs).ex.id, squat.ex.id);
    });

    test('a swap and a skip inside the workout are learned', () {
      fit.finishSetup();
      fit.startCourse();
      expect(fit.guideSwapTo, isNull, reason: 'nothing for the chest is as easy as a wall push-up');
      while (fit.currentExercise!.id != 'assisted-squat') {
        fit.currentExercise!.id == 'vertical-row' ? fit.guidePass() : fit.guideSkip();
      }
      final to = fit.guideSwapTo!;
      expect(canDoWith(to, fit.gear['home']!, 'home'), isTrue);
      fit.guideSwap();
      expect(fit.currentExercise!.id, to.id);
      expect(fit.currentExercise!.sets.length, 1);
      while (!fit.session!.complete) {
        if (fit.guide!.phase == Phase.work && !fit.guide!.counted) {
          tick(fit.guide!.seconds + 1);
        } else {
          final g = fit.guide;
          fit.guideSkip();
          if (!fit.session!.complete && identical(fit.guide, g)) tick(4);
        }
      }
      fit.courseAnswer(0);
      expect(fit.course!.liked, {'assisted-squat': to.id});
      expect(fit.course!.skips, {'vertical-row': 1});
    });

    test('results win: too easy with half the reps does not go up', () {
      fit.finishSetup();
      play(answer: 1, part: 0.5);
      final c = fit.course!;
      expect(c.skill['wall-push-up'], lessThan(1));
    });

    test('a workout of your own counts partly', () {
      fit.finishSetup();
      final moves = fit.courseStepMoves(1);
      void own(Iterable<String> ids) {
        fit.startPicking();
        ids.forEach(fit.togglePick);
        fit.startSession();
        while (!fit.session!.complete) {
          final g = fit.guide;
          fit.guideSkip();
          if (!fit.session!.complete && identical(fit.guide, g)) tick(4);
        }
      }

      own([for (final m in moves.take(2)) m.ex.id]);
      expect((fit.couldCount, fit.session!.course), (false, null));
      fit.saveAndExit();
      expect(fit.course!.count, 0);
      own([for (final m in moves.take(4)) m.ex.id]);
      expect(fit.couldCount, isTrue);
      fit.countForCourse();
      expect((fit.couldCount, fit.course!.good, fit.courseDay), (false, 1, CourseDay.done));
      expect(fit.course!.learned, {for (final m in moves.take(4)) m.ex.id});
      fit.saveAndExit();
      expect(fit.course!.count, 1);
    });

    test('a person of 70 starts gentler, and never gets too much', () {
      fit.profile
        ..age = 70
        ..heightCm = 175;
      fit.finishSetup();
      final c = fit.course!;
      expect((c.easeAt(kPartSteps), c.easeAt(kPartSteps + 1)), (-2, -1.5));
      final first = fit.courseToday().first;
      expect((first.sets, first.seconds, first.rest), (1, 17, 90));
      c
        ..step = 95
        ..best = 95
        ..count = 95;
      expect(fit.courseDaysAWeek, 2, reason: 'the muscles need three days of rest');
      for (final say in CourseSay.values) {
        expect(fit.courseMoves(say: say).map((m) => m.sets), everyElement(inInclusiveRange(1, 3)), reason: say.name);
      }
      fit.profile.age = 30;
      expect(fit.courseDaysAWeek, 4);
      c.learned.addAll([for (final m in fit.courseMoves()) m.ex.id]);
      expect(fit.courseMoves(say: CourseSay.hard).map((m) => m.sets), contains(greaterThan(3)));
      fit.profile.age = 15;
      expect((fit.courseDaysAWeek, fit.courseSplit), (3, CourseSplit.whole));
    });

    LoggedSession done(int ago, {int? course, List<String> ids = const ['wall-push-up'], int sets = 2}) =>
        LoggedSession(DateTime.now().subtract(Duration(days: ago)),
            math.min(900, DateTime.now().difference(todayDate()).inSeconds), [
          for (final id in ids)
            LoggedExercise(id, id, fit.exerciseById(id)!.primary, [for (var i = 0; i < sets; i++) LoggedSet(8, 0)]),
        ])
          ..course = course;

    test('five steady weeks bring an easy week, and so do many workouts without a step up', () {
      fit.finishSetup();
      final made = shiftDays(todayDate(), -70);
      Course at(int step) => fit.course = Course(made: made)
        ..step = step
        ..best = step
        ..count = 30
        ..due = todayDate()
        ..up = shiftDays(todayDate(), -2);
      at(25);
      final into = todayDate().difference(fit.weekStartOf(todayDate())).inDays;
      for (var week = 1; week <= 5; week++) {
        for (var i = 0; i < 3; i++) {
          fit.sessions.add(done(into + week * 7 - i * 2, course: 25));
        }
      }
      fit.notifyListeners();
      final full = fit.courseMoves(tired: const {}).first.sets;
      fit.courseTidy();
      expect(fit.course!.easyWeek, fit.weekStartOf(todayDate()));
      expect(fit.courseMoves(tired: const {}).first.sets, full - 1);
      fit.sessions.removeAt(4);
      fit.notifyListeners();
      at(25);
      fit.courseTidy();
      expect(fit.course!.easyWeek, fit.weekStartOf(todayDate()), reason: 'two workouts a week are steady too');
      fit.sessions.removeAt(4);
      fit.notifyListeners();
      at(25);
      fit.courseTidy();
      expect(fit.course!.easyWeek, isNull, reason: 'one week had only one workout');

      fit.sessions.clear();
      for (var i = 0; i < 7; i++) {
        fit.sessions.add(done(2 + i * 3, course: 25));
      }
      at(25).up = shiftDays(todayDate(), -30);
      fit.courseTidy();
      expect(fit.course!.easyWeek, isNull);
      fit.sessions.add(done(25, course: 25));
      fit.notifyListeners();
      fit.courseTidy();
      expect(fit.course!.easyWeek, fit.weekStartOf(todayDate()), reason: '8 workouts and still the same step');
      at(10).up = shiftDays(todayDate(), -30);
      fit.courseTidy();
      expect(fit.course!.easyWeek, isNull, reason: 'the start is easy anyway');
    });

    test('the muscles that got the least come first, and a favourite wins', () {
      fit.finishSetup();
      final c = fit.course!
        ..step = 22
        ..best = 22;
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) d % 4 == 0 && d < 5 ? const [(from: 600, to: 720)] : const []]));
      const big = {'chest', 'back', 'quads', 'glutes', 'hamstrings'};
      String small() =>
          fit.courseMoves(tired: const {}).firstWhere((m) => m.slot != CourseSlot.core && !big.contains(m.ex.primary)).ex.primary;
      c.count = 1;
      expect(small(), 'calves');
      fit.sessions.add(done(4, ids: ['bJYHBIN'], sets: 4));
      fit.notifyListeners();
      expect(small(), 'biceps', reason: 'the calves had their sets this week');
      fit.sessions.clear();
      fit.sessions.add(done(9, ids: ['bJYHBIN'], sets: 4));
      fit.notifyListeners();
      expect(small(), 'calves', reason: 'that was too long ago');
      fit.setFreeWeek(const FreeWeek());

      String again(int day) {
        c.count = day * 2 + 1;
        expect(fit.courseSplit, CourseSplit.lower);
        return fit.courseMoves(tired: const {}).where((m) => m.slot == CourseSlot.legs).elementAt(1).ex.id;
      }

      c
        ..step = 62
        ..best = 62;
      final most = ownHardness('bulgarian-split-squat')! * 1.1;
      final ids = [
        for (final id in kCourseSeconds[CourseSlot.legs]!)
          if (fit.exerciseById(id) case final e? when canDoWith(e, fit.gear['home']!, 'home'))
            if ((fit.hardnessOf(e) ?? 0) <= most) id,
      ];
      final before = [for (var day = 0; day < 60; day++) again(day)];
      final loved = ids.lastWhere((id) => !before.contains(id));
      fit.favorites[loved] = true;
      fit.notifyListeners();
      for (var day = 0; day < 60; day++) {
        day.isEven ? expect(again(day), loved) : expect(again(day), before[day], reason: 'the other turn stays free');
      }
    });

    test('outdoors without a mat it stays off the ground where it can', () {
      fit
        ..toggleSpot('outdoors')
        ..toggleSpot('home')
        ..finishSetup();
      expect(fit.courseSpot, 'outdoors');
      expect(fit.gear['outdoors'], isEmpty);
      fit.course!
        ..step = 62
        ..best = 62;
      final c = fit.course!;
      List<({Enum place, int turn, CourseMove move, Set<String> beside})> all() {
        final out = <({Enum place, int turn, CourseMove move, Set<String> beside})>[];
        for (var n = 0; n < 240; n++) {
          c.count = n;
          final day = n ~/ 2, list = fit.courseMoves(tired: const {});
          for (final (i, m) in list.indexed) {
            if (i < 2 || m.slot == CourseSlot.core) continue;
            final beside = {for (final x in list) if (x != m) moveFamily(x.ex.name)};
            if (i < 4) {
              out.add((place: m.slot, turn: day ~/ 30 * 2 + (day + m.slot.index) % 2, move: m, beside: beside));
            } else {
              final place = CourseExtra.values.firstWhere((x) => fit.coursePools[x]!.contains(m.base));
              out.add((place: place, turn: day ~/ 10, move: m, beside: beside));
            }
          }
        }
        return out;
      }

      final bare = all().where((x) => isOnFloor(x.move.ex.id)).toList(), many = all().length;
      expect(bare.length, lessThan(many * 0.4));
      for (final x in bare.where((x) => x.turn % 3 != 2)) {
        final standing = fit.coursePools[x.place]!
            .where((id) => !isOnFloor(id))
            .map((id) => fit.exerciseById(id)!)
            .where((e) => !x.beside.contains(moveFamily(e.name)));
        expect(standing.where((e) => canDoWith(e, const {}, 'outdoors') && (fit.hardnessOf(e) ?? 0) < 4), isEmpty,
            reason: '${x.place} ${x.turn} ${x.move.ex.name}');
      }
      fit.toggleItem('outdoors', 'mat');
      expect(all().where((x) => isOnFloor(x.move.ex.id)).length, greaterThan(bare.length));
    });

    test('time off is noticed once', () {
      fit.finishSetup();
      play(answer: 0);
      fit.course!
        ..step = 30
        ..best = 30;
      later(50);
      expect((fit.course!.step, fit.course!.quick), (10, 30));
      fit.courseTidy();
      expect(fit.course!.step, 10);
      expect(fit.courseDay, CourseDay.ask);
    });

    test('pausing gives Home back, and a short pause changes nothing', () {
      fit.finishSetup();
      play(answer: 1);
      fit.setCourseOff(true);
      expect((fit.courseOn, fit.today.kind == TodayKind.course), (false, false));
      later(6);
      fit.course!.step = 9;
      fit.setCourseOff(false);
      expect((fit.course!.step, fit.courseLight, fit.courseDay), (9, false, CourseDay.ask));
      fit.restartCourse();
      expect((fit.course!.step, fit.course!.count, fit.sessions.length), (1, 0, 1));
    });

    test('a routine of today shows on a rest day of the course', () {
      fit.finishSetup();
      final id = fit.createRoutine('Mine');
      fit.routines.firstWhere((r) => r.id == id).exerciseIds.addAll(['I4hDWkc', '6YUfHPL']);
      fit.assignRoutineToDay(DateTime.now().weekday, id);
      expect(fit.today.kind, TodayKind.course);
      play(answer: 0);
      later(1);
      fit.assignRoutineToDay(DateTime.now().weekday, id);
      expect((fit.courseDay, fit.today.kind), (CourseDay.rest, TodayKind.plan));
    });

    test('QA-069q a workout of your own on a rest day of the course is done for today', () {
      fit.finishSetup();
      play(answer: 0);
      later(1);
      expect((fit.courseDay, fit.today.kind), (CourseDay.rest, TodayKind.rest));
      final next = fit.courseNextLine;
      fit.startStretch();
      walk();
      fit.saveAndExit();
      expect((fit.sessions.length, fit.today.kind), (2, TodayKind.rest), reason: 'a stretch is not a workout');
      fit.startWithExercise('I4hDWkc');
      walk();
      fit.saveAndExit();
      final today = fit.today;
      expect((today.kind, today.title, today.line), (TodayKind.done, t.doneToday, next));
      expect(today.logged!.exercises.single.id, 'I4hDWkc');
      fit.deleteSession(today.logged!);
      expect(fit.today.kind, TodayKind.rest);
    });

    test('everything survives a restart, in the middle of a workout too', () {
      fit.finishSetup();
      fit.startCourse();
      fit.guideSkip();
      fit.guideSkip();
      final json = jsonEncode(fit.toJson());
      fit.resetAllData();
      expect(fit.course, isNull);
      fit.loadFromStore(jsonDecode(json) as Map<String, dynamic>);
      expect((fit.course!.step, fit.session!.course!.step), (1, 1));
      fit.resumeSession();
      walk();
      fit.courseAnswer(0);
      expect(fit.course!.good, 1);
    });

    test('QA-061 closed at "How was it?", the question comes back and the workout counts', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      final sets = fit.session!.summarySets;
      reopen();
      expect((fit.isSessionComplete, fit.session!.summarySets, fit.sessions.length), (true, sets, 1));
      expect(fit.filedSession, same(fit.sessions.single));
      fit.courseAnswer(1);
      expect((fit.session, fit.route, fit.sessions.single.felt), (null, 'home', 1));
      expect((fit.course!.count, fit.course!.good, fit.course!.last), (1, 1, 1));
      expect(fit.course!.due!.isAfter(todayDate()), isTrue);
      reopen();
      expect((fit.session, fit.sessions.length, fit.course!.count, fit.courseDay), (null, 1, 1, CourseDay.done));
      expect(fit.course!.toJson().containsKey('open'), isFalse);
    });

    test('QA-162 a restore that is taken back closes "How was it?" of the workout that is not there', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      Map<String, dynamic> copy() => jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      final backup = copy();
      fit.courseAnswer(1);
      fit.deleteSession(fit.sessions.single);
      final before = copy();
      expect(fit.tryApplyBackup(backup, previous: before), isTrue);
      expect((fit.isSessionComplete, fit.sessions.length), (true, 1));
      fit.applyBackup(before);
      expect((fit.session, fit.filedSession, fit.route), (null, null, 'home'));
      expect((fit.sessions.length, fit.course!.count), (0, 1));
      fit.applyBackup(backup);
      expect((fit.isSessionComplete, fit.sessions.length, fit.course!.count), (true, 1, 0));
      fit.courseAnswer(1);
      expect((fit.session, fit.sessions.length, fit.course!.count), (null, 1, 1));
    });

    test('QA-200 "Keep training" goes on when a folder sync or a restore comes in between', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      fit
        ..continueSession()
        ..addExerciseToSession('jump-rope');
      tick(30);
      fit.toggleSessionPause();
      final live = fit.session!;
      Map<String, dynamic> copy() => jsonDecode(jsonEncode(fit.backupState())) as Map<String, dynamic>;
      final sets = live.exercises.fold<int>(0, (n, e) => n + e.sets.where((x) => x.done).length);
      expect(sets, greaterThan(4));
      fit.applyBackup(copy());
      expect((identical(fit.session, live), fit.route, fit.sessions.length), (true, 'session', 0));
      fit.parkSession();
      fit.applyBackup(copy());
      expect((identical(fit.session, live), fit.sessions.length, fit.toJson().containsKey('live')), (true, 0, true));
      fit
        ..resumeSession()
        ..endGuide(EndWhy.just)
        ..saveAndExit();
      expect((fit.sessions.length, fit.sessions.single.course, fit.course!.count), (1, 1, 1));
      expect(fit.sessions.single.exercises.length, 6);
    });

    test('QA-200b a backup of the end of a workout, restored while you keep training, does not double it', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      final asked = jsonDecode(jsonEncode(fit.backupState())) as Map<String, dynamic>;
      fit
        ..continueSession()
        ..addExerciseToSession('jump-rope');
      tick(30);
      fit
        ..parkSession()
        ..applyBackup(asked);
      expect((fit.midWorkout, fit.sessions.length), (true, 1));
      fit
        ..resumeSession()
        ..endGuide(EndWhy.just)
        ..saveAndExit();
      expect((fit.sessions.length, fit.sessions.single.exercises.length, fit.course!.count), (1, 6, 1));
    });

    test('QA-201 "How was it?" answered on another device closes here and counts once', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      Map<String, dynamic> copy() => jsonDecode(jsonEncode(fit.backupState())) as Map<String, dynamic>;
      final asked = copy();
      fit.courseAnswer(1);
      final answered = copy(), right = jsonEncode(fit.course!.toJson());
      fit.resetAllData();
      fit.applyBackup(asked);
      expect((fit.isSessionComplete, fit.course!.count), (true, 0));
      fit.applyBackup(answered);
      expect((fit.session, fit.filedSession, fit.route), (null, null, 'home'));
      expect((fit.sessions.length, fit.sessions.single.felt, jsonEncode(fit.course!.toJson())), (1, 1, right));

      fit.resetAllData();
      fit.applyBackup(asked);
      final other = copy();
      (other['course'] as Map)
        ..remove('open')
        ..['spot'] = 'home';
      fit.applyBackup(other);
      expect((fit.isSessionComplete, fit.course!.count), (true, 0), reason: 'nobody answered it yet');
      expect(fit.course!.toJson().containsKey('open'), isTrue);
      fit.courseAnswer(1);
      expect((fit.session, fit.sessions.length, fit.course!.count), (null, 1, 1));
    });

    test('QA-079b a workout started from a shortcut while "How was it?" is open does not lose the course workout', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      reopen();
      final done = fit.sessions.single;
      fit.startWithExercise('I4hDWkc');
      expect((fit.course!.count, fit.isSessionActive, fit.session!.course), (1, true, null));
      fit
        ..guideSkip()
        ..endGuide(EndWhy.just)
        ..saveAndExit();
      expect((fit.sessions.length, fit.course!.count), (2, 1));
      expect(fit.sessions.where((s) => s.course != null).single, same(done));
      reopen();
      expect((fit.session, fit.sessions.length, fit.course!.count, fit.courseDay), (null, 2, 1, CourseDay.done));
    });

    test('QA-061 keep training after the question came back, and a damaged copy of it, lose nothing', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      reopen();
      fit
        ..continueSession()
        ..addExerciseToSession('jump-rope');
      tick(30);
      reopen();
      expect((fit.sessionPaused, fit.sessions.length, fit.course!.toJson().containsKey('open')), (true, 0, false));
      fit
        ..resumeSession()
        ..endGuide(EndWhy.just)
        ..saveAndExit();
      expect((fit.sessions.single.exercises.length, fit.sessions.single.course, fit.course!.count), (6, 1, 1));
      final json = fit.course!.toJson()..['open'] = {'c': true, 'ex': 5};
      expect((Course.fromJson(json)!.open, Course.fromJson(json)!.count), (null, 1));
    });

    test('QA-061 opened again the day after, it counts without an answer, from the day it was done', () {
      fit
        ..finishSetup()
        ..startCourse();
      walk();
      final data = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      final was = shiftDays(todayDate(), -1);
      final open = (data['course'] as Map)['open'] as Map;
      (open['cr'] as Map)['d'] = was.toIso8601String();
      open['ld'] = atClock(was, 20, 0).toIso8601String();
      ((data['sessions'] as List).single as Map)['d'] = atClock(was, 20, 0).toIso8601String();
      fit.resetAllData();
      fit.loadFromStore(data);
      expect((fit.session, fit.route, fit.course!.count, fit.sessions.single.felt), (null, 'home', 1, null));
      expect(daysBetween(was, fit.course!.due!), inInclusiveRange(2, 4));
      expect(fit.sessions.single.dayKey, was);
    });

    test('QA-062 a workout counts for the course once, also when you keep training', () {
      fit.finishSetup();
      fit.startPicking();
      for (final m in fit.courseStepMoves(1).take(4)) {
        fit.togglePick(m.ex.id);
      }
      fit.startSession();
      walk();
      fit
        ..countForCourse()
        ..continueSession()
        ..addExerciseToSession('jump-rope');
      tick(30);
      fit.finishSession();
      expect((fit.sessions.single.course, fit.couldCount, fit.courseDay), (1, false, CourseDay.done));
      fit
        ..countForCourse()
        ..saveAndExit();
      expect((fit.course!.count, fit.sessions.length), (1, 1));
    });

    test('QA-062 a course workout opened again the same day stays one, with its answer', () {
      fit.finishSetup();
      play(answer: 1);
      final skill = {...fit.course!.skill};
      fit
        ..resumeLoggedSession(fit.sessions.single)
        ..addExerciseToSession('jump-rope');
      tick(30);
      fit
        ..finishSession()
        ..saveAndExit();
      final s = fit.sessions.single;
      expect((s.course, s.felt, s.level, s.exercises.length), (1, 1, null, 6));
      expect((fit.course!.count, fit.courseDay, fit.today.kind), (1, CourseDay.done, TodayKind.done));
      expect(fit.course!.skill, skill);
    });

    test('QA-064 opening an old workout again does not make the course harder', () {
      fit.finishSetup();
      final m = fit.courseStepMoves(1).first;
      fit.sessions.add(LoggedSession(atClock(shiftDays(todayDate(), -20), 12, 0), 600, [
        LoggedExercise(m.ex.id, m.ex.name, m.ex.primary, [LoggedSet(30, 0), LoggedSet(30, 0)]),
      ]));
      for (var i = 0; i < 5; i++) {
        fit
          ..resumeLoggedSession(fit.sessions.single)
          ..finishSession()
          ..saveAndExit();
      }
      expect(fit.course!.skill, isEmpty);
    });

    Map<String, dynamic> leftBehind() {
      fit
        ..finishSetup()
        ..startCourse()
        ..guideSkip()
        ..guideSkip()
        ..parkSession();
      final data = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>, live = data['live'] as Map;
      final was = shiftDays(todayDate(), -1);
      (live['cr'] as Map)['d'] = was.toIso8601String();
      live['ld'] = atClock(was, 18, 0).toIso8601String();
      fit.resetAllData();
      return data;
    }

    test('QA-068 a workout left halfway yesterday is closed when the app starts', () {
      fit.loadFromStore(leftBehind());
      expect((fit.session, fit.route, fit.sessions.length, fit.course!.count), (null, 'home', 1, 1));
      expect(fit.sessions.single.dayKey, shiftDays(todayDate(), -1));
      expect(fit.course!.left, ['vertical-row', 'assisted-squat', 'glute-bridge', 'knee-plank']);
      expect(fit.course!.due, todayDate());
      expect(fit.courseDoneToday, isFalse);
    });

    test('QA-068 a workout left halfway without a time for its last set stays on its day', () {
      final data = leftBehind();
      (data['live'] as Map).remove('ld');
      fit.loadFromStore(data);
      expect((fit.session, fit.sessions.single.dayKey, fit.course!.count), (null, shiftDays(todayDate(), -1), 1));
    });

    test('QA-068 an app that stays open notices the new day and missed weeks', () {
      final data = leftBehind();
      fit
        ..finishSetup()
        ..startCourse()
        ..guideSkip()
        ..guideSkip()
        ..parkSession();
      fit.rollNutritionDay();
      expect(fit.session, isNotNull, reason: 'left a moment ago, around midnight it goes on');
      final left = WorkoutSession.fromJson((data['live'] as Map).cast<String, dynamic>());
      final last = left.lastDoneAt;
      fit.session = left..lastDoneAt = DateTime.now().subtract(const Duration(minutes: 50));
      fit.rollNutritionDay();
      expect(fit.session, same(left), reason: 'from yesterday, but the last set was within the hour');
      left.lastDoneAt = last;
      fit.rollNutritionDay();
      expect((fit.session, fit.sessions.length, fit.course!.count), (null, 1, 1));
      final was = fit.sessions.removeLast().toJson();
      fit.sessions.add(LoggedSession.fromJson({...was, 'd': shiftDays(todayDate(), -30).toIso8601String()}));
      fit.rollNutritionDay();
      expect((fit.course!.log.last[1], fit.course!.log.last[2]), ('missed', 30));
      fit.rollNutritionDay();
      expect(fit.course!.log.where((l) => l[1] == 'missed'), hasLength(1));
    });

    test('QA-067 a free time after midnight belongs to the evening before', () {
      dayCutoffHour = 6;
      addTearDown(() => dayCutoffHour = 0);
      fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 5 * 60 + 55, to: 7 * 60)]]));
      fit.finishSetup();
      play(answer: 0);
      final at = atClock(todayDate(), 5, 55), now = DateTime.now();
      expect(at.day, isNot(todayDate().day));
      if (at.isAfter(now)) expect(fit.courseAsks, at, reason: 'only skipped from 5:55 to 6:00');
      expect(fit.courseNextLine, contains('5:55'));
    });

    test('every step works in every place, with nothing at all or with everything', () {
      final dice = math.Random(3);
      for (final spot in kSpots) {
        for (final items in [<String>{}, kSpotStart[spot]!.toSet(), kItems.toSet(), {for (final i in kItems) if (dice.nextBool()) i}]) {
          for (final s in [...fit.gear.keys]) {
            fit.gear.remove(s);
          }
          fit.gear[spot] = items;
          if (fit.course == null) fit.makeCourse();
          for (var n = 1; n <= 130; n++) {
            fit.course!
              ..step = n
              ..count = n;
            final moves = fit.courseMoves(tired: const {}), steps = fit.courseStepMoves(n);
            expect(steps.length, 5, reason: '$spot $n');
            expect({for (final m in moves) m.ex.id}.length, moves.length, reason: '$spot $n twice');
            expect(moves.length, inInclusiveRange(5, 8), reason: '$spot $n');
            for (final m in [...moves, ...steps]) {
              expect(canDoWith(m.ex, items, spot), isTrue, reason: '$spot $n ${m.ex.name}');
              expect(m.sets, inInclusiveRange(1, 5));
              expect(m.seconds, inInclusiveRange(10, 60));
              expect(m.rest, inInclusiveRange(60, 120));
            }
          }
        }
      }
    });

    test('four years of training stay inside the limits', () {
      fit.finishSetup();
      final dice = math.Random(11);
      var steps = 1, gap = 0;
      for (var w = 0; w < 260; w++) {
        if (fit.courseDay != CourseDay.ready) fit.courseYes(CourseSay.values[dice.nextInt(3)]);
        final plan = fit.coursePlan();
        expect(plan.exercises.length, greaterThanOrEqualTo(3), reason: 'workout $w');
        expect(fit.secondsFor(plan.exercises), lessThanOrEqualTo(7200));
        final now = DateTime.now().subtract(const Duration(hours: 1));
        final felt = dice.nextInt(10) < 6 ? 0 : (dice.nextInt(3) == 0 ? -1 : 1);
        final s = LoggedSession(now, 1800, [
          for (final e in plan.exercises)
            LoggedExercise(e.id, e.name, e.primary, [for (final st in e.sets) st.logged]),
        ])
          ..course = fit.course!.step
          ..felt = felt;
        fit.sessions.add(s);
        fit.course!
          ..finish(result(answer: felt, did: {for (final e in plan.exercises) e.id: dice.nextInt(6) == 0 ? 0.8 : 1}),
              pace: 2, now: now)
          ..saidOn = null
          ..say = null;
        fit.course!.due = shiftDays(todayDate(), 2);
        gap = 2 + dice.nextInt(3);
        later(gap);
        while (fit.sessions.length > 12) {
          fit.sessions.removeAt(0);
        }
        expect(fit.course!.step, greaterThanOrEqualTo(steps));
        steps = fit.course!.step;
      }
      expect(steps, greaterThan(50));
      for (final v in fit.course!.skill.values) {
        expect(v, inInclusiveRange(0.7, 1.4));
      }
    });
  });

  test('a night of three hours makes it an easy day, a short one a shorter workout', () {
    fit.resetAllData();
    fit.toggleSpot('home');
    fit.finishSetup();
    fit.course!
      ..step = 7
      ..count = 3
      ..due = todayDate();
    final today = todayDate();
    void sleep(int ago, double hours) {
      final end = shiftDays(today, -ago).add(const Duration(hours: 7));
      final start = end.subtract(Duration(minutes: (hours * 60).round()));
      fit.healthNights[HealthMetrics.dayKey(end)] =
          SleepNight(start: start, end: end, parts: [(stage: SleepStage.light, start: start, end: end)]);
      fit.notifyListeners();
    }

    for (var i = 0; i <= 40; i++) {
      final day = shiftDays(today, -i);
      (fit.healthByDay[HealthMetric.hrv] ??= {})[HealthMetrics.dayKey(day)] = [50.0 + i % 3];
    }
    expect((fit.readyToday?.score, fit.courseDay), (null, CourseDay.ask), reason: 'no sleep, no score');
    for (var i = 0; i <= 40; i++) {
      sleep(i, 8);
    }
    expect((fit.readyToday!.score!.call, fit.courseDay), (ReadyCall.hard, CourseDay.ask));
    fit.course!.learned.addAll([for (final m in fit.courseMoves()) m.ex.id]);
    expect(fit.courseMoves().map((m) => m.sets), [2, 3, 2, 3, 2]);
    sleep(0, 5.5);
    expect((fit.readyToday!.score!.call, fit.courseDay), (ReadyCall.easy, CourseDay.ask));
    expect(fit.courseMoves().map((m) => m.sets), [1, 2, 1, 2, 1]);
    sleep(0, 3);
    expect((fit.readyToday!.score!.call, fit.courseDay), (ReadyCall.rest, CourseDay.easy));
    expect(fit.today.kind, TodayKind.easy);
    for (final id in ['I4hDWkc', 'plank-hold']) {
      fit.sessions.add(LoggedSession(DateTime.now(), 1, [LoggedExercise(id, id, 'chest', [LoggedSet(10, 0)])]));
      fit.notifyListeners();
      expect((fit.today.kind, fit.today.logged!.exercises.single.id), (TodayKind.done, id),
          reason: 'QA-168 an own workout on an easy day is done for today, the last one opens');
    }
    fit.sessions.clear();
    fit.notifyListeners();
    fit.courseYes(CourseSay.normal);
    expect((fit.courseDay, fit.today.kind), (CourseDay.ready, TodayKind.course), reason: 'you decide');
    expect(fit.courseMoves().map((m) => m.sets), [1, 2, 1, 2, 1]);
  });

  test('QA-440 after a long break the repeated steps stay where they were, also when the app is opened again', () {
    final c = fresh();
    for (var i = 0; i < 160; i++) {
      c.finish(result(answer: i % 12 < 3 ? -1 : 0), pace: 1, now: _noon);
    }
    final was = c.step, places = [for (var n = 1; n <= was; n++) c.stepAt(n).at];
    expect(c.shifts.length, greaterThan(3));
    expect(places.last, lessThan(was - 3));
    for (final days in [40, 120]) {
      c.missed(days, _noon);
      final again = Course.fromJson(jsonDecode(jsonEncode(c.toJson())))!;
      expect([for (var n = 1; n <= was; n++) again.stepAt(n).at], places, reason: '$days days');
      expect(jsonEncode(again.toJson()), jsonEncode(c.toJson()));
    }
  });

  test('QA-445 a damaged line in the log never gives an impossible step', () {
    for (final odd in [1e300, -1e300, 99999999999, -7]) {
      for (var at = 0; at < 4; at++) {
        final c = Course.fromJson(jsonDecode(jsonEncode({
          'made': _noon.toIso8601String(),
          'at': 5,
          'log': [
            [99999999999, 'missed', 30, ...[for (var i = 0; i < 4; i++) i == at ? odd : 7]],
          ],
        })))!
          ..setRight(_noon);
        expect(c.log, isEmpty);
        expect(c.step, inInclusiveRange(1, 100000), reason: '$odd at $at');
        expect([c.good, c.cut, c.quick], everyElement(inInclusiveRange(0, 100000)), reason: '$odd at $at');
        final from = c.step;
        for (var i = 0; i < 8; i++) {
          c.finish(result(), pace: 1, now: _noon);
        }
        expect(c.step, greaterThan(from), reason: '$odd at $at');
      }
    }
  });
}
