import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/models/measure.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/progress_shot.dart';
import 'package:gymmane/models/recovery.dart';
import 'package:gymmane/models/route_track.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/food_library.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/state/fit_state.dart';

void loadFoods() {
  FoodLibrary.parse(File('assets/data/foods.tsv').readAsStringSync());
  FoodLibrary.parseDishes(File('assets/data/dishes.tsv').readAsStringSync());
}

Future<void> loadFonts() async {
  Future<void> load(String family, Iterable<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  final nunito = Directory('assets/fonts').listSync().map((f) => f.path);
  await load('Nunito', nunito.where((f) => f.contains('Nunito-') && f.endsWith('.ttf')));
  final packages = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync())['packages'] as List;
  final icons = packages.cast<Map>().firstWhere((p) => p['name'] == 'phosphoricons_flutter')['rootUri'] as String;
  final fonts = Directory.fromUri(Uri.parse('$icons/lib/fonts/')).path;
  for (final (family, file) in const [
    ('PhosphorRegular', 'Phosphor'),
    ('PhosphorThin', 'Phosphor-Thin'),
    ('PhosphorLight', 'Phosphor-Light'),
    ('PhosphorBold', 'Phosphor-Bold'),
    ('PhosphorFill', 'Phosphor-Fill'),
    ('PhosphorDuotone', 'Phosphor-Duotone'),
  ]) {
    await load('packages/phosphoricons_flutter/$family', ['$fonts$file.ttf']);
  }
}

DateTime ago(int days, [int hour = 0, int minute = 0]) {
  final n = todayDate();
  return DateTime(n.year, n.month, n.day - days, hour, minute);
}

LoggedExercise did(Exercise e, math.Random r, {int sets = 3}) {
  final mode = fit.modeOf(e.id);
  LoggedSet one(int i) => switch (mode) {
        'time' => LoggedSet(0, 0, sec: 20 + r.nextInt(60)),
        'cardio' => LoggedSet(0, 0, sec: 600 + r.nextInt(2400), km: 1 + r.nextDouble() * 9),
        _ => LoggedSet(5 + r.nextInt(12), fit.isRepsOnly(e.id) ? 0 : 20.0 + r.nextInt(40) * 2.5,
            sec: r.nextInt(3) == 0 ? 40 : null,
            kind: r.nextInt(8) == 0 ? SetKind.values[r.nextInt(SetKind.values.length)] : SetKind.normal,
            note: r.nextInt(12) == 0 ? 'Grip slipped a little on the last one' : ''),
      };
  return LoggedExercise(e.id, e.name, e.primary, [for (var i = 0; i < (mode == 'cardio' ? 1 : sets); i++) one(i)]);
}

