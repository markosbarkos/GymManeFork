import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/screens/nutrition_screen.dart' show whyFood, whyRecipe;
import 'package:gymmane/services/food_good.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/meal_ai.dart';
import 'package:gymmane/services/shake_mix.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

int sentences(String text) => RegExp(r'[.!?](\s|$)').allMatches(text).length;

void main() {
  setUpAll(() {
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
  });

  LibraryFood food(String slug) => FoodLibrary.byId('$kLibraryPrefix$slug')!;

  FoodEntry eat(String slug, double grams) => fit.entryFor(food(slug).item, servings: grams / 100, meal: Meal.lunch);

  group('why it is good for you', () {
    test('every food and every ready recipe says it, in one or two short sentences', () {
      expect(FoodLibrary.foods.length, 561);
      for (final (name, why) in [
        for (final f in FoodLibrary.foods) (f.name, f.why),
        for (final d in FoodLibrary.dishes) (d.name, d.why),
      ]) {
        expect(why, isNotEmpty, reason: name);
        expect(sentences(why), inInclusiveRange(1, 2), reason: '$name: $why');
        expect(why.length, lessThanOrEqualTo(118), reason: '$name: $why');
        expect(why, endsWith('.'), reason: name);
        expect(why, isNot(matches(RegExp('[—–]|--|  '))), reason: '$name: $why');
      }
    });

    test('what can hurt someone is said', () {
      expect(food('honey').why, contains('Never give it to a baby under one'));
      expect(food('florida-pink-red-grapefruit').why, contains('medicines'));
      expect(food('yuca').why, contains("isn't safe raw"));
      expect(food('kidney-bean').why, contains("aren't safe raw"));
      for (final slug in ['tuna', 'swordfish']) {
        expect(food(slug).why, contains('mercury'));
      }
      for (final slug in ['beef-liver', 'chicken-liver', 'pate']) {
        expect(food(slug).why, contains('pregnancy'));
      }
      for (final slug in ['beer', 'red-wine', 'vodka']) {
        expect(food(slug).why, contains('Not good for your body'));
      }
    });

    test('a food that says it is rich in something really is', () {
      const names = {
        'vitamin A': Nutrient.vitA,
        'vitamin C': Nutrient.vitC,
        'vitamin D': Nutrient.vitD,
        'vitamin E': Nutrient.vitE,
        'vitamin K': Nutrient.vitK,
        'vitamin B12': Nutrient.b12,
        'folate': Nutrient.folate,
        'calcium': Nutrient.calcium,
        'magnesium': Nutrient.magnesium,
        'zinc': Nutrient.zinc,
        'selenium': Nutrient.selenium,
      };
      var seen = 0;
      for (final f in FoodLibrary.foods) {
        for (final MapEntry(key: name, value: v) in names.entries) {
          if (!f.why.toLowerCase().contains('rich in ${name.toLowerCase()}')) continue;
          seen++;
          expect(vitalIn(f.per100, v), greaterThan(0), reason: '${f.name}: ${f.why}');
        }
      }
      expect(seen, greaterThan(40));
    });

    test('a recipe of your own names the food that gives it', () {
      final mine = Recipe(id: 'x', name: 'Bowl', items: [eat('chicken-breast', 150), eat('lentils', 60), eat('olive-oil', 5)]);
      expect(whyRecipe(mine),
          'Protein from the chicken breast builds and repairs muscle. Fibre from the lentils keeps you full longer.');
      final eggs = Recipe(id: 'y', name: 'Eggs', items: [eat('egg', 150), eat('olive-oil', 5)]);
      expect(whyRecipe(eggs), startsWith('Protein from the eggs builds and repairs muscle.'));
      expect(sentences(whyRecipe(eggs)), 2);
    });

    test('a ready recipe keeps its own words until its foods change', () {
      final dish = FoodLibrary.dish('salmon-potatoes')!;
      final recipe = fit.dishRecipe(dish);
      expect(whyRecipe(recipe), dish.why);
      final without = recipe.items.skip(1).toList();
      expect(whyRecipe(recipe, without), isNot(dish.why));
      expect(whyRecipe(recipe, without), isNot(contains('salmon')));
    });

    test('your own food says it from its own numbers, and nothing when there is nothing good to say', () {
      const bar = FoodItem(id: 'f1', name: 'Bar', serving: '1 bar', macros: Macros(kcal: 210, protein: 20, carbs: 18, fat: 7, fiber: 6));
      expect(whyFood(bar), 'Its protein builds and repairs muscle. Its fibre keeps you full longer.');
      const pop = FoodItem(id: 'f2', name: 'Pop', serving: '1 can', macros: Macros(kcal: 140, carbs: 39, sugar: 39));
      expect(whyFood(pop), isEmpty);
    });

    test('names read well inside a sentence', () {
      expect(foodInText('Greek Yogurt'), 'Greek yogurt');
      expect(foodInText('Rolled Oats'), 'rolled oats');
      expect(eatenInText('Egg', food: food('egg'), grams: 50), 'egg');
      expect(eatenInText('Egg', food: food('egg'), grams: 150), 'eggs');
      expect(eatenInText('Blueberry', food: food('blueberry'), grams: 80), 'blueberries');
      expect(eatenInText('Chia Seed', food: food('chia-seed'), grams: 12), 'chia seeds');
    });
  });

  group('shake recipes', () {
    test('they are whole foods, fit the shaker and have no protein powder', () {
      final shakes = fit.shakeRecipes;
      expect(shakes.length, greaterThanOrEqualTo(16));
      for (final r in shakes) {
        expect(r.items, isNotEmpty, reason: r.name);
        expect(r.steps, isNotEmpty, reason: r.name);
        expect(ShakeMix.grams(r.items), lessThanOrEqualTo(kShakeRoom), reason: r.name);
        expect(ShakeMix.drink(r.items), isTrue, reason: '${r.name} is something to drink');
        for (final e in r.items) {
          expect(foldText(e.name).replaceAll('cocoa powder', ''), isNot(matches(RegExp('powder|whey|casein|creatine'))),
              reason: '${r.name}: ${e.name}');
        }
      }
    });

    test('what you can make keeps meals and shakes apart', () {
      const home = ['a:2-milk', 'a:banana', 'a:peanut-butter', 'a:greek-yogurt', 'a:egg', 'a:rice', 'a:chicken-breast', 'a:olive-oil'];
      final meals = fit.canMake(home, count: 60);
      final shakes = fit.canMake(home, count: 60, shakes: true);
      expect(meals, isNotEmpty);
      expect(shakes, isNotEmpty);
      final shakeNames = {for (final r in fit.shakeRecipes) r.name};
      expect(meals.where((m) => shakeNames.contains(m.recipe.name)), isEmpty);
      expect(shakes.every((m) => shakeNames.contains(m.recipe.name)), isTrue);
    });
  });

  group('a photo of a meal', () {
    const answer = '''
Here you go:
```json
{"gymmane":"gymmane-plate","v":1,"name":"Chicken plate","items":[
{"food":"Rice, cooked","grams":220,"serving":"1 cup","liquid":false,"per100":{"kcal":130,"protein":2.7,"carbs":28.2,"fat":0.3,"fiber":0.4}},
{"food":"House garlic dip","grams":30,"serving":"2 tablespoons","liquid":false,"per100":{"kcal":560,"protein":1.1,"carbs":6,"fat":59}}
]}
```''';

    List<AiDraftOption> read(String raw) =>
        resolveMealAi(parseMealAi(raw), meal: Meal.lunch, slots: kDefaultMeals, day: false, own: const [], guess: true);

    test('only the right answer is taken from the clipboard', () {
      expect(isAiAnswer(answer, kPlateAiTag), isTrue);
      expect(isAiAnswer(answer, kMealAiTag), isFalse);
      expect(isAiAnswer(buildPlateAiPrompt(), kPlateAiTag), isFalse, reason: 'our own request is not an answer');
      expect(isAiAnswer('hello', kPlateAiTag), isFalse);
    });

    test('the answer is read, and every number in it is a guess', () {
      final options = read(answer);
      expect(options, hasLength(1));
      expect(options.first.name, 'Chicken plate');
      expect(options.first.items, hasLength(2));
      expect(options.first.items.map((d) => d.serving), ['1 cup', '2 tablespoons']);
      expect(options.first.items.every((d) => d.total.guess), isTrue);
      expect(options.first.total.kcal, closeTo(220 * 1.3 + 30 * 5.6, 45));
      expect(fit.energyMark(options.first.total), '≈ ');
    });

    test('the mark stays after saving and is gone once you type the amount of a known food', () {
      final d = read(answer).first;
      final entry = d.items.first.entry;
      fit.foodLog.add(entry);
      final back = FoodEntry.fromJson(entry.toJson());
      expect(back.total.guess, isTrue);
      expect((entry.total + eat('egg', 50).total).guess, isTrue, reason: 'a total with a guess in it is a guess');
      expect(eat('egg', 50).total.guess, isFalse);
      expect(fit.energyMark(eat('egg', 50).total), isEmpty);
      if (d.items.first.known) {
        fit.updateEntry(entry.id, servings: entry.servings * 1.2);
        expect(fit.foodLog.firstWhere((e) => e.id == entry.id).total.guess, isFalse);
      }
    });
  });
}
