import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/body_map.dart';
import 'package:gymmane/widgets/rolling_text.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  final bench = kExercises.firstWhere((e) => e.name == 'Barbell Bench Press');
  final squat = kExercises.firstWhere((e) => e.name == 'Barbell Full Squat');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('kg');
    fit.setVesselMotion(false);
    if (fit.gamification) fit.toggleGamification();
    fit.setNutritionDay(todayDate());
  });

  void fine(WidgetTester tester, String where) {
    final error = tester.takeException();
    if (error != null) fail('$where: ${error is FlutterError ? error.toStringDeep() : error}');
  }

  void train() {
    final now = DateTime.now();
    for (var i = 0; i < 40; i++) {
      final e = i.isEven ? bench : squat;
      fit.sessions.add(LoggedSession(now.subtract(Duration(days: 40 - i, hours: 2)), 1500 + i * 10,
          [LoggedExercise(e.id, e.name, e.primary, [LoggedSet(10, 40.0 + i, sec: 40), LoggedSet(8, 40.0 + i, sec: 40)])],
          level: i % 3));
    }
    fit.addBodyweight(78);
  }

  Future<void> show(WidgetTester tester, String route, {Size size = const Size(390, 844), double scale = 3}) async {
    tester.view.physicalSize = size * scale;
    tester.view.devicePixelRatio = scale;
    addTearDown(tester.view.reset);
    fit.resetRoute('home');
    fit.route = route;
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 1));
    fine(tester, route);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    fine(tester, 'after a tap');
  }

  Future<void> press(WidgetTester tester, Finder found) async {
    expect(found, findsWidgets);
    final what = found.last;
    await tester.ensureVisible(what);
    await settle(tester);
    await tester.tap(what);
    await settle(tester);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  Future<void> close(WidgetTester tester) async {
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await settle(tester);
  }

  for (final (name, size) in const [
    ('a very small phone', Size(320, 568)),
    ('a small phone', Size(360, 748)),
    ('a big phone', Size(430, 932)),
    ('a tablet', Size(1000, 690)),
  ]) {
    for (final text in ['normal', 'large']) {
      for (final look in ['dark', 'light', 'amoled']) {
        testWidgets('the three pages fit $name, $text text, $look', (tester) async {
          train();
          fit.textSize = text;
          fit.setThemePref(look);
          fit.addPortion(fit.foodById('${kLibraryPrefix}egg')!, (servings: 1, cooked: false), Meal.breakfast);
          for (final route in ['recovery', 'nutrition', 'progress']) {
            await show(tester, route, size: size, scale: 2);
            final scroll = find.byType(Scrollable).first;
            for (var i = 0; i < 4; i++) {
              await tester.drag(scroll, const Offset(0, -500), warnIfMissed: false);
              await settle(tester);
            }
          }
          fit.textSize = 'normal';
          fit.setThemePref('dark');
          await leave(tester);
        });
      }
    }
  }

  testWidgets('the achievement screen fits a very small phone with large text', (tester) async {
    fit.toggleGamification();
    fit.textSize = 'large';
    fit.sessions.add(LoggedSession(DateTime.now(), 1500, [
      LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(10, 60)]),
    ]));
    fit.refreshAwards();
    await show(tester, 'recovery', size: const Size(320, 568), scale: 2);
    for (var i = 0; i < 4; i++) {
      await settle(tester);
    }
    fit.textSize = 'normal';
    await leave(tester);
  });

  testWidgets('back closes the achievement screen and nothing behind it', (tester) async {
    fit.toggleGamification();
    await show(tester, 'nutrition');
    fit.addPortion(fit.foodById('${kLibraryPrefix}egg')!, (servings: 1, cooked: false), Meal.breakfast);
    fit.refreshAwards();
    expect(fit.nextCelebration, isNotNull);
    for (var i = 0; i < 6; i++) {
      await settle(tester);
    }
    var many = fit.pendingAwards.length;
    while (many > 0) {
      expect(find.text(t.awardNice), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(fit.route, 'nutrition', reason: 'the page behind it stays');
      expect(fit.pendingAwards, hasLength(--many));
      for (var i = 0; i < 6; i++) {
        await settle(tester);
      }
    }
    expect(find.text(t.awardNice), findsNothing);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(fit.route, 'home');
    await leave(tester);
  });

  testWidgets('recovery tells when each muscle is ready and why', (tester) async {
    fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(hours: 1)), 1500,
        [LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(10, 60), LoggedSet(10, 60), LoggedSet(10, 60)])],
        level: 2));
    await show(tester, 'recovery', size: const Size(390, 1500));
    expect(find.text(t.restReadyNow), findsOneWidget);
    expect(find.text('Chest'), findsOneWidget);
    await press(tester, find.text('Chest'));
    expect(find.text(t.restBasic), findsOneWidget);
    expect(find.text('48 h'), findsOneWidget);
    expect(find.text(t.restWorkout('Hard')), findsOneWidget);
    expect(find.text('+24 h'), findsOneWidget);
    expect(find.text(t.restLegs), findsNothing);
    expect(find.textContaining('protein'), findsNothing, reason: 'no food logged, no line about it');
    await close(tester);
    await press(tester, find.text(t.restReadyNow));
    expect(find.text('Quads'), findsOneWidget);
    expect(find.text(t.neverTrained), findsWidgets);
    await close(tester);
    expect(find.text(t.recoveryStretches), findsOneWidget);
    expect(find.text(t.recoveryPast), findsNothing);
    await leave(tester);
  });

  testWidgets('recovery without a single workout is all ready', (tester) async {
    await show(tester, 'recovery', size: const Size(390, 1500));
    expect(find.text(t.muscleGoalsAll), findsOneWidget);
    expect(find.text(t.restReadyNow), findsOneWidget);
    await leave(tester);
  });

  Finder badge(String count) => find.descendant(
      of: find.byWidgetPredicate((w) => w is Semantics && w.properties.label == t.removeOne),
      matching: find.text(count));

  testWidgets('food goes in with single taps', (tester) async {
    await show(tester, 'nutrition', size: const Size(390, 1200));
    expect(find.text('Breakfast'), findsOneWidget);
    await press(tester, find.text('Lunch'));
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Egg'), findsOneWidget);
    await press(tester, find.text('Egg'));
    await press(tester, find.text('Egg'));
    await press(tester, find.text('Banana'));
    expect(badge('2'), findsOneWidget);
    expect(badge('1'), findsOneWidget);
    await press(tester, badge('2'));
    expect(badge('2'), findsNothing, reason: 'the badge takes one back');
    expect(badge('1'), findsNWidgets(2));
    await press(tester, find.text('Egg'));
    await press(tester, find.text('Done'));
    final lunch = [for (final e in fit.entriesOn(todayDate())) if (e.meal == Meal.lunch) e];
    expect([for (final e in lunch) e.name], ['Egg', 'Banana']);
    expect(lunch.first.totalGrams, 100);
    expect(find.text('Egg, banana'), findsOneWidget);
    for (final id in ['rolled-oats', 'greek-yogurt']) {
      fit.addPortion(fit.foodById('$kLibraryPrefix$id')!, (servings: 1, cooked: false), Meal.snacks);
    }
    await settle(tester);
    expect(find.text('Rolled oats, Greek yogurt'), findsOneWidget);
    await press(tester, find.text('Lunch'));
    expect(find.textContaining('2 eggs', findRichText: true), findsOneWidget);
    expect(find.text(t.mealRecipe), findsNothing);
    await press(tester, find.text(t.addShort));
    expect(find.text('Done'), findsOneWidget);
    await close(tester);
    await leave(tester);
  });

  testWidgets('searching shows foods first and adds them too', (tester) async {
    await show(tester, 'nutrition', size: const Size(390, 1200));
    await press(tester, find.text(t.searchFoodsPrompt));
    await tester.enterText(find.byType(TextField), 'banana');
    await settle(tester);
    expect(find.text('Banana'), findsOneWidget);
    await press(tester, find.text('Banana'));
    expect(fit.entriesOn(todayDate()).single.name, 'Banana');
    expect(find.text('Done'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await settle(tester);
    expect(find.text(t.createFoodNamed('zzzz')), findsOneWidget);
    await close(tester);
    await leave(tester);
  });

  testWidgets('water, ideas, the week and the menu', (tester) async {
    fit.addBodyweight(78);
    await show(tester, 'nutrition', size: const Size(390, 1200));
    final before = fit.waterOn(todayDate());
    await press(tester, find.text('Water'));
    expect(fit.waterOn(todayDate()), before + fit.activeGoals.glassMl);
    expect(find.byWidgetPredicate((w) => w is RollingText && w.text == '0.25'), findsOneWidget,
        reason: 'the tile shows the new amount at once');
    await press(tester, find.text(t.ideasTitle));
    expect(find.text(t.fitsTitle), findsOneWidget);
    expect(find.text(t.ideasHave), findsOneWidget);
    await press(tester, find.text(t.ideasHave));
    expect(find.text(t.kitchenTitle), findsOneWidget);
    await close(tester);
    await close(tester);
    await press(tester, find.text(t.weekAverage));
    expect(find.text('78 kg'), findsOneWidget);
    await close(tester);
    await press(tester, find.bySemanticsLabel(t.moreOptions));
    for (final row in [t.nutritionGoals, t.nutritionCopyDay, t.pageSettings]) {
      expect(find.text(row), findsOneWidget, reason: row);
    }
    await press(tester, find.text(t.pageSettings));
    expect(find.text(t.trackersTitle), findsOneWidget);
    await close(tester);
    await leave(tester);
  });

  for (final size in const [Size(320, 568), Size(390, 844)]) {
    testWidgets('a fast: pick the hours, start from the last meal, change them, end (${size.width.round()} wide)', (tester) async {
      fit.textSize = size.width < 330 ? 'large' : 'normal';
      fit.setTracker(Tracker.fasting, true);
      fit.setFastGoal(16);
      final egg = fit.addPortion(fit.foodById('${kLibraryPrefix}egg')!, (servings: 1, cooked: false), Meal.dinner);
      final meal = DateTime.now().subtract(const Duration(hours: 2, minutes: 5));
      fit.foodLog[fit.foodLog.indexOf(egg)] = egg.copyWith(at: meal);
      await show(tester, 'nutrition', size: size);
      expect(find.text(t.fastNone), findsOneWidget);
      expect(find.textContaining(':8'), findsNothing, reason: 'no 16:8 anywhere');
      expect(find.textContaining('Ramadan', findRichText: true), findsNothing);

      await press(tester, find.text(t.fastStart));
      expect(find.text(t.fastHowLong), findsOneWidget);
      await press(tester, find.bySemanticsLabel(t.decrease));
      await press(tester, find.bySemanticsLabel(t.decrease));
      await press(tester, find.text(t.fastFromMeal));
      expect(find.text(t.fastUntil(t.clockTime(meal.add(const Duration(hours: 14))))), findsOneWidget);
      await press(tester, find.text(t.fastStart));
      expect((fit.fastStart, fit.fastGoalHours), (meal, 14));
      expect(find.text(t.fastHowLong), findsNothing);
      expect(find.textContaining('11 hours', findRichText: true), findsOneWidget, reason: 'the time left names its hours and minutes');

      await press(tester, find.text(t.fastEndsAt(t.clockTime(meal.add(const Duration(hours: 14))))));
      expect(find.text(t.fastFromMeal), findsNothing, reason: 'it already runs');
      for (var i = 0; i < 12; i++) {
        await tester.tap(find.bySemanticsLabel(t.increase));
        await settle(tester);
      }
      expect(find.text(t.fastUntil(t.clockTime(meal.add(const Duration(hours: 23))))), findsOneWidget);
      await press(tester, find.text(titleCase(t.save)));
      expect(fit.fastGoalHours, 23);

      await press(tester, find.text(t.fastEnd));
      expect((fit.fasting, fit.fasts.length), (false, 1));
      await tester.pump(const Duration(seconds: 6));
      await press(tester, find.bySemanticsLabel(t.fastOptions));
      expect(find.text('2 hours 5 min'), findsWidgets);
      await leave(tester);
    });
  }

  testWidgets('switching everything off still leaves a page', (tester) async {
    for (final x in Tracker.values) {
      fit.setTracker(x, false);
    }
    await show(tester, 'nutrition', size: const Size(390, 1200));
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Water'), findsNothing);
    for (final x in Tracker.values) {
      fit.setTracker(x, true);
    }
    await settle(tester);
    expect(find.text('Water'), findsOneWidget);
    await press(tester, find.text(t.weekAverage));
    await press(tester, find.text(t.trackersDetail));
    expect(find.text(t.fatTypes.toUpperCase()), findsOneWidget);
    await close(tester);
    await close(tester);
    await leave(tester);
  });

  testWidgets('progress counts minutes by week, month and year', (tester) async {
    train();
    await show(tester, 'progress', size: const Size(390, 1500));
    await press(tester, find.text(t.monthTab));
    expect(find.textContaining('workout'), findsOneWidget);
    await press(tester, find.text(t.yearTab));
    final slots = fit.trainSlots(TrainSpan.year);
    expect(find.text(t.trainWorkouts(fit.sessionsFrom(slots.first.from, slots.last.to).length)), findsOneWidget);
    final map = tester.getRect(find.byType(BodyTintMap));
    await tester.tapAt(map.topLeft + Offset(map.width * 0.245, map.height * 0.21));
    await settle(tester);
    expect(find.text('Chest'), findsOneWidget);
    await press(tester, find.text('Chest'));
    expect(find.text(t.muscleGoalsTitle), findsOneWidget);
    expect(find.text('Obliques'), findsOneWidget);
    await close(tester);
    await press(tester, find.text(t.progressStrength));
    expect(find.text(t.progressLifted), findsOneWidget);
    expect(find.text('Barbell Bench Press'), findsNWidgets(2));
    await press(tester, find.text('Barbell Full Squat'));
    expect(find.text('Barbell Full Squat'), findsNWidgets(2), reason: 'the tapped lift takes over the chart');
    await press(tester, find.text(t.progressAllRecords));
    expect(find.text('Barbell Full Squat'), findsWidgets);
    await close(tester);
    await close(tester);
    await press(tester, find.text(t.progressBody));
    expect(find.text(t.progressPhotos), findsOneWidget);
    await close(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000), warnIfMissed: false);
    await settle(tester);
    await press(tester, find.bySemanticsLabel(t.moreOptions));
    expect(find.text(t.progressPast), findsOneWidget);
    await close(tester);
    await leave(tester);
  });
}
