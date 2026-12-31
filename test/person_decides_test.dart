import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/health_screen.dart';
import 'package:gymmane/screens/recovery_screen.dart';
import 'package:gymmane/screens/start_sheet.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

const _evening = [(from: 17 * 60, to: 23 * 60)];
const _bench = 'EIeI8Vf';

String _key(int ago) => HealthMetrics.dayKey(shiftDays(todayDate(), -ago));

void _night(int ago, int minutes) {
  final end = shiftDays(todayDate(), -ago).add(const Duration(hours: 7));
  final start = end.subtract(Duration(minutes: minutes));
  fit.healthNights[_key(ago)] =
      SleepNight(start: start, end: end, parts: [(start: start, end: end, stage: SleepStage.light)]);
  (fit.healthByDay[HealthMetric.sleep] ??= {})[_key(ago)] = [minutes.toDouble()];
}

void _begin({int step = 1, String spot = 'home', int age = 30}) {
  fit.resetAllData();
  fit.profile.age = age;
  fit
    ..completeOnboarding()
    ..setUnits('kg')
    ..setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) _evening]))
    ..toggleSpot(spot)
    ..finishSetup()
    ..goHome();
  fit.course!
    ..step = step
    ..best = step;
}

void _finish({int? answer = 0}) {
  for (final e in fit.session!.exercises) {
    for (final st in e.sets) {
      st.done = true;
    }
  }
  fit.session!.lastDoneAt = DateTime.now();
  fit
    ..finishSession()
    ..courseAnswer(answer);
}

DateTime? _back(DateTime? d) => d == null ? null : DateTime(d.year, d.month, d.day - 1, d.hour, d.minute, d.second);

void _tomorrow() {
  final moved = [
    for (final s in fit.sessions) LoggedSession.fromJson({...s.toJson(), 'd': _back(s.date)!.toIso8601String()}),
  ];
  fit.sessions
    ..clear()
    ..addAll(moved);
  final c = fit.course = Course.fromJson({...fit.course!.toJson(), 'made': _back(fit.course!.made)!.toIso8601String()})!;
  c
    ..due = _back(c.due)
    ..saidOn = _back(c.saidOn)
    ..askAt = _back(c.askAt)
    ..lightUntil = _back(c.lightUntil)
    ..up = _back(c.up);
  fit
    ..persistNow()
    ..courseTidy()
    ..notifyListeners();
}

List<(String, int)> _sets(WorkoutSession s) => [
      for (final e in s.exercises)
        if (e.sets.any((st) => st.counts)) (e.id, e.sets.where((st) => st.counts).length),
    ];

