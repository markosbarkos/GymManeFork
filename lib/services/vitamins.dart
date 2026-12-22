import '../models/nutrition.dart';

enum Nutrient {
  vitA,
  vitC,
  vitD,
  vitE,
  vitK,
  thiamin,
  riboflavin,
  niacin,
  b6,
  folate,
  b12,
  calcium,
  iron,
  magnesium,
  phosphorus,
  potassium,
  zinc,
  selenium,
}

const _inMicrograms = {Nutrient.vitA, Nutrient.vitD, Nutrient.vitK, Nutrient.folate, Nutrient.b12, Nutrient.selenium};

const kVitalFoods = {
  Nutrient.vitA: 'carrot',
  Nutrient.vitC: 'orange',
  Nutrient.vitD: 'salmon',
  Nutrient.vitE: 'almonds',
  Nutrient.vitK: 'broccoli',
  Nutrient.thiamin: 'pork-chops',
  Nutrient.riboflavin: 'egg',
  Nutrient.niacin: 'chicken-breast',
  Nutrient.b6: 'pistachio',
  Nutrient.folate: 'lentils',
  Nutrient.b12: 'beef-steak',
  Nutrient.calcium: '2-milk',
  Nutrient.iron: 'spinach',
  Nutrient.magnesium: 'pumpkin-seeds',
  Nutrient.phosphorus: 'sunflower-seeds',
  Nutrient.potassium: 'banana',
  Nutrient.zinc: 'oyster',
  Nutrient.selenium: 'tuna',
};

extension NutrientFacts on Nutrient {
  bool get mineral => index >= Nutrient.calcium.index;

  bool get micrograms => _inMicrograms.contains(this);

  String get photo => 'asset:assets/food/${kVitalFoods[this]}.webp';
}

double vitalIn(Macros m, Nutrient v) => switch (v) {
      Nutrient.iron => m.iron,
      Nutrient.potassium => m.potassium,
      _ => m.microOf(Micro.values.byName(v.name)),
    };

int _gapBit(Nutrient v) => switch (v) {
      Nutrient.iron => Macros.ironGap,
      Nutrient.potassium => Macros.potassiumGap,
      _ => Micro.values.byName(v.name).index,
    };

bool vitalGap(Macros m, Nutrient v) => m.hasMicros && m.gapAt(_gapBit(v));

bool vitalGapIn(int gaps, Nutrient v) => gaps & (1 << _gapBit(v)) != 0;

double vitalNeed(Nutrient v, {required bool female, required int age}) {
  if (age < 14) {
    return switch (v) {
      Nutrient.vitA => 600,
      Nutrient.vitC => 45,
      Nutrient.vitD => 15,
      Nutrient.vitE => 11,
      Nutrient.vitK => 60,
      Nutrient.thiamin || Nutrient.riboflavin => 0.9,
      Nutrient.niacin => 12,
      Nutrient.b6 => 1.0,
      Nutrient.folate => 300,
      Nutrient.b12 => 1.8,
      Nutrient.calcium => 1300,
      Nutrient.iron => 8,
      Nutrient.magnesium => 240,
      Nutrient.phosphorus => 1250,
      Nutrient.potassium => female ? 2300 : 2500,
      Nutrient.zinc => 8,
      Nutrient.selenium => 40,
    };
  }
  final teen = age < 19;
  return switch (v) {
    Nutrient.vitA => female ? 700 : 900,
    Nutrient.vitC => female ? (teen ? 65 : 75) : (teen ? 75 : 90),
    Nutrient.vitD => age > 70 ? 20 : 15,
    Nutrient.vitE => 15,
    Nutrient.vitK => teen ? 75 : (female ? 90 : 120),
    Nutrient.thiamin => female ? (teen ? 1.0 : 1.1) : 1.2,
    Nutrient.riboflavin => female ? (teen ? 1.0 : 1.1) : 1.3,
    Nutrient.niacin => female ? 14 : 16,
    Nutrient.b6 => female ? (teen ? 1.2 : (age <= 50 ? 1.3 : 1.5)) : (age <= 50 ? 1.3 : 1.7),
    Nutrient.folate => 400,
    Nutrient.b12 => 2.4,
    Nutrient.calcium => teen ? 1300 : (female ? (age <= 50 ? 1000 : 1200) : (age <= 70 ? 1000 : 1200)),
    Nutrient.iron => female ? (teen ? 15 : (age <= 50 ? 18 : 8)) : (teen ? 11 : 8),
    Nutrient.magnesium => female ? (teen ? 360 : (age <= 30 ? 310 : 320)) : (teen ? 410 : (age <= 30 ? 400 : 420)),
    Nutrient.phosphorus => teen ? 1250 : 700,
    Nutrient.potassium => female ? (teen ? 2300 : 2600) : (teen ? 3000 : 3400),
    Nutrient.zinc => female ? (teen ? 9 : 8) : 11,
    Nutrient.selenium => 55,
  };
}

List<(Nutrient, double)> lowestVitals(Macros total, double Function(Nutrient v) need, {int count = 4}) {
  final all = [
    for (final v in Nutrient.values)
      if (need(v) > 0) (v, vitalIn(total, v) / need(v)),
  ]..sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1.index.compareTo(b.$1.index));
  return all.take(count).toList();
}

String vitalAmount(double value) {
  if (value >= 100) return value.round().toString();
  if (value >= 10) return ((value * 10).round() / 10).toString().replaceAll(RegExp(r'\.0$'), '');
  final two = ((value * 100).round() / 100).toStringAsFixed(2);
  final short = two.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return short.isEmpty ? '0' : short;
}