void fillEverything({int seed = 1, bool course = true, int workouts = 90}) {
  final r = math.Random(seed);
  fit.resetAllData();
  fit.updateProfile(name: 'Alexandra Montgomery', birthday: DateTime(1995, 4, 12));
  fit.completeOnboarding();
  final all = kExercises;
  for (var i = workouts; i > 0; i--) {
    final when = ago(i * 2 - r.nextInt(2), 7 + r.nextInt(13), r.nextInt(60));
    final s = LoggedSession(when, 1200 + r.nextInt(4200), [
      for (var k = 0; k < 2 + r.nextInt(5); k++) did(r.nextInt(3) == 0 ? all[r.nextInt(all.length)] : all[(i * 7 + k * 31) % 60], r),
    ],
        name: r.nextInt(4) == 0 ? 'Upper body with a rather long name $i' : null,
        hrAvg: r.nextBool() ? 118 + r.nextInt(30) : null,
        hrMax: r.nextBool() ? 155 + r.nextInt(30) : null,
        kcal: r.nextBool() ? 180 + r.nextInt(500) : null,
        stars: r.nextInt(3) == 0 ? 4 : null,
        sleep: r.nextInt(3) == 0 ? 3 : null,
        energy: r.nextInt(3) == 0 ? 4 : null,
        level: r.nextInt(3),
        deload: r.nextInt(15) == 0,
        route: r.nextInt(12) == 0
            ? RouteTrack([for (var p = 0; p < 40; p++) RoutePoint(42.98 + p * 0.0004, -81.24 + math.sin(p / 6) * 0.002)])
            : null);
    fit.sessions.add(s);
  }
  final now = DateTime.now();
  if (now.hour > 1) {
    fit.sessions.add(LoggedSession(now.subtract(const Duration(minutes: 20)), 2400, [did(all[0], r), did(all[5], r)]));
  }
  final names = ['Push day', 'Pull', 'Legs and a name that goes on and on for a while', 'Core'];
  for (final (n, name) in names.indexed) {
    final id = fit.createRoutine(name);
    for (var k = 0; k < 6; k++) {
      fit.toggleRoutineExercise(id, all[(n * 40 + k * 7) % all.length].id);
    }
    final ids = fit.routines.firstWhere((x) => x.id == id).exerciseIds;
    if (n.isEven) fit.toggleChain(id, ids.first);
    fit.setPlannedSets(id, ids[1], const [
      PlannedSet(reps: 10, weightKg: 20, kind: SetKind.warmup),
      PlannedSet(reps: 8, repsMax: 12, weightKg: 60),
      PlannedSet(reps: 8, weightKg: 62.5),
    ]);
    if (n < 3) fit.togglePlanDay(1 + n * 2, id);
  }
  fit.addCustomExercise(name: 'My own cable thing', primary: 'back', equipment: 'Cable');
  for (var i = 80; i >= 0; i--) {
    fit.bodyweight.add(BodyweightEntry(ago(i, 8), 79 + math.sin(i / 9) * 1.4 + i * 0.02));
  }
  for (var i = 60; i >= 0; i--) {
    final key = HealthMetrics.dayKey(ago(i));
    fit.stepsByDay[key] = 3000 + r.nextInt(11000);
    void put(HealthMetric m, double lo, double hi) =>
        (fit.healthByDay[m] ??= {})[key] = [lo + (hi - lo) / 2, lo, hi];
    put(HealthMetric.heartRate, 48 + r.nextInt(8).toDouble(), 140 + r.nextInt(30).toDouble());
    put(HealthMetric.restingHr, 52 + r.nextInt(6).toDouble(), 52 + r.nextInt(6).toDouble());
    put(HealthMetric.hrv, 40, 70 + r.nextInt(20).toDouble());
    put(HealthMetric.spo2, 93, 99);
    put(HealthMetric.stress, 10, 60 + r.nextInt(30).toDouble());
    put(HealthMetric.respiration, 12, 18);
    put(HealthMetric.activeKcal, 300, 600);
    put(HealthMetric.distance, 4, 9);
    if (i % 9 != 4) {
      final start = ago(i, 0, 20 + r.nextInt(30)), end = ago(i, 6 + r.nextInt(2), r.nextInt(50));
      final stages = [SleepStage.light, SleepStage.deep, SleepStage.light, SleepStage.rem, SleepStage.awake];
      final step = end.difference(start) ~/ 14;
      fit.healthNights[key] = SleepNight(start: start, end: end, parts: [
        for (var p = 0; p < 14; p++)
          (start: start.add(step * p), end: p == 13 ? end : start.add(step * (p + 1)), stage: stages[(p + i) % 5]),
      ]);
    }
  }
  fit.healthShown.addAll(HealthMetric.listed);
  for (final (m, lo, hi) in [
    (HealthMetric.heartRate, 50.0, 140.0),
    (HealthMetric.stress, 10.0, 85.0),
    (HealthMetric.spo2, 92.0, 99.0),
    (HealthMetric.hrv, 40.0, 90.0),
  ]) {
    fit.healthReadings[m] = [
      for (var d = 6; d >= 0; d--)
        for (var h = 0; h < 24; h += 1)
          if (d > 0 || h < now.hour) (at: ago(d, h, 10), value: lo + (hi - lo) * (0.5 + 0.5 * math.sin(h / 3 + d))),
    ];
  }
  fit.measures.addAll([
    BodyMeasure(ago(20, 9), 'bp', 118, low: 76, pulse: 61),
    BodyMeasure(ago(12, 9), 'bodyfat', 17.4),
    BodyMeasure(ago(2, 9), 'bp', 131, low: 86, pulse: 66, note: 'After coffee'),
  ]);
  final eggs = fit.foodById('${kLibraryPrefix}egg')!;
  fit.createFoodForTest('Grandma\'s very long casserole name with extras');
  for (var d = 25; d >= 0; d--) {
    fit.setNutritionDay(ago(d));
    fit.addPortion(eggs, (servings: 2, cooked: false), Meal.breakfast);
    fit.logQuick('Lunch out', const Macros(kcal: 700, protein: 35, carbs: 80, fat: 22));
    for (var w = 0; w < r.nextInt(7); w++) {
      fit.addWater();
    }
  }
  fit.setNutritionDay(todayDate());
  final today = fit.entriesOn(todayDate());
  fit.saveRecipe('Rice bowl', today, steps: const ['Cook the rice', 'Fry the eggs for 3 minutes', 'Mix'], minutes: 25);
  fit.saveBatch(name: 'Chili for the week', items: today);
  fit.createMealPlan(name: 'Training days');
  for (var i = 0; i < 12; i++) {
    fit.addRecovery(
        kind: kRecoveryKinds[i % kRecoveryKinds.length],
        sec: 300 + r.nextInt(900),
        rounds: 1 + r.nextInt(3),
        tempC: i.isEven ? 80 : null,
        date: ago(i * 3, 20));
  }
  fit.shots.addAll([
    for (var i = 0; i < 4; i++)
      ProgressEntry(id: 's$i', date: ago(i * 30), shots: {'front': 'missing_$i.png', if (i.isEven) 'side': 'missing_s$i.png'}),
  ]);
  fit.moments.addAll([for (var i = 0; i < 6; i++) Moment(ago(i * 11, 12), 'moment_$i.jpg', note: i.isEven ? 'Nice day' : '')]);
  fit.gymPasses.add(const GymPass(id: 'p1', name: 'City gym', code: '123456789012', format: PassFormat.qr, member: 'Alexandra M.'));
  if (course) {
    fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [if (d != 3) (from: 17 * 60, to: 19 * 60)]]));
    fit.toggleSpot('home');
  }
  fit.notifyListeners();
}

extension on FitState {
  void createFoodForTest(String name) => saveFood(
        name: name,
        serving: '1 plate',
        grams: 350,
        macros: const Macros(kcal: 520, protein: 28, carbs: 40, fat: 25, sodium: 900),
      );
}
