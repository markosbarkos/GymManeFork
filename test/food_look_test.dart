import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/screens/nutrition_screen.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/rolling_text.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _plate = '''
```json
{"gymmane":"gymmane-plate","v":1,"name":"Chicken plate","items":[
{"food":"Rice, cooked","grams":220,"serving":"1 cup","liquid":false,"per100":{"kcal":130,"protein":2.7,"carbs":28.2,"fat":0.3,"fiber":0.4}},
{"food":"House garlic dip","grams":30,"serving":"2 tablespoons","liquid":false,"per100":{"kcal":560,"protein":1.1,"carbs":6,"fat":59}}
]}
```''';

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
    fit.setVesselMotion(false);
    fit.setNutritionDay(todayDate());
  });

  void fine(WidgetTester tester, String where) {
    final error = tester.takeException();
    if (error != null) fail('$where: ${error is FlutterError ? error.toStringDeep() : error}');
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    fine(tester, 'after a tap');
  }

  Future<void> open(WidgetTester tester, Size size, Future<void> Function(BuildContext context)? sheet) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    fit.resetRoute('home');
    fit.route = 'nutrition';
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 1));
    fine(tester, 'the food page');
    if (sheet == null) return;
    sheet(tester.element(find.byType(Scaffold).last));
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, Finder found) async {
    expect(found, findsWidgets);
    await Scrollable.ensureVisible(tester.element(found.last), alignment: 0.5);
    await settle(tester);
    await tester.tap(found.last);
    await settle(tester);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  }

  FoodItem food(String slug) => FoodLibrary.byId('$kLibraryPrefix$slug')!.item;

  for (final (size, text) in const [(Size(320, 568), 'large'), (Size(390, 844), 'normal')]) {
    final wide = '${size.width.round()} wide';

    testWidgets('the small ? on a food opens two sentences and closes again ($wide)', (tester) async {
      fit.textSize = text;
      await open(tester, size, (c) => showLogFoodSheet(c, food('salmon'), Meal.lunch));
      final why = FoodLibrary.byId('a:salmon')!.why;
      expect(find.text(why), findsNothing);
      await press(tester, find.bySemanticsLabel(t.goodAsk));
      expect(find.text(why), findsOneWidget);
      await press(tester, find.bySemanticsLabel(t.goodAsk));
      expect(find.text(why), findsNothing);
      await leave(tester);
    });

    testWidgets('a recipe has it too ($wide)', (tester) async {
      fit.textSize = text;
      final dish = FoodLibrary.dish('salmon-potatoes')!;
      await open(tester, size, (c) => showRecipeSheet(c, fit.dishRecipe(dish), Meal.dinner));
      await press(tester, find.bySemanticsLabel(t.goodAsk));
      expect(find.text(dish.why), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a food with nothing good to say has no ? ($wide)', (tester) async {
      fit.textSize = text;
      const pop = FoodItem(id: 'pop', name: 'Pop', serving: '1 can', macros: Macros(kcal: 140, carbs: 39, sugar: 39));
      await open(tester, size, (c) => showLogFoodSheet(c, pop, Meal.lunch));
      expect(find.text('Pop'), findsWidgets);
      expect(find.bySemanticsLabel(t.goodAsk), findsNothing);
      await leave(tester);
    });

    testWidgets('shake recipes fill the shaker and keep their name ($wide)', (tester) async {
      fit.textSize = text;
      await open(tester, size, showShakeBuilder);
      await press(tester, find.text(t.shakeRecipes));
      for (final r in fit.shakeRecipes.take(3)) {
        expect(find.text(r.name), findsOneWidget);
      }
      final one = fit.shakeRecipes.first;
      await press(tester, find.text(one.name));
      expect([for (final e in fit.shakeMix) e.foodId], [for (final e in one.items) e.foodId]);
      expect(find.text(one.name), findsOneWidget, reason: 'its steps are under the shaker');
      final before = fit.foodLog.length;
      await press(tester, find.text(t.shakeBlend));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      fine(tester, 'blending');
      expect(fit.foodLog.length, before + 1);
      expect(fit.foodLog.last.name, one.name);
      expect(fit.foodLog.last.total.kcal, closeTo(one.total.kcal, 2));
      await leave(tester);
    });

    testWidgets('what can I make: meals on one side, shakes on the other ($wide)', (tester) async {
      fit.textSize = text;
      for (final slug in ['2-milk', 'banana', 'peanut-butter', 'greek-yogurt', 'rice', 'chicken-breast', 'olive-oil']) {
        fit.setAtHome('$kLibraryPrefix$slug', true);
      }
      await open(tester, size, showCanMakeSheet);
      final shakes = {for (final r in fit.shakeRecipes) r.name};
      final meal = fit.canMake(fit.kitchen).first.recipe.name;
      final shake = fit.canMake(fit.kitchen, shakes: true).first.recipe.name;
      expect(shakes, isNot(contains(meal)));
      expect(find.text(meal), findsWidgets);
      expect(find.text(shake), findsNothing);
      await press(tester, find.text(t.shakesWord));
      expect(find.text(shake), findsWidgets);
      expect(find.text(meal), findsNothing);
      await leave(tester);
    });

    testWidgets('a photo of a meal: the answer pasted is read and added with a ≈ ($wide)', (tester) async {
      fit.textSize = text;
      await open(tester, size, (c) => showPhotoAiSheet(c, Meal.lunch));
      expect(find.text(t.photoAiTitle), findsWidgets);
      expect(find.text(t.photoAiSend), findsOneWidget);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') return {'text': _plate};
        if (call.method == 'Clipboard.hasStrings') return {'value': true};
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await press(tester, find.text(t.photoAiPaste));
      expect(find.textContaining('≈'), findsWidgets);
      expect(find.text('House garlic dip'), findsWidgets);
      expect(fit.foodLog, isEmpty, reason: 'nothing is added before you say so');
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog, hasLength(2));
      expect(fit.foodLog.every((e) => e.total.guess && e.meal == Meal.lunch), isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(
          find.byWidgetPredicate((w) =>
              (w is Text && (w.data ?? w.textSpan?.toPlainText() ?? '').contains('≈')) || (w is RollingText && w.text.contains('≈'))),
          findsWidgets,
          reason: 'the day says that it is a guess');
      await leave(tester);
    });
  }
}
