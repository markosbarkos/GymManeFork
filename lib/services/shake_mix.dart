import 'dart:math' as math;

import 'package:flutter/painting.dart' show Color;

import '../models/nutrition.dart';

class ShakePart {
  const ShakePart(this.slug, this.name, this.grams, this.flavor, this.tint, [this.strength = 1]);

  final String slug;
  final String name;
  final double grams;
  final String flavor;
  final Color tint;
  final double strength;

  String get id => '$kLibraryPrefix$slug';
}

const kShakeParts = [
  ShakePart('2-milk', 'Milk', 250, 'milk', Color(0xFFF4EEE2)),
  ShakePart('greek-yogurt', 'Yogurt', 150, 'yogurt', Color(0xFFF3EDE0)),
  ShakePart('banana', 'Banana', 120, 'banana', Color(0xFFEBD58A), 1.2),
  ShakePart('frozen-mixed-berries', 'Berries', 100, 'berry', Color(0xFFB5476B), 2.4),
  ShakePart('frozen-mango-chunks', 'Mango', 100, 'mango', Color(0xFFF2B03D), 1.8),
  ShakePart('rolled-oats', 'Oats', 40, 'oat', Color(0xFFD9C39B)),
  ShakePart('peanut-butter', 'Peanut butter', 20, 'peanut butter', Color(0xFFC08A4B), 3),
  ShakePart('honey', 'Honey', 20, 'honey', Color(0xFFE0A12E), 1.4),
  ShakePart('cocoa-powder', 'Cocoa', 10, 'chocolate', Color(0xFF5B3420), 34),
  ShakePart('chia-seed', 'Chia', 12, 'chia', Color(0xFF8A8379)),
  ShakePart('baby-spinach', 'Spinach', 30, 'spinach', Color(0xFF5E8F3A), 7),
];

const _tints = <String, (Color, double)>{
  'whole-milk': (Color(0xFFF4EEE2), 1),
  'soy-milk': (Color(0xFFF0E6D2), 1),
  'kefir': (Color(0xFFF5F0E6), 1),
  'skyr': (Color(0xFFF3EDE0), 1),
  'cottage-cheese': (Color(0xFFF4EFE4), 1),
  'silken-tofu': (Color(0xFFF3EFE4), 1),
  'cold-brew-coffee': (Color(0xFF5B3A26), 4),
  'frozen-strawberries': (Color(0xFFE0627A), 2.2),
  'frozen-blueberries': (Color(0xFF6E5A8E), 2.6),
  'pineapple': (Color(0xFFF2D36B), 1.4),
  'yellow-peach': (Color(0xFFF3B56A), 1.5),
  'avocado': (Color(0xFFA9BF6A), 3),
  'apple': (Color(0xFFEADFB0), 1.2),
  'almond-butter': (Color(0xFFB98A58), 3),
  'dried-dates': (Color(0xFF8A5A3C), 3),
  'cinnamon': (Color(0xFF9A6036), 8),
};

const kShakeRoom = 900.0;

const kShakePhoto = 'asset:assets/img/peek-shake.webp';

class ShakeMix {
  const ShakeMix._();

  static const milk = Color(0xFFF4EEE2);
  static const _other = Color(0xFFD8CBB2);
  static const _lead = ['chocolate', 'peanut butter', 'berry', 'mango', 'banana', 'spinach', '', 'oat', 'yogurt', 'honey', 'chia', 'milk'];

  static ShakePart? partOf(String id) {
    for (final p in kShakeParts) {
      if (p.id == id) return p;
    }
    return null;
  }

  static double step(FoodEntry e) => partOf(e.foodId)?.grams ?? e.totalGrams;

  static int portions(FoodEntry e) {
    final one = partOf(e.foodId)?.grams ?? 0;
    return one <= 0 ? 1 : math.max(1, (e.totalGrams / one).round());
  }

  static double grams(Iterable<FoodEntry> mix) => mix.fold(0, (sum, e) => sum + e.totalGrams);

  static bool drink(Iterable<FoodEntry> mix) {
    final wet = mix.where((e) => e.liquid).fold(0.0, (sum, e) => sum + e.totalGrams);
    return wet > 0 && wet >= grams(mix) * 0.35;
  }

  static double level(Iterable<FoodEntry> mix) => (grams(mix) / kShakeRoom).clamp(0.0, 1.0);

  static Macros total(Iterable<FoodEntry> mix) => mix.fold(Macros.zero, (sum, e) => sum + e.total);

  static Color color(Iterable<FoodEntry> mix, {double milky = 1}) {
    var weight = 0.0, r = 0.0, g = 0.0, b = 0.0;
    for (final e in mix) {
      final p = partOf(e.foodId);
      final more = e.foodId.startsWith(kLibraryPrefix) ? _tints[e.foodId.substring(kLibraryPrefix.length)] : null;
      final tint = p?.tint ?? more?.$1 ?? _other;
      final white = math.min(tint.r, math.min(tint.g, tint.b)) > 0.8;
      final w = e.totalGrams * (p?.strength ?? more?.$2 ?? 1) * (white ? milky : 1);
      weight += w;
      r += math.pow(tint.r, 2.2) * w;
      g += math.pow(tint.g, 2.2) * w;
      b += math.pow(tint.b, 2.2) * w;
    }
    if (weight <= 0) return milk;
    double back(double v) => math.pow(v / weight, 1 / 2.2).toDouble().clamp(0.0, 1.0);
    return Color.from(alpha: 1, red: back(r), green: back(g), blue: back(b));
  }

  static String flavor(Iterable<FoodEntry> mix) {
    final found = <(int, String)>[];
    for (final e in mix) {
      final known = partOf(e.foodId)?.flavor;
      found.add((_lead.indexOf(known ?? ''), known ?? e.name.trim().toLowerCase()));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    final words = found.map((f) => f.$2).where((w) => w.isNotEmpty).take(2).join(' ');
    return words.isEmpty ? '' : words[0].toUpperCase() + words.substring(1);
  }
}
