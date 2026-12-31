import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/do_row.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('kg');
    fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 17 * 60, to: 19 * 60)]]));
    fit.toggleSpot('home');
    fit.toggleItem('home', 'bar');
    fit.finishSetup();
    fit.goHome();
  });

  tearDown(() {
    if (fit.session != null) fit.discardSession();
    guideNow = DateTime.now;
    fit.resetRoute('home');
    fit.resetAllData();
    fit.persistNow();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    expect(what, findsAtLeastNWidgets(1));
    await Scrollable.maybeOf(tester.element(what.first))?.position.ensureVisible(
        tester.renderObject(what.first), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(what.first);
    await settle(tester);
  }

  Finder key(String label) => find.bySemanticsLabel(label);

  void step(int n) {
    fit.course!
      ..step = n
      ..best = n
      ..count = n
      ..good = 1
      ..due = todayDate();
    for (final m in fit.courseStepMoves(n)) {
      fit.course!.learned.add(m.ex.id);
    }
    fit.notifyListeners();
  }

  for (final (size, text) in [(const Size(390, 844), 'normal'), (const Size(320, 568), 'large')]) {
    final wide = size.width.round();

    testWidgets('the first workout is ready, and a move can be swapped ($wide)', (tester) async {
      final handle = tester.ensureSemantics();
      fit.textSize = text;
      await show(tester, size);
      expect(find.text('Full body'), findsOneWidget);
      expect(find.text(t.yourCourse), findsOneWidget);
      final first = fit.courseToday().first.ex;
      await tap(tester, key(t.whatsInIt));
      expect(find.text(t.todayYouDo), findsOneWidget);
      expect(find.byType(DoRow), findsNWidgets(5));
      expect(find.text(exerciseName(first)), findsAtLeastNWidgets(1));
      await tap(tester, key(t.swapNamed(exerciseName(first))));
      expect(find.text(t.sameMuscles, skipOffstage: false), findsOneWidget);
      final other = fit.courseSwaps(first).first;
      await tap(tester, find.text(exerciseName(other)));
      expect(find.text(t.todayYouDo), findsOneWidget);
      expect(fit.courseToday().first.ex.id, other.id);
      expect(find.text(exerciseName(other)), findsAtLeastNWidgets(1));
      expect(fit.courseToday().length, 5);
      handle.dispose();
    });

    testWidgets('after a rest it asks, and goes easy, normal or harder ($wide)', (tester) async {
      fit.textSize = text;
      step(7);
      await show(tester, size);
      expect(find.text(t.readyAgain), findsOneWidget);
      await tap(tester, find.text(t.yes));
      for (final way in [t.goEasy, t.goNormal, t.goHarder]) {
        expect(find.text(way), findsOneWidget);
      }
      await tap(tester, find.text(t.goHarder));
      expect((fit.today.kind, fit.course!.say), (TodayKind.course, CourseSay.hard));
      expect(fit.courseToday().map((m) => m.sets), [3, 4, 3, 4, 3]);
      expect(find.text('Full body'), findsOneWidget);
    });

    testWidgets('not yet has four answers, and each one shows ($wide)', (tester) async {
      fit.textSize = text;
      step(7);
      await show(tester, size);
      final late = DateTime.now().hour >= 21;
      for (final (answer, title) in [
        (t.noHours, late ? t.workoutMoved(t.tomorrow.toLowerCase()) : t.laterToday),
        (t.noTired, t.moreRest),
        (t.noBusy(t.tomorrow.toLowerCase()), t.workoutMoved(t.tomorrow.toLowerCase())),
        (t.noSick, t.getWell),
      ]) {
        await tap(tester, find.text(t.notYet));
        expect(find.text(t.waitAsk), findsOneWidget);
        await tap(tester, find.text(answer));
        expect(find.text(title), findsOneWidget, reason: answer);
        if (answer == t.noSick) break;
        expect(find.text(t.readyNow), findsOneWidget);
        fit.course!
          ..wait = null
          ..askAt = null
          ..due = todayDate();
        fit.notifyListeners();
        await settle(tester);
      }
      await tap(tester, find.text(t.imBetter));
      expect((fit.course!.sick, fit.today.kind), (null, TodayKind.course));
      expect(fit.courseToday().map((m) => m.sets), [1, 2, 1, 2, 1]);
    });

    testWidgets('a workout from the first move to how was it ($wide)', (tester) async {
      final handle = tester.ensureSemantics();
      fit.textSize = text;
      var now = DateTime.now();
      guideNow = () => now;
      await show(tester, size);
      fit.course!.learned.add('assisted-squat');
      await tap(tester, key(t.startWorkout));
      expect(fit.guide!.phase, Phase.learn);
      expect(find.text(t.newMove), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3', skipOffstage: false), findsOneWidget);
      await tap(tester, find.text(titleCase(t.continueBtn)));
      expect(fit.guide!.phase, isNot(Phase.learn));
      for (var i = 0; i < 60 && fit.guide!.phase != Phase.again; i++) {
        final g = fit.guide!;
        if (g.counted || g.phase == Phase.learn) {
          fit.guideSkip();
        } else {
          now = now.add(Duration(milliseconds: g.leftMs + 50));
          fit.guideTick();
        }
      }
      await settle(tester);
      expect(find.text(t.readyAsk), findsOneWidget);
      final rest = fit.session!.exercises.last.sets.first.rest!;
      await tap(tester, find.text(t.notYet));
      for (final what in [t.wait30, t.wait60, t.waitEasier, t.waitStop]) {
        expect(find.text(what), findsOneWidget);
      }
      await tap(tester, find.text(t.wait30));
      expect((fit.guide!.phase, fit.guide!.seconds), (Phase.rest, 30));
      expect(fit.session!.exercises.last.sets.first.rest, rest + kEaseRest);
      now = now.add(const Duration(seconds: 31));
      fit.guideTick();
      await settle(tester);
      await tap(tester, find.text(t.yes));
      expect(fit.guide!.phase, isNot(Phase.again));
      for (var i = 0; i < 400 && !fit.session!.complete; i++) {
        final g = fit.guide!;
        if (g.counted || g.phase == Phase.learn || g.phase == Phase.again) {
          fit.guideSkip();
        } else {
          now = now.add(Duration(milliseconds: g.leftMs + 50));
          fit.guideTick();
        }
      }
      await settle(tester);
      expect(find.text(t.howWasIt), findsOneWidget);
      await tap(tester, find.text(t.wasRight));
      expect((fit.session, fit.sessions.last.felt, fit.sessions.last.course), (null, 0, 1));
      expect((fit.today.kind, find.text(t.doneToday).evaluate().length), (TodayKind.done, 1));
      expect(fit.course!.good, 1);
      await tester.pump(const Duration(seconds: 5));
      handle.dispose();
    });

    testWidgets('the course page shows every step and what is in it ($wide)', (tester) async {
      final handle = tester.ensureSemantics();
      fit.textSize = text;
      step(22);
      await show(tester, size);
      await tap(tester, find.text(t.yourCourse));
      expect(fit.route, 'course');
      expect(find.text(t.stepNo(22)), findsOneWidget);
      expect(find.text(t.workoutsOf(1, 4)), findsOneWidget);
      expect(find.text(t.stepAll), findsOneWidget);
      await tap(tester, find.text(t.stepShorter));
      expect(find.text('22. ${t.stepShorter}'), findsOneWidget);
      expect(find.byType(DoRow, skipOffstage: false), findsNWidgets(5));
      Navigator.of(tester.element(find.text('22. ${t.stepShorter}'))).pop();
      await settle(tester);
      await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -3000));
      await settle(tester);
      expect(find.text('22'), findsNothing);
      await tap(tester, key(t.moreOptions));
      await tap(tester, find.text(t.coursePause));
      expect((fit.course!.off, find.text(t.coursePaused).evaluate().length), (true, 1));
      await tap(tester, find.text(t.courseCarryOn));
      expect((fit.course!.off, fit.course!.step), (false, 22));
      await tap(tester, key(t.moreOptions));
      await tap(tester, find.text(t.courseOver));
      expect(find.text(t.courseOverWhy), findsOneWidget);
      expect(fit.course!.step, 22, reason: 'it asks first');
      await tap(tester, find.text(titleCase(t.courseOver)).evaluate().length > 1
          ? find.text(titleCase(t.courseOver)).last
          : find.text(titleCase(t.courseOver)));
      expect(fit.course!.step, 1);
      handle.dispose();
    });

    testWidgets('ready to train answers for the course ($wide)', (tester) async {
      fit.textSize = text;
      step(7);
      for (var i = 0; i <= 40; i++) {
        final end = shiftDays(todayDate(), -i).add(const Duration(hours: 7));
        final start = end.subtract(const Duration(hours: 8));
        fit.healthNights[HealthMetrics.dayKey(end)] =
            SleepNight(start: start, end: end, parts: [(stage: SleepStage.light, start: start, end: end)]);
        (fit.healthByDay[HealthMetric.hrv] ??= {})[HealthMetrics.dayKey(end)] = [50.0 + i % 3];
      }
      await show(tester, size);
      fit.pushRoute('ready');
      await settle(tester);
      await tap(tester, find.text(t.moreTime));
      expect(find.text(t.waitAsk), findsOneWidget);
      Navigator.of(tester.element(find.text(t.waitAsk))).pop();
      await settle(tester);
      await tap(tester, find.text(t.imReady));
      await tap(tester, find.text(t.goNormal));
      expect((fit.route, fit.today.kind), ('home', TodayKind.course));
    });
  }

  testWidgets('QA-061 the app opens again on "How was it?", two quick taps answer once', (tester) async {
    fit.startCourse();
    while (!fit.session!.complete) {
      final g = fit.guide!;
      g.counted || g.phase != Phase.work ? fit.guideSkip() : fit.guidePass();
    }
    final saved = jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>;
    fit.resetAllData();
    fit.loadFromStore(saved);
    await show(tester, const Size(412, 892));
    expect(find.text(t.howWasIt), findsOneWidget);
    final right = find.text(titleCase(t.wasRight));
    await tester.tap(right);
    await tester.tap(right, warnIfMissed: false);
    await settle(tester);
    expect((fit.route, fit.session, fit.course!.count, fit.sessions.single.felt), ('home', null, 1, 0));
    expect(find.text(t.howWasIt), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-169l "How was it?" fits when the phone lies on its side', (tester) async {
    fit.startCourse();
    while (!fit.session!.complete) {
      final g = fit.guide!;
      g.counted || g.phase != Phase.work ? fit.guideSkip() : fit.guidePass();
    }
    for (final size in const [Size(832, 384), Size(740, 360), Size(384, 832)]) {
      await show(tester, size);
      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text(titleCase(t.wasHard)), findsOneWidget);
    }
    await tester.ensureVisible(find.text(titleCase(t.wasHard)));
    await tester.tap(find.text(titleCase(t.wasHard)));
    await settle(tester);
    expect(fit.sessions.single.felt, -1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-078 a second quick tap on the last button does not answer "Too hard"', (tester) async {
    fit.startCourse();
    while (fit.session!.exercises.expand((e) => e.sets).where((st) => st.open).length > 1 || fit.guide!.phase != Phase.work) {
      final g = fit.guide!;
      g.counted || g.phase != Phase.work ? fit.guideSkip() : fit.guidePass();
    }
    await show(tester, const Size(412, 892));
    final at = tester.getCenter(find.byIcon(PhosphorIconsFill.skipForward));
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 80));
    }
    await settle(tester);
    expect(find.text(t.howWasIt), findsOneWidget);
    expect((fit.course!.count, fit.sessions.single.felt), (0, null));
    await tester.tap(find.text(titleCase(t.wasEasy)));
    await settle(tester);
    expect((fit.route, fit.course!.count, fit.sessions.single.felt), ('home', 1, 1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-069k "A few more hours" are over when the app comes back', (tester) async {
    fit.courseWait(CourseWait.later);
    if (fit.courseDay != CourseDay.later) return tester.pump(const Duration(seconds: 3));
    await show(tester, const Size(412, 892));
    expect(find.text(t.laterToday), findsOneWidget);
    fit.course!
      ..askAt = DateTime.now().subtract(const Duration(minutes: 1))
      ..count = 1;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect((fit.courseDay, find.text(t.laterToday).evaluate().length), (CourseDay.ask, 0));
    expect(find.text(t.readyAgain), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('two places have a switch, and the moves follow it', (tester) async {
    fit.toggleSpot('gym');
    step(30);
    fit.courseYes(CourseSay.normal);
    fit.setCourseSpot('gym');
    await show(tester, const Size(390, 844));
    await tester.tapAt(const Offset(195, 420));
    await settle(tester);
    Finder place(String spot) =>
        find.descendant(of: find.byType(LookSeg<String>), matching: find.text(t.placePresetName(spot)));
    expect(place('gym'), findsOneWidget);
    final gym = [for (final m in fit.courseToday()) m.ex.id];
    await tap(tester, place('home'));
    expect(fit.courseSpot, 'home');
    expect([for (final m in fit.courseToday()) m.ex.id], isNot(gym));
    expect([for (final m in fit.courseToday()) if (fit.takesWeight(m.ex.id)) m.ex.name], isEmpty);
  });

  testWidgets('without the introduction nothing of the course shows', (tester) async {
    fit.resetAllData();
    fit.completeOnboarding();
    await show(tester, const Size(390, 844));
    expect(fit.course, isNull);
    expect(tester.takeException(), isNull);
  });
}