String _all() {
  final c = fit.course!;
  return jsonEncode([
    c.step, c.good, c.count, '${c.due}', '${fit.courseDay}', '${fit.courseNext}', fit.courseLight,
    fit.today.kind.name, fit.today.title, fit.today.line,
    for (var i = 0; i < 14; i++) fit.isCourseDay(shiftDays(todayDate(), i)),
    for (final say in CourseSay.values)
      for (final e in fit.coursePlan(say: say).exercises)
        [e.id, for (final st in e.sets) [st.reps, st.sec, st.weight, st.rest, st.aim, st.work]],
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
  });

  tearDown(() {
    if (fit.session != null) fit.discardSession();
    fit
      ..resetRoute('home')
      ..resetAllData()
      ..persistNow();
  });

  test('QA-570 saved Home cards and orders with the old card still open, without it', () {
    fit.completeOnboarding();
    final old = fit.toJson()
      ..['homeCards'] = ['ready', 'week', 'steps']
      ..['homeOrder'] = ['ready', 'activity', 'week', 'weekdays', 'steps', 'routines', 'recommended'];
    fit.loadFromStore(jsonDecode(jsonEncode(old)) as Map<String, dynamic>);
    expect(fit.homeCards, {'week', 'steps'});
    expect(fit.homeOrderShown, ['activity', 'week', 'weekdays', 'steps', 'routines', 'recommended']);
    fit
      ..persistNow()
      ..loadFromStore();
    expect(fit.homeCards, {'week', 'steps'});
    expect(fit.homeOrderShown.first, 'activity');
  });

  group('QA-571 health values never change the course', () {
    void bad() {
      fit.setNutritionGoals(const NutritionGoals(kcal: 2500, protein: 140));
      fit.addBodyweight(75);
      for (var i = 0; i <= 45; i++) {
        final worse = i < 8;
        _night(i, i == 0 ? 170 : (worse ? 300 : 470 + i % 5));
        (fit.healthByDay[HealthMetric.hrv] ??= {})[_key(i)] = [worse ? 21 : 50.0 + i % 4];
        (fit.healthByDay[HealthMetric.restingHr] ??= {})[_key(i)] = [worse ? 74 : 55.0 + i % 3];
        (fit.healthByDay[HealthMetric.stress] ??= {})[_key(i)] = [worse ? 88 : 30];
        (fit.healthByDay[HealthMetric.spo2] ??= {})[_key(i)] = [worse ? 90 : 97];
        if (i == 0 || i > 8) continue;
        fit.foodLog.add(FoodEntry(
            id: 'f$i',
            at: atClock(shiftDays(todayDate(), -i), 13, 0),
            meal: Meal.lunch,
            name: 'x',
            per: const Macros(kcal: 1500, protein: 20)));
      }
      for (final s in fit.sessions) {
        s
          ..hrAvg = 178
          ..hrMax = 195;
      }
      fit
        ..persistNow()
        ..notifyListeners();
    }

    for (final (spot, step, age) in [('home', 3, 30), ('home', 25, 30), ('gym', 47, 30), ('gym', 90, 45), ('home', 30, 68)]) {
      test('$spot, step $step, $age years, ten workouts', () {
        final seen = <bool, List<String>>{};
        for (final worse in [false, true]) {
          _begin(step: step, spot: spot, age: age);
          if (!worse) fit.addBodyweight(75);
          final all = seen[worse] = [];
          for (var day = 0; day < 24; day++) {
            if (worse) {
              fit
                ..foodLog.clear()
                ..bodyweight.clear();
              bad();
            }
            all.add(_all());
            if (!fit.isCourseDay(todayDate())) {
              _tomorrow();
              continue;
            }
            if (fit.courseDay != CourseDay.ready) fit.courseYes(CourseSay.normal);
            all.add(_all());
            fit.startCourse();
            _finish(answer: day % 7 == 3 ? -1 : 0);
            if (worse) bad();
            all.add(_all());
            _tomorrow();
          }
          expect(fit.course!.count, greaterThan(5));
        }
        for (final (i, line) in seen[false]!.indexed) {
          expect(seen[true]![i], line, reason: 'moment $i');
        }
      });
    }

    test('a long hard ride counts by its minutes, not by its heart rate', () {
      _begin(step: 30);
      final ride = fit.allExercises.firstWhere((e) => fit.isCardio(e.id) && !e.id.contains('walk'));
      String after(int? heart) {
        fit.sessions
          ..clear()
          ..add(LoggedSession(DateTime.now().subtract(const Duration(hours: 5)), 3000,
              [LoggedExercise(ride.id, ride.name, ride.primary, [LoggedSet(1, 0, sec: 3000)])],
              hrAvg: heart));
        fit.notifyListeners();
        return jsonEncode(fit.courseTired()) + _all();
      }

      expect({for (final heart in [null, 95, 185]) after(heart)}, hasLength(1));
    });
  });

  group('QA-573 "Train anyway"', () {
    test('starts the whole workout at once on every kind of day without one', () {
      for (final (name, set) in <(String, void Function())>[
        ('rest day', () => fit.course!.due = shiftDays(todayDate(), 2)),
        ('still tired', () => fit.courseWait(CourseWait.tired)),
        ('busy', () => fit.courseWait(CourseWait.busy)),
        ('more hours', () => fit.courseWait(CourseWait.later)),
        ('asked', () {}),
      ]) {
        _begin(step: 30);
        fit.course!
          ..count = 6
          ..due = todayDate();
        fit.notifyListeners();
        final whole = _sets(fit.coursePlan());
        set();
        fit.notifyListeners();
        expect(fit.courseDay, isNot(CourseDay.ready), reason: name);
        fit.trainAnyway();
        expect(fit.route, 'session', reason: name);
        expect(_sets(fit.session!), whole, reason: name);
        fit.discardSession();
      }
    });

    test('keeps what was said for today, and never wakes the course of a sick person', () {
      _begin(step: 30);
      fit.course!.count = 6;
      fit
        ..courseYes(CourseSay.easy)
        ..trainAnyway();
      expect(_sets(fit.session!).map((e) => e.$2).toSet(), {1});
      fit
        ..discardSession()
        ..courseSick()
        ..trainAnyway();
      expect((fit.session, fit.courseDay, fit.courseStarts), (null, CourseDay.sick, false));
    });

    for (final (spot, step) in [('home', 5), ('home', 30), ('gym', 50)]) {
      test('every day for two weeks: always whole, always further, streak and next day stay right ($spot $step)', () {
        _begin(step: step, spot: spot);
        final first = fit.course!.step;
        var resting = 0;
        final loads = <double>[];
        for (var day = 0; day < 14; day++) {
          final rests = fit.today.kind == TodayKind.rest;
          final kept = [...fit.sessions];
          fit
            ..sessions.clear()
            ..notifyListeners();
          final whole = _sets(fit.coursePlan()).map((e) => e.$2).toList();
          fit
            ..sessions.addAll(kept)
            ..notifyListeners()
            ..trainAnyway();
          final s = fit.session!;
          if (rests) {
            resting++;
            expect(_sets(s).map((e) => e.$2), whole, reason: 'day $day, as if nothing had been trained');
          }
          final main = s.exercises.where((e) => e.sets.any((st) => st.counts && st.weight > 0));
          loads.add(main.fold(0, (n, e) => n + e.sets.first.weight * (1 + e.sets.first.reps / 30)));
          _finish();
          expect(fit.courseDay, CourseDay.done);
          expect(fit.courseNext.isAfter(todayDate()), isTrue);
          expect(daysBetween(todayDate(), fit.courseNext), lessThan(8));
          expect(fit.currentStreak, day + 1);
          _tomorrow();
        }
        expect(resting, greaterThan(5));
        expect(fit.course!.step, greaterThan(first + 2));
        if (spot == 'gym') expect(loads.last, greaterThan(0));
      });
    }
  });

  group('QA-580 seven weeks of steady training never make a workout smaller', () {
    for (final (spot, step, daily) in [('home', 30, false), ('gym', 50, false), ('home', 30, true), ('gym', 50, true)]) {
      test('$spot, step $step, ${daily ? 'every day' : 'on the days of the plan'}', () {
        _begin(step: step, spot: spot);
        var done = 0;
        for (var day = 0; day < 49; day++) {
          if (!daily && !fit.isCourseDay(todayDate())) {
            _tomorrow();
            continue;
          }
          final kept = [...fit.sessions];
          fit
            ..sessions.clear()
            ..notifyListeners();
          final whole = _sets(fit.coursePlan()).length;
          fit
            ..sessions.addAll(kept)
            ..notifyListeners()
            ..trainAnyway();
          final now = _sets(fit.session!);
          expect(fit.courseLight, isFalse, reason: 'day $day');
          expect(now.length, whole, reason: 'day $day $now');
          expect(now.map((e) => e.$2), everyElement(greaterThan(1)), reason: 'day $day');
          _finish();
          done++;
          _tomorrow();
        }
        expect(done, greaterThan(daily ? 48 : 16));
      });
    }

    test('neither does a step that has not moved for weeks, nor a light week that an older version saved', () {
      _begin(step: 30);
      fit.course!
        ..count = 20
        ..up = shiftDays(todayDate(), -40);
      final whole = _sets(fit.coursePlan());
      for (var i = 10; i > 0; i--) {
        fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: i * 3)), 900,
            [LoggedExercise(_bench, _bench, 'chest', [LoggedSet(8, 40)])])
          ..course = 30);
      }
      fit
        ..notifyListeners()
        ..courseTidy();
      expect(_sets(fit.coursePlan()).map((e) => e.$2), whole.map((e) => e.$2));
      final old = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      (old['course'] as Map)['easy'] = todayDate().toIso8601String();
      fit.loadFromStore(old);
      expect(fit.courseLight, isFalse);
      expect(_sets(fit.coursePlan()).map((e) => e.$2), whole.map((e) => e.$2));
    });
  });

  for (final (spot, steps) in [('home', [30, 45, 85, 130]), ('gym', [50, 51, 56, 95, 150])]) {
    test('QA-582 much training before a planned day takes no move out of the plan ($spot)', () {
      for (final step in steps) {
        _begin(step: step, spot: spot);
        fit.course!
          ..count = 6
          ..learned.addAll([for (final m in fit.courseStepMoves(step)) m.ex.id]);
        fit.courseYes(CourseSay.normal);
        final usual = _sets(fit.coursePlan());
        for (var i = 3; i < 6; i++) {
          fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: i)), 3600, [
            for (final e in fit.allExercises.where((e) => fit.suggests(e.id) && !fit.isCardio(e.id)))
              LoggedExercise(e.id, e.name, e.primary, [for (var i = 0; i < 4; i++) LoggedSet(12, 0)]),
          ]));
        }
        fit.notifyListeners();
        expect((fit.courseDay, _sets(fit.coursePlan()).length), (CourseDay.ready, usual.length), reason: '$step $usual');
      }
    });
  }

  test('QA-581 the question for today names the workout, and claims nothing about the muscles', () {
    _begin(step: 30, spot: 'gym');
    fit.course!.count = 6;
    fit
      ..sessions.add(LoggedSession(DateTime.now().subtract(const Duration(hours: 49)), 3000,
          [LoggedExercise(_bench, _bench, 'chest', [for (var i = 0; i < 9; i++) LoggedSet(8, 40)])]))
      ..notifyListeners();
    expect((fit.courseDay, fit.muscleRests().containsKey('chest')), (CourseDay.ask, true));
    final plan = fit.coursePlan();
    expect(fit.today.line, '${t.exerciseCount(_sets(plan).length)} · ${fit.minutesLabel(plan)}');
  });

  group('QA-574 one line after a night far below the own usual', () {
    test('two hours less than the own usual, from 14 nights on', () {
      fit.healthShown.add(HealthMetric.sleep);
      for (var i = 1; i <= 13; i++) {
        _night(i, 400);
      }
      _night(0, 200);
      expect(fit.sleptLess, isNull, reason: '13 nights');
      _night(20, 400);
      expect(fit.sleptLess, 200);
      _night(0, 281);
      expect(fit.sleptLess, isNull);
      _night(0, 280);
      expect(fit.sleptLess, 120);
      for (var i = 1; i <= 20; i++) {
        _night(i, 300);
      }
      expect(fit.sleptLess, isNull, reason: 'someone who always sleeps five hours');
      _night(0, 170);
      expect(fit.sleptLess, 130);
      fit.healthNights.remove(_key(0));
      expect(fit.sleptLess, isNull, reason: 'no night of today');
    });
  });

  test('QA-577 no text of the app warns about training or tells to rest', () {
    final texts = (jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map<String, dynamic>).entries;
    final banned = RegExp(
        'ready to train|train hard|rest today|needs? (more )?rest|overtrain|over-train|watch your recovery|'
        '^your rest is over|take it easy|you should|too much training|slow down|good to train|let your (body|muscles)',
        caseSensitive: false);
    expect([
      for (final MapEntry(key: k, value: v) in texts)
        if (!k.startsWith('@') && banned.hasMatch('$v')) '$k: $v',
    ], isEmpty);
  });

  group('on the pages', () {
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(tester.takeException(), isNull);
    }

    Future<void> show(WidgetTester tester, {Size size = const Size(412, 892), double text = 1}) async {
      tester.view
        ..physicalSize = size * 2
        ..devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = text;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(const GymManeApp());
      await settle(tester);
    }

    Future<void> close(WidgetTester tester) async {
      if (fit.session != null) fit.discardSession();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    }

    testWidgets('QA-575 Health shows the muscles in one glance and leads to them', (tester) async {
      _begin();
      fit.healthShown.add(HealthMetric.sleep);
      fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(hours: 3)), 3000,
          [LoggedExercise(_bench, 'Barbell Bench Press', 'chest', [for (var i = 0; i < 4; i++) LoggedSet(8, 40)])]));
      for (var i = 1; i <= 20; i++) {
        _night(i, 470);
      }
      _night(0, 290);
      fit.resetRoute('health');
      await show(tester);
      final glance = find.byType(MuscleGlance);
      Finder inside(String text) => find.descendant(of: glance, matching: find.textContaining(text));
      for (final word in [t.mostThisWeek, t.restingTab, t.freshWord]) {
        expect(inside(word), findsOneWidget, reason: word);
      }
      expect(inside(t.muscle('chest')), findsWidgets);
      final dots = find.descendant(
          of: glance,
          matching: find.byWidgetPredicate(
              (w) => w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).shape == BoxShape.circle));
      expect(dots, findsNWidgets(2), reason: 'QA-584 only what the map shows has a dot');
      expect(find.text('3 h less than usual'), findsOneWidget);
      expect(find.textContaining('Ready'), findsNothing);
      await tester.tap(find.text(t.yourUsual));
      await settle(tester);
      expect((fit.route, find.text(t.comparedUsual).evaluate().length), ('usual', 1));
      fit.popRoute();
      await settle(tester);
      await tester.tap(glance);
      await settle(tester);
      expect(find.byType(RecoveryScreen), findsOneWidget);
      await close(tester);
    });

    testWidgets('QA-575 without a workout it only says that all is fresh', (tester) async {
      fit
        ..completeOnboarding()
        ..resetRoute('health');
      await show(tester, size: const Size(360, 740), text: 1.3);
      expect(find.text(t.freshWord), findsOneWidget);
      expect(find.text(t.muscleGoalsAll), findsOneWidget);
      expect(find.text(t.restingTab), findsNothing);
      expect(find.text(t.mostThisWeek), findsNothing);
      await close(tester);
    });

    testWidgets('QA-578 a rest day has "Train anyway" and the other ways, one tap starts it', (tester) async {
      _begin(step: 30);
      fit.course!
        ..count = 6
        ..due = shiftDays(todayDate(), 2);
      await show(tester);
      expect(fit.today.kind, TodayKind.rest);
      await tester.tap(find.bySemanticsLabel(t.howToGo));
      await settle(tester);
      expect(find.text(titleCase(t.goEasy)), findsOneWidget);
      Navigator.of(tester.element(find.text(titleCase(t.goEasy)))).pop();
      await settle(tester);
      expect(fit.today.kind, TodayKind.rest);
      await tester.tap(find.text(t.trainAnyway));
      await settle(tester);
      expect(fit.route, 'session');
      await close(tester);
    });

    for (final rotates in [false, true]) {
      testWidgets('QA-583 a rest day of an own plan starts the next workout with one tap (rotation $rotates)', (tester) async {
        fit.resetAllData();
        fit.completeOnboarding();
        final r = fit.routineById(fit.createRoutine('Own legs'))!;
        for (final id in [_bench, 'reverse-lunge']) {
          fit.addRoutineSlot(r.id, id);
        }
        if (rotates) {
          fit
            ..setRotation(true)
            ..rotationIds.addAll(['rest-1', r.id])
            ..setRotationNext('rest-1');
        } else {
          fit.weeklyPlan[shiftDays(todayDate(), 2).weekday] = r.id;
        }
        final whole = _sets(fit.routinePlan(r));
        fit.resetRoute('home');
        await show(tester, size: const Size(360, 740), text: 1.3);
        expect((fit.today.kind, fit.today.routine?.id), (TodayKind.rest, r.id));
        await tester.tap(find.bySemanticsLabel(t.startTitle));
        await settle(tester);
        expect(find.byType(StartSheet), findsOneWidget);
        Navigator.of(tester.element(find.byType(StartSheet))).pop();
        await settle(tester);
        await tester.tap(find.text(t.trainAnyway));
        await settle(tester);
        expect((fit.route, fit.session!.routineId), ('session', r.id));
        expect(_sets(fit.session!), whole);
        await close(tester);
      });
    }

    testWidgets('QA-579 the start sheet offers the workout of the course first', (tester) async {
      _begin(step: 30);
      fit.course!
        ..count = 6
        ..due = shiftDays(todayDate(), 2);
      final whole = _sets(fit.coursePlan());
      await show(tester);
      showStartSheet(tester.element(find.byType(Navigator).last));
      await settle(tester);
      await tester.tap(find.text(t.yourCourse.toUpperCase()));
      await settle(tester);
      expect(_sets(fit.session!), whole);
      await close(tester);
    });
  });
}
