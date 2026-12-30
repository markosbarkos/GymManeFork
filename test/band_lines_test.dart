import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/muscle_rest_card.dart';
import 'package:gymmane/widgets/vital_sheet.dart';
import 'package:gymmane/widgets/workout_heart.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
    FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
  });

  final bench = kExercises.firstWhere((e) => e.name == 'Barbell Bench Press');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('kg');
    fit.healthShown.addAll([HealthMetric.heartRate, HealthMetric.spo2, HealthMetric.stress]);
  });

  LoggedSession lift(Duration ago, {int? level}) => LoggedSession(
          ago.inDays > 0 ? shiftDays(todayDate(), -ago.inDays).add(const Duration(hours: 12)) : DateTime.now().subtract(ago),
          1800, [
        LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(10, 40), LoggedSet(8, 40)]),
      ], level: level);

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
  }

  for (final (size, text) in [(const Size(390, 844), 'normal'), (const Size(320, 568), 'large')]) {
    testWidgets('a workout shows what the band measured, and says when it measured none (${size.width.round()})',
        (tester) async {
      fit.textSize = text;
      final s = lift(const Duration(hours: 3))
        ..hrAvg = 124
        ..hrMax = 158
        ..kcal = 241
        ..band = BandHeart.all;
      s.exercises.single
        ..heart = 131
        ..peak = 149
        ..oxygen = 97;
      fit.sessions.add(s);
      fit.openWorkout(s);
      await show(tester, size);
      expect(find.text('Not measured', skipOffstage: false), findsOneWidget);
      expect(find.text('241', skipOffstage: false), findsOneWidget);
      await Scrollable.ensureVisible(tester.element(find.byType(BandLine, skipOffstage: false)), alignment: 0.5);
      await settle(tester);
      expect(find.text('131 bpm · top 149'), findsOneWidget);
      expect(find.text('97 %'), findsOneWidget);
      s.oxygen = 96;
      fit.notifyListeners();
      await settle(tester);
      expect(find.text('Not measured', skipOffstage: false), findsNothing);
      expect(find.text('96', skipOffstage: false), findsOneWidget);
      fit.resetRoute('home');
    });

    testWidgets('stress tells what lowers it, only when days show it (${size.width.round()})', (tester) async {
      fit.textSize = text;
      final today = todayDate();
      fit.healthByDay[HealthMetric.stress] = {
        for (var i = 0; i <= 30; i++) HealthMetrics.dayKey(shiftDays(today, -i)): [i.isEven ? 28.0 + i % 3 : 40.0 + i % 3, 8, 80],
      };
      await show(tester, size);
      showVitalSheet(tester.element(find.byType(Scaffold).first), HealthMetric.stress);
      await settle(tester);
      expect(find.text('What lowers your stress', skipOffstage: false), findsNothing);
      Navigator.of(tester.element(find.text('Stress').last)).pop();
      await settle(tester);
      for (var i = 2; i <= 30; i += 2) {
        fit.sessions.add(lift(Duration(days: i)));
      }
      showVitalSheet(tester.element(find.byType(Scaffold).first), HealthMetric.stress);
      await settle(tester);
      expect(find.text('What lowers your stress', skipOffstage: false), findsOneWidget);
      expect(find.text('Workout', skipOffstage: false), findsOneWidget);
      expect(find.textContaining(RegExp('^\u2212[0-9]+ %\$'), skipOffstage: false), findsOneWidget);
      fit.resetRoute('home');
    });

    testWidgets('a muscle tells every reason, and what is unknown (${size.width.round()})', (tester) async {
      fit.textSize = text;
      fit.profile
        ..age = 45
        ..heightCm = 175;
      fit.addBodyweight(84);
      fit.sessions.add(lift(const Duration(hours: 3), level: 1)..hrAvg = 150);
      await show(tester, size);
      showMuscleRest(tester.element(find.byType(Scaffold).first),
          fit.restRows().firstWhere((r) => r.rest != null && r.muscles.contains('chest')));
      await settle(tester);
      for (final line in ['Basic rest', 'Medium workout', 'Heart rate 150', 'Age 45', 'BMI 27.4']) {
        expect(find.textContaining(line, skipOffstage: false), findsWidgets, reason: line);
      }
      expect(find.textContaining('No data', skipOffstage: false), findsOneWidget);
      fit.resetRoute('home');
    });
  }
}
