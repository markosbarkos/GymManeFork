import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/meal_ai.dart';
import 'package:gymmane/services/vitamins.dart';

LibraryFood food(String id) => FoodLibrary.foods.firstWhere((f) => f.id == 'a:$id');

void main() {
  setUpAll(() {
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  group('daily needs', () {
    double need(Nutrient v, String sex, int age) => vitalNeed(v, female: sex == 'f', age: age);

    test('adults follow the Health Canada tables', () {
      expect(need(Nutrient.vitA, 'm', 30), 900);
      expect(need(Nutrient.vitA, 'f', 30), 700);
      expect(need(Nutrient.vitC, 'm', 30), 90);
      expect(need(Nutrient.vitC, 'f', 30), 75);
      expect(need(Nutrient.vitD, 'm', 70), 15);
      expect(need(Nutrient.vitD, 'm', 71), 20);
      expect(need(Nutrient.vitK, 'm', 30), 120);
      expect(need(Nutrient.vitK, 'f', 30), 90);
      expect(need(Nutrient.b6, 'm', 50), 1.3);
      expect(need(Nutrient.b6, 'm', 51), 1.7);
      expect(need(Nutrient.b6, 'f', 51), 1.5);
      expect(need(Nutrient.calcium, 'f', 50), 1000);
      expect(need(Nutrient.calcium, 'f', 51), 1200);
      expect(need(Nutrient.calcium, 'm', 70), 1000);
      expect(need(Nutrient.calcium, 'm', 71), 1200);
      expect(need(Nutrient.iron, 'f', 50), 18);
      expect(need(Nutrient.iron, 'f', 51), 8);
      expect(need(Nutrient.magnesium, 'm', 30), 400);
      expect(need(Nutrient.magnesium, 'm', 31), 420);
      expect(need(Nutrient.potassium, 'm', 30), 3400);
      expect(need(Nutrient.potassium, 'f', 30), 2600);
      expect(need(Nutrient.zinc, 'f', 30), 8);
      expect(need(Nutrient.selenium, 'm', 30), 55);
      expect(need(Nutrient.folate, 'f', 30), 400);
      expect(need(Nutrient.b12, 'm', 30), 2.4);
    });

    test('teens and children get their own rows', () {
      expect(need(Nutrient.vitC, 'f', 16), 65);
      expect(need(Nutrient.iron, 'f', 16), 15);
      expect(need(Nutrient.iron, 'm', 16), 11);
      expect(need(Nutrient.calcium, 'm', 16), 1300);
      expect(need(Nutrient.phosphorus, 'f', 18), 1250);
      expect(need(Nutrient.phosphorus, 'f', 19), 700);
      expect(need(Nutrient.zinc, 'f', 16), 9);
      expect(need(Nutrient.vitA, 'm', 12), 600);
      expect(need(Nutrient.iron, 'f', 12), 8);
      expect(need(Nutrient.magnesium, 'm', 12), 240);
      expect(need(Nutrient.potassium, 'm', 12), 2500);
      expect(need(Nutrient.potassium, 'f', 12), 2300);
      expect(need(Nutrient.selenium, 'f', 13), 40);
    });

    test('every nutrient has a need at every age', () {
      for (final age in [10, 13, 14, 18, 19, 30, 31, 50, 51, 70, 71, 90]) {
        for (final sex in ['m', 'f']) {
          for (final v in Nutrient.values) {
            expect(need(v, sex, age), greaterThan(0), reason: '$v $sex $age');
          }
        }
      }
    });
  });

  group('values', () {
    test('vitamins add up, scale and survive saving', () {
      final a = const Macros(kcal: 100).withMicro([for (var i = 0; i < 16; i++) i + 1.0], gaps: 1 << 2);
      final b = const Macros(kcal: 50, iron: 2).withMicro([for (var i = 0; i < 16; i++) 1.0], gaps: 1 << Macros.ironGap);
      final sum = a + b * 2;
      expect(sum.microOf(Micro.vitA), 3);
      expect(sum.microOf(Micro.selenium), 18);
      expect(sum.iron, 4);
      expect(sum.gapAt(2), isTrue);
      expect(sum.gapAt(Macros.ironGap), isTrue);
      expect(sum.gapAt(3), isFalse);
      final back = Macros.fromJson(sum.toJson());
      expect(back.micro, sum.micro);
      expect(back.microGaps, sum.microGaps);
      expect(const Macros(kcal: 1).toJson().containsKey('mx'), isFalse);
    });

    test('mixing in a food without vitamins keeps the known ones and marks them as partial', () {
      final a = const Macros(kcal: 100).withMicro([for (var i = 0; i < 16; i++) 2.0]);
      final sum = a + const Macros(kcal: 300);
      expect(sum.hasMicros, isTrue);
      expect(sum.microOf(Micro.vitC), 2);
      expect(vitalGap(sum, Nutrient.vitC), isTrue);
      expect(vitalGap(sum, Nutrient.iron), isTrue);
      expect((Macros.zero + a).microGaps, 0);
      expect((a + const Macros(sodium: 300)).microGaps, 0);
      expect(const Macros(kcal: 300).fillFrom(a).microOf(Micro.vitC), 2);
    });

    test('the lowest ones come first and amounts read short', () {
      final m = const Macros(kcal: 100, iron: 4, potassium: 1700)
          .withMicro([450, 45, 1.5, 7.5, 60, 0.6, 0.65, 8, 0.65, 200, 1.2, 0, 210, 350, 5.5, 27.5]);
      final low = lowestVitals(m, (v) => vitalNeed(v, female: false, age: 30));
      expect(low.first.$1, Nutrient.calcium);
      expect(low.first.$2, 0);
      expect([for (final x in low) x.$2], orderedEquals([...low.map((x) => x.$2)]..sort()));
      expect(vitalAmount(1234.4), '1234');
      expect(vitalAmount(12.34), '12.3');
      expect(vitalAmount(12.0), '12');
      expect(vitalAmount(1.25), '1.25');
      expect(vitalAmount(0.5), '0.5');
      expect(vitalAmount(0), '0');
      expect(vitalAmount(0.004), '0');
      expect(vitalAmount(2.0), '2');
      expect(vitalAmount(9.999), '10');
    });
  });

  group('food list', () {
    test('almost every food has vitamins, from the official tables', () {
      final withVitamins = FoodLibrary.foods.where((f) => f.per100.hasMicros).length;
      expect(withVitamins, greaterThanOrEqualTo(530));
      final banana = food('banana').per100;
      expect(banana.potassium, 358);
      expect(banana.microOf(Micro.vitC), 8.7);
      expect(food('kale').per100.microOf(Micro.vitK), 390);
      expect(food('2-milk').per100.microOf(Micro.vitD), greaterThan(1.5));
      expect(food('tofu').per100.microOf(Micro.calcium), 683);
    });

    test('a value no table has stays unknown instead of zero', () {
      final salmon = food('salmon').per100;
      expect(salmon.hasMicros, isTrue);
      expect(vitalGap(salmon, Nutrient.vitK), isTrue);
      expect(vitalGap(salmon, Nutrient.vitD), isFalse);
      expect(salmon.microOf(Micro.vitD), greaterThan(0));
      final orange = food('orange').per100;
      expect(orange.microGaps, 0);
      expect(orange.microOf(Micro.b12), 0);
    });

    test('a food with no data has no vitamins at all', () {
      final kombucha = food('kombucha').per100;
      expect(kombucha.hasMicros, isFalse);
      expect(kombucha.hasMinerals, isFalse);
    });

    test('photos for every nutrient are in the list', () {
      for (final v in Nutrient.values) {
        expect(File(v.photo.substring(6)).existsSync(), isTrue, reason: '$v');
      }
    });
  });

  group('AI', () {
    test('reads vitamins per 100 g and scales them to the serving', () {
      final pick = parseFoodAi('{"food": {"name": "Lentils", "grams": 200, "per100": {"kcal": 116, "protein": 9, '
          '"carbs": 20, "fat": 0.4, "iron": 3.3, "potassium": 369, "folate_ug": 181, "vitamin_b6_mg": 0.18, '
          '"calcium_mg": 19}}}');
      expect(pick, isNotNull);
      final per100 = aiFoodValues(pick!.food);
      expect(aiFoodGrams(pick.food), 100);
      expect(per100.microOf(Micro.folate), 181);
      expect(per100.microOf(Micro.calcium), 19);
      expect(per100.gapAt(Micro.vitC.index), isTrue);
      expect(per100.gapAt(Micro.folate.index), isFalse);
      expect(per100.gapAt(Macros.ironGap), isFalse);
    });

    test('a reply without vitamins keeps none', () {
      final pick =
          parseFoodAi('{"food": {"name": "Bread", "grams": 30, "kcal": 80, "protein": 3, "carbs": 15, "fat": 1}}');
      expect(aiFoodValues(pick!.food).hasMicros, isFalse);
    });

    test('both prompt examples carry vitamins the app can read', () {
      final p = buildMealAiPrompt(const MealAiBrief(
        day: false,
        mealId: 'snacks',
        mealLabel: 'Snack',
        slots: [('snacks', 'Snack')],
        kcal: 300,
        protein: 25,
        carbs: 30,
        fat: 10,
        options: 1,
        low: ['vitamin D', 'calcium'],
      ));
      expect(p, contains('So far today I am low on vitamin D, calcium.'));
      expect(p, contains('"selenium_ug"'));
      final yogurt = parseMealAi(p).options.first.items.first;
      expect(yogurt.micro[Micro.calcium.index], 187);
      expect(yogurt.micro[Micro.b12.index], 1.3);
      final f = parseFoodAi(buildFoodAiPrompt())!.food;
      expect(f.micro[Micro.calcium.index], 115);
      expect(aiFoodValues(f).microGaps, 0);
    });

    test('a food the AI made up keeps its vitamins in the log', () {
      final drafts = resolveMealAi(
        parseMealAi('{"gymmane": "$kMealAiTag", "v": 1, "options": [{"name": "Test", "items": [{"food": '
            '"Zzqx root", "grams": 100, "kcal": 80, "protein": 2, "carbs": 17, "fat": 0.2, "vitamin_c_mg": 30, '
            '"potassium": 400, "meal": "snacks"}]}]}'),
        meal: Meal.snacks,
        slots: kDefaultMeals,
        day: false,
      );
      final per = drafts.single.items.single.entry.per;
      expect(per.microOf(Micro.vitC), 30);
      expect(per.potassium, 400);
      expect(per.gapAt(Micro.vitA.index), isTrue);
      expect(per.gapAt(Macros.potassiumGap), isFalse);
      expect(per.gapAt(Macros.ironGap), isTrue);
    });
  });
}
