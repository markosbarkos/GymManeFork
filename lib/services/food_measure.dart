import 'dart:math' as math;

import '../l10n/l10n.dart';
import '../models/nutrition.dart';
import 'food_library.dart';

class FoodMeasure {
  const FoodMeasure._();

  static const _parts = ['', '¼', '½', '¾'];

  static String number(double n) {
    final q = (n * 4).round();
    if ((n * 4 - q).abs() > 0.04) {
      final d = (n * 10).round() / 10;
      return d == d.roundToDouble() ? '${d.round()}' : '$d';
    }
    final whole = q ~/ 4, part = q % 4;
    if (part == 0) return '$whole';
    return whole == 0 ? _parts[part] : '$whole${_parts[part]}';
  }

  static double showStep(double each) => each >= 40 ? 0.25 : 1;

  static double pickStep(double each) => each >= 150 ? 0.25 : (each >= 40 ? 0.5 : 1);

  static double pickMax(double each) {
    final step = pickStep(each);
    final most = math.max(6.0, math.min(50.0, (1000 / each).floorToDouble()));
    return (most / step).floor() * step;
  }

  static List<double> picks(double each) => each >= 150 ? const [0.5, 1, 2] : const [1, 2, 3];

  static bool _near(double shown, double grams) => (shown - grams).abs() <= math.max(grams * 0.25, 3);

  static String pieces(LibraryFood f, double n) => t.amountCount(number(n), n <= 1 ? f.one : f.many);

  static String? count(LibraryFood f, double grams) {
    if (!f.counted || grams <= 0) return null;
    final each = f.portionGrams;
    final step = showStep(each);
    final n = (grams / each / step).round() * step;
    if (n <= 0 || !_near(n * each, grams)) return null;
    return pieces(f, n);
  }

  static String? spoons(LibraryFood f, double grams) {
    final each = f.portionGrams;
    if (each <= 0 || grams <= 0) return null;
    final tsp = switch (f.portion) {
      PortionKind.tbsp => grams / each * 3,
      PortionKind.tsp => grams / each,
      _ => null,
    };
    if (tsp == null) return null;
    if (tsp < 2.875) {
      final n = (tsp * 4).round() / 4;
      if (n <= 0 || !_near(grams * n / tsp, grams)) return null;
      return t.amountTsp(number(n));
    }
    final n = (tsp / 3 * 4).round() / 4;
    if (n > 4 || !_near(grams * n * 3 / tsp, grams)) return null;
    return t.amountTbsp(number(n));
  }

  static List<double>? spoonsOf(PortionKind? kind, double each) => switch (kind) {
        PortionKind.tbsp => [each / 3, each * 2 / 3, each, each * 2, each * 3],
        PortionKind.tsp => [each / 2, each, each * 2, each * 3],
        _ => null,
      };

  static String? of(String foodId, double grams) {
    final f = FoodLibrary.byId(foodId);
    if (f == null) return null;
    return count(f, grams) ?? spoons(f, grams);
  }

  static LibraryFood? counter(String foodId) {
    final f = FoodLibrary.byId(foodId);
    return f != null && f.counted ? f : null;
  }
}
