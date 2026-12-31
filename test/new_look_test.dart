import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/health_screen.dart';
import 'package:gymmane/screens/ready_screen.dart';
import 'package:gymmane/screens/today_card.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/body_map.dart';
import 'package:gymmane/widgets/health_cards.dart';
import 'package:gymmane/widgets/profile_avatar.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

void main() {
  const bench = 'EIeI8Vf', push = 'I4hDWkc';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('kg');
  });

  tearDown(() {
    if (fit.session != null) fit.saveAndExit();
    fit.persistNow();
  });

  Routine routine(String name, List<String> ids, {int? day}) {
    final id = fit.createRoutine(name);
    for (final e in ids) {
      fit.toggleRoutineExercise(id, e);
    }
    if (day != null) fit.assignRoutineToDay(day, id);
    return fit.routineById(id)!;
  }

  void log(String? routineId, String id) => fit.sessions.add(LoggedSession(DateTime.now(), 60,
      [LoggedExercise(id, id, fit.exerciseById(id)!.primary, [LoggedSet(8, 20)])],
      routineId: routineId));

  int weekday(int ahead) => todayDate().add(Duration(days: ahead)).weekday;

  void night(int ago, {required int deep, required int rem, int light = 250}) {
    final end = shiftDays(todayDate(), -ago).add(const Duration(hours: 7));
    var at = end.subtract(Duration(minutes: deep + rem + light));
    final parts = <SleepPart>[];
    for (final (stage, minutes) in [(SleepStage.light, light), (SleepStage.deep, deep), (SleepStage.rem, rem)]) {
      parts.add((start: at, end: at.add(Duration(minutes: minutes)), stage: stage));
      at = parts.last.end;
    }
    fit.healthNights[HealthMetrics.dayKey(end)] = SleepNight(start: parts.first.start, end: end, parts: parts);
  }

  group('what Home shows today', () {
    test('a planned workout, with its length', () {
      final r = routine('Full body', [bench, push], day: weekday(0));
      expect((fit.today.kind, fit.today.title, fit.today.exercise!.id), (TodayKind.plan, 'Full body', bench));
      expect(fit.today.line, startsWith('2 exercises · about\u00a0'));
      expect(fit.today.plan!.exercises.map((e) => e.sets.length), everyElement(greaterThan(0)));
      expect(fit.session, isNull, reason: 'looking does not start it');
      fit.startRoutine(r);
      expect(fit.session!.exercises.map((e) => e.id), [bench, push]);
    });

    test('a rest day names the next workout, and a stretch does not end it', () {
      routine('Full body', [bench], day: weekday(2));
      expect((fit.today.kind, fit.today.line), (TodayKind.rest, 'Next: Full body · ${t.weekday(weekday(2))}'));
      final plan = fit.stretchPlan;
      expect(fit.minutesOf(plan), inInclusiveRange(3, 4));
      fit.startStretch();
      expect(fit.session!.exercises.every((e) => fit.kindOf(fit.exerciseById(e.id)!) == 'stretch'), isTrue);
      fit.discardSession();
      log(null, 'childs-pose');
      expect(fit.today.kind, TodayKind.rest);
      log(null, bench);
      expect(fit.today.kind, TodayKind.done);
    });

    test('a stretch does not tick off the planned workout', () {
      final r = routine('Full body', [bench], day: weekday(0));
      log(null, 'childs-pose');
      expect(fit.today.kind, TodayKind.plan);
      log(r.id, bench);
      expect((fit.today.kind, fit.today.logged!.routineId), (TodayKind.done, r.id));
    });

    test('a stopped workout says what is left', () {
      fit.setBySets(true);
      fit.startRoutine(routine('Full body', [bench, push]));
      fit.parkSession();
      expect((fit.today.kind, fit.today.title, fit.today.line), (TodayKind.parked, 'Full body', t.stoppedHalfway));
      expect(fit.today.left, (done: 0.0, n: 2, minutes: false));
      fit.stepBackIntoSession();
      expect(fit.route, 'session');
    });

    test('nothing planned suggests one, or stays quiet', () {
      expect((fit.today.kind, fit.today.exercise != null), (TodayKind.free, true));
      fit.toggleFocusCard();
      expect((fit.today.title, fit.today.exercise), (t.nothingPlanned, null));
    });
  });

  group('last night against your usual', () {
    test('needs a week of nights, then says how far off it is', () {
      for (var i = 0; i <= 5; i++) {
        night(i, deep: 60, rem: 90);
      }
      NightLine of(NightPart p) => fit.nightLines.firstWhere((l) => l.part == p);
      expect(nightCompare(of(NightPart.total)), t.readyLearning);
      for (var i = 6; i <= 20; i++) {
        night(i, deep: 60 + i % 3, rem: 90);
      }
      expect(nightCompare(of(NightPart.total)), t.inUsual);
      night(0, deep: 100, rem: 130);
      expect(of(NightPart.total).now, 480);
      expect(nightCompare(of(NightPart.total)), '1 h 19 min more than usual');
      expect(readyStory(fit.readyToday!),
          'You slept 1 h 19 min longer than usual, with more deep and REM sleep. Your muscles are rested.');
      night(0, deep: 20, rem: 90, light: 180);
      log(null, bench);
      expect(readyStory(fit.readyToday!), startsWith('You slept 1 h 51 min less than usual, with less deep sleep. Still resting: '));
    });

    test('hours are written in plain words', () {
      expect([hoursText(35), hoursText(60), hoursText(284)], ['35 min', '1 h', '4 h 44 min']);
    });
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(412, 900), double text = 1}) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> close(WidgetTester tester) async {
    fit.persistNow();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  testWidgets('QA-059 Home keeps a usable workout map with large text and a long plan name', (tester) async {
    await tester.runAsync(loadFonts);
    fit.setTextSize('large');
    fit.setCalmMotion(true);
    routine('Legs and a name that goes on and on for a while', [bench], day: weekday(2));
    log(null, bench);
    await open(tester, size: const Size(320, 568), text: 2);
    final map = find.descendant(of: find.byType(TodayCard), matching: find.byType(BodyTintMap));
    expect(tester.getSize(map).height, greaterThanOrEqualTo(48));
    await tester.tap(find.bySemanticsLabel('${t.bodyMap}, ${t.healthWorkoutTitle}'));
    await settle(tester);
    expect(fit.route, 'workout');
    await close(tester);
  });

  testWidgets('QA-059 the Home recovery map exposes its tap action', (tester) async {
    routine('Full body', [bench], day: weekday(2));
    await open(tester);
    final label = '${t.bodyMap}, ${t.recoveryTitle}';
    final action = find.descendant(of: find.byType(TodayCard), matching: find.bySemanticsLabel(label));
    expect(action, findsOneWidget);
    expect(tester.getSemantics(action), matchesSemantics(label: label, isButton: true, hasTapAction: true));
    await tester.tap(action);
    await settle(tester);
    expect(fit.route, 'recovery');
    await close(tester);
  });

  testWidgets('four places in the bar, and the rest one tap from Home', (tester) async {
    await open(tester);
    for (final (label, route) in [(sentenceCase(t.exercises), 'exercises'), (t.healthTitle, 'health'), (t.foodTab, 'nutrition'), (sentenceCase(t.home), 'home')]) {
      await tester.tap(find.bySemanticsLabel(label).last);
      await settle(tester);
      expect(fit.route, route);
    }
    fit.setNutritionBeta(false);
    await settle(tester);
    expect(find.bySemanticsLabel(t.foodTab), findsNothing);
    for (final (label, route) in [
      (t.progressTitle, 'progress'),
      (titleCase(t.settings), 'preferences'),
    ]) {
      await tester.tap(find.bySemanticsLabel(label));
      await settle(tester);
      expect(fit.route, route);
      await tester.tap(find.bySemanticsLabel(t.back));
      await settle(tester);
      expect(fit.route, 'home');
    }
    await tester.tap(find.text(t.myWorkouts));
    await settle(tester);
    expect(fit.route, 'routines');
    fit.setNutritionBeta(true);
    await close(tester);
  });

  testWidgets('Home: what is in it, start, stop halfway and carry on', (tester) async {
    routine('Full body', [bench, push], day: weekday(0));
    await open(tester);
    expect(find.byType(TodayCard), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(t.whatsInIt).last);
    await settle(tester);
    expect(find.text(t.todayYouDo), findsOneWidget);
    expect(find.text('Push-up'), findsOneWidget);
    Navigator.of(tester.element(find.text(t.todayYouDo))).pop();
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(t.startWorkout));
    await settle(tester);
    expect(fit.route, 'session');
    fit.parkSession();
    await settle(tester);
    expect(find.text(t.stoppedHalfway), findsOneWidget);
    await tester.tap(find.text(t.carryOn));
    await settle(tester);
    expect(fit.route, 'session');
    fit.discardSession();
    await close(tester);
  });

  testWidgets('Custom workouts: a page for each, and a quick start in the row', (tester) async {
    final r = routine('Pull', ['lBDjFxJ', bench]);
    fit.goRoutines();
    await open(tester);
    await tester.tap(find.text('Pull').first);
    await settle(tester);
    expect((fit.route, find.byType(FigureCard).evaluate().length), ('my-workout', 1));
    await tester.tap(find.bySemanticsLabel(t.editEntry));
    await settle(tester);
    expect(fit.route, 'routine-edit');
    fit.handleBack();
    fit.handleBack();
    await settle(tester);
    expect(fit.route, 'routines');
    await tester.tap(find.bySemanticsLabel('${t.startWorkout} · Pull'));
    await settle(tester);
    expect(fit.session!.routineId, r.id);
    fit.discardSession();
    await close(tester);
  });

  testWidgets('Settings: the lines on top change things right away', (tester) async {
    fit.goPreferences();
    await open(tester);
    await tester.tap(find.text('lb'));
    await tester.tap(find.text(t.byTimeShort));
    await tester.tap(find.text(t.lightTheme));
    await settle(tester);
    expect((fit.units, fit.bySets, fit.dark), ('lb', false, false));
    await tester.tap(find.text(t.darkTheme));
    await tester.tap(find.text(t.yourTraining));
    await settle(tester);
    expect(find.text(t.itemsShort), findsNothing, reason: 'no place yet');
    await tester.tap(find.text(t.whereShort));
    await settle(tester);
    expect(fit.route, 'setup/where');
    fit.handleBack();
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(t.settingsSearch));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'rest timer');
    await settle(tester);
    await tester.tap(find.text(t.restTimer));
    await settle(tester);
    expect(fit.route, 'preferences/training');
    await close(tester);
  });

  testWidgets('Profile: a drawing as your picture, and one tap per fact', (tester) async {
    fit.goSettings();
    fit.updateProfile(birthday: DateTime(2001, 6, 14));
    await open(tester);
    expect(find.text(t.yearsOld(fit.profile.age)), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(t.yourPicture));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Pistol Squat'));
    await settle(tester);
    expect(fit.profile.art, 'pistol-squat');
    final kept = fit.toJson();
    fit.profile.art = '';
    fit.applyBackup(kept);
    expect(fit.profile.art, 'pistol-squat');
    expect(kFaces.every((id) => fit.exerciseById(id) != null), isTrue);
    await tester.tap(find.byIcon(PhosphorIconsBold.genderMale));
    await settle(tester);
    await tester.tap(find.text(t.female));
    await settle(tester);
    expect(fit.profile.sex, 'female');
    await close(tester);
  });

  testWidgets('nothing spills over, on any screen, dark or light', (tester) async {
    for (var i = 0; i <= 20; i++) {
      night(i, deep: 60 + i % 5, rem: 90 + i % 4);
      (fit.healthByDay[HealthMetric.hrv] ??= {})[HealthMetrics.dayKey(shiftDays(todayDate(), -i))] = [45.0 + i % 4];
      (fit.healthByDay[HealthMetric.restingHr] ??= {})[HealthMetrics.dayKey(shiftDays(todayDate(), -i))] = [60.0 + i % 3];
    }
    fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(fit.healthNights);
    fit.healthShown.addAll(HealthMetric.listed);
    fit.stepsOn = true;
    routine('A workout with a rather long name to fit', [bench, push], day: weekday(0));
    routine('Pull', ['lBDjFxJ'], day: weekday(1));
    log(null, bench);
    for (final (size, text, dark) in const [
      (Size(320, 568), 1.0, true),
      (Size(360, 640), 1.3, false),
      (Size(844, 390), 1.0, true),
      (Size(1280, 800), 1.0, false),
    ]) {
      fit.setThemePref(dark ? 'dark' : 'light');
      for (final route in [
        'home',
        'health',
        'ready',
        'recovery',
        'nutrition',
        'exercises',
        'progress',
        'routines',
        'week-plan',
        'make-workout',
        'ai-plan',
        'my-workout',
        'preferences',
        'preferences/home',
        'settings',
      ]) {
        fit.activeRoutineId = fit.routines.first.id;
        fit.resetRoute(route);
        await open(tester, size: size, text: text);
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: '$route at $size');
        final list = find.byType(Scrollable);
        if (list.evaluate().isNotEmpty) await tester.drag(list.first, const Offset(0, -500), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '$route at $size, further down');
        await tester.pumpWidget(const SizedBox());
      }
      fit.homeCards
        ..clear()
        ..addAll(kHomeBlocks);
    }
    expect(find.byType(ReadyDoor), findsNothing);
    fit.setThemePref('dark');
    await close(tester);
  });
}
