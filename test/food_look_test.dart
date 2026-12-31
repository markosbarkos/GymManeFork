import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:gymmane/widgets/nutrition_art.dart';
import 'package:gymmane/widgets/rolling_text.dart';
import 'package:gymmane/widgets/ruler_picker.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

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
    await tester.pumpWidget(const RepaintBoundary(key: ValueKey('all'), child: GymManeApp()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 1));
    fine(tester, 'the food page');
    if (sheet == null) return;
    sheet(tester.element(find.byType(Scaffold).last));
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, Finder found) async {
    expect(found, findsWidgets);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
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

  testWidgets('QA-082 what is in the shaker does not run over the edge of the sheet', (tester) async {
    fit.fillShake(fit.shakeRecipes.first.items);
    await open(tester, const Size(412, 892), showShakeBuilder);
    final chips = find.byWidgetPredicate((w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal);
    final row = tester.getRect(find.descendant(of: chips, matching: find.byType(Row)).first);
    expect(row.right, greaterThan(408));
    final page = tester.firstRenderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('all')));
    final pixels = (await tester.runAsync(() async {
      final image = await page.toImage();
      return (await image.toByteData())!;
    }))!;
    int at(double y) => pixels.getUint32((y.round() * 412 + 408) * 4);
    expect(at(row.center.dy), at(row.top - 40));
    await leave(tester);
  });

  group('QA-080 the shake pages open smoothly', () {
    Finder drawn() => find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_VesselPainter');
    Finder still() => find.descendant(of: find.byType(PhotoVessel), matching: find.byType(RawImage));

    Future<void> real(WidgetTester tester, [int times = 4]) async {
      for (var i = 0; i < times; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 1));
      }
    }

    Widget bottle({required bool moves, double level = 0.6, Color liquid = const Color(0xFFB5476B)}) => MaterialApp(
          home: Center(
            child: PhotoVessel(
              asset: 'assets/img/vessel-shake.webp',
              texture: 'assets/img/shake-texture.webp',
              animate: moves,
              level: level,
              height: 160,
              liquid: liquid,
              top: 0.407,
              bottom: 0.975,
              curve: 0.066,
            ),
          ),
        );

    testWidgets('the drink is coloured in one go, not strip by strip', (tester) async {
      await tester.pumpWidget(bottle(moves: true));
      await real(tester);
      final paint = tester.widget<CustomPaint>(drawn());
      final canvas = TestRecordingCanvas();
      paint.painter!.paint(canvas, const Size(60, 160));
      Paint of(RecordedInvocation i) => i.invocation.positionalArguments[1] as Paint;
      final layers = [for (final i in canvas.invocations) if (i.invocation.memberName == #saveLayer) of(i)];
      final strips = [
        for (final i in canvas.invocations)
          if (i.invocation.memberName == #drawRect && of(i).shader != null) of(i),
      ];
      expect(strips.length, greaterThan(40));
      expect(strips.where((p) => p.colorFilter != null), isEmpty);
      expect(layers.where((p) => p.colorFilter != null), hasLength(2));
      await leave(tester);
    });

    testWidgets('a bottle that does not move is one picture from the start', (tester) async {
      await tester.pumpWidget(bottle(moves: false));
      await real(tester);
      expect(still(), findsOneWidget);
      expect(drawn(), findsNothing);
      await leave(tester);
    });

    testWidgets('QA-081 a bottle that gets another drink shows it', (tester) async {
      await tester.pumpWidget(bottle(moves: false));
      await real(tester);
      final before = tester.widget<RawImage>(still()).image;
      await tester.pumpWidget(bottle(moves: false, liquid: const Color(0xFF5E8F3A)));
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump();
      expect(tester.widget<RawImage>(still()).image, isNot(same(before)));
      await leave(tester);
    });

    testWidgets('the big shaker stands still while the page slides in, then it moves', (tester) async {
      fit.setVesselMotion(true);
      fit.fillShake(fit.shakeRecipes.first.items);
      await open(tester, const Size(412, 892), null);
      await real(tester);
      showShakeBuilder(tester.element(find.byType(Scaffold).last));
      await tester.pump();
      await real(tester);
      final big = find.byWidgetPredicate((w) => w is PhotoVessel && w.height > 150);
      Finder inBig(Finder f) => find.descendant(of: big, matching: f);
      expect(inBig(find.byType(RawImage)), findsOneWidget);
      expect(inBig(drawn()), findsNothing);
      await settle(tester);
      expect(inBig(drawn()), findsOneWidget);
      final phase = (tester.widget<CustomPaint>(inBig(drawn())).painter as dynamic).phase as double;
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 40));
      expect((tester.widget<CustomPaint>(inBig(drawn())).painter as dynamic).phase, isNot(phase));
      await leave(tester);
    });

    testWidgets('QA-089r opening the shake page again and again leaves no pictures behind', (tester) async {
      fit.fillShake(fit.shakeRecipes.first.items);
      await open(tester, const Size(412, 892), null);
      await real(tester);
      var alive = 0;
      ui.Image.onCreate = (_) => alive++;
      ui.Image.onDispose = (_) => alive--;
      addTearDown(() => ui.Image.onCreate = ui.Image.onDispose = null);
      final page = tester.element(find.byType(NutritionScreen));
      final after = <int>[];
      for (var i = 0; i < 4; i++) {
        showShakeBuilder(page);
        await settle(tester);
        await real(tester);
        await tester.tap(find.text(t.shakeRecipes).last);
        await settle(tester);
        await real(tester);
        Navigator.of(page).pop();
        await settle(tester);
        after.add(alive);
      }
      expect(after.last - after[1], lessThan(5), reason: '$after');
      await leave(tester);
    });

    testWidgets('with 60 recipes only the rows on the screen are made, and all can be reached', (tester) async {
      final base = [for (final d in FoodLibrary.dishes) if (d.shaken) d];
      final all = [...FoodLibrary.dishes];
      addTearDown(() => FoodLibrary.dishes
        ..clear()
        ..addAll(all));
      await open(tester, const Size(412, 892), null);
      for (var i = 0; base.length + i < 60; i++) {
        final d = base[i % base.length];
        FoodLibrary.dishes.add(ReadyDish(id: 'extra$i-shake', name: 'Extra $i', items: d.items, kind: d.kind));
      }
      showShakeBuilder(tester.element(find.byType(Scaffold).last));
      await settle(tester);
      await tester.tap(find.text(t.shakeRecipes).last);
      await settle(tester);
      expect(find.text(base.first.name), findsOneWidget);
      final rows = find.byWidgetPredicate((w) => w is PhotoVessel && w.height < 60);
      expect(rows.evaluate().length, inInclusiveRange(5, 16));
      await tester.scrollUntilVisible(find.text('Extra ${59 - base.length}'), 400, scrollable: find.byType(Scrollable).last);
      await settle(tester);
      expect(rows.evaluate().length, lessThan(17));
      await tester.tap(find.text('Extra ${59 - base.length}'));
      await settle(tester);
      expect(fit.shakeMix.length, base[(59 - base.length) % base.length].items.length);
      await leave(tester);
    });
  });

  group('food sheets, step by step', () {
    const phone = Size(412, 892);

    setUpAll(loadFonts);

    Future<void> typeAmount(WidgetTester tester, String text) async {
      await press(tester, find.byIcon(PhosphorIconsBold.pencilSimple).first);
      await tester.enterText(find.byType(TextField).last, text);
      await tester.tap(find.text(t.set));
      await settle(tester);
    }

    testWidgets('QA-083 two quick taps log one shake, one planned meal, one dish', (tester) async {
      fit.fillShake(fit.shakeRecipes.first.items);
      fit.blendShake('Morning');
      fit.saveMealPlan(
          MealPlan(id: '', name: 'P', items: [fit.entryFor(food('banana'), meal: Meal.lunch)]), {1, 2, 3, 4, 5, 6, 7});
      await open(tester, phone, null);
      final shake = find.text(t.shakeTile);
      await Scrollable.ensureVisible(tester.element(shake), alignment: 0.4);
      await settle(tester);
      for (final gap in const [0, 60]) {
        fit.undoLogged([...fit.foodLog]);
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
        await tester.tap(shake);
        if (gap > 0) await tester.pump(Duration(milliseconds: gap));
        await tester.tap(shake);
        await settle(tester);
        expect(fit.foodLog, hasLength(1), reason: '$gap ms');
      }
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.tap(shake);
      await settle(tester);
      expect(fit.foodLog, hasLength(2));
      fit.undoLogged([...fit.foodLog]);
      await settle(tester);
      await press(tester, find.text(t.mealLunch));
      final log = find.text(t.logPlan);
      await tester.tap(log);
      await tester.tap(log);
      await settle(tester);
      expect(fit.foodLog, hasLength(1));
      await leave(tester);
    });

    testWidgets('two quick taps on the plus of a suggested dish log it once', (tester) async {
      fit.setNutritionGoals(const NutritionGoals(kcal: 2400, protein: 150));
      final dish = fit.mealsThatFit(fit.openMeal).first;
      for (final gap in const [0, 60]) {
        fit.undoLogged([...fit.foodLog], guide: dish.name);
        await open(tester, phone, showIdeasSheet);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
        final plus = tester.getCenter(find.descendant(
            of: find.ancestor(of: find.text(dish.name), matching: find.byType(Row)).first,
            matching: find.byIcon(PhosphorIconsBold.plus)));
        await tester.tapAt(plus);
        if (gap > 0) await tester.pump(Duration(milliseconds: gap));
        await tester.tapAt(plus);
        await settle(tester);
        expect(fit.foodLog, hasLength(dish.items.length), reason: '$gap ms');
        await leave(tester);
      }
    });

    testWidgets('QA-098 two quick taps on the plus of a dish in the vitamins sheet log one dish', (tester) async {
      fit.setNutritionGoals(const NutritionGoals(kcal: 2400, protein: 150));
      for (final gap in const [0, 60, 200]) {
        fit.undoLogged([...fit.foodLog]);
        fit.mealGuides.clear();
        fit.logFood(food('apple'), meal: Meal.breakfast);
        final dish = fit.vitalHelp(todayDate())!.$2;
        await open(tester, phone, showVitaminsSheet);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
        final plus = tester.getCenter(find.bySemanticsLabel('${t.addShort} ${dish.name}'));
        await tester.tapAt(plus);
        if (gap > 0) await tester.pump(Duration(milliseconds: gap));
        await tester.tapAt(plus);
        await settle(tester);
        expect(fit.foodLog, hasLength(1 + dish.items.length), reason: '$gap ms');
        await leave(tester);
      }
    });

    testWidgets('QA-084 the last few grams of a batch can still be taken', (tester) async {
      final b = fit.saveBatch(name: 'Chili', items: [fit.entryFor(food('rice'), servings: 10)])!;
      for (final (left, unit) in const [(3.0, 'kg'), (0.7, 'kg'), (3.0, 'lb')]) {
        fit.setUnits(unit);
        fit.setBatchLeft(b.id, left);
        await open(tester, phone, (c) => showBatchLogSheet(c, b, Meal.lunch));
        await press(tester, find.text(unit == 'lb' ? 'oz' : 'g'));
        await press(tester, find.bySemanticsLabel(t.stepMore));
        await press(tester, find.bySemanticsLabel(t.stepLess));
        fine(tester, 'plus and minus with $left g left');
        await press(tester, find.byType(PrimaryButton));
        fine(tester, 'logging with $left g left');
        expect(fit.foodLog.last.totalGrams, closeTo(left, 0.01));
        expect(fit.batchById(b.id)!.leftGrams, closeTo(0, 0.01));
        await leave(tester);
      }
    });

    testWidgets('QA-085 a typed amount is taken as it is, also a small one', (tester) async {
      await open(tester, phone, (c) => showLogFoodSheet(c, food('broccoli'), Meal.lunch));
      await typeAmount(tester, '3');
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.shownGrams, closeTo(3, 0.01));
      await leave(tester);

      await open(tester, phone, (c) => showLogFoodSheet(c, food('2-milk'), Meal.lunch));
      await typeAmount(tester, '5');
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.totalGrams, closeTo(5, 0.01));
      await leave(tester);

      final pie = fit.saveFood(name: 'Pie', serving: '1 pie', macros: const Macros(kcal: 1000));
      await open(tester, phone, (c) => showLogFoodSheet(c, pie, Meal.lunch));
      await typeAmount(tester, '0,25');
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.servings, closeTo(0.25, 0.001));
      expect(fit.foodLog.last.total.kcal, closeTo(250, 0.01));
      final e = fit.foodLog.last;
      await leave(tester);

      await open(tester, phone, (c) => showEntrySheet(c, e));
      await typeAmount(tester, '0.1');
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.total.kcal, closeTo(100, 0.01));
      await leave(tester);
    });

    testWidgets('QA-087 changing the name of a food leaves its numbers alone', (tester) async {
      const values = Macros(
          kcal: 123.45, protein: 6.66, carbs: 11.11, fat: 3.33, fiber: 0.04, sugar: 2.22, iron: 0.26, potassium: 101.24,
          sat: 0.04, guess: true);
      for (final unit in const ['kg', 'lb']) {
        fit.setUnits(unit);
        final f = fit.saveFood(name: 'Bun', grams: 100, macros: values);
        await open(tester, phone, (c) async => showFoodEditor(c, food: f));
        await tester.enterText(find.byType(TextField).first, 'Bun $unit');
        await press(tester, find.byType(PrimaryButton));
        final now = fit.foodById(f.id)!;
        expect(now.name, 'Bun $unit');
        expect(now.grams, 100);
        expect(now.macros.toJson(), values.toJson());
        await leave(tester);

        final e = fit.logFood(now);
        await open(tester, phone, (c) => showEntryValuesSheet(c, e));
        await tester.enterText(find.byType(TextField).first, 'Roll');
        await press(tester, find.byType(PrimaryButton));
        expect(fit.foodLog.last.name, 'Roll');
        expect(fit.foodLog.last.per.toJson(), values.toJson());
        await leave(tester);

        await open(tester, phone, (c) async => showFoodEditor(c, food: now));
        await press(tester, find.text('100 g'));
        await press(tester, find.text(t.perServingShort));
        await press(tester, find.byType(PrimaryButton));
        expect(fit.foodById(f.id)!.macros.toJson(), values.toJson());
        await leave(tester);
      }
    });

    testWidgets('QA-087 a changed number is taken, the others stay', (tester) async {
      final f = fit.saveFood(
          name: 'Bun', grams: 50, macros: const Macros(kcal: 123.45, protein: 6.66, carbs: 11.11, fat: 3.33, iron: 0.26));
      await open(tester, phone, (c) async => showFoodEditor(c, food: f));
      final kcal = find.widgetWithText(TextField, '123.5');
      await tester.enterText(kcal.evaluate().isEmpty ? find.widgetWithText(TextField, '123') : kcal, '200');
      await press(tester, find.byType(PrimaryButton));
      final m = fit.foodById(f.id)!.macros;
      expect([m.kcal, m.protein, m.carbs, m.fat, m.iron], [200, 6.66, 11.11, 3.33, 0.26]);
      await leave(tester);
    });

    testWidgets('QA-087 a batch weighed in ounces keeps its weight when it is renamed', (tester) async {
      fit.setUnits('lb');
      final b = fit.saveBatch(name: 'Rice', items: [fit.entryFor(food('rice'), servings: 3)], cookedGrams: 1000)!;
      fit.logFromBatch(b, 300);
      await open(tester, phone, (c) => showBatchEditor(c, batch: fit.batchById(b.id)));
      await tester.enterText(find.byType(TextField).first, 'Rice 2');
      await press(tester, find.byType(PrimaryButton));
      final now = fit.batchById(b.id)!;
      expect((now.name, now.cookedGrams, now.leftGrams), ('Rice 2', 1000, 700));
      await leave(tester);
    });

    for (final what in const ['plan', 'dish']) {
      testWidgets('QA-089b Back after a new name asks first ($what)', (tester) async {
        final plan = fit.createMealPlan(name: 'Old');
        final dish = fit.saveRecipe('Old', [fit.entryFor(food('banana'))])!;
        await open(tester, phone,
            (c) => what == 'plan' ? showMealPlanEditor(c, plan: plan) : showDishEditor(c, recipe: dish));
        await tester.enterText(find.widgetWithText(TextField, 'Old'), 'New name');
        await tester.pump();
        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.text(t.planDiscardBody), findsOneWidget);
        await tester.tap(find.text(t.cancel).last);
        await settle(tester);
        await press(tester, find.byType(PrimaryButton));
        expect(what == 'plan' ? fit.mealPlans.single.name : fit.recipes.single.name, 'New name');
        await leave(tester);
      });
    }

    testWidgets('QA-175 the link under Copy request is in sight on the small setting of the phone', (tester) async {
      await open(tester, const Size(384, 832), (c) => showMealAiSheet(c, Meal.lunch));
      final link = tester.getRect(find.text(t.mealAiShowText));
      final sheet = tester.getRect(find.ancestor(of: find.text(t.mealAiTitle), matching: find.byType(SheetScroll)));
      expect(link.bottom, lessThan(sheet.bottom));
      expect(tester.state<ScrollableState>(find.ancestor(of: find.text(t.mealAiShowText), matching: find.byType(Scrollable)).first)
          .position.maxScrollExtent, 0);
      await tester.tapAt(link.center);
      await settle(tester);
      expect(find.text(t.mealAiHideText), findsOneWidget);
      await leave(tester);
    });

    testWidgets('QA-179b the wishes typed for the AI are gone after Delete everything', (tester) async {
      Future<String> notes() async {
        await open(tester, phone, (c) => showMealAiSheet(c, Meal.lunch));
        return tester.widget<TextField>(find.byType(TextField)).controller!.text;
      }

      await notes();
      await tester.enterText(find.byType(TextField), 'no nuts');
      await press(tester, find.text(t.mealAiTagVegan));
      await leave(tester);
      expect(await notes(), 'no nuts');
      await leave(tester);
      fit.resetAllData();
      fit.completeOnboarding();
      expect(await notes(), '');
      expect(fit.aiTags, isEmpty);
      await leave(tester);
    });

    testWidgets('QA-179e a meal of the day that was removed comes back with its food', (tester) async {
      for (final back in [0, 40]) {
        fit.setNutritionDay(shiftDays(todayDate(), -back));
        fit.logFood(food('banana'), meal: Meal.dinner);
        fit.logFood(food('egg'), meal: Meal.lunch);
      }
      fit.saveMealPlan(
          MealPlan(id: '', name: 'P', items: [fit.entryFor(food('rice'), meal: Meal.dinner)], guides: const {'dinner': ['Boil.']}),
          const {1});
      final before = jsonEncode(fit.nutritionJson());
      await open(tester, phone, showTrackersSheet);
      final bin = find.byIcon(PhosphorIconsBold.trash).at(2);
      await Scrollable.ensureVisible(tester.element(bin), alignment: 0.5);
      await settle(tester);
      await tester.tap(bin);
      await settle(tester);
      expect(fit.slotOf(Meal.dinner), isNull);
      expect(fit.foodLog.where((e) => e.meal == Meal.lunch), hasLength(4));
      await tester.tap(find.text(t.undo));
      await settle(tester);
      expect(jsonEncode(fit.nutritionJson()), before);
      await leave(tester);
    });

    Future<void> twice(WidgetTester tester, Finder found, int gap) async {
      await Scrollable.ensureVisible(tester.element(found), alignment: 0.5);
      await settle(tester);
      final at = tester.getCenter(found);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(Duration(milliseconds: gap - 16));
      await tester.tapAt(at);
      await settle(tester);
      await settle(tester);
    }

    int layers() => find.byType(ModalBarrier, skipOffstage: false).evaluate().length;

    testWidgets('QA-207 a double tap on a bin or an x takes away one meal, one fast, one glass, one shake', (tester) async {
      for (final gap in [40, 120, 250]) {
        fit.resetAllData();
        fit.completeOnboarding();
        for (final s in fit.mealSlots) {
          fit.logFood(food('egg'), meal: s.meal);
        }
        final before = jsonEncode(fit.nutritionJson());
        await open(tester, phone, showTrackersSheet);
        await twice(tester, find.byIcon(PhosphorIconsBold.trash).at(2), gap);
        expect(fit.mealSlots.map((s) => s.meal.id), ['breakfast', 'lunch', 'snacks'], reason: '$gap');
        await tester.tap(find.text(t.undo).last);
        await settle(tester);
        expect(jsonEncode(fit.nutritionJson()), before);
        await twice(tester, find.byIcon(PhosphorIconsBold.trash).at(2), gap);
        await tester.pump(const Duration(milliseconds: 500));
        await press(tester, find.byIcon(PhosphorIconsBold.trash));
        expect(fit.mealSlots, hasLength(2), reason: 'the next tap counts again');
        await leave(tester);

        final now = DateTime.now();
        fit.fasts.addAll([
          for (var i = 5; i > 1; i--)
            FastRecord(now.subtract(Duration(days: i, hours: 14)), now.subtract(Duration(days: i)), 14),
        ]);
        final fasts = [...fit.fasts];
        await open(tester, phone, showFastingSheet);
        await twice(tester, find.byIcon(PhosphorIconsRegular.trash).at(2), gap);
        expect((fit.fasts.length, fit.fasts.contains(fasts[1])), (3, false));
        await leave(tester);

        for (var i = 0; i < 4; i++) {
          fit.addWater(100 + i);
        }
        await open(tester, phone, showWaterSheet);
        await twice(tester, find.byIcon(PhosphorIconsBold.x).at(2), gap);
        expect([for (final w in fit.waterLog) w.ml], [100, 102, 103]);
        await leave(tester);

        for (final n in ['Berry', 'Cocoa', 'Mango']) {
          final f = fit.saveFood(name: n, grams: 300, macros: const Macros(kcal: 200, protein: 20));
          fit.setShakeTag(f.id, true);
        }
        fit.fillShake([for (final id in ['banana', 'oats', 'egg', 'rice']) fit.entryFor(food(id))]);
        await open(tester, phone, showShakeBuilder);
        await twice(tester, find.bySemanticsLabel(RegExp('^${t.delete} ')).at(1), gap);
        expect(fit.shakeMix, hasLength(3));
        await twice(tester, find.bySemanticsLabel(t.shakeUntag).first, gap);
        expect((fit.shakeFoods.length, layers()), (2, 2));
        await leave(tester);
      }
    });

    testWidgets('QA-208 a double tap on the x of an ingredient takes away one, and nothing else opens or closes', (tester) async {
      final ids = ['egg', 'banana', 'rice', 'oats'];
      List<FoodEntry> some(int n) => [for (final id in ids.take(n)) fit.entryFor(food(id), meal: Meal.breakfast)];
      Finder xs(int skip) => find.byIcon(PhosphorIconsBold.x).at(skip);
      for (final gap in [40, 120, 250]) {
        for (final (n, i) in [(1, 0), (2, 1), (2, 0), (3, 2), (4, 1)]) {
          await open(tester, phone, (c) => showBatchEditor(c, batch: Batch.fromJson({...fit.saveBatch(name: 'Pot', items: some(n), cookedGrams: 400)!.toJson()})));
          final was = layers();
          await twice(tester, xs(i), gap);
          expect((layers(), find.text('Pot').evaluate().isNotEmpty), (was, true), reason: 'pot $n $i $gap');
          expect(find.byIcon(PhosphorIconsBold.x), findsNWidgets(n - 1));
          await leave(tester);
          if (n == 1) continue;

          final r = fit.saveRecipe('Dish', some(n))!;
          await open(tester, phone, (c) => showRecipeSheet(c, r, Meal.lunch));
          await twice(tester, xs(i), gap);
          expect((layers(), fit.recipes.last.items.length), (was, n - 1), reason: 'recipe $n $i $gap');
          await leave(tester);

          await open(tester, phone, (c) => showDishEditor(c, recipe: Recipe(id: 'x', name: 'Dish', items: some(n))));
          await twice(tester, xs(i + 1), gap);
          expect((layers(), find.byIcon(PhosphorIconsBold.x).evaluate().length), (was, n), reason: 'dish $n $i $gap');
          await leave(tester);

          await open(tester, phone, (c) => showMealPlanEditor(c, plan: MealPlan(id: 'p', name: 'Plan', items: [
                for (final (k, e) in some(n).indexed) e.copyWith(id: '$k'),
              ])));
          await twice(tester, xs(i + 1), gap);
          expect((layers(), find.byIcon(PhosphorIconsBold.x, skipOffstage: false).evaluate().length), (was, n),
              reason: 'plan $n $i $gap');
          await leave(tester);
        }
      }
    });

    testWidgets('QA-209 a double tap on "Log the rest" logs the plan and does not open it', (tester) async {
      fit.saveMealPlan(MealPlan(id: '', name: 'P', items: [fit.entryFor(food('banana'), meal: Meal.lunch), fit.entryFor(food('rice'), meal: Meal.dinner)]),
          {todayDate().weekday});
      await open(tester, phone, null);
      await twice(tester, find.text(t.planLogRest), 120);
      expect((fit.foodLog.length, layers()), (2, 1));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
      await press(tester, find.text('P'));
      expect(layers(), 2);
      await leave(tester);
    });

    testWidgets('QA-179f two quick taps on an ingredient open it once', (tester) async {
      await open(tester, phone, (c) => showAddFoodSheet(c, Meal.lunch, onPick: (_) {}));
      await tester.enterText(find.byType(TextField), 'banana');
      await settle(tester);
      final at = tester.getCenter(find.text('Banana').first) - const Offset(0, 50);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(at);
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settle(tester);
      expect(find.byType(RulerPicker, skipOffstage: false), findsOneWidget);
      await leave(tester);
    });

    for (final (what, sheet) in [
      ('a dish', (BuildContext c) => showDishEditor(c)),
      ('a plan', (BuildContext c) => showMealPlanEditor(c)),
      ('a food', (BuildContext c) => showAddFoodSheet(c, Meal.lunch)),
    ]) {
      testWidgets('QA-179h with the phone sideways you see what you type for $what', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.padding = const FakeViewPadding(top: 34 * 3);
        await open(tester, const Size(832, 384), sheet);
        final field = find.byType(TextField).first;
        await tester.showKeyboard(field);
        tester.view.viewInsets = const FakeViewPadding(bottom: 190 * 3);
        await settle(tester);
        await tester.enterText(field, 'banana');
        await settle(tester);
        final box = tester.getRect(field);
        final list = tester.getRect(find.ancestor(of: find.byType(what == 'a food' ? CustomScrollView : ListView).last, matching: find.byType(Column)).first);
        expect(box.bottom, lessThan(384 - 190));
        expect(box.top, greaterThan(0));
        expect(list.bottom, lessThanOrEqualTo(384 - 190));
        if (what == 'a food') expect(tester.getRect(find.byType(CustomScrollView).last).height, greaterThan(50));
        tester.view.viewInsets = FakeViewPadding.zero;
        await settle(tester);
        expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, 'banana');
        await leave(tester);
      });
    }

    testWidgets('QA-174 sharing a plan shares what the page shows, also before it is saved', (tester) async {
      final plan = fit.saveMealPlan(MealPlan(id: '', name: 'Old', items: [fit.entryFor(food('banana'))]), const {1});
      final dir = Directory.systemTemp.createTempSync('share');
      final messenger = tester.binding.defaultBinaryMessenger;
      const share = MethodChannel('dev.fluttercommunity.plus/share'), paths = MethodChannel('plugins.flutter.io/path_provider');
      final sent = <Map<String, dynamic>>[];
      messenger.setMockMethodCallHandler(paths, (_) async => dir.path);
      messenger.setMockMethodCallHandler(share, (call) async {
        final file = ((call.arguments as Map)['paths'] as List).single as String;
        sent.add(jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>);
        return 'dev.fluttercommunity.plus/share/unavailable';
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(paths, null);
        messenger.setMockMethodCallHandler(share, null);
        dir.deleteSync(recursive: true);
      });
      await open(tester, phone, (c) => showMealPlanEditor(c, plan: plan));
      await tester.enterText(find.widgetWithText(TextField, 'Old'), 'New');
      await press(tester, find.text(t.weekdayInitial(3)).last);
      await tester.tap(find.byIcon(PhosphorIconsBold.dotsThree).last);
      await settle(tester);
      await tester.runAsync(() async {
        await tester.tap(find.text(t.planShare));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await settle(tester);
      final shared = (sent.single['plans'] as List).single as Map;
      expect(shared['n'], 'New');
      expect(shared['days'], [1, 3]);
      expect(fit.mealPlans.single.name, 'Old');
      await leave(tester);
    });

    testWidgets('QA-089m the amount of a food that is in no list can be changed in a dish and a plan', (tester) async {
      final now = DateTime.now();
      final dip = FoodEntry(
          id: 'x', at: now, meal: Meal.lunch, name: 'House dip', grams: 30, per: const Macros(kcal: 168, fat: 18, guess: true));
      final snack = FoodEntry(id: 'y', at: now, meal: Meal.lunch, name: 'Snack', per: const Macros(kcal: 100));
      final r = fit.saveRecipe('Plate', [dip, snack])!;
      await open(tester, phone, (c) => showRecipeSheet(c, r, Meal.lunch));
      await press(tester, find.text('House dip'));
      await typeAmount(tester, '60');
      await press(tester, find.byType(PrimaryButton));
      await press(tester, find.text('Snack'));
      await typeAmount(tester, '2');
      await press(tester, find.byType(PrimaryButton));
      final items = fit.recipes.single.items;
      expect([for (final e in items) (e.name, e.totalGrams.round(), e.total.kcal.round())],
          [('House dip', 60, 336), ('Snack', 0, 200)]);
      expect(items.first.per.guess, isTrue);
      await leave(tester);

      final plan = fit.saveMealPlan(MealPlan(id: '', name: 'P', items: [dip]), {1});
      await open(tester, phone, (c) => showMealPlanEditor(c, plan: plan));
      await press(tester, find.text('House dip'));
      await typeAmount(tester, '15');
      await press(tester, find.byType(PrimaryButton));
      await press(tester, find.byType(PrimaryButton));
      expect(fit.mealPlans.single.items.single.total.kcal, closeTo(84, 0.01));
      await leave(tester);
    });

    testWidgets('QA-089q QA-179c numbers with a comma and a point are read, in kcal and kJ', (tester) async {
      for (final (kj, typed, kcal) in const [
        (false, '1,234.5', 1234.5),
        (false, '1.234,5', 1234.5),
        (false, '12,5', 12.5),
        (true, '418,4', 100.0),
        (false, '1,200', 1200.0),
        (false, '0,125', 0.125),
      ]) {
        fit.setUseKj(kj);
        await open(tester, phone, (c) => showQuickAddSheet(c, Meal.lunch));
        await tester.enterText(find.byType(TextField).at(1), typed);
        await press(tester, find.byType(PrimaryButton));
        expect(fit.foodLog.isEmpty ? 0 : fit.foodLog.last.total.kcal, closeTo(kcal, 0.01), reason: typed);
        await leave(tester);
      }
    });

    testWidgets('QA-089s nothing is cut on a phone 384 wide: batch, tiles', (tester) async {
      void whole(String text) {
        final line = tester.renderObject<RenderParagraph>(find.text(text).last);
        expect(line.size.width, greaterThanOrEqualTo(line.getMaxIntrinsicWidth(double.infinity) - 0.5), reason: text);
      }

      for (final tracker in Tracker.values) {
        fit.setTracker(tracker, true);
      }
      final b = fit.saveBatch(name: 'Chili', items: [fit.entryFor(food('rice'), servings: 10)])!;
      for (final size in const ['normal', 'large']) {
        fit.textSize = size;
        await open(tester, const Size(384, 832), (c) => showBatchLogSheet(c, b, Meal.lunch));
        whole(t.prepOfWhatsLeft);
        whole(t.vitaminsTitle);
        await leave(tester);
      }
    });

    Finder dial(String text) => find.byWidgetPredicate((w) => w is RollingText && w.text == text);

    testWidgets('QA-090 a serving that is no whole number of grams is logged exactly', (tester) async {
      final cookie = fit.saveFood(name: 'Cookie', serving: '1 cookie', grams: 12.5, macros: const Macros(kcal: 60));
      await open(tester, phone, (c) => showLogFoodSheet(c, cookie, Meal.lunch));
      expect(dial('12.5'), findsOneWidget);
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.total.kcal, closeTo(60, 0.001));
      await leave(tester);

      final dish = fit.saveRecipe('Plate', [fit.entryFor(cookie), fit.entryFor(food('banana'))])!;
      await open(tester, phone, (c) => showRecipeSheet(c, dish, Meal.lunch));
      await press(tester, find.text('Cookie'));
      await press(tester, find.byType(PrimaryButton));
      expect(fit.recipes.single.items.first.total.kcal, closeTo(60, 0.001), reason: 'opened and saved without a change');
      await leave(tester);
    });

    testWidgets('QA-091 the amount on the sheet is the amount that was typed', (tester) async {
      await open(tester, phone, (c) => showLogFoodSheet(c, food('broccoli'), Meal.lunch));
      await typeAmount(tester, '2,5');
      expect(dial('2.5'), findsOneWidget);
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.shownGrams, closeTo(2.5, 0.001));
      final e = fit.foodLog.last;
      await leave(tester);
      await open(tester, phone, (c) => showEntrySheet(c, e));
      expect(dial('2.5'), findsOneWidget);
      await typeAmount(tester, '0.7');
      expect(dial('0.7'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('QA-092 raw and back to cooked leaves the amount as it was', (tester) async {
      await open(tester, phone, (c) => showLogFoodSheet(c, food('rice'), Meal.lunch));
      expect(dial('150'), findsOneWidget);
      await press(tester, find.text(t.rawLabel));
      expect(dial('150'), findsNothing);
      await press(tester, find.text(t.cookedLabel));
      expect(dial('150'), findsOneWidget);
      await typeAmount(tester, '62');
      await press(tester, find.text(t.rawLabel));
      await press(tester, find.text(t.cookedLabel));
      expect(dial('62'), findsOneWidget);
      await press(tester, find.byType(PrimaryButton));
      expect(fit.foodLog.last.shownGrams, closeTo(62, 0.001));
      await leave(tester);
    });

    for (final what in const ['duplicate', 'archive']) {
      testWidgets('QA-093 $what a plan with unsaved changes asks first', (tester) async {
        final plan = fit.createMealPlan(name: 'Old');
        fit.addPlanItem(plan.id, fit.entryFor(food('banana'), meal: Meal.lunch));
        await open(tester, phone, (c) => showMealPlanEditor(c, plan: fit.mealPlans.single));
        await tester.enterText(find.widgetWithText(TextField, 'Old'), 'New name');
        await tester.pump();
        final more = find.text(what == 'duplicate' ? t.planDuplicate : t.dishArchive);
        await press(tester, find.bySemanticsLabel(t.mealOptions));
        await press(tester, more);
        expect(find.text(t.planDiscardBody), findsOneWidget);
        await tester.tap(find.text(t.cancel).last);
        await settle(tester);
        expect(fit.mealPlans, hasLength(1));
        expect(fit.archivedPlans, isEmpty);
        expect(find.widgetWithText(TextField, 'New name'), findsOneWidget);
        await press(tester, find.byType(PrimaryButton));
        expect(fit.mealPlans.single.name, 'New name');
        await leave(tester);

        await open(tester, phone, (c) => showMealPlanEditor(c, plan: fit.mealPlans.single));
        await press(tester, find.bySemanticsLabel(t.mealOptions));
        await press(tester, more);
        expect(find.text(t.planDiscardBody), findsNothing);
        expect((fit.mealPlans.length, fit.archivedPlans.length), what == 'duplicate' ? (2, 0) : (1, 1));
        await leave(tester);
      });
    }

    testWidgets('QA-094 a recipe picked far down the list shows the shaker, not its steps', (tester) async {
      for (var i = 0; i < 8; i++) {
        fit.setShakeFood(fit.saveFood(name: 'Mix $i', grams: 300, macros: const Macros(kcal: 300)).id);
      }
      await open(tester, phone, showShakeBuilder);
      await press(tester, find.text(t.shakeRecipes));
      final last = fit.shakeRecipes.last;
      await tester.scrollUntilVisible(find.text(last.name), 300, scrollable: find.byType(Scrollable).last);
      await settle(tester);
      await tester.tap(find.text(last.name));
      await settle(tester);
      final big = find.byWidgetPredicate((w) => w is PhotoVessel && w.height > 150);
      final sheet = tester.getRect(find.byType(CustomScrollView).last);
      expect(tester.getRect(big).top, greaterThan(sheet.top));
      await leave(tester);
    });

    testWidgets('QA-089f the end shown for a fast from the last meal is the end it gets', (tester) async {
      final now = DateTime.now();
      final end = now.subtract(const Duration(hours: 4));
      fit.saveFast(now.subtract(const Duration(hours: 20)), end);
      fit.foodLog.add(FoodEntry(
          id: 'x', at: now.subtract(const Duration(hours: 6, seconds: 1)), meal: Meal.lunch, name: 'x', per: const Macros(kcal: 9)));
      fit.setTracker(Tracker.fasting, true);
      await open(tester, phone, showFastLength);
      await press(tester, find.text(t.fastFromMeal));
      expect(find.text(t.fastUntil(t.clockTime(end.add(Duration(hours: fit.fastGoalHours))))), findsOneWidget);
      await press(tester, find.byType(PrimaryButton));
      expect(fit.fastStart, end);
      fit.cancelFast();
      await leave(tester);
    });

    testWidgets('QA-089c a portion for the last day that can be picked shows that day', (tester) async {
      final b = fit.saveBatch(name: 'Chili', items: [fit.entryFor(food('rice'), servings: 10)])!;
      final last = shiftDays(todayDate(), 7);
      fit.setNutritionDay(last);
      await open(tester, phone, (c) => showBatchLogSheet(c, b, Meal.lunch));
      expect(find.descendant(of: find.byType(SingleChildScrollView), matching: find.text('${last.day}')), findsWidgets);
      expect(find.text(t.weekdayShort(last.weekday)), findsOneWidget);
      await leave(tester);
    });

    testWidgets('QA-089d plus and minus for the servings of a dish go in halves', (tester) async {
      final dish = fit.dishRecipe(FoodLibrary.dishes.first);
      await open(tester, phone, (c) => showRecipeSheet(c, dish, Meal.dinner));
      Finder value(String v) => find.byWidgetPredicate((w) => w is StepperControl && w.value == v);
      Future<void> tap(String label) => press(tester, find.bySemanticsLabel(label));
      await tap(t.stepLess);
      expect(value('0.5'), findsOneWidget);
      await tap(t.stepLess);
      expect(value('0.25'), findsOneWidget);
      await tap(t.stepMore);
      expect(value('0.5'), findsOneWidget);
      await tap(t.stepMore);
      expect(value('1'), findsOneWidget);
      await tester.tap(value('1'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, '15');
      await tester.tap(find.text(t.set));
      await settle(tester);
      await tap(t.stepMore);
      expect(value('15.5'), findsOneWidget);
      await leave(tester);
    });
  });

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
