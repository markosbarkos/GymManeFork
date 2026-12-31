import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadFonts();
    loadFoods();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
  });

  const pages = [
    'home', 'progress', 'exercises', 'settings', 'preferences', 'preferences/general', 'preferences/training', 'preferences/data',
    'routines', 'train', 'about', 'timeline', 'history', 'nutrition', 'recovery', 'health', 'ready', 'course', 'moments', 'passes',
    'places', 'compare', 'ai-plan', 'week-plan', 'make-workout', 'exercise-detail',
  ];

  testWidgets('QA-036 every button on every page has a name for a screen reader', (tester) async {
    final names = tester.ensureSemantics();
    tester.view.physicalSize = const Size(390, 844) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    fillEverything();
    for (final page in pages) {
      fit.activeExerciseId = fit.allExercises.first.id;
      fit.resetRoute('home');
      fit.route = page;
      await tester.pumpWidget(const GymManeApp());
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull, reason: page);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: page);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    }
    names.dispose();
  });
}
