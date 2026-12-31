import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/kitchen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/meal_ai.dart';
import 'package:gymmane/services/shake_mix.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoodItem lib(String slug) => FoodLibrary.byId('$kLibraryPrefix$slug')!.item;

String id(String slug) => '$kLibraryPrefix$slug';

FoodEntry logAgo(String slug, int days, {double grams = 100, Meal meal = Meal.lunch}) {
  fit.setNutritionDay(shiftDays(DateTime.now(), -days));
  final f = lib(slug);
  final e = fit.logFood(f, servings: grams / f.grams, meal: meal);
  fit.setNutritionDay(DateTime.now());
  return e;
}

FoodEntry part(String slug) {
  final p = ShakeMix.partOf(id(slug))!;
  final f = lib(slug);
  return fit.entryFor(f, servings: p.grams / f.grams, meal: Meal.snacks);
}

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
    fit.setUnits('kg');
    fit.setNutritionGoals(const NutritionGoals(kcal: 2400, protein: 150));
  });

  group('fits your day', () {
    test('only meals that fit what is left, at most three, never without protein', () {
      fit.logQuick('Breakfast', const Macros(kcal: 1500, protein: 40), meal: Meal.breakfast);
      final left = fit.leftAfter(Macros.zero).kcal;
      final picks = fit.mealsThatFit(Meal.lunch);
      expect(picks, isNotEmpty);
      expect(picks.length, lessThanOrEqualTo(3));
      for (final r in picks) {
        expect(r.total.kcal, lessThanOrEqualTo(left));
        expect(r.total.protein, greaterThanOrEqualTo(5));
      }
    });

    test('nothing when the day is used up', () {
      fit.logQuick('Feast', const Macros(kcal: 2380, protein: 120));
      expect(fit.mealsThatFit(Meal.dinner), isEmpty);
    });

    test('a meal logged today is not suggested again', () {
      final first = fit.mealsThatFit(Meal.lunch).first;
      fit.logRecipe(first, meal: Meal.lunch);
      expect(fit.mealsThatFit(Meal.lunch).map((r) => r.name), isNot(contains(first.name)));
    });

    test('breakfast picks come from breakfast dishes', () {
      final kinds = {for (final d in FoodLibrary.dishes) '$kDishPrefix${d.id}': d.kind};
      final picks = fit.mealsThatFit(Meal.breakfast);
      expect(picks, isNotEmpty);
      expect(picks.where((r) => kinds[r.id] == DishKind.breakfast).length, picks.length);
    });

    test('a snack gets snack-sized picks', () {
      final snacks = fit.mealsThatFit(Meal.snacks);
      final dinner = fit.mealsThatFit(Meal.dinner);
      expect(snacks, isNotEmpty);
      expect(dinner, isNotEmpty);
      double average(List<Recipe> picks) => picks.fold(0.0, (sum, r) => sum + r.total.kcal) / picks.length;
      expect(average(snacks), lessThan(average(dinner)));
      expect(snacks.every((r) => r.total.kcal < 500), isTrue);
    });

    test('the same day gives the same picks', () {
      final a = fit.mealsThatFit(Meal.dinner).map((r) => r.id).toList();
      final b = fit.mealsThatFit(Meal.dinner).map((r) => r.id).toList();
      expect(a, b);
    });

    test('undo takes the meal and its steps back out', () {
      final r = fit.mealsThatFit(Meal.lunch).first;
      final added = fit.logRecipe(r, meal: Meal.lunch);
      expect(fit.guidesFor(Meal.lunch), isNotEmpty);
      fit.undoLogged(added, guide: r.name);
      expect(fit.entriesOn(DateTime.now()), isEmpty);
      expect(fit.guidesFor(Meal.lunch), isEmpty);
    });
  });

  group('what can I make', () {
    test('every ready meal can be made from its own foods', () {
      for (final d in FoodLibrary.dishes) {
        final home = {for (final (slug, _, _) in d.items) if (!Kitchen.staple(slug)) slug};
        final made = Kitchen.make([d], home);
        expect(made, hasLength(1), reason: d.name);
        expect(made.single.missing, isEmpty, reason: d.name);
      }
    });

    test('oil, salt and spices never count as missing', () {
      expect(Kitchen.staple('olive-oil'), isTrue);
      expect(Kitchen.staple('salt'), isTrue);
      expect(Kitchen.staple('chicken-breast'), isFalse);
    });

    test('a food like the one in the meal counts', () {
      expect(Kitchen.owned('2-milk', {'whole-milk'}), 'whole-milk');
      expect(Kitchen.owned('rice', {'brown-long-grain-rice'}), 'brown-long-grain-rice');
      expect(Kitchen.owned('chicken-breast', {'whole-milk'}), isNull);
    });

    test('foods you log show up at home until they would be used up', () {
      logAgo('chicken-breast', 3);
      logAgo('rice', 20);
      logAgo('egg', 20);
      logAgo('olive-oil', 1, grams: 10);
      expect(fit.kitchen.toSet(), {id('chicken-breast'), id('rice')});
    });

    test('a food you take off stays off until you log it again', () {
      logAgo('chicken-breast', 3);
      fit.setAtHome(id('chicken-breast'), false);
      expect(fit.kitchen, isEmpty);
      logAgo('chicken-breast', 0);
      expect(fit.kitchen, [id('chicken-breast')]);
    });

    test('a food you add is there, newest first', () {
      logAgo('rice', 4);
      fit.setAtHome(id('salmon'), true);
      expect(fit.kitchen, [id('salmon'), id('rice')]);
    });

    test('meals you can make say what is missing by name', () {
      List<String> needs(ReadyDish d) => [for (final (slug, _, _) in d.items) if (!Kitchen.staple(slug)) slug];
      final dish = FoodLibrary.dishes.firstWhere((d) {
        final need = needs(d);
        return need.length >= 3 && Kitchen.owned(need.first, need.skip(1).toSet()) == null;
      });
      final need = needs(dish);
      final made = fit.canMake([for (final slug in need.skip(1)) id(slug)], count: 400);
      final mine = made.firstWhere((m) => m.recipe.id == '$kDishPrefix${dish.id}');
      expect(mine.missing, [FoodLibrary.byId(id(need.first))!.name]);
      expect(made.first.missing.length, lessThanOrEqualTo(mine.missing.length));
    });

    test('nothing at home, nothing to make', () {
      expect(fit.canMake(const []), isEmpty);
    });

    test('the foods at home go into the AI request instead of what was eaten', () {
      final text = buildMealAiPrompt(const MealAiBrief(
        day: false,
        mealId: 'lunch',
        mealLabel: 'Lunch',
        slots: [('breakfast', 'Breakfast'), ('lunch', 'Lunch'), ('dinner', 'Dinner'), ('snacks', 'Snack')],
        kcal: 600,
        protein: 40,
        carbs: 60,
        fat: 20,
        options: 3,
        have: ['Egg', 'Rice'],
      ));
      expect(text, contains('Egg, Rice'));
      expect(text, isNot(contains('offline')));
    });
  });

  group('shake builder', () {
    test('every shake ingredient is in the food list', () {
      for (final p in kShakeParts) {
        expect(FoodLibrary.byId(p.id), isNotNull, reason: p.slug);
      }
    });

    test('every shake ingredient has one short name to show under it', () {
      expect({for (final p in kShakeParts) p.name}, hasLength(kShakeParts.length));
      for (final p in kShakeParts) {
        expect(p.name.length, inInclusiveRange(3, 13), reason: p.slug);
      }
    });

    test('each tap adds one portion and the shaker has a limit', () {
      expect(fit.pourShake(part('2-milk')), isTrue);
      expect(fit.pourShake(part('2-milk')), isTrue);
      expect(fit.pourShake(part('2-milk')), isTrue);
      expect(fit.shakeMix.single.totalGrams, closeTo(750, 0.01));
      expect(ShakeMix.portions(fit.shakeMix.single), 3);
      expect(fit.pourShake(part('2-milk')), isFalse);
      expect(ShakeMix.grams(fit.shakeMix), closeTo(750, 0.01));
    });

    test('taking out removes one portion, then the food', () {
      fit.pourShake(part('banana'));
      fit.pourShake(part('banana'));
      fit.takeFromShake(fit.shakeMix.single);
      expect(fit.shakeMix.single.totalGrams, closeTo(120, 0.01));
      fit.takeFromShake(fit.shakeMix.single);
      expect(fit.shakeMix, isEmpty);
    });

    test('blending saves one shake with the summed numbers and makes it the one-tap shake', () {
      fit.pourShake(part('2-milk'));
      fit.pourShake(part('banana'));
      fit.pourShake(part('peanut-butter'));
      final sum = ShakeMix.total(fit.shakeMix);
      final shake = fit.blendShake('Peanut butter banana shake')!;
      expect(shake.macros.kcal, closeTo(sum.kcal, 0.01));
      expect(shake.macros.protein, closeTo(sum.protein, 0.01));
      expect(shake.grams, closeTo(390, 0.01));
      expect(shake.liquid, isTrue);
      expect(fit.shakeFood?.id, shake.id);
      fit.blendShake('Peanut butter banana shake');
      expect(fit.foods.where((f) => f.name == 'Peanut butter banana shake'), hasLength(1));
    });

    test('QA-089p blending the same shake again keeps what you set for it', () {
      fit.pourShake(part('2-milk'));
      fit.pourShake(part('banana'));
      final shake = fit.blendShake('Banana shake')!;
      fit.saveFood(
          id: shake.id,
          name: shake.name,
          photo: shake.photo,
          serving: '1 bottle',
          grams: shake.grams,
          liquid: shake.liquid,
          macros: shake.macros,
          cat: shake.cat,
          water: 200);
      final again = fit.blendShake('Banana shake')!;
      expect((again.id, again.serving, again.water), (shake.id, '1 bottle', 200));
      fit.logFood(again);
      expect(fit.waterOn(DateTime.now()), 200);
    });

    test('QA-173 another mix with the same name is a second shake, the first stays', () {
      fit.pourShake(part('2-milk'));
      fit.pourShake(part('banana'));
      final first = fit.blendShake('Banana shake')!;
      fit.pourShake(part('rolled-oats'));
      final second = fit.blendShake('Banana shake')!;
      fit.pourShake(part('rolled-oats'));
      final third = fit.blendShake('Banana shake')!;
      expect([first.name, second.name, third.name], ['Banana shake', 'Banana shake 2', 'Banana shake 3']);
      expect(fit.foodById(first.id)!.macros.kcal, first.macros.kcal);
      expect(fit.shakeFoodItems, hasLength(3));
      fit.persistNow();
      fit.loadFromStore();
      fit.takeFromShake(part('rolled-oats'));
      expect(fit.blendShake('Banana shake')!.id, second.id);
      expect(fit.foods, hasLength(3));
      expect(fit.shakeFood!.id, second.id);
    });

    test('a shake without milk is weighed in grams', () {
      fit.pourShake(part('frozen-mixed-berries'));
      fit.pourShake(part('rolled-oats'));
      expect(ShakeMix.drink(fit.shakeMix), isFalse);
      expect(fit.blendShake('Berry oat shake')!.liquid, isFalse);
    });

    test('the name follows the strongest flavours', () {
      fit.pourShake(part('2-milk'));
      fit.pourShake(part('banana'));
      fit.pourShake(part('cocoa-powder'));
      expect(ShakeMix.flavor(fit.shakeMix), 'Chocolate banana');
    });

    test('berries turn the shake red and nothing leaves it milk white', () {
      expect(ShakeMix.color(const []), ShakeMix.milk);
      fit.pourShake(part('2-milk'));
      fit.pourShake(part('frozen-mixed-berries'));
      final c = ShakeMix.color(fit.shakeMix);
      expect(c.r, greaterThan(c.b));
      expect(c.g, lessThan(ShakeMix.milk.g));
    });

    test('the mix and the foods at home survive closing the app', () {
      fit.pourShake(part('banana'));
      fit.setAtHome(id('salmon'), true);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.shakeMix.single.foodId, id('banana'));
      expect(fit.kitchen, [id('salmon')]);
    });
  });
}
