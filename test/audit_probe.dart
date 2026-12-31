import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../tool/robot/filled.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const output = String.fromEnvironment('QA_DIR', defaultValue: 'build/qa-screens');
  const stage = String.fromEnvironment('STAGE', defaultValue: 'sample');
  setUpAll(() async {
    Directory(output).createSync(recursive: true);
    await loadFonts();
    loadFoods();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
  });
  test('repeated load, save and records', () async {
    fillEverything(seed: 7, workouts: 1000);
    expect(await fit.persistNow(), isTrue);
    final times = <String, List<int>>{'load': [], 'save': [], 'records': []};
    for (var i = 0; i < 9; i++) {
      final timer = Stopwatch()..start();
      fit.loadFromStore();
      times['load']!.add(timer.elapsedMicroseconds);
      timer.reset();
      final saved = await fit.persistNow();
      times['save']!.add(timer.elapsedMicroseconds);
      expect(saved, isTrue);
      timer.reset();
      expect(fit.recordsBySession(), isNotEmpty);
      times['records']!.add(timer.elapsedMicroseconds);
    }
    debugPrint('BENCH ${fit.sessions.length} ${fit.foodLog.length} ${ProcessInfo.currentRss} $times');
  });
  for (final (theme, w, h, ratio, scale) in [
    ('light', 320, 568, 2.0, 2.0),
    ('dark', 390, 844, 3.0, 1.0),
    ('amoled', 740, 360, 1.0, 1.3),
  ]) {
    testWidgets('screens $theme', (tester) async {
      await tester.runAsync(() async { await Figures.load(); });
      tester.view.devicePixelRatio = ratio;
      tester.view.physicalSize = Size(w * ratio, h * ratio);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      fillEverything(seed: 7);
      fit.setThemePref(theme);
      fit.setCalmMotion(true);
      fit.setBlur(false);
      fit.setTextSize('large');
      fit.activeExerciseId = fit.allExercises.first.id;
      fit.activeRoutineId = fit.routines.first.id;
      for (final route in [
        'home', 'exercises', 'exercise-detail', 'progress', 'recovery', 'nutrition', 'health', 'preferences',
        'history', 'routines', 'week-plan', 'make-workout', 'settings', 'train', 'usual', 'my-workout', 'places', 'routine-edit',
        'timeline', 'moments', 'passes', 'about', 'ai-plan', 'make-course', 'course', 'session',
      ]) {
        if (route == 'course') fit.makeCourse();
        fit.resetRoute('home');
        if (route == 'session') {
          fit.startRoutine(fit.routines.first);
        } else {
          fit.route = route;
        }
        final key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(key: key, child: const GymManeApp()));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: '$route $theme');
        final box = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await box.toImage();
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          final path = '$output/$stage-$theme-$route.png';
          File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
          img.dispose();
        });
        await tester.pumpWidget(const SizedBox());
        if (fit.session != null) fit.discardSession();
        await tester.pump(const Duration(seconds: 4));
      }
    });
  }
}
