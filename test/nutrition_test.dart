import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/shake_mix.dart';
import 'package:gymmane/services/sticker_cutout.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoodItem lib(String name) => FoodLibrary.foods.firstWhere((f) => f.name == name).item;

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
  });

  const whey = Macros(kcal: 120, protein: 24, carbs: 3, fat: 1.5);

  group('comidas', () {
    test('apuntar un alimento suma sus macros por ración', () {
      final food = fit.saveFood(name: 'Whey', serving: '30 g', macros: whey);
      fit.logFood(food, servings: 1.5, meal: Meal.snacks);
      final total = fit.totalOn(DateTime.now());
      expect(total.kcal, 180);
      expect(total.protein, 36);
      expect(fit.entriesOn(DateTime.now()).single.meal, Meal.snacks);
    });

    test('el añadido rápido sin números no apunta nada y sin kcal las calcula', () {
      expect(fit.logQuick('Nada', Macros.zero), isNull);
      final e = fit.logQuick('', const Macros(kcal: 500, protein: 30))!;
      expect(fit.totalOn(DateTime.now()).kcal, 500);
      expect(e.name, isEmpty);
    });

    test('quitar y deshacer deja la comida como estaba', () {
      final e = fit.logQuick('Pollo', const Macros(kcal: 640, protein: 48))!;
      final gone = fit.removeEntry(e.id)!;
      expect(fit.entriesOn(DateTime.now()), isEmpty);
      fit.restoreEntry(gone);
      expect(fit.totalOn(DateTime.now()).protein, 48);
    });

    test('lo apuntado en otro día no cuenta para hoy', () {
      fit.setNutritionDay(shiftDays(DateTime.now(), -2));
      fit.logQuick('Ayer', const Macros(kcal: 300));
      expect(fit.totalOn(DateTime.now()).kcal, 0);
      expect(fit.totalOn(fit.nutritionDay).kcal, 300);
    });

    test('no se puede ir más allá de una semana', () {
      fit.setNutritionDay(shiftDays(DateTime.now(), 10));
      final now = DateTime.now();
      expect(fit.nutritionDay, DateTime(now.year, now.month, now.day + 7));
    });

    test('borrar un alimento no borra lo que ya se apuntó', () {
      final food = fit.saveFood(name: 'Pan', macros: const Macros(kcal: 180));
      fit.logFood(food);
      fit.deleteFood(food.id);
      expect(fit.foods, isEmpty);
      expect(fit.totalOn(DateTime.now()).kcal, 180);
    });
  });

  group('agua y suplementos', () {
    test('cada vaso suma su tamaño y deshacer quita el último', () {
      fit.addWater();
      fit.addWater(500);
      expect(fit.waterOn(DateTime.now()), fit.activeGoals.glassMl + 500);
      expect(fit.undoWater(), isTrue);
      expect(fit.waterOn(DateTime.now()), fit.activeGoals.glassMl);
    });

    test('#298 un batido con agua suma al agua del día y se va al quitarlo', () {
      final shake = fit.saveFood(name: 'Whey con agua', serving: '1 batido', macros: whey, water: 500);
      expect(FoodItem.fromJson(shake.toJson()).water, 500);
      final e = fit.logFood(shake, servings: 1.5);
      fit.addWater(250);
      expect(fit.waterFromFoodOn(DateTime.now()), 750);
      expect(fit.waterOn(DateTime.now()), 1000);
      expect(FoodEntry.fromJson(e.toJson()).waterMl, 750);
      fit.removeEntry(e.id);
      expect(fit.waterOn(DateTime.now()), 250);
      final milk = fit.saveFood(name: 'Whey con leche', macros: whey);
      fit.logFood(milk);
      expect(fit.waterOn(DateTime.now()), 250);
    });

    test('el agua en litros no pierde los cuartos', () {
      expect(fit.waterValue(250), '0.25');
      expect(fit.waterValue(1750), '1.75');
      expect(fit.waterValue(2000), '2');
      expect(fit.waterLabel(1250), '1.25 L');
      expect(fit.waterLabel(250), '250 ml');
    });
  });

  group('objetivos', () {
    test('sin tocar nada salen del perfil, y al fijarlos mandan los tuyos', () {
      fit.profile.weightKg = 80;
      final auto = fit.activeGoals;
      expect(auto.protein, 144);
      expect(auto.waterMl, 2750);
      fit.setNutritionGoals(auto.copyWith(protein: 180));
      expect(fit.activeGoals.protein, 180);
    });

    test('changing the water, the glass or the fiber keeps the calories on your profile', () {
      fit.profile.weightKg = 80;
      final auto = fit.activeGoals;
      expect(fit.goalsFollowProfile, isTrue);
      fit.setNutritionGoals(auto.copyWith(glassMl: 300));
      expect(fit.goalsFollowProfile, isTrue);
      fit.setNutritionGoals(fit.activeGoals.copyWith(waterMl: 3500));
      fit.setNutritionGoals(fit.activeGoals.copyWith(fiber: 45));
      expect(fit.nutritionGoalsSet, isFalse);
      expect(fit.goalsFollowProfile, isFalse);
      fit.addBodyweight(90);
      final now = fit.activeGoals;
      expect(now.kcal, isNot(auto.kcal));
      expect(now.protein, 162);
      expect((now.waterMl, now.glassMl, now.fiber), (3500, 300, 45));
      fit.persistNow();
      fit.loadFromStore();
      expect((fit.activeGoals.waterMl, fit.activeGoals.fiber, fit.activeGoals.protein), (3500, 45, 162));
      fit.followProfileGoals();
      expect(fit.goalsFollowProfile, isTrue);
      expect(fit.activeGoals.waterMl, isNot(3500));
      expect(fit.activeGoals.glassMl, 300);
    });

    test('your own calories stay until you go back to the profile', () {
      fit.setNutritionGoals(fit.activeGoals.copyWith(kcal: 3000));
      fit.addBodyweight(90);
      expect(fit.activeGoals.kcal, 3000);
      fit.followProfileGoals();
      expect(fit.activeGoals.kcal, fit.suggestedGoals.kcal);
      final before = fit.activeGoals.kcal;
      fit.addBodyweight(60);
      expect(fit.activeGoals.kcal, isNot(before));
    });

    test('a weigh-in from Health Connect moves the profile and the goals too', () {
      fit.addBodyweight(80);
      final before = fit.activeGoals.protein;
      final at = DateTime.now().add(const Duration(minutes: 1)).millisecondsSinceEpoch.toDouble();
      expect(fit.importWeighIns([[at, 90]]), isTrue);
      expect(fit.profile.weightKg, 90);
      expect(fit.calWeight, 90);
      expect(fit.activeGoals.protein, isNot(before));
    });
  });

  group('ritmo semanal del peso', () {
    void weighIns(List<(int, double)> list) {
      final n = DateTime.now();
      for (final (ago, kg) in list) {
        fit.bodyweight.add(BodyweightEntry(DateTime(n.year, n.month, n.day - ago, 8), kg));
      }
    }

    test('con pocos pesajes no hay ritmo', () {
      weighIns([(2, 80), (1, 79.8)]);
      expect(fit.weightPace, isNull);
      expect(fit.weightPaceStatus, isNull);
    });

    test('mide kg y % por semana y lo compara con lo que buscas', () {
      weighIns([(14, 81), (7, 80.5), (0, 80)]);
      final pace = fit.weightPace!;
      expect(pace.kgPerWeek, closeTo(-0.5, 0.01));
      expect(pace.pctPerWeek, closeTo(-0.5 / 80.5 * 100, 0.01));
      expect(fit.weightPaceStatus, isNull, reason: 'sin objetivo no sabe qué buscas');
      fit.setWeightAim('lose');
      expect(fit.weightPaceStatus, 'onPace');
      fit.setWeightAim('gain');
      expect(fit.weightPaceStatus, 'wrongWay');
      fit.setWeightAim('hold');
      expect(fit.weightPaceStatus, 'drifting');
      fit.setWeightAim('');
      fit.setWeightGoal(75);
      expect(fit.effectiveWeightAim, 'lose');
      fit.setWeightAim('hold');
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.weightAim, 'hold');
    });

    test('perder demasiado rápido se avisa', () {
      weighIns([(14, 84), (7, 82), (0, 80)]);
      fit.setWeightAim('lose');
      expect(fit.weightPaceStatus, 'tooFast');
    });
  });

  group('guardado', () {
    test('todo sobrevive a cerrar la app', () {
      final food = fit.saveFood(name: 'Whey', photo: 'food-x.png', serving: '30 g', macros: whey);
      fit.logFood(food, meal: Meal.breakfast);
      fit.addWater(750);
      fit.setNutritionGoals(const NutritionGoals(kcal: 2500, protein: 170));
      fit.persistNow();

      fit.loadFromStore();
      expect(fit.foods.single.photo, 'food-x.png');
      expect(fit.totalOn(DateTime.now()).protein, 24);
      expect(fit.waterOn(DateTime.now()), 750);
      expect(fit.activeGoals.kcal, 2500);
    });

    test('al restaurar una copia las fotos apuntan a los ficheros nuevos', () {
      fit.saveFood(name: 'Whey', photo: 'viejo.png', macros: whey);
      final data = fit.toJson();
      fit.applyBackup(data, restoredFoods: {'viejo.png': 'nuevo.png'});
      expect(fit.foods.single.photo, 'nuevo.png');
    });

    test('borrar todos los datos vacía la nutrición', () {
      fit.logQuick('x', const Macros(kcal: 100));
      fit.addWater();
      fit.resetAllData();
      expect(fit.foodLog, isEmpty);
      expect(fit.waterLog, isEmpty);
      expect(fit.nutritionGoalsSet, isFalse);
    });
  });

  group('base de alimentos', () {
    test('se carga entera y busca sin tildes en el idioma de la app', () {
      expect(FoodLibrary.foods.length, greaterThan(500));
      final hits = FoodLibrary.search('bananá');
      expect(hits.first.name, startsWith('Banana'));
      expect(FoodLibrary.search('chicken breast'), isNotEmpty);
      expect(FoodLibrary.search('   '), isEmpty);
    });

    test('plurals, everyday names and small typos find the food', () {
      String first(String q) => FoodLibrary.search(q).first.name;
      expect(first('eggs'), 'Egg');
      expect(FoodLibrary.search('eggs').take(3).map((f) => f.name), isNot(contains('Eggplant')));
      expect(first('bananas'), 'Banana');
      expect(first('strawberries'), 'Strawberry');
      expect(first('potatoes'), 'Potato');
      expect(first('white rice'), 'Rice');
      expect(first('canned tuna'), 'Canned Tuna in Oil');
      expect(FoodLibrary.search('canned tuna').map((f) => f.name), contains('Canned Tuna in Water'));
      expect(first('lean ground beef'), 'Ground Beef');
      expect(first('brocoli'), 'Broccoli');
      expect(first('hummus'), contains('Hummus'));
      expect(FoodLibrary.search('zzzzzz'), isEmpty);
      expect(FoodLibrary.byId('a:whey-protein'), isNull);
      expect(File(FoodLibrary.byId('a:banana')!.asset).existsSync(), isTrue);
    });

    test('apuntar en gramos guarda los gramos y escala por 100 g', () {
      final rice = FoodLibrary.search('rice').first.item;
      expect(rice.grams, 100);
      final e = fit.logFood(rice, servings: 1.5);
      expect(e.totalGrams, 150);
      expect(fit.totalOn(DateTime.now()).kcal, closeTo(rice.macros.kcal * 1.5, 0.01));
      expect(fit.foodById(rice.id)?.macros.kcal, rice.macros.kcal);
      expect(e.name, 'Rice');
    });

    test('cocido convierte el peso al crudo con el rendimiento del alimento', () {
      final rice = lib('Rice');
      expect(rice.canCook, isTrue);
      final e = fit.logFood(rice, servings: 250 / rice.cookedYield / 100, cooked: true);
      expect(e.cooked, rice.cookedYield);
      expect(e.shownGrams, closeTo(250, 0.01));
      expect(fit.totalOn(DateTime.now()).kcal, closeTo(rice.macros.kcal, 0.5));
      expect(lib('Chicken Breast').cookedYield, 0.75);
      expect(lib('Serrano Ham').canCook, isFalse);
    });

    test('las fotos de la base son assets y no se borran ni se exportan', () {
      final egg = lib('Egg');
      expect(egg.photo, 'asset:assets/food/egg.webp');
      expect(File(assetOfPhoto(egg.photo)).existsSync(), isTrue);
      final mine = fit.saveFood(name: 'Mi huevo', photo: egg.photo, grams: 100, macros: egg.macros);
      final data = fit.toJson();
      fit.applyBackup(data, restoredFoods: {});
      expect(fit.foods.single.photo, mine.photo);
    });

    test('los líquidos van en ml y traen ración de vaso', () {
      final milk = FoodLibrary.foods.firstWhere((f) => f.id == 'a:whole-milk');
      expect(milk.liquid, isTrue);
      expect(milk.portion, PortionKind.glass);
      expect(milk.portionGrams, 250);
    });
  });

  group('platos hechos', () {
    test('todos los platos traen todos sus ingredientes de la base', () {
      expect(FoodLibrary.dishes.length, greaterThan(20));
      for (final d in FoodLibrary.dishes) {
        expect(fit.dishRecipe(d).items.length, d.items.length, reason: d.id);
        expect(d.name, isNotEmpty);
        expect(d.steps.length, greaterThan(1), reason: d.id);
        expect(d.minutes, greaterThan(0), reason: d.id);
      }
    });

    test('el arroz del plato va en peso cocido y se apunta en crudo', () {
      final r = fit.dishRecipe(FoodLibrary.dishes.firstWhere((d) => d.id == 'chicken-rice'));
      final rice = r.items.firstWhere((e) => e.foodId == 'a:rice');
      expect(rice.shownGrams, closeTo(250, 0.01));
      expect(rice.totalGrams, closeTo(250 / lib('Rice').cookedYield, 0.01));
      expect(r.total.kcal, greaterThan(400));
    });

    test('#355 la foto de una comida guardada se conserva al editarla y al guardar', () {
      final dish = fit.searchDishes('rice with tomato').single;
      final r = fit.saveRecipe('Mi arroz', dish.items, photo: 'recipe_1.jpg')!;
      expect(r.photo, 'recipe_1.jpg');
      fit.updateRecipe(r.id, dish.items.take(1).toList());
      fit.renameRecipe(r.id, 'Arroz');
      final kept = fit.recipes.single;
      expect(kept.photo, 'recipe_1.jpg');
      expect(Recipe.fromJson(kept.toJson()).photo, 'recipe_1.jpg');
      fit.setRecipePhoto(r.id, '');
      expect(fit.recipes.single.photo, isEmpty);
      expect(fit.recipes.single.toJson().containsKey('ph'), isFalse);
    });

    test('se buscan sin tildes y no se guardan solos', () {
      expect(fit.searchDishes('bolognése').single.name, 'Spaghetti bolognese');
      final r = fit.searchDishes('coffee with milk').single;
      expect(fit.isOwnRecipe(r.id), isFalse);
      fit.logRecipe(r, meal: Meal.breakfast);
      expect(fit.recipes, isEmpty);
      expect(fit.entriesOn(DateTime.now()).length, 2);
    });

    test('editar una comida propia cambia sus ingredientes y no se queda vacía', () {
      final dish = fit.searchDishes('rice with tomato').single;
      final r = fit.saveRecipe('Mi arroz', dish.items)!;
      expect(fit.isOwnRecipe(r.id), isTrue);
      fit.updateRecipe(r.id, [r.items.first.copyWith(servings: r.items.first.servings * 2)]);
      expect(fit.recipes.single.items.length, 1);
      expect(fit.recipes.single.name, 'Mi arroz');
      fit.updateRecipe(r.id, const []);
      expect(fit.recipes.single.items.length, 1);
    });
  });

  group('amounts people say', () {
    test('eggs and fruit show as a count and oil in spoons, in kg and in lb', () {
      final egg = fit.logFood(lib('Egg'), servings: 1, meal: Meal.breakfast);
      final banana = fit.logFood(lib('Banana'), servings: 0.6, meal: Meal.breakfast);
      final oil = fit.logFood(lib('Olive Oil'), servings: 0.135, meal: Meal.lunch);
      final rice = fit.logFood(lib('Rice'), servings: 1.5, meal: Meal.lunch);
      for (final units in ['kg', 'lb']) {
        fit.setUnits(units);
        expect(fit.servingLabel(egg), '2 eggs');
        expect(fit.servingLabel(banana), '½ banana');
        expect(fit.servingLabel(oil), '1 tbsp');
      }
      fit.setUnits('kg');
      expect(fit.servingLabel(rice), '150 g');
      fit.setUnits('lb');
      expect(fit.servingLabel(rice), '5.3 oz');
    });

    test('dry foods share one exact grams switch, any other food has its own', () {
      String shown(String slug, double grams) =>
          fit.amountOf(fit.entryFor(fit.foodById('$kLibraryPrefix$slug')!, servings: grams / 100, meal: Meal.lunch));
      bool on(String slug) => fit.exactGrams('$kLibraryPrefix$slug');
      expect(shown('cocoa-powder', 11), t.amountTbsp('2'));
      fit.setExactGrams('${kLibraryPrefix}flour', true);
      expect([for (final s in ['flour', 'cocoa-powder', 'sugar', 'oats', 'rice', 'banana', 'olive-oil']) on(s)],
          [true, true, true, true, true, false, false]);
      expect(shown('cocoa-powder', 11), '11 g');
      expect(shown('banana', 120), t.amountCount('1', 'banana'));
      fit.setExactGrams('${kLibraryPrefix}banana', true);
      fit.setUnits('lb');
      expect([shown('flour', 137), shown('banana', 137)], ['137 g', '137 g'], reason: 'grams even where weights are in pounds');
      expect(shown('chicken-breast', 137), endsWith('oz'));
      final saved = fit.nutritionJson();
      fit.setExactGrams('${kLibraryPrefix}sugar', false);
      expect(on('flour'), isFalse);
      fit.loadNutrition(saved);
      expect([on('flour'), on('banana'), on('apple')], [true, true, false]);
      fit.setUnits('kg');
    });

    test('ready meals list their eggs and fruit by count', () {
      ReadyDish dish(String id) => FoodLibrary.dishes.firstWhere((d) => d.id == id);
      String line(String id, String slug) =>
          fit.servingLabel(fit.dishRecipe(dish(id)).items.firstWhere((e) => e.foodId == 'a:$slug'));
      fit.setUnits('lb');
      expect(line('scrambled-eggs', 'egg'), '3 eggs');
      expect(line('oatmeal', 'banana'), '1 banana');
      expect(line('avocado-toast', 'avocado'), '½ avocado');
      expect(line('tomato-toast', 'bread'), '2 slices');
      expect(line('chicken-rice', 'rice'), '8.8 oz · cooked');
    });
  });

  group('comidas guardadas y repetir', () {
    test('una comida guardada se apunta entera y se puede escalar', () {
      fit.logQuick('Avena', const Macros(kcal: 300, protein: 10), meal: Meal.breakfast);
      fit.logQuick('Whey', const Macros(kcal: 120, protein: 24), meal: Meal.breakfast);
      final r = fit.saveRecipe('Desayuno', fit.entriesOn(DateTime.now()))!;
      expect(fit.saveRecipe('  ', fit.foodLog), isNull);
      fit.setNutritionDay(shiftDays(DateTime.now(), -1));
      final added = fit.logRecipe(r, meal: Meal.lunch, factor: 2);
      expect(added.length, 2);
      expect(fit.totalOn(fit.nutritionDay).kcal, 840);
      expect(added.every((e) => e.meal == Meal.lunch), isTrue);
      expect(r.items.first.id, isNot(added.first.id));
    });

    test('un plato archivado sale de la estantería y del buscador, y se recuerda', () {
      fit.logQuick('Avena', const Macros(kcal: 300), meal: Meal.breakfast);
      final r = fit.saveRecipe('Gachas', fit.entriesOn(DateTime.now()))!;
      fit.setRecipeArchived(r.id, true);
      expect(fit.activeRecipes, isEmpty);
      expect(fit.searchRecipes('gach'), isEmpty);
      expect(fit.archivedRecipeList.single.id, r.id);

      fit.persistNow();
      fit.loadFromStore();
      expect(fit.isRecipeArchived(r.id), isTrue);

      fit.setRecipeArchived(r.id, false);
      expect(fit.activeRecipes.single.id, r.id);
      fit.setRecipeArchived(r.id, true);
      fit.deleteRecipe(r.id);
      expect(fit.archivedRecipes, isEmpty);
    });

    test('repetir una comida de otro día la copia al día abierto', () {
      fit.setNutritionDay(shiftDays(DateTime.now(), -2));
      fit.logQuick('Pollo', const Macros(kcal: 500), meal: Meal.dinner);
      fit.logQuick('Fruta', const Macros(kcal: 80), meal: Meal.snacks);
      fit.setNutritionDay(DateTime.now());
      final from = fit.daysWithMeal(Meal.dinner);
      expect(from.length, 1);
      fit.copyMeal(from.single, Meal.dinner);
      expect(fit.totalOn(DateTime.now()).kcal, 500);
      expect(fit.daysWithMeal(Meal.dinner).length, 1);
    });

    test('repetir el día entero copia cada comida en la suya', () {
      fit.setNutritionDay(shiftDays(DateTime.now(), -1));
      fit.logQuick('Avena', const Macros(kcal: 300), meal: Meal.breakfast);
      fit.logQuick('Pasta', const Macros(kcal: 700), meal: Meal.lunch);
      fit.setNutritionDay(DateTime.now());
      final from = fit.daysWithMeal(null);
      expect(from.length, 1);
      final added = fit.copyDay(from.single);
      expect(added.length, 2);
      final today = fit.entriesOn(DateTime.now());
      expect(today.firstWhere((e) => e.name == 'Avena').meal, Meal.breakfast);
      expect(today.firstWhere((e) => e.name == 'Pasta').meal, Meal.lunch);
      expect(fit.totalOn(shiftDays(DateTime.now(), -1)).kcal, 1000);
    });

    test('vaciar una comida se deshace y mover la pasa entera a otra', () {
      fit.logQuick('Huevos', const Macros(kcal: 200), meal: Meal.breakfast);
      fit.logQuick('Café', const Macros(kcal: 40), meal: Meal.breakfast);
      fit.logQuick('Pasta', const Macros(kcal: 700), meal: Meal.lunch);
      final gone = fit.clearMeal(Meal.breakfast);
      expect(gone.length, 2);
      expect(fit.totalOn(DateTime.now()).kcal, 700);
      fit.restoreEntries(gone);
      expect(fit.totalOn(DateTime.now()).kcal, 940);
      final moved = fit.moveMeal(Meal.breakfast, Meal.lunch);
      expect(moved.length, 2);
      var today = fit.entriesOn(DateTime.now());
      expect(today.where((e) => e.meal == Meal.lunch).length, 3);
      expect(today.where((e) => e.meal == Meal.breakfast), isEmpty);
      fit.moveEntries(moved, Meal.breakfast);
      today = fit.entriesOn(DateTime.now());
      expect(today.where((e) => e.meal == Meal.lunch).single.name, 'Pasta');
      expect(fit.moveMeal(Meal.lunch, Meal.lunch), isEmpty);
    });

    test('mover una entrada a otro día conserva la hora y se puede deshacer', () {
      final e = fit.logQuick('Cena', const Macros(kcal: 600), meal: Meal.dinner)!;
      final ayer = shiftDays(DateTime.now(), -1);
      fit.moveEntryToDay(e.id, ayer);
      expect(fit.totalOn(DateTime.now()).kcal, 0);
      expect(fit.totalOn(ayer).kcal, 600);
      expect(fit.entriesOn(ayer).single.at.hour, e.at.hour);
      fit.moveEntryToDay(e.id, DateTime.now());
      expect(fit.totalOn(DateTime.now()).kcal, 600);
    });

    test('los favoritos se guardan, van primero los últimos y se van al borrar el alimento', () {
      final mine = fit.saveFood(name: 'Whey', serving: '30 g', macros: whey);
      final egg = lib('Egg');
      fit.toggleFavoriteFood(egg.id);
      fit.toggleFavoriteFood(mine.id);
      expect([for (final f in fit.favoriteFoodItems) f.id], [mine.id, egg.id]);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.isFavoriteFood(egg.id), isTrue);
      fit.deleteFood(mine.id);
      expect([for (final f in fit.favoriteFoodItems) f.id], [egg.id]);
      fit.toggleFavoriteFood(egg.id);
      expect(fit.favoriteFoodItems, isEmpty);
    });

    test('las comidas guardadas sobreviven a cerrar la app', () {
      fit.logQuick('Tostada', const Macros(kcal: 200, fiber: 4));
      fit.saveRecipe('Merienda', fit.foodLog);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.recipes.single.name, 'Merienda');
      expect(fit.recipes.single.total.fiber, 4);
    });
  });

  group('objetivos y quemado', () {
    test('lo quemado solo se suma si lo activas y sin contar el reposo', () {
      fit.profile.weightKg = 80;
      fit.setNutritionGoals(const NutritionGoals(kcal: 2000));
      final n = DateTime.now();
      fit.sessions.add(LoggedSession(DateTime(n.year, n.month, n.day, 12), 3600, const []));
      expect(fit.burnedOn(DateTime.now()), 320);
      expect(fit.kcalBudgetOn(DateTime.now()), 2000);
      fit.setAddBurned(true);
      expect(fit.kcalBudgetOn(DateTime.now()), 2320);
    });

    test('las calorías sugeridas siguen al objetivo de peso', () {
      fit.profile.weightKg = 80;
      final base = fit.suggestedGoals.kcal;
      fit.setWeightGoal(74);
      expect(fit.suggestedGoals.kcal, base - 500);
      expect(fit.suggestedGoals.protein, 160);
      fit.setWeightGoal(86);
      expect(fit.suggestedGoals.kcal, base + 300);
      fit.setWeightGoal(80.3);
      expect(fit.suggestedGoals.kcal, base);
    });

    test('en descanso mandan los objetivos de descanso', () {
      fit.setNutritionGoals(const NutritionGoals(kcal: 2600, protein: 160));
      fit.splitRestGoals(true);
      final past = shiftDays(DateTime.now(), -3);
      expect(fit.goalsFor(past).kcal, 2210);
      expect(fit.goalsFor(past).protein, 160);
      fit.sessions.add(LoggedSession(past, 1800, const []));
      expect(fit.goalsFor(past).kcal, 2600);
      fit.splitRestGoals(false);
      expect(fit.restGoals, isNull);
    });

    test('kJ solo cambia cómo se muestra, no lo guardado', () {
      fit.setUseKj(true);
      expect(fit.energyOf(100), 418);
      expect(fit.kcalFromShown(418.4), closeTo(100, 0.01));
      expect(fit.energyUnit, 'kJ');
    });

    test('the week average counts logged days, and today only when nothing else is there', () {
      expect(fit.weekMean(), isNull);
      fit.logQuick('a', const Macros(kcal: 700, protein: 30));
      expect(fit.weekMean(), (kcal: 700, protein: 30, days: 1, guess: false));
      fit.weekStartDay = shiftDays(todayDate(), -2).weekday;
      for (final (back, kcal) in [(1, 2000.0), (2, 2400.0)]) {
        fit.foodLog.add(FoodEntry(
          id: 'w$back',
          at: shiftDays(todayDate(), -back).add(const Duration(hours: 12)),
          meal: Meal.lunch,
          name: 'b',
          per: Macros(kcal: kcal, protein: 100),
        ));
      }
      fit.notifyListeners();
      expect(fit.weekMean(), (kcal: 2200, protein: 100, days: 2, guess: false));
      fit.weekStartDay = DateTime.monday;
    });

    test('el peso objetivo se guarda en kg', () {
      fit.setWeightGoal(78.5);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.weightGoalKg, 78.5);
      fit.setWeightGoal(0);
      expect(fit.weightGoalKg, 0);
    });
  });

  group('ideas de Francis', () {
    test('la proteína animal y los tipos de grasa salen de la base', () {
      fit.logFood(lib('Chicken Breast'), servings: 2);
      fit.logFood(lib('Lentils'), servings: 2);
      final m = fit.totalOn(DateTime.now());
      expect(m.animal, closeTo(lib('Chicken Breast').macros.protein * 2, 0.5));
      expect(m.plant, closeTo(lib('Lentils').macros.protein * 2, 0.5));
      expect(m.sat + m.mono + m.poly, greaterThan(0));
    });

    test('el arroz solo es incompleto y con legumbres mejora', () {
      final rice = lib('Rice');
      fit.logFood(rice, servings: 3);
      final alone = fit.totalOn(DateTime.now());
      expect(alone.limitingAmino, Amino.lys);
      fit.logFood(lib('Lentils'), servings: 2);
      final mixed = fit.totalOn(DateTime.now());
      expect(mixed.proteinQuality, greaterThan(alone.proteinQuality));
    });

    test('el huevo es proteína completa', () {
      fit.logFood(lib('Egg'), servings: 1);
      expect(fit.totalOn(DateTime.now()).proteinQuality, 1);
      expect(fit.totalOn(DateTime.now()).limitingAmino, isNull);
    });

    test('un lote se apunta una vez y se come a trozos de lo que queda', () {
      final rice = fit.entryFor(lib('Rice'), servings: 10);
      final chicken = fit.entryFor(lib('Chicken Breast'), servings: 6);
      final b = fit.saveBatch(name: 'Pollo con arroz', items: [rice, chicken], cookedGrams: 2000)!;
      expect(fit.foodLog, isEmpty);
      expect(b.leftGrams, 2000);
      final e = fit.logFromBatch(b, b.leftGrams * 0.25)!;
      expect(e.totalGrams, 500);
      expect(fit.batchById(b.id)!.leftGrams, 1500);
      expect(fit.totalOn(DateTime.now()).kcal, closeTo(b.total.kcal / 4, 0.5));
      fit.updateEntry(e.id, servings: 4);
      expect(fit.batchById(b.id)!.leftGrams, 1600);
      fit.removeEntry(e.id);
      expect(fit.batchById(b.id)!.leftGrams, 2000);
      fit.logFromBatch(b, 5000);
      expect(fit.batchById(b.id)!.finished, isTrue);
      expect(fit.activeBatches, isEmpty);
    });

    test('QA-053 editing or copying a portion cannot give back more than was left', () {
      final batch = fit.saveBatch(name: 'Rice', items: [fit.entryFor(lib('Rice'))], cookedGrams: 1000)!;
      fit.logFromBatch(batch, 700);
      final e = fit.logFromBatch(batch, 200)!;
      fit.updateEntry(e.id, servings: 5);
      expect(fit.batchById(batch.id)!.leftGrams, 0);
      expect(fit.importJson(fit.exportJson()), isTrue);
      expect(fit.foodLog.last.totalGrams, 500);
      expect(fit.foodLog.last.batchTaken, 300);
      expect(fit.foodLog.first.toJson(), isNot(contains('taken')));
      final removed = fit.removeEntry(e.id)!;
      expect(fit.batchById(batch.id)!.leftGrams, 300);
      fit.restoreEntry(removed);
      expect(fit.batchById(batch.id)!.leftGrams, 0);
      final copies = fit.logEntries([e], Meal.dinner);
      fit.undoLogged(copies);
      expect(fit.batchById(batch.id)!.leftGrams, 0);
      fit.updateEntry(e.id, meal: Meal.dinner);
      final dinner = fit.clearMeal(Meal.dinner);
      fit.restoreEntries(dinner);
      expect(fit.batchById(batch.id)!.leftGrams, 0);
      fit.removeEntry(e.id);
      expect(fit.batchById(batch.id)!.leftGrams, 300);
    });

    test('#301 una ración del lote se puede dejar para mañana', () {
      final rice = fit.entryFor(lib('Rice'), servings: 10);
      final b = fit.saveBatch(name: 'Táper', items: [rice], cookedGrams: 1000)!;
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final e = fit.logFromBatch(b, 250, meal: Meal.lunch, day: tomorrow)!;
      expect(DateTime(e.at.year, e.at.month, e.at.day), tomorrow);
      expect(fit.entriesOn(now), isEmpty);
      expect(fit.entriesOn(tomorrow).single.meal, Meal.lunch);
      expect(fit.batchById(b.id)!.leftGrams, 750);
      final far = fit.logFromBatch(b, 100, day: DateTime(now.year, now.month, now.day + 40))!;
      expect(DateTime(far.at.year, far.at.month, far.at.day), DateTime(now.year, now.month, now.day + 7));
    });

    test('sin peso cocinado ni gramos no se crea el lote', () {
      final quick = FoodEntry(id: 'x', at: DateTime.now(), meal: Meal.lunch, name: 'a', per: const Macros(kcal: 100));
      expect(fit.saveBatch(name: 'Nada', items: [quick]), isNull);
      expect(fit.saveBatch(name: 'Con peso', items: [quick], cookedGrams: 300), isNotNull);
    });

    test('comidas libres: crear, renombrar, mover y quitar sin perder lo apuntado', () {
      final pre = fit.addMealSlot('Preentreno')!;
      fit.logQuick('Plátano', const Macros(kcal: 100), meal: pre.meal);
      fit.renameMealSlot(pre.meal, 'Pre');
      fit.moveMealSlot(pre.meal, -1);
      expect(fit.mealSlots[fit.mealSlots.length - 2].meal, pre.meal);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.slotOf(pre.meal)?.name, 'Pre');
      expect(fit.removeMealSlot(pre.meal), isTrue);
      expect(fit.entriesOn(DateTime.now()).single.meal, isNot(pre.meal));
      expect(fit.totalOn(DateTime.now()).kcal, 100);
    });

    test('la comida por hora sale de las franjas', () {
      expect(mealForHour(8), Meal.breakfast);
      expect(mealForHour(13), Meal.lunch);
      expect(mealForHour(15), Meal.snacks);
      expect(mealForHour(17), Meal.dinner);
      expect(mealForHour(21), Meal.dinner);
      expect(MealSlot.fromJson({'id': Meal.dinner.id, 'from': 18})!.from, 17, reason: 'older saves follow the new hours');
      expect(MealSlot.fromJson({'id': 'm1', 'n': 'Late', 'from': 22})!.from, 22);
    });

    test('repetir una entrada la apunta otra vez en la misma comida', () {
      final e = fit.logQuick('Café', const Macros(kcal: 20), meal: Meal.breakfast)!;
      final copy = fit.repeatEntry(e)!;
      expect(copy.id, isNot(e.id));
      expect(copy.meal, Meal.breakfast);
      expect(fit.totalOn(DateTime.now()).kcal, 40);
    });

    test('editar los valores de una entrada solo cambia esa entrada', () {
      final food = fit.saveFood(name: 'Pan', grams: 100, macros: const Macros(kcal: 250, protein: 8));
      final a = fit.logFood(food);
      fit.logFood(food);
      fit.editEntryValues(a.id, name: 'Pan de casa', per: const Macros(kcal: 300, protein: 10));
      final list = fit.entriesOn(DateTime.now());
      expect(list.firstWhere((e) => e.id == a.id).name, 'Pan de casa');
      expect(fit.totalOn(DateTime.now()).kcal, 550);
      expect(fit.foods.single.macros.kcal, 250);
    });

    test('los rastreadores se apagan y se guardan', () {
      expect(fit.trackerOn(Tracker.water), isTrue);
      expect(fit.trackerOn(Tracker.quality), isFalse);
      fit.setTracker(Tracker.water, false);
      fit.setTracker(Tracker.quality, true);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.trackerOn(Tracker.water), isFalse);
      expect(fit.trackerOn(Tracker.quality), isTrue);
    });
  });

  group('recorte de pegatina', () {
    Uint8List scene({required bool busy}) {
      const w = 120, h = 120;
      final px = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final inside = x >= 40 && x < 80 && y >= 30 && y < 95;
          final shade = 220 - y ~/ 4;
          final noise = busy ? ((x * 37 + y * 91) % 200) : 0;
          px[i] = inside ? 30 : (busy ? noise : shade);
          px[i + 1] = inside ? 30 : (busy ? (noise * 3) % 255 : shade - 4);
          px[i + 2] = inside ? 200 : (busy ? (noise * 7) % 255 : shade - 10);
          px[i + 3] = 255;
        }
      }
      return px;
    }

    test('un objeto sobre fondo liso se separa del fondo', () {
      final mask = cutoutMask(120, 120, scene(busy: false))!;
      expect(mask[60 * 120 + 60], 1);
      expect(mask[5 * 120 + 5], 0);
      final area = mask.where((v) => v == 1).length;
      expect(area, closeTo(40 * 65, 400));
    });

    test('con el fondo revuelto no se inventa un recorte', () {
      expect(cutoutMask(120, 120, scene(busy: true)), isNull);
    });
  });

  group('planes de comida', () {
    test('un plan copia el día, se asigna a un día y apunta solo lo que falta', () {
      fit.logFood(lib('Egg'), servings: 2, meal: Meal.breakfast);
      fit.logFood(lib('Rice'), meal: Meal.lunch);
      final plan = fit.createMealPlan(name: 'Pierna', fromDay: true);
      expect(plan.items.length, 2);
      expect(plan.itemsOf(Meal.breakfast).single.servings, 2);

      final other = shiftDays(fit.nutritionDay, -1);
      fit.setPlanDay(other.weekday, plan.id);
      expect(fit.planOn(other)?.id, plan.id);

      fit.setNutritionDay(other);
      fit.logFood(lib('Banana'), meal: Meal.breakfast);
      expect(fit.logPlanDay(fit.planOn(other)!), 1);
      expect(fit.entriesOn(other).where((e) => e.meal == Meal.lunch).single.name, contains('Rice'));
      expect(fit.entriesOn(other).where((e) => e.meal == Meal.breakfast).length, 1);
    });

    test('borrar un plan lo quita de la semana y todo sobrevive a reiniciar', () async {
      final a = fit.createMealPlan(name: 'A');
      final b = fit.createMealPlan(name: 'B');
      fit.addPlanItem(a.id, fit.entryFor(lib('Egg'), meal: Meal.dinner));
      fit.setPlanDay(1, a.id);
      fit.setPlanDay(2, b.id);
      fit.deleteMealPlan(b.id);
      expect(fit.mealWeek, {1: a.id});

      fit.persistNow();
      fit.loadFromStore();
      expect(fit.mealPlans.single.itemsOf(Meal.dinner).single.name, contains('Egg'));
      expect(fit.mealWeek, {1: fit.mealPlans.single.id});
    });

    test('quien ya tenía rastreadores guardados ve los planes al actualizar', () {
      fit.loadNutrition({'trackers': ['calories', 'water']});
      expect(fit.trackerOn(Tracker.plans), isTrue);
      expect(fit.trackerOn(Tracker.protein), isFalse);
    });
  });

  group('comidas en Health Connect', () {
    test('cada comida lleva sus calorías y nutrientes con su id fijo', () {
      final food = fit.saveFood(name: 'Whey', serving: '30 g', macros: whey);
      final e = fit.logFood(food, servings: 2, meal: Meal.breakfast);
      final r = NutritionState.hcFoodRecord(e);
      expect(r['id'], 'gymmane-food-${e.id}');
      expect(r['meal'], 'breakfast');
      expect(r['name'], 'Whey');
      expect(r['kcal'], 240);
      expect(r['protein'], 48);
      expect(r['at'], e.at.millisecondsSinceEpoch);
    });

    test('solo manda lo nuevo o cambiado de 30 días y borra lo que quitas', () {
      final food = fit.saveFood(name: 'Whey', serving: '30 g', macros: whey);
      final a = fit.logFood(food, meal: Meal.breakfast);
      final b = fit.logFood(food, meal: Meal.lunch);
      fit.moveEntryToDay(fit.logFood(food, meal: Meal.snacks).id, shiftDays(todayDate(), -3));
      expect(fit.hcFoodChanges(DateTime.now()).put, isEmpty);
      fit.loadNutrition({...fit.nutritionJson(), 'hcFood': true});
      expect(fit.hcFood, isTrue);
      expect(fit.nutritionJson()['hcFood'], isTrue);
      final again = fit.hcFoodChanges(DateTime.now());
      expect(again.put.map((e) => e.id), unorderedEquals([a.id, b.id]),
          reason: 'QA-046 the last days go once more, in case the app was closed before they were sent');
      expect(again.gone, isEmpty);
      fit.updateEntry(a.id, servings: 3);
      fit.removeEntry(b.id);
      final c = fit.logFood(food, meal: Meal.dinner);
      final changes = fit.hcFoodChanges(DateTime.now());
      expect(changes.put.map((e) => e.id), unorderedEquals([a.id, c.id]));
      expect(changes.gone, [b.id]);
      expect(fit.hcFoodChanges(DateTime.now().add(const Duration(days: 40))).put.map((e) => e.id), [a.id],
          reason: 'QA-205 what is there already is still corrected, older food that is not there stays out');
      fit.loadNutrition(null);
      expect(fit.hcFood, isFalse);
      expect(fit.hcFoodChanges(DateTime.now()).gone, isEmpty);
    });
  });

  group('compartir planes y beta', () {
    test('un plan exportado vuelve igual, con su comida propia y sus días', () {
      final pre = fit.addMealSlot('Preentreno')!;
      final plan = fit.createMealPlan(name: 'Volumen');
      fit.addPlanItem(plan.id, fit.entryFor(lib('Egg'), servings: 2, meal: Meal.breakfast));
      fit.addPlanItem(plan.id, fit.entryFor(lib('Banana'), meal: pre.meal));
      fit.setPlanDay(3, plan.id);
      final json = fit.exportMealPlansJson([plan]);

      fit.deleteMealPlan(plan.id);
      fit.removeMealSlot(pre.meal);
      expect(fit.isMealPlanText(json), isTrue);
      expect(fit.importMealPlans('mira mi plan: $json'), 1);

      final back = fit.mealPlans.single;
      expect(back.name, 'Volumen');
      expect(back.itemsOf(Meal.breakfast).single.servings, 2);
      final slot = fit.mealSlots.firstWhere((s) => s.name == 'Preentreno');
      expect(back.itemsOf(slot.meal).single.name, contains('Banana'));
      expect(fit.mealWeek[3], back.id);
    });

    test('un texto cualquiera no importa nada', () {
      expect(fit.importMealPlans('hola'), 0);
      expect(fit.importMealPlans('{"name": "Push"}'), 0);
    });

    test('los planes se pueden ordenar', () {
      final a = fit.createMealPlan(name: 'A');
      final b = fit.createMealPlan(name: 'B');
      fit.moveMealPlan(b.id, -1);
      expect(fit.mealPlans.map((p) => p.id), [b.id, a.id]);
    });

    test('la nutrición viene encendida y se recuerda al apagarla', () {
      expect(fit.nutritionBeta, isTrue);
      fit.setNutritionBeta(false);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.nutritionBeta, isFalse);
      fit.setNutritionBeta(true);
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.nutritionBeta, isTrue);
    });
  });

  group('tanda 9-oct', () {
    test('un plan nuevo no existe hasta guardarlo y se guarda con sus días', () {
      final draft = fit.draftMealPlan();
      expect(fit.mealPlans, isEmpty);
      final saved = fit.saveMealPlan(
        draft.copyWith(name: 'Lunes', items: [fit.entryFor(lib('Egg'), servings: 2).copyWith(meal: Meal.breakfast)]),
        {1, 3},
      );
      expect(fit.mealPlans.single.name, 'Lunes');
      expect(fit.planDays(saved.id), [1, 3]);
      fit.saveMealPlan(saved.copyWith(name: 'Lunes y viernes'), {1, 5});
      expect(fit.mealPlans.length, 1);
      expect(fit.planDays(saved.id), [1, 5]);
      expect(fit.mealPlans.single.name, 'Lunes y viernes');
    });

    test('el progreso del plan de hoy cuenta las comidas ya apuntadas', () {
      final plan = fit.saveMealPlan(
        fit.draftMealPlan().copyWith(items: [
          fit.entryFor(lib('Egg')).copyWith(meal: Meal.breakfast),
          fit.entryFor(lib('Rice')).copyWith(meal: Meal.lunch),
        ]),
        {fit.nutritionDay.weekday},
      );
      expect(fit.planProgress(plan, fit.nutritionDay), (done: 0, total: 2));
      fit.logFood(lib('Banana'), meal: Meal.breakfast);
      expect(fit.planProgress(plan, fit.nutritionDay), (done: 1, total: 2));
      expect(fit.logPlanDay(plan), 1);
      expect(fit.planProgress(plan, fit.nutritionDay), (done: 2, total: 2));
    });

    Uint8List withLeg() {
      const w = 120, h = 120;
      final px = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final object = (x - 60) * (x - 60) + (y - 55) * (y - 55) < 18 * 18;
          final leg = x >= 0 && x < 40 && y >= 70;
          px[i] = object ? 240 : (leg ? 200 : 40);
          px[i + 1] = object ? 200 : (leg ? 150 : 40);
          px[i + 2] = object ? 20 : (leg ? 120 : 45);
          px[i + 3] = 255;
        }
      }
      return px;
    }

    test('el recorte se queda con lo del centro y no con lo que entra por el borde', () {
      final mask = cutoutMask(120, 120, withLeg(), force: true)!;
      expect(mask[55 * 120 + 60], 1);
      expect(mask[100 * 120 + 15], 0);
    });

    test('la varita coge la zona tocada entera', () async {
      final px = withLeg();
      final full = Uint8List(120 * 120)..fillRange(0, 120 * 120, 1);
      final draft = CutoutDraft(120, 120, px, full, auto: full, found: false);
      final region = await regionAt(draft, 15, 100);
      expect(region[110 * 120 + 30], 1);
      expect(region[55 * 120 + 60], 0);
      expect(region[10 * 120 + 100], 0);
    });
  });

  test('agua: se borra un trago suelto y los topes de azúcar y sodio se guardan', () {
    fit.addWater(250);
    fit.addWater(500);
    final sips = fit.waterSipsOn(DateTime.now());
    expect(sips.length, 2);
    fit.removeWaterSip(sips.first);
    expect(fit.waterOn(DateTime.now()), 500);
    fit.setNutritionGoals(fit.activeGoals.copyWith(sugar: 30, sodium: 1500, fiber: 35));
    fit.persistNow();
    fit.loadFromStore();
    expect(fit.activeGoals.sugar, 30);
    expect(fit.activeGoals.sodium, 1500);
    expect(fit.activeGoals.fiber, 35);
  });

  test('quitar una comida pasa también lo planeado a la anterior', () {
    final slot = fit.addMealSlot('Preentreno')!;
    final plan = fit.createMealPlan(name: 'Pierna');
    fit.addPlanItem(plan.id, fit.entryFor(lib('Banana'), meal: slot.meal));
    fit.removeMealSlot(slot.meal);
    final items = fit.mealPlanById(plan.id)!.items;
    expect(items.single.meal, isNot(slot.meal));
    expect(fit.mealSlots.any((s) => s.meal == items.single.meal), isTrue);
  });

  group('#285 tipos de grasa en alimentos propios', () {
    test('se guardan, se escalan al apuntar y sobreviven a reabrir', () {
      final food = fit.saveFood(
        name: 'Galletas',
        macros: const Macros(kcal: 200, protein: 3, carbs: 25, fat: 10, sat: 4, trans: 0.5, mono: 3, poly: 2),
      );
      fit.logFood(food, servings: 2, meal: Meal.snacks);
      final total = fit.totalOn(DateTime.now());
      expect(total.sat, 8);
      expect(total.trans, 1);
      expect(total.mono, 6);
      expect(total.poly, 4);

      fit.persistNow();
      fit.loadFromStore();
      final again = fit.foodById(food.id)!.macros;
      expect(again.trans, 0.5);
      expect(again.hasFatTypes, isTrue);
    });

    test('solo trans ya cuenta como tipos de grasa', () {
      expect(const Macros(fat: 5, trans: 1).hasFatTypes, isTrue);
      expect(Macros.fromJson(const Macros(trans: 1.2).toJson()).trans, 1.2);
    });
  });

  group('categorías propias', () {
    test('se crean, se asignan, filtran y vuelven al reabrir', () {
      final g = fit.addFoodGroup('Platos preparados');
      expect(fit.addFoodGroup('  platos PREPARADOS '), g, reason: 'el mismo nombre no duplica');
      final fish = fit.saveFood(name: 'Merluza congelada', macros: const Macros(kcal: 90, protein: 18), group: g);
      fit.saveFood(name: 'Manzana', macros: const Macros(kcal: 52));
      expect(fit.searchFoods('', group: g).map((f) => f.id), [fish.id]);
      expect(fit.foodsInGroup(g), hasLength(1));
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.foodGroupById(g)!.name, 'Platos preparados');
      expect(fit.foodById(fish.id)!.group, g);
    });

    test('borrar la categoría deja los alimentos sin ella', () {
      final g = fit.addFoodGroup('Congelados');
      final f = fit.saveFood(name: 'Pizza', macros: const Macros(kcal: 260), group: g);
      fit.renameFoodGroup(g, 'Del congelador');
      expect(fit.foodGroupById(g)!.name, 'Del congelador');
      fit.deleteFoodGroup(g);
      expect(fit.foodGroups, isEmpty);
      expect(fit.foodById(f.id)!.group, isEmpty);
      expect(fit.foodById(f.id)!.name, 'Pizza');
    });

    test('una categoría que no existe no se guarda en el alimento', () {
      final f = fit.saveFood(name: 'Pan', macros: const Macros(kcal: 250), group: 'g-nope');
      expect(f.group, isEmpty);
      expect(fit.addFoodGroup('   '), isEmpty);
    });
  });

  group('ayuno', () {
    test('viene apagado y se activa como el resto de tarjetas', () {
      expect(fit.trackerOn(Tracker.fasting), false);
      fit.setTracker(Tracker.fasting, true);
      expect(fit.trackerOn(Tracker.fasting), true);
    });

    test('un ayuno terminado se guarda y cuenta para la racha', () {
      fit.setFastGoal(16);
      fit.startFast(at: DateTime.now().subtract(const Duration(hours: 21)));
      expect(fit.fasting, true);
      expect(fit.fastEndsAt!.isBefore(DateTime.now()), true);
      final first = fit.endFast()!;
      expect(fit.fasting, false);
      fit.saveFast(first.start, first.end.subtract(const Duration(hours: 4)), replacing: first);
      expect(fit.fasts.single.reached, true);
      expect(fit.fastStreak, 1);
      fit.startFast(at: DateTime.now().subtract(const Duration(hours: 3)));
      fit.endFast();
      expect(fit.fasts.last.reached, false);
      expect(fit.fastStreak, 0, reason: 'uno corto rompe la racha');
      expect(fit.fastWeek!.count, 2);
    });

    test('no se puede empezar en el futuro ni hace días', () {
      fit.startFast(at: DateTime.now().add(const Duration(hours: 2)));
      expect(fit.fastStart!.isAfter(DateTime.now()), false);
      fit.startFast(at: DateTime.now().subtract(const Duration(days: 5)));
      expect(DateTime.now().difference(fit.fastStart!).inHours, lessThanOrEqualTo(48));
    });

    test('un ayuno en curso sobrevive a cerrar la app', () {
      fit.setFastGoal(18);
      fit.startFast(at: DateTime.now().subtract(const Duration(hours: 2)));
      final saved = fit.nutritionJson();
      fit.cancelFast();
      fit.loadNutrition(saved);
      expect(fit.fasting, true);
      expect(fit.fastGoalHours, 18);
    });

    test('un ayuno terminado tarde se ajusta a la hora real', () {
      fit.setFastGoal(16);
      fit.startFast(at: DateTime.now().subtract(const Duration(hours: 20)));
      final saved = fit.endFast()!;
      final realEnd = saved.start.add(const Duration(hours: 16, minutes: 30));
      expect(fit.saveFast(saved.start, realEnd, replacing: saved), isNotNull);
      expect(fit.fasts.single.end, realEnd);
      expect(fit.fasts.single.reached, true);
      expect(fit.fasts.single.goalHours, 16);
    });

    test('se puede añadir un ayuno olvidado y se guarda en su sitio', () {
      final now = DateTime.now();
      fit.startFast(at: now.subtract(const Duration(hours: 2)));
      fit.endFast();
      final start = now.subtract(const Duration(days: 2, hours: 18));
      final end = now.subtract(const Duration(days: 2));
      expect(fit.saveFast(start, end), isNotNull);
      expect(fit.fasts.first.start, start, reason: 'ordenado por inicio');
      final saved = fit.nutritionJson();
      fit.fasts.clear();
      fit.loadNutrition(saved);
      expect(fit.fasts.length, 2);
    });

    test('no se guardan ayunos imposibles', () {
      final now = DateTime.now();
      final a = fit.saveFast(now.subtract(const Duration(hours: 30)), now.subtract(const Duration(hours: 14)))!;
      expect(fit.fastProblem(now.subtract(const Duration(hours: 2)), now.add(const Duration(hours: 3))), 'future');
      expect(fit.fastProblem(now.subtract(const Duration(hours: 2)), now.subtract(const Duration(hours: 3))), 'order');
      expect(fit.fastProblem(now.subtract(const Duration(minutes: 5)), now), 'short');
      expect(fit.fastProblem(now.subtract(const Duration(hours: 20)), now.subtract(const Duration(hours: 10))), 'overlap');
      expect(fit.fastProblem(a.start, a.end.add(const Duration(hours: 1)), editing: a), isNull,
          reason: 'al editar no choca consigo mismo');
      fit.startFast(at: now.subtract(const Duration(hours: 4)));
      expect(fit.fastProblem(now.subtract(const Duration(hours: 8)), now.subtract(const Duration(hours: 3))), 'overlap',
          reason: 'tampoco con el ayuno en curso');
      expect(fit.saveFast(now.subtract(const Duration(hours: 8)), now.subtract(const Duration(hours: 3))), isNull);
      expect(fit.fasts.length, 1);
    });

    test('cancelar no deja rastro en el historial', () {
      fit.startFast(at: DateTime.now().subtract(const Duration(hours: 5)));
      fit.cancelFast();
      expect(fit.fasts, isEmpty);
    });

    test('you pick between 8 and 23 hours', () {
      for (final (asked, kept) in [(14, 14), (2, 8), (40, 23)]) {
        fit.setFastGoal(asked);
        expect(fit.fastGoalHours, kept);
      }
    });

    test('data saved with the old Ramadan mode on still opens, with the usual meal names', () {
      fit.nutritionBeta = true;
      fit.setTracker(Tracker.fasting, true);
      final saved = {
        ...fit.nutritionJson(),
        'fast': {'h': 72},
        'ramadan': {'on': true, 's': 290, 'i': 1145, 'from': '2026-02-18T00:00:00.000', 'skip': ['2026-02-20T00:00:00.000']},
      };
      fit.loadNutrition(saved);
      expect((fit.fasting, fit.fastGoalHours), (false, 23));
      expect((fit.mealLabel(Meal.breakfast), fit.mealLabel(Meal.dinner)), (t.mealBreakfast, t.mealDinner));
      expect(fit.nutritionJson().containsKey('ramadan'), isFalse);
    });
  });

  group('archivar comida', () {
    test('un alimento propio archivado sale de Mis alimentos pero se encuentra al buscarlo', () {
      final f = fit.saveFood(name: 'Tarta de la abuela', grams: 100, macros: const Macros(kcal: 300, protein: 5, carbs: 40, fat: 12));
      fit.setFoodArchived(f.id, true);
      expect(fit.searchFoods('').map((x) => x.id), isNot(contains(f.id)));
      expect(fit.searchFoods('abuela').map((x) => x.id), contains(f.id));
      expect(fit.archivedFoodList.map((x) => x.id), [f.id]);
      fit.setFoodArchived(f.id, false);
      expect(fit.searchFoods('').map((x) => x.id), contains(f.id));
    });

    test('un plan archivado deja sus días libres y al recuperarlo vuelven', () {
      final p = fit.createMealPlan(name: 'Volumen');
      fit.setPlanDay(1, p.id);
      fit.setPlanDay(3, p.id);
      final days = fit.setPlanArchived(p.id, true);
      expect(days, unorderedEquals([1, 3]));
      expect(fit.activeMealPlans, isEmpty);
      expect(fit.mealWeek, isEmpty);
      fit.setPlanArchived(p.id, false, restore: days);
      expect(fit.mealWeek, {1: p.id, 3: p.id});
    });
  });

  group('vitamins and minerals', () {
    test('the card is on by default and turns on once for settings saved before it existed', () {
      expect(fit.trackerOn(Tracker.vitamins), isTrue);
      final old = fit.toJson();
      final n = Map<String, dynamic>.from(old['nutrition'] as Map);
      n['trackers'] = [for (final t in Tracker.values) if (t != Tracker.vitamins && fit.trackerOn(t)) t.name];
      n['trkKnown'] = [for (final t in Tracker.values) if (t != Tracker.vitamins) t.name, 'minerals'];
      old['nutrition'] = n;
      expect(fit.tryApplyBackup(old), isTrue);
      expect(fit.trackerOn(Tracker.vitamins), isTrue);
      fit.setTracker(Tracker.vitamins, false);
      expect(fit.tryApplyBackup(fit.toJson()), isTrue);
      expect(fit.trackerOn(Tracker.vitamins), isFalse);
    });

    test('iron and potassium are still saved and summed', () {
      const lentils = Macros(kcal: 230, protein: 18, carbs: 40, fat: 1, iron: 6.6, potassium: 738);
      expect(Macros.fromJson(lentils.toJson()).iron, 6.6);
      expect(Macros.fromJson(lentils.toJson()).potassium, 738);
      expect(Macros.fromJson(whey.toJson()).hasMinerals, isFalse);
      fit.logFood(fit.saveFood(name: 'Lentejas', serving: '1 plato', macros: lentils));
      fit.logFood(fit.saveFood(name: 'Whey', serving: '30 g', macros: whey), servings: 2);
      final day = DateTime.now();
      expect(fit.totalOn(day).iron, closeTo(6.6, 0.001));
      expect(fit.totalOn(day).potassium, 738);
    });

    test('foods from the list bring their vitamins and the day counts which foods have them', () {
      final lentils = FoodLibrary.foods.firstWhere((f) => f.id == 'a:lentils').item;
      expect(lentils.macros.hasMicros, isTrue);
      fit.logFood(lentils, servings: 0.5);
      fit.logFood(fit.saveFood(name: 'Whey', serving: '30 g', macros: whey));
      final day = DateTime.now();
      final total = fit.totalOn(day);
      expect(vitalIn(total, Nutrient.folate), closeTo(lentils.macros.microOf(Micro.folate) * 0.5, 0.001));
      expect(total.iron, closeTo(lentils.macros.iron * 0.5, 0.001));
      final c = fit.vitalsCoverage(day);
      expect((c.known, c.total), (1, 2));
      final low = fit.lowVitals(day);
      expect(low.length, 4);
      expect(low.first.$2, lessThanOrEqualTo(low.last.$2));
    });

    test('foods logged before the update get their vitamins back from the list', () {
      final egg = FoodLibrary.foods.firstWhere((f) => f.id == 'a:egg').item;
      fit.logFood(egg);
      final old = fit.toJson();
      final n = Map<String, dynamic>.from(old['nutrition'] as Map);
      for (final e in n['log'] as List) {
        ((e as Map)['m'] as Map).remove('mi');
      }
      old['nutrition'] = n;
      expect(fit.tryApplyBackup(old), isTrue);
      final per = fit.entriesOn(DateTime.now()).single.per;
      expect(per.hasMicros, isTrue);
      expect(per.microOf(Micro.b12), closeTo(egg.macros.microOf(Micro.b12), 0.001));
    });

    test('needs follow Health Canada by age and sex', () {
      fit.updateProfile(sex: 'female');
      fit.profile.age = 30;
      expect(fit.vitalGoal(Nutrient.vitC), 75);
      expect(fit.vitalGoal(Nutrient.iron), 18);
      expect(fit.vitalGoal(Nutrient.potassium), 2600);
      expect(fit.vitalGoal(Nutrient.magnesium), 310);
      fit.profile.age = 31;
      expect(fit.vitalGoal(Nutrient.magnesium), 320);
      fit.profile.age = 12;
      expect(fit.vitalGoal(Nutrient.iron), 8);
      expect(fit.vitalGoal(Nutrient.calcium), 1300);
      fit.updateProfile(sex: 'male');
      fit.profile.age = 75;
      expect(fit.vitalGoal(Nutrient.vitD), 20);
      expect(fit.vitalGoal(Nutrient.b6), 1.7);
      expect(fit.vitalGoal(Nutrient.calcium), 1200);
    });
  });

  group('QA-018 small faults around food', () {
    setUp(() => fit.resetAllData());
    tearDown(() => dayCutoffHour = 0);

    test('a planned training day ahead has the goals of a training day', () {
      final r = fit.createRoutine('A');
      fit.toggleRoutineExercise(r, fit.matchExerciseByName('Barbell Bench Press')!.id);
      final ahead = shiftDays(todayDate(), 2);
      fit.togglePlanDay(ahead.weekday, r);
      fit.setRestGoals(fit.activeGoals.copyWith(kcal: 1600));
      expect(fit.goalsFor(ahead).kcal, fit.activeGoals.kcal);
      expect(fit.goalsFor(shiftDays(todayDate(), 3)).kcal, 1600);
    });

    test('a meal prep cannot be edited down to nothing', () {
      final now = DateTime.now();
      FoodEntry rice(double g) =>
          FoodEntry(id: 'e$g', at: now, meal: Meal.lunch, name: 'Rice', grams: g, per: const Macros(kcal: 100));
      final b = fit.saveBatch(name: 'B', items: [rice(100)])!;
      expect(fit.saveBatch(id: b.id, name: 'B', items: [rice(0)]), isNull);
      expect(fit.batches.single.totalGrams, 100);
    });

    test('moving a plan jumps over the archived ones', () {
      final a = fit.createMealPlan(name: 'A'), b = fit.createMealPlan(name: 'B');
      fit.createMealPlan(name: 'C');
      fit.setPlanArchived(b.id, true);
      fit.moveMealPlan(a.id, 1);
      expect([for (final p in fit.activeMealPlans) p.name], ['C', 'A']);
      fit.moveMealPlan(a.id, 1);
      expect([for (final p in fit.activeMealPlans) p.name], ['C', 'A']);
    });

    test('a shared meal plan with wrong parts takes what is good and never throws', () {
      for (final (text, plans) in [
        ('{"kind":"gymmane-meal-plans","plans":[{"n":5}]}', 1),
        ('{"kind":"gymmane-meal-plans","plans":[{"n":"A","days":["1",2,9]}]}', 1),
        ('{"kind":"gymmane-meal-plans","meals":[],"plans":[{"n":"A","i":[3,{"n":7},{"n":"Rice"}]}]}', 1),
        ('{"kind":"gymmane-meal-plans","plans":{"n":"A"}}', 0),
      ]) {
        fit.resetAllData();
        expect(fit.importMealPlans(text), plans, reason: text);
      }
    });

    test('without a snack meal its foods land in a meal that is shown', () {
      fit.removeMealSlot(Meal.snacks);
      fit.importMealPlans('{"kind":"gymmane-meal-plans","plans":[{"n":"A","i":[{"n":"Rice","ml":"snacks"}]}]}');
      expect(fit.mealSlots.map((s) => s.meal), contains(fit.mealPlans.single.items.single.meal));
    });

    test('QA-019 food logged for tomorrow is sent to Health Connect when its time comes, also after a restart', () {
      fit.hcFood = true;
      fit.setNutritionDay(shiftDays(todayDate(), 1));
      fit.logQuick('X', const Macros(kcal: 100));
      expect(fit.hcFoodChanges(DateTime.now()).put, isEmpty);
      fit.loadFromStore(jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>);
      expect(fit.hcFoodChanges(DateTime.now()).put, isEmpty);
      expect(fit.hcFoodChanges(DateTime.now().add(const Duration(days: 2))).put, hasLength(1));
      fit.hcFood = false;
    });
  });

  void restart() => fit.loadFromStore(jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>);

  group('QA-086 the shaker keeps foods apart', () {
    FoodEntry own(String name, double grams, double kcal) =>
        fit.entryFor(FoodItem(id: '', name: name, grams: 100, macros: Macros(kcal: kcal)), servings: grams / 100);

    test('two foods from an answer of an AI are not mixed up', () {
      expect(fit.pourShake(own('Oat drink', 200, 45)), isTrue);
      expect(fit.pourShake(own('Hemp hearts', 30, 550)), isTrue);
      expect([for (final e in fit.shakeMix) e.name], ['Oat drink', 'Hemp hearts']);
      expect(ShakeMix.grams(fit.shakeMix), closeTo(230, 0.01));
      expect(ShakeMix.total(fit.shakeMix).kcal, closeTo(90 + 165, 0.01));
      expect(fit.pourShake(own('Oat drink', 100, 45)), isTrue);
      expect(fit.shakeMix, hasLength(2));
      expect(fit.shakeMix.first.totalGrams, closeTo(300, 0.01));
      restart();
      fit.takeFromShake(fit.shakeMix.last);
      expect(fit.shakeMix.single.name, 'Oat drink');
      expect(ShakeMix.total(fit.shakeMix).kcal, closeTo(135, 0.01));
    });
  });

  group('QA-088 the steps of a dish go where the dish goes', () {
    late Recipe dish;
    setUp(() => dish = fit.dishRecipe(FoodLibrary.dishes.firstWhere((d) => d.steps.length > 1 && !d.shaken)));
    List<String> names(Meal m) => [for (final g in fit.guidesFor(m)) g.name];

    test('move the meal, move one food to another day', () {
      final added = fit.logRecipe(dish, meal: Meal.lunch);
      final moved = fit.moveMeal(Meal.lunch, Meal.dinner);
      expect(names(Meal.lunch), isEmpty);
      expect(names(Meal.dinner), [dish.name]);
      restart();
      expect(names(Meal.dinner), [dish.name]);
      fit.moveEntries(moved, Meal.lunch);
      expect(names(Meal.lunch), [dish.name]);
      for (final e in added) {
        fit.moveEntryToDay(e.id, shiftDays(todayDate(), -1));
      }
      expect(names(Meal.lunch), isEmpty);
      fit.setNutritionDay(shiftDays(todayDate(), -1));
      expect(names(Meal.lunch), [dish.name]);
    });

    test('empty the meal and undo it', () {
      fit.logRecipe(dish, meal: Meal.lunch);
      final gone = fit.clearMeal(Meal.lunch);
      fit.logQuick('Apple', const Macros(kcal: 80), meal: Meal.lunch);
      expect(names(Meal.lunch), isEmpty);
      fit.restoreEntries(gone);
      expect(names(Meal.lunch), [dish.name]);
    });

    test('QA-171 one dish for two meals shows its steps once when they come together', () {
      fit.logRecipe(dish, meal: Meal.breakfast);
      fit.logRecipe(dish, meal: Meal.lunch);
      fit.moveMeal(Meal.lunch, Meal.breakfast);
      expect(names(Meal.breakfast), [dish.name]);
      expect(names(Meal.lunch), isEmpty);
      restart();
      expect(names(Meal.breakfast), [dish.name]);
    });

    test('QA-171 two meals of one plan keep their own steps when they come together', () {
      final egg = fit.entryFor(FoodLibrary.byId('a:egg')!.item);
      final plan = fit.saveMealPlan(
          MealPlan(
              id: '',
              name: 'Day',
              items: [egg.copyWith(meal: Meal.breakfast), egg.copyWith(meal: Meal.lunch)],
              guides: const {'breakfast': ['Boil.'], 'lunch': ['Fry.']}),
          const {});
      fit.logPlanDay(plan);
      fit.moveMeal(Meal.lunch, Meal.breakfast);
      expect([for (final g in fit.guidesFor(Meal.breakfast)) g.steps.single], ['Boil.', 'Fry.']);
    });

    test('undo the second of two', () {
      fit.logRecipe(dish, meal: Meal.lunch);
      final again = fit.logRecipe(dish, meal: Meal.lunch);
      fit.undoLogged(again, guide: dish.name);
      expect(fit.foodLog, hasLength(dish.items.length));
      expect(names(Meal.lunch), [dish.name]);
      fit.undoLogged(fit.entriesOn(todayDate()), guide: dish.name);
      expect(names(Meal.lunch), isEmpty);
    });

    test('undo the second of two after the first went to another day', () {
      final first = fit.logRecipe(dish, meal: Meal.lunch);
      for (final e in first) {
        fit.moveEntryToDay(e.id, shiftDays(todayDate(), -1));
      }
      fit.undoLogged(fit.logRecipe(dish, meal: Meal.lunch), guide: dish.name);
      expect(names(Meal.lunch), isEmpty);
      fit.setNutritionDay(shiftDays(todayDate(), -1));
      expect(names(Meal.lunch), [dish.name]);
    });

    test('a dish that was taken out again can be suggested again', () {
      fit.setNutritionGoals(const NutritionGoals(kcal: 2400, protein: 150));
      final first = fit.mealsThatFit(Meal.lunch).first;
      for (final e in fit.logRecipe(first, meal: Meal.lunch)) {
        fit.removeEntry(e.id);
      }
      expect(fit.mealsThatFit(Meal.lunch).first.name, first.name);
    });

    test('steps saved before this version still show with their meal', () {
      fit.logQuick('Bowl', const Macros(kcal: 400), meal: Meal.lunch);
      fit.mealGuides.add(MealGuide(
          day: todayDate().toIso8601String().substring(0, 10), meal: Meal.lunch, name: 'Bowl', steps: const ['Stir']));
      restart();
      expect(names(Meal.lunch), ['Bowl']);
    });
  });

  test('QA-089u a food moved to another day and back stays at its place in the meal', () {
    final at = todayDate().add(const Duration(hours: 13, minutes: 5, seconds: 7));
    for (final (i, name) in ['A', 'B', 'C'].indexed) {
      fit.foodLog.add(FoodEntry(
          id: name, at: at.add(Duration(milliseconds: 100 * i, microseconds: 3)), meal: Meal.lunch, name: name));
    }
    fit.notifyListeners();
    fit.moveEntryToDay('C', shiftDays(todayDate(), -1));
    fit.moveEntryToDay('C', todayDate());
    expect([for (final e in fit.entriesOn(todayDate())) e.name], ['A', 'B', 'C']);
    expect(fit.foodLog.last.at, at.add(const Duration(milliseconds: 200, microseconds: 3)));
  });

  test('QA-089n a favourite that was archived is a favourite again after undo', () {
    final cake = fit.saveFood(name: 'Cake', macros: const Macros(kcal: 300));
    fit.toggleFavoriteFood('${kLibraryPrefix}banana');
    fit.toggleFavoriteFood(cake.id);
    fit.toggleFavoriteFood('${kLibraryPrefix}egg');
    final before = [for (final f in fit.favoriteFoodItems) f.id];
    fit.setFoodArchived(cake.id, true);
    expect([for (final f in fit.favoriteFoodItems) f.id], isNot(contains(cake.id)));
    restart();
    fit.setFoodArchived(cake.id, false);
    expect([for (final f in fit.favoriteFoodItems) f.id], before);
  });

  test('QA-179d a small amount is shown as it was typed', () {
    String shown(String slug, double grams) =>
        fit.amountOf(fit.entryFor(FoodLibrary.byId('a:$slug')!.item, servings: grams / 100));
    expect([for (final g in [2.5, 0.5, 7.0, 9.96, 12.5, 150.4]) shown('chicken-breast', g)],
        ['2.5 g', '0.5 g', '7 g', '10 g', '13 g', '150 g']);
    expect(shown('2-milk', 7.5), '7.5 ml');
    fit.setExactGrams('a:chicken-breast', true);
    expect(shown('chicken-breast', 2.5), '2.5 g');
  });

  test('QA-174 an archived plan that gets days is in use again', () {
    final a = fit.createMealPlan(name: 'A'), b = fit.createMealPlan(name: 'B');
    fit.setPlanArchived(a.id, true);
    fit.setPlanArchived(b.id, true);
    fit.toggleArchivedPlans();
    fit.saveMealPlan(a.copyWith(name: 'A2'), const {});
    expect(fit.archivedPlanList, hasLength(2));
    fit.saveMealPlan(a, const {2, 5});
    expect([for (final p in fit.activeMealPlans) p.id], [a.id]);
    expect([for (final p in fit.archivedPlanList) p.id], [b.id]);
    expect(fit.showArchivedPlans, isTrue);
    restart();
    expect(fit.planDays(a.id), [2, 5]);
    expect(fit.activeMealPlans.single.id, a.id);
  });

  test('QA-089o the steps of a plan stay when its meal is removed or the plan is shared', () {
    final pre = fit.addMealSlot('Late bite')!;
    final plan = fit.saveMealPlan(
        MealPlan(id: '', name: 'Day', items: [
          fit.entryFor(lib('Banana'), meal: Meal.lunch),
          fit.entryFor(lib('Rice'), meal: pre.meal),
        ], guides: {
          'lunch': const ['Peel.'],
          pre.meal.id: const ['Boil.'],
        }),
        const {1});
    final shared = fit.exportMealPlansJson([plan]);
    fit.moveMealSlot(pre.meal, -1);
    fit.moveMealSlot(pre.meal, -1);
    fit.removeMealSlot(pre.meal);
    final into = fit.mealPlans.single.items.last.meal;
    expect(into, Meal.lunch);
    expect(fit.mealPlans.single.guides, {'lunch': ['Peel.', 'Boil.']});
    fit.deleteMealPlan(plan.id);
    fit.importMealPlans(shared);
    final late = fit.mealSlots.firstWhere((s) => s.name == 'Late bite').meal;
    expect(fit.mealPlans.single.guides, {'lunch': ['Peel.'], late.id: ['Boil.']});
    restart();
    expect(fit.mealPlans.single.guides[late.id], ['Boil.']);
    fit.importMealPlans('{"kind":"gymmane-meal-plans","plans":[{"n":"A","st":["x"],"i":[{"n":"Rice","ml":"lunch"}]}]}');
    expect(fit.mealPlans.last.guides, isEmpty);
  });

  group('QA-089 the shake of the card', () {
    test('delete the food behind it and the next shake takes over, not only after a restart', () {
      final a = fit.saveFood(name: 'Berry', macros: const Macros(kcal: 200));
      final b = fit.saveFood(name: 'Mango', macros: const Macros(kcal: 300));
      fit.setShakeFood(a.id);
      fit.setShakeFood(b.id);
      fit.deleteFood(b.id);
      expect(fit.shakeFood?.id, a.id);
      restart();
      expect(fit.shakeFood?.id, a.id);
    });
  });

  test('QA-089l a running fast stays as long as it is after a flight and a restart', () {
    final start = DateTime.now().subtract(const Duration(hours: 2));
    fit.startFast(at: start);
    final saved = jsonDecode(jsonEncode(fit.nutritionJson())) as Map<String, dynamic>;
    final abroad = start.add(const Duration(hours: 5));
    (saved['fast'] as Map)['on'] = abroad.toIso8601String();
    fit.loadNutrition(saved);
    expect(fit.fastStart?.difference(start).inSeconds, 0);
    (saved['fast'] as Map)
      ..remove('us')
      ..['on'] = start.toIso8601String();
    fit.loadNutrition(saved);
    expect(fit.fastStart, start, reason: 'saved before this version');
    fit.cancelFast();
  });

  group('QA-089f fasts do not lie on top of each other', () {
    test('a fast that starts from the last meal cannot reach into the one before', () {
      final now = DateTime.now();
      fit.saveFast(now.subtract(const Duration(hours: 20)), now.subtract(const Duration(hours: 4)));
      fit.startFast(at: now.subtract(const Duration(hours: 6)));
      expect(fit.fastStart, fit.fasts.single.end);
      fit.moveFastStart(now.subtract(const Duration(hours: 10)));
      expect(fit.fastStart, fit.fasts.single.end);
      final saved = fit.endFast()!;
      expect(saved.length.inMinutes, 240);
      expect(fit.fastProblem(saved.start, saved.end, editing: saved), isNull);
      expect(fit.fastWeek!.avg.inMinutes, (16 * 60 + 240) ~/ 2);
    });
  });

  test('QA-018 a snack after midnight is no breakfast while the own day still goes on', () {
    final hour = DateTime.now().hour;
    dayCutoffHour = hour < 12 ? hour + 1 : 0;
    addTearDown(() => dayCutoffHour = 0);
    fit.setNutritionDay(todayDate());
    expect(fit.defaultMeal, mealForHour(hour < 12 ? hour + 24 : hour, fit.mealSlots));
  });

  test('QA-028 a food of the app picked for shakes is still picked after a restart', () {
    if (FoodLibrary.byId('${kLibraryPrefix}egg') == null) {
      FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    }
    fit.setShakeFood('${kLibraryPrefix}egg');
    fit.loadFromStore(jsonDecode(jsonEncode(Store.finite(fit.toJson()))) as Map<String, dynamic>);
    expect(fit.shakeFood?.id, '${kLibraryPrefix}egg');
    expect(fit.isShakeFood('${kLibraryPrefix}egg'), isTrue);
    fit.setShakeFood('');
  });
}
