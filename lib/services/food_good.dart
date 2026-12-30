import '../models/nutrition.dart';
import 'food_library.dart';
import 'vitamins.dart';

enum Good {
  protein,
  fibre,
  fats,
  vitA(Nutrient.vitA, 0.9),
  vitC(Nutrient.vitC, 0.5),
  vitD(Nutrient.vitD, 1.1),
  vitE(Nutrient.vitE, 0.7),
  vitK(Nutrient.vitK, 0.7),
  thiamin(Nutrient.thiamin, 0.7),
  riboflavin(Nutrient.riboflavin, 0.6),
  niacin(Nutrient.niacin, 0.6),
  b6(Nutrient.b6, 0.7),
  folate(Nutrient.folate, 0.8),
  b12(Nutrient.b12, 0.8),
  calcium(Nutrient.calcium, 1.1),
  iron(Nutrient.iron, 1.1),
  magnesium(Nutrient.magnesium, 1),
  phosphorus(Nutrient.phosphorus, 0.5),
  potassium(Nutrient.potassium, 0.9),
  zinc(Nutrient.zinc, 0.8),
  selenium(Nutrient.selenium, 0.5);

  const Good([this.nutrient, this.weight = 1]);

  final Nutrient? nutrient;
  final double weight;

  int get kind => switch (this) {
        vitK || vitD || calcium || phosphorus => 1,
        folate || b12 || iron => 2,
        thiamin || riboflavin || niacin || b6 => 3,
        vitE || selenium => 4,
        _ => 10 + index,
      };
}

typedef GoodPart = (String name, Macros macros);

typedef GoodThing = ({Good good, String from});

double _amount(Good g, Macros m) => switch (g) {
      Good.protein => m.protein,
      Good.fibre => m.fiber,
      Good.fats => m.mono + m.poly,
      _ => vitalIn(m, g.nutrient!),
    };

double _score(Good g, Macros m, double Function(Nutrient v) need) {
  final amount = _amount(g, m);
  switch (g) {
    case Good.protein:
      return amount < 8 ? 0 : amount / 12;
    case Good.fibre:
      return amount < 3 ? 0 : amount / 5;
    case Good.fats:
      return amount < 8 || amount < m.sat * 2 ? 0 : amount / 12;
    default:
      final share = need(g.nutrient!) <= 0 ? 0.0 : amount / need(g.nutrient!);
      if (share < (g == Good.vitC ? 0.3 : 0.15)) return 0;
      return (share / 0.5).clamp(0, 1.6) * g.weight;
  }
}

String _source(Good g, List<GoodPart> parts, double total) {
  if (parts.length < 2 || total <= 0) return '';
  final top = parts.reduce((a, b) => _amount(g, b.$2) > _amount(g, a.$2) ? b : a);
  return _amount(g, top.$2) >= total / 2 ? top.$1 : '';
}

List<GoodThing> goodThings(List<GoodPart> parts, {required double Function(Nutrient v) need}) {
  final total = parts.fold(Macros.zero, (s, p) => s + p.$2);
  final all = [
    for (final g in Good.values)
      if (_score(g, total, need) case final score when score > 0)
        (score: score, thing: (good: g, from: _source(g, parts, _amount(g, total)))),
  ]..sort((a, b) => a.score != b.score ? b.score.compareTo(a.score) : a.thing.good.index.compareTo(b.thing.good.index));
  if (all.isEmpty) return const [];
  final first = all.first.thing;
  final rest = [for (final x in all.skip(1)) if (x.thing.good.kind != first.good.kind) x];
  final other = rest.where((x) => x.score >= 0.5 && x.thing.from.isNotEmpty && x.thing.from != first.from).firstOrNull;
  return [first, ?(other ?? rest.firstOrNull)?.thing];
}

const _named = {
  'Greek', 'Brussels', 'Dijon', 'Worcestershire', 'Swiss', 'Belgian', 'Caesar', 'Japanese', 'Italian', 'Serrano',
  'Himalayan', 'American', 'European', 'Alaska', 'Florida', 'Granny', 'Smith', 'Bartlett', 'Provence', 'Kalamata',
  'Mediterranean', 'MCT', 'Padrón', 'Ibérico',
};

final _small = RegExp(r'(berry|\bpea|bean|seed|cashew|pecan|pistachio|hazelnut|mussel|clam|scallop|oyster|mushroom)$');

String foodInText(String name) {
  final words = [for (final w in name.trim().split(RegExp(r'\s+'))) _named.contains(w) ? w : w.toLowerCase()];
  return words.join(' ');
}

String eatenInText(String name, {LibraryFood? food, double grams = 0}) {
  final plain = foodInText(name);
  if (food == null) return plain;
  if (food.counted && foldText(plain).endsWith(foldText(food.one))) {
    final before = plain.substring(0, plain.length - food.one.length);
    return '$before${grams > food.portionGrams * 1.25 ? food.many : food.one}';
  }
  if (!_small.hasMatch(plain)) return plain;
  return plain.endsWith('berry') ? '${plain.substring(0, plain.length - 1)}ies' : '${plain}s';
}
