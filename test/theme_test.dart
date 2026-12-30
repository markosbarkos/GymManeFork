import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_colors.dart';
import 'package:gymmane/widgets/guide_kit.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('light theme belongs to the same family as dark', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
    });

    double lin(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    double lum(Color c) => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    double contrast(Color a, Color b) {
      final la = lum(a), lb = lum(b);
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    double warmth(Color c) => (c.r - c.b) * 255;

    test('light neutrals are warm, not cold grey', () {
      for (final c in [GymColors.light.bg, GymColors.light.bgRaised2, GymColors.light.border]) {
        expect(warmth(c), greaterThan(6), reason: 'neutro frío: $c');
      }
    });

    test('every text colour on light is actually readable', () {
      final bg = GymColors.light.bg;
      expect(contrast(bg, GymColors.light.text), greaterThan(7), reason: 'principal, AAA');
      expect(contrast(bg, GymColors.light.textSecondary), greaterThan(4.5), reason: 'secundario, AA');

      expect(contrast(bg, GymColors.light.textTertiary), greaterThanOrEqualTo(4.5), reason: 'terciario');
    });

    test('QA-047 the smallest labels can be read on pages and cards, in every look', () {
      for (final look in [GymColors.dark, GymColors.amoled, GymColors.light]) {
        for (final back in [look.pageBg, look.bg, look.bgRaised]) {
          expect(contrast(back, look.textSecondary), greaterThanOrEqualTo(4.5));
          expect(contrast(back, look.textTertiary), greaterThanOrEqualTo(4.5));
        }
      }
    });

    test('QA-054 small coloured labels on tinted cards reach 4.5 to 1', () {
      for (final theme in ['dark', 'amoled', 'light']) {
        fit.setThemePref(theme);
        for (final place in Place.values) {
          expect(contrast(place.ink, place.card), greaterThanOrEqualTo(4.5), reason: '$theme $place');
        }
        for (final phase in Phase.values) {
          final look = phaseLook(phase);
          expect(contrast(look.ink, look.back), greaterThanOrEqualTo(4.5), reason: '$theme $phase');
        }
      }
    });

    test('the light accent reads on bone', () {

      expect(contrast(GymColors.light.bg, GymColors.light.accent), greaterThanOrEqualTo(4.5));
    });

    test('dark text stays readable too', () {
      final bg = GymColors.dark.bg;
      expect(contrast(bg, GymColors.dark.text), greaterThan(7));
      expect(contrast(bg, GymColors.dark.textSecondary), greaterThan(4.5));
    });

    test('action colour flips with the theme but keeps its contrast', () {
      expect(contrast(GymColors.dark.ember, GymColors.dark.onEmber), greaterThan(7));
      expect(contrast(GymColors.light.ember, GymColors.light.onEmber), greaterThan(7));
    });
  });
}
