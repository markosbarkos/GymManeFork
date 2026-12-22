import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/food_measure.dart';

LibraryFood food(String slug) => FoodLibrary.byId('$kLibraryPrefix$slug')!;

String? say(String slug, double grams) => FoodMeasure.of('$kLibraryPrefix$slug', grams);

void main() {
  setUpAll(() {
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  group('numbers', () {
    test('quarters use fraction signs and anything else one decimal', () {
      expect(FoodMeasure.number(1), '1');
      expect(FoodMeasure.number(0.25), '¼');
      expect(FoodMeasure.number(0.5), '½');
      expect(FoodMeasure.number(0.75), '¾');
      expect(FoodMeasure.number(1.5), '1½');
      expect(FoodMeasure.number(2.75), '2¾');
      expect(FoodMeasure.number(1.3), '1.3');
      expect(FoodMeasure.number(12), '12');
    });
  });

  group('counted foods', () {
    test('eggs are counted, never weighed', () {
      expect(say('egg', 50), '1 egg');
      expect(say('egg', 150), '3 eggs');
      expect(say('egg', 25), '½ egg');
      expect(say('egg', 63), '1¼ eggs');
      expect(say('egg-white', 99), '3 egg whites');
    });

    test('fruit is counted in quarters', () {
      expect(say('banana', 120), '1 banana');
      expect(say('banana', 60), '½ banana');
      expect(say('banana', 180), '1½ bananas');
      expect(say('avocado', 37.5), '¼ avocado');
      expect(say('apple', 180), '1 apple');
      expect(say('granny-smith-apple', 360), '2 apples');
      expect(say('watermelon', 300), '1 wedge');
    });

    test('small foods are counted whole', () {
      expect(say('strawberry', 100), '8 strawberries');
      expect(say('garlic', 8), '2 garlic cloves');
      expect(say('sweet-cherry', 80), '10 cherries');
    });

    test('a little of a big food stays in weight', () {
      expect(say('onion', 20), isNull);
      expect(say('avocado', 56.25), isNull);
      expect(say('cucumber', 5), isNull);
      expect(say('egg', 0), isNull);
    });

    test('a scaled recipe still reads as a count', () {
      expect(say('avocado', 112.5), '¾ avocado');
      expect(say('avocado', 97.5), '¾ avocado');
      expect(say('egg', 195), '4 eggs');
      expect(say('banana', 72), '½ banana');
    });

    test('bread and sliced cheese are counted in slices', () {
      expect(say('bread', 80), '2 slices');
      expect(say('white-bread', 56), '2 slices');
      expect(say('thin-sliced-cheese', 20), '1 slice');
    });

    test('gnocchi come in servings, not 167 g pieces', () {
      expect(say('gnocchi', 167), '1 serving');
      expect(say('gnocchi', 334), '2 servings');
    });

    test('meat, fish and foods you weigh are not counted', () {
      expect(say('chicken-breast', 170), isNull);
      expect(say('salmon', 150), isNull);
      expect(say('rice', 100), isNull);
      expect(say('greek-yogurt', 125), isNull);
      expect(FoodMeasure.of('custom-1', 100), isNull);
    });

    test('every counted food has both words and a piece weight', () {
      final counted = FoodLibrary.foods.where((f) => f.count.isNotEmpty).toList();
      expect(counted.length, greaterThan(100));
      for (final f in counted) {
        expect(f.counted, isTrue, reason: f.id);
        expect(f.one, isNotEmpty, reason: f.id);
        expect(f.many, isNotEmpty, reason: f.id);
        expect(f.portion == PortionKind.unit || f.portion == PortionKind.slice, isTrue, reason: f.id);
        expect(f.cookedYield, 0, reason: f.id);
      }
    });
  });

  group('spoons', () {
    test('oil, butter, honey and spreads use tsp and tbsp', () {
      expect(say('olive-oil', 5), '1 tsp');
      expect(say('olive-oil', 9), '2 tsp');
      expect(say('olive-oil', 13.5), '1 tbsp');
      expect(say('olive-oil', 27), '2 tbsp');
      expect(say('peanut-butter', 32), '2 tbsp');
      expect(say('honey', 10), '1½ tsp');
      expect(say('honey', 21), '1 tbsp');
      expect(say('butter', 5), '1 tsp');
    });

    test('big amounts stay in weight', () {
      expect(say('tomato-sauce', 80), isNull);
      expect(say('commercial-hummus', 100), isNull);
    });
  });

  group('log picker', () {
    test('steps and limits follow the size of one piece', () {
      expect(FoodMeasure.pickStep(food('egg').portionGrams), 0.5);
      expect(FoodMeasure.pickStep(food('apple').portionGrams), 0.25);
      expect(FoodMeasure.pickStep(food('strawberry').portionGrams), 1);
      expect(FoodMeasure.pickMax(food('egg').portionGrams), 20);
      expect(FoodMeasure.pickMax(food('watermelon').portionGrams), 6);
      expect(FoodMeasure.pickMax(food('garlic').portionGrams), 50);
      expect(FoodMeasure.picks(food('avocado').portionGrams), [0.5, 1, 2]);
      expect(FoodMeasure.picks(food('egg').portionGrams), [1, 2, 3]);
      expect(FoodMeasure.pieces(food('egg'), 2), '2 eggs');
      expect(FoodMeasure.pieces(food('avocado'), 0.5), '½ avocado');
      expect(FoodMeasure.counter('a:egg')?.id, 'a:egg');
      expect(FoodMeasure.counter('a:rice'), isNull);
    });

    test('oils and spreads offer spoons', () {
      List<String?> spoons(String slug) {
        final f = food(slug);
        return [for (final g in FoodMeasure.spoonsOf(f.portion, f.portionGrams)!) FoodMeasure.spoons(f, g)];
      }

      expect(spoons('olive-oil'), ['1 tsp', '2 tsp', '1 tbsp', '2 tbsp', '3 tbsp']);
      expect(spoons('honey'), ['½ tsp', '1 tsp', '2 tsp', '1 tbsp']);
      expect(FoodMeasure.spoonsOf(food('egg').portion, food('egg').portionGrams), isNull);
    });
  });

  group('ready meals', () {
    test('every counted ingredient shows as a count', () {
      for (final d in FoodLibrary.dishes) {
        for (final (slug, grams, cooked) in d.items) {
          final f = food(slug);
          if (!f.counted || cooked) continue;
          expect(FoodMeasure.count(f, grams), isNotNull, reason: '${d.id} $slug $grams');
        }
      }
    });

    test('every step has a short lead with the detail under it', () {
      for (final d in FoodLibrary.dishes) {
        expect(d.steps.length, inInclusiveRange(2, kMaxRecipeSteps), reason: d.id);
        for (final s in d.steps) {
          final (lead, rest) = stepParts(s);
          expect(rest, isNotEmpty, reason: '${d.id}: $s');
          expect(lead.length, lessThanOrEqualTo(48), reason: '${d.id}: $s');
          expect(s.length, lessThanOrEqualTo(kMaxStepLength), reason: '${d.id}: $s');
          expect(cleanSteps([s]).single, s, reason: '${d.id}: $s');
        }
      }
    });

    test('a step splits after its first sentence only', () {
      expect(stepParts('Toast the bread. Toast it until golden. Then eat.'),
          ('Toast the bread', 'Toast it until golden. Then eat.'));
      expect(stepParts('Mix well'), ('Mix well', ''));
      expect(stepParts('Add 1.5 cups of water and stir'), ('Add 1.5 cups of water and stir', ''));
      expect(stepParts('Done. '), ('Done. ', ''));
    });
  });
}
