import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/gym_pass_screen.dart';
import 'package:gymmane/screens/recap_screen.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/profile_facts.dart';
import 'package:gymmane/widgets/ruler_picker.dart';
import 'package:gymmane/widgets/voice_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.completeOnboarding();
    final now = DateTime.now();
    for (var i = 0; i < 40; i++) {
      final e = kExercises[i % 12];
      fit.sessions.add(LoggedSession(DateTime(now.year, now.month, now.day - 80 + i * 2, 9), 3000, [
        LoggedExercise(e.id, e.name, e.primary, [LoggedSet(8, 40.0 + i), LoggedSet(8, 42.5 + i)]),
      ]));
    }
  });

  Future<void> open(WidgetTester tester, Size size, double text, void Function(BuildContext context) what) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(body: Builder(builder: (context) => TextButton(onPressed: () => what(context), child: const Text('open')))),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  const screens = [(Size(740, 360), 1.0), (Size(320, 568), 1.3), (Size(360, 740), 2.0), (Size(390, 844), 1.0)];

  testWidgets('QA-034 every page of the recap fits, sideways and with large text too', (tester) async {
    for (final (size, text) in screens) {
      await open(tester, size, text, openRecap);
      for (var i = 0; i < 16 && find.byType(PageView).evaluate().isNotEmpty; i++) {
        await tester.fling(find.byType(PageView).first, Offset(0, -size.height * 0.5), 1600);
        for (var k = 0; k < 8; k++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(tester.takeException(), isNull, reason: '$size x $text, page $i');
      }
      await leave(tester);
    }
  });

  testWidgets('QA-166b a very long first name leaves the button of the first page on the screen', (tester) async {
    fit.profile.name = 'Maximilianalexanderferdinandchristophersebastianbartholomew' * 3;
    for (final size in const [Size(384, 832), Size(412, 892), Size(360, 640)]) {
      await open(tester, size, 1, openRecap);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getRect(find.text(t.recapGo)).bottom, lessThan(size.height - 20), reason: '$size');
      await leave(tester);
    }
  });

  testWidgets('QA-034 sheets scroll when they do not fit, and nothing is cut', (tester) async {
    const pass = GymPass(id: 'p', name: 'A gym with quite a long name in it', code: '1234567', format: PassFormat.qr);
    final sheets = <String, void Function(BuildContext)>{
      'voice': showVoiceSheet,
      'picture': showPictureSheet,
      'ruler': (c) => askRuler(c, title: 'Weight', value: 1234.5, min: 0, max: 2000, step: 0.5, majorEvery: 10, unit: 'kg'),
      'pass': (c) => showGymPass(c, pass),
      'add a pass': addGymPass,
    };
    for (final (size, text) in screens) {
      for (final MapEntry(key: name, value: show) in sheets.entries) {
        await open(tester, size, text, show);
        expect(tester.takeException(), isNull, reason: '$name on $size x $text');
        await leave(tester);
      }
    }
  });
}
