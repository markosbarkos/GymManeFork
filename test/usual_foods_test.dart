import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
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
    fit.resetAllData();
    fit.onboarded = true;
    fit.setNutritionDay(todayDate());
  });

  FoodItem food(String slug) => fit.foodById('$kLibraryPrefix$slug')!;
  List<String> names(Meal meal) => [for (final f in fit.usualFoods(meal)) f.name];

  void ate(String slug, int back, Meal meal, {double servings = 1, bool cooked = false}) {
    fit.foodLog.add(fit
        .entryFor(food(slug), servings: servings, meal: meal, cooked: cooked)
        .copyWith(at: shiftDays(todayDate(), -back).add(const Duration(hours: 12))));
    fit.notifyListeners();
  }

  test('a new user sees everyday foods, all of them one tap away', () {
    final foods = fit.usualFoods(Meal.lunch);
    expect(foods.length, 8);
    for (final f in foods) {
      expect(fit.usualAmount(f), isNotNull, reason: f.name);
    }
    expect(fit.usualAmount(food('egg'))!.servings, 0.5);
    expect(fit.usualAmount(food('banana'))!.servings, 1.2);
  });

  test('foods eaten most at that meal come first', () {
    for (var i = 1; i <= 5; i++) {
      ate('rolled-oats', i, Meal.breakfast);
      if (i <= 3) ate('chicken-breast', i, Meal.lunch);
      if (i == 1) ate('apple', i, Meal.lunch);
    }
    expect(names(Meal.breakfast).first, 'Rolled Oats');
    expect(names(Meal.lunch).first, 'Chicken Breast');
    expect(fit.usualFoods(Meal.lunch).length, 4);
    expect(fit.usualFoods(Meal.lunch).map((f) => f.id).toSet().length, 4, reason: 'no doubles');
  });

  test('oil, spices and sauces from recipes stay out', () {
    for (var i = 1; i <= 4; i++) {
      ate('olive-oil', i, Meal.dinner);
      ate('salmon', i, Meal.dinner);
    }
    expect(names(Meal.dinner).first, 'Salmon');
    expect(names(Meal.dinner), isNot(contains('Olive Oil')));
  });

  test('the usual amount is the last one eaten, cooked or not', () {
    expect(fit.usualAmount(food('chicken-breast')), isNull, reason: 'raw or cooked is asked the first time');
    ate('chicken-breast', 2, Meal.lunch, servings: 2, cooked: true);
    ate('chicken-breast', 5, Meal.lunch, servings: 1);
    final amount = fit.usualAmount(food('chicken-breast'))!;
    expect(amount.servings, 2);
    expect(amount.cooked, isTrue);
    final mine = fit.saveFood(name: 'My bar', macros: const Macros(kcal: 210, protein: 20));
    expect(fit.usualAmount(mine), (servings: 1.0, cooked: false));
  });

  test('tapping twice makes one line with twice the food, and it can be taken back', () {
    final egg = food('egg');
    final amount = fit.usualAmount(egg)!;
    final first = fit.addPortion(egg, amount, Meal.breakfast);
    final second = fit.addPortion(egg, amount, Meal.breakfast);
    expect(second.id, first.id);
    expect(fit.entriesOn(todayDate()).single.servings, closeTo(1, 0.001));
    fit.addPortion(egg, amount, Meal.lunch);
    expect(fit.entriesOn(todayDate()).length, 2, reason: 'another meal is another line');
    fit.takePortion(first.id, amount);
    expect(fit.entriesOn(todayDate()).firstWhere((e) => e.id == first.id).servings, closeTo(0.5, 0.001));
    fit.takePortion(first.id, amount);
    expect(fit.entriesOn(todayDate()).single.meal, Meal.lunch);
    fit.takePortion('gone', amount);
    expect(fit.entriesOn(todayDate()).length, 1);
  });

  test('raw and cooked never mix in one line', () {
    final rice = food('rice');
    fit.addPortion(rice, (servings: 1, cooked: false), Meal.lunch);
    fit.addPortion(rice, (servings: 1, cooked: true), Meal.lunch);
    expect(fit.entriesOn(todayDate()).length, 2);
  });

  test('a food put away is not suggested', () {
    final mine = fit.saveFood(name: 'Old bar', macros: const Macros(kcal: 210, protein: 20));
    expect(names(Meal.snacks), contains('Old bar'));
    fit.setFoodArchived(mine.id, true);
    expect(names(Meal.snacks), isNot(contains('Old bar')));
  });
}
