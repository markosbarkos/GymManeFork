import 'dart:math' as math;

import '../models/nutrition.dart';
import 'food_library.dart';

typedef CanMake = ({ReadyDish dish, List<String> missing});

class Kitchen {
  const Kitchen._();

  static const _same = <Set<String>>[
    {'2-milk', 'whole-milk', 'skim-milk', 'oat-milk', 'soy-milk', 'almond-milk'},
    {'bread', 'white-bread', 'whole-wheat-bread', 'multigrain-bread', 'rye-bread', 'sourdough-bread', 'toast'},
    {'greek-yogurt', 'plain-yogurt', 'yogurt', 'skyr', 'quark'},
    {'spaghetti', 'pasta', 'elbow-macaroni', 'penne', 'fusilli', 'farfalle', 'tagliatelle', 'linguine', 'rigatoni'},
    {'frozen-mixed-berries', 'blueberry', 'raspberry', 'blackberry', 'strawberry', 'frozen-blueberries', 'frozen-strawberries'},
    {'mango', 'frozen-mango-chunks'},
    {'spinach', 'baby-spinach', 'frozen-spinach'},
    {'broccoli', 'frozen-broccoli'},
    {'lettuce', 'iceberg-lettuce', 'romaine-lettuce', 'spring-mix'},
    {'onion', 'red-onion', 'shallot'},
    {'tomato', 'cherry-tomato'},
    {'rolled-oats', 'oats'},
    {'rice', 'brown-long-grain-rice', 'parboiled-rice'},
    {'cheddar-cheese', 'thin-sliced-cheese', 'american-cheese', 'gouda-cheese', 'edam-cheese', 'swiss-cheese'},
  ];

  static const _staples = {'salt', 'pink-himalayan-salt', 'sugar', 'water'};

  static const _raw = {
    FoodCat.fruit,
    FoodCat.veg,
    FoodCat.meat,
    FoodCat.fish,
    FoodCat.egg,
    FoodCat.dairy,
    FoodCat.grain,
    FoodCat.legume,
    FoodCat.nut,
  };

  static const _cellar = {
    'potato',
    'sweet-potato',
    'onion',
    'red-onion',
    'shallot',
    'garlic',
    'carrot',
    'apple',
    'tuna-in-oil',
    'sardines-in-oil',
  };

  static FoodCat? _catOf(String slug) => FoodLibrary.byId('$kLibraryPrefix$slug')?.cat;

  static bool staple(String slug) {
    final cat = _catOf(slug);
    return cat == FoodCat.oil || cat == FoodCat.spice || _staples.contains(slug);
  }

  static bool cooks(String slug, Set<String> used) =>
      !staple(slug) && (_raw.contains(_catOf(slug)) || owned(slug, used) != null);

  static Duration keeps(String slug) {
    if (slug.startsWith('frozen-') || slug.startsWith('canned-') || slug.startsWith('dried-')) {
      return const Duration(days: 60);
    }
    if (_cellar.contains(slug)) return const Duration(days: 21);
    return switch (_catOf(slug)) {
      FoodCat.fruit || FoodCat.veg || FoodCat.meat || FoodCat.fish || FoodCat.bakery => const Duration(days: 7),
      FoodCat.egg || FoodCat.dairy => const Duration(days: 14),
      _ => const Duration(days: 60),
    };
  }

  static String? owned(String slug, Set<String> home) {
    if (home.contains(slug)) return slug;
    for (final alike in _same) {
      if (!alike.contains(slug)) continue;
      for (final s in alike) {
        if (home.contains(s)) return s;
      }
    }
    return null;
  }

  static List<CanMake> make(Iterable<ReadyDish> dishes, Set<String> home, {int most = 1}) {
    final out = <CanMake>[];
    for (final d in dishes) {
      final items = <(String, double, bool)>[];
      final missing = <String>[];
      var have = 0;
      for (final (slug, grams, cooked) in d.items) {
        final mine = owned(slug, home);
        items.add((mine ?? slug, grams, cooked));
        if (mine != null) {
          have++;
        } else if (!staple(slug)) {
          missing.add(slug);
        }
      }
      if (have == 0 || missing.length > most) continue;
      out.add((
        dish: ReadyDish(id: d.id, name: d.name, kind: d.kind, minutes: d.minutes, steps: d.steps, items: items),
        missing: missing,
      ));
    }
    return out..sort((a, b) => a.missing.length.compareTo(b.missing.length));
  }

  static Map<FoodCat, List<String>> common(Iterable<ReadyDish> dishes) {
    final times = <String, int>{};
    for (final d in dishes) {
      for (final (slug, _, _) in d.items) {
        if (!staple(slug)) times[slug] = (times[slug] ?? 0) + 1;
      }
    }
    final order = times.keys.toList()..sort((a, b) => times[b]!.compareTo(times[a]!));
    final out = {for (final c in FoodCat.values) c: <String>[]};
    for (final slug in order) {
      final cat = FoodLibrary.byId('$kLibraryPrefix$slug')?.cat;
      if (cat != null) out[cat]!.add(slug);
    }
    return out..removeWhere((_, all) => all.isEmpty);
  }

  static double? fit(Macros m, {required double left, required int kcal, required int protein}) {
    if (m.kcal <= 0 || m.kcal > left) return null;
    final energy = (m.kcal - kcal).abs() / math.max(kcal, 1);
    final short = math.max(0.0, protein - m.protein) / math.max(protein, 1);
    return energy + short * 1.3;
  }

  static double turn(String id, String day) {
    var h = 17;
    for (final c in '$day$id'.codeUnits) {
      h = (h * 31 + c) & 0x3fffffff;
    }
    return (h % 1000) / 1000;
  }
}
