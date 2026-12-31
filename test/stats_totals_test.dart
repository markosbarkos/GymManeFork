import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/trend_math.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.setUnits('kg');
  });

  group('counting days', () {
    test('a shifted day is always midnight on the day you asked for', () {
      for (final d in [
        DateTime(2026, 10, 25, 13, 40),
        DateTime(2026, 3, 29, 2, 30),
        DateTime(2026, 12, 31, 23, 59),
        DateTime(2026, 2, 28),
      ]) {
        for (final n in [-370, -30, -1, 0, 1, 30, 370]) {
          final moved = shiftDays(d, n);
          expect(moved.hour, 0);
          expect(moved.minute, 0);
          expect(daysBetween(d, moved), n, reason: '$d movido $n');
        }
      }
    });

    test('shifting lands on the calendar day, clock change or not', () {
      expect(shiftDays(DateTime(2026, 10, 24), 1), DateTime(2026, 10, 25));
      expect(shiftDays(DateTime(2026, 10, 26), -1), DateTime(2026, 10, 25));
      expect(shiftDays(DateTime(2026, 3, 28), 1), DateTime(2026, 3, 29));
      expect(shiftDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 1));
      expect(shiftDays(DateTime(2028, 2, 28), 1), DateTime(2028, 2, 29));
    });
  });

  group('what the share card says about the last 7 days', () {
    void train(int daysAgo) => fit.sessions.add(LoggedSession(
          shiftDays(DateTime.now(), -daysAgo).add(const Duration(hours: 12)),
          1800,
          [
            LoggedExercise('EIeI8Vf', 'Bench', 'chest', [LoggedSet(8, 60), LoggedSet(8, 60), LoggedSet(8, 20, kind: SetKind.warmup)]),
            LoggedExercise('outdoor-run', 'Run', 'quads', [LoggedSet(1, 0, sec: 600)]),
          ],
        ));

    test('counts the same days as the body beside it, not since Monday', () {
      for (final ago in [0, 3, 6, 7, 20]) {
        train(ago);
      }
      expect(fit.trainedOver(7), (workouts: 3, sets: 6));
      expect(fit.muscleSetsOver(7)['chest'], 6);
      expect(fit.trainedOver(30), (workouts: 5, sets: 10));
      expect(fit.trainedOver(1), (workouts: 1, sets: 2));
    });
  });

  group('averages leave the unfinished day out', () {
    test('unless it is the only one', () {
      final today = todayDate(), before = shiftDays(today, -1), first = shiftDays(today, -5);
      expect(endedDays([first, before, today]), [first, before]);
      expect(endedDays([today]), [today]);
      expect(endedDays([]), isEmpty);
    });

    test('in the report too', () {
      fit.nutritionBeta = true;
      final today = todayDate();
      void eat(int daysAgo, double kcal, int water) {
        fit.setNutritionDay(shiftDays(today, -daysAgo));
        fit.logFood(fit.saveFood(name: 'Food $daysAgo', serving: '1', macros: Macros(kcal: kcal, protein: 10)), servings: 1, meal: Meal.lunch);
        fit.addWater(water);
      }

      eat(0, 100, 250);
      final from = shiftDays(today, -29);
      expect(fit.rangeReport(from, today).food!.kcal, closeTo(100, 0.01));
      eat(1, 2000, 2000);
      eat(2, 2400, 3000);
      final food = fit.rangeReport(from, today).food!;
      expect(food.days, 3);
      expect(food.kcal, closeTo(2200, 0.01));
      expect(food.waterMl, 2500);
      fit.setNutritionDay(today);
    });
  });

  group('warm-ups never inflate anything', () {
    LoggedSession session(int daysAgo, List<LoggedSet> sets) => LoggedSession(
          shiftDays(DateTime.now(), -daysAgo).add(const Duration(hours: 12)),
          1800,
          [LoggedExercise('EIeI8Vf', 'Bench', 'chest', sets)],
        );

    test('a heavy warm-up does not become a record', () {
      fit.sessions.add(session(1, [
        LoggedSet(12, 90, kind: SetKind.warmup),
        LoggedSet(5, 80),
      ]));

      final pr = fit.personalRecords.single;
      expect(pr.best, 80, reason: 'el récord sale de las series efectivas');
      expect(pr.oneRm, closeTo(93.3, 0.1));
    });

    test('warm-up sets stay out of the muscle map', () {
      fit.sessions.add(session(1, [
        LoggedSet(10, 20, kind: SetKind.warmup),
        LoggedSet(10, 20, kind: SetKind.warmup),
        LoggedSet(8, 80),
      ]));

      expect(fit.muscleSetsOver(7)['chest'], 1);
      expect(
          fit.muscleSetsBetween(shiftDays(DateTime.now(), -7), DateTime.now())['chest'], 1);
    });

    test('a session of nothing but warm-up leaves no records behind', () {
      fit.sessions.add(session(2, [LoggedSet(10, 40, kind: SetKind.warmup)]));

      expect(fit.personalRecords, isEmpty);
      expect(fit.totalSets, 0);
      expect(fit.muscleSetsOver(7), isEmpty);
    });

    test('warm-up 40 kg x 8 does not overwrite est_1rm_kg or working tonnage', () {
      final warmup = LoggedSet(8, 40, kind: SetKind.warmup);
      final work = LoggedSet(5, 30);
      expect(warmup.oneRm, 0);
      expect(warmup.volume, 0);
      expect(fit.liftScore('EIeI8Vf', warmup), 0);

      fit.sessions
        ..add(session(2, [warmup]))
        ..add(session(1, [warmup, work]));

      final pr = fit.personalRecords.single;
      expect(pr.oneRm, closeTo(35.0, 0.1));
      expect(fit.oneRmSeries('EIeI8Vf'), [35.0]);
      expect(fit.bestRepsSeries('EIeI8Vf'), [5]);
      expect(fit.totalVolumeKg, 150);
    });
  });

  group('the numbers add up', () {
    test('QA-069h the best of a helping machine in the recap is the least help', () {
      const dips = 'kiJ4Z2K';
      final month = DateTime(todayDate().year, todayDate().month - 1);
      for (final (i, kg) in [30.0, 20.0, 45.0].indexed) {
        fit.sessions.add(LoggedSession(month.add(Duration(days: i + 1, hours: 12)), 600,
            [LoggedExercise(dips, 'Assisted dip', 'chest', [LoggedSet(8, kg), LoggedSet(8, kg + 5)])]));
      }
      final recap = fit.recapFor(month);
      expect((recap.lift!.id, recap.lift!.bestKg), (dips, 20.0));
      expect([for (final r in recap.records) r.best], [20.0]);
    });

    test('the all-time totals match what was logged', () {
      fit.sessions
        ..add(LoggedSession(DateTime.now(), 3600, [
          LoggedExercise('a', 'A', 'chest', [LoggedSet(10, 50), LoggedSet(10, 50)]),
        ]))
        ..add(LoggedSession(shiftDays(DateTime.now(), -2), 1800, [
          LoggedExercise('b', 'B', 'back', [LoggedSet(5, 100)]),
        ]));

      expect(fit.totalSessions, 2);
      expect(fit.totalSets, 3);
      expect(fit.totalVolumeKg, 1500);
      expect(fit.totalTime, const Duration(minutes: 90));
      expect(fit.averageSession, const Duration(minutes: 45));
    });

    test('the weekly goal never reads over 100%', () {
      fit.profile.weeklyGoal = 1;
      for (int i = 0; i < 6; i++) {
        fit.sessions.add(LoggedSession(DateTime.now(), 600, const []));
      }
      expect(fit.goalPct, 100);
    });

    test('the heatmap lights the days that were trained and nothing else', () {
      fit.sessions.add(LoggedSession(DateTime.now().copyWith(hour: 12), 1800, [
        LoggedExercise('a', 'A', 'chest', [LoggedSet(10, 50)]),
      ]));

      final levels = fit.heatmapLevels;
      expect(levels.length, kHeatmapDays);
      expect(levels.last, greaterThan(0), reason: 'hoy está entrenado');
      expect(levels.where((l) => l > 0).length, 1);
      expect(fit.heatmapDate(levels.length - 1), shiftDays(DateTime.now(), 0));
    });
  });

  group('lecturas de la semana', () {
    String idFor(String muscle) =>
        fit.allExercises.firstWhere((e) => e.primary == muscle && fit.modeOf(e.id).isEmpty && !fit.isAssisted(e.id)).id;

    void log(int daysAgo, String muscle, double kg, {int sets = 3}) {
      final now = DateTime.now();
      final at = DateTime(now.year, now.month, now.day - daysAgo, 12);
      fit.sessions.add(LoggedSession(at, 600, [
        LoggedExercise(idFor(muscle), muscle, muscle, [for (var i = 0; i < sets; i++) LoggedSet(5, kg)]),
      ]));
      fit.sessions.sort((a, b) => a.date.compareTo(b.date));
    }

    test('sin historial no dice nada', () {
      expect(fit.weekInsights, isEmpty);
    });

    test('avisa del músculo olvidado y de quien se ha hecho más fuerte', () {
      log(40, 'quads', 100);
      log(30, 'quads', 100);
      log(50, 'chest', 60);
      log(3, 'chest', 70);
      final notes = fit.weekInsights;
      expect(notes.map((n) => n.kind), containsAll(['muscle', 'up']));
      expect(notes.firstWhere((n) => n.kind == 'up').exerciseId, idFor('chest'));
    });

    test('nota el desequilibrio entre empujar y tirar', () {
      for (var d = 1; d <= 20; d += 4) {
        log(d, 'chest', 60, sets: 5);
      }
      log(2, 'back', 60, sets: 3);
      expect(fit.weekInsights.map((n) => n.kind), contains('balance'));
    });

    test('nunca da más de tres', () {
      for (var d = 1; d <= 20; d += 4) {
        log(d, 'chest', 60, sets: 6);
      }
      log(40, 'quads', 100);
      log(30, 'quads', 100);
      log(50, 'chest', 40);
      expect(fit.weekInsights.length, lessThanOrEqualTo(3));
    });
  });

  group('#369 par de mancuernas', () {
    test('el volumen cuenta las dos, también en lo ya hecho, y se puede quitar', () {
      final fly = fit.matchExerciseByName('Dumbbell Fly')!.id;
      fit.sessions.add(LoggedSession(DateTime.now().copyWith(hour: 12), 1800,
          [LoggedExercise(fly, 'Fly', 'chest', [LoggedSet(10, 24), LoggedSet(5, 30, kind: SetKind.warmup)])]));
      expect(fit.canPair(fly), isTrue);
      expect(fit.totalVolumeKg, 240);
      fit.togglePaired(fly);
      expect(fit.totalVolumeKg, 480);
      expect(fit.volumeThisWeekKg, 480);
      expect(fit.personalRecords.single.best, 24, reason: 'el récord sigue siendo el de una mancuerna');
      fit.togglePaired(fly);
      expect(fit.totalVolumeKg, 240);
    });

    test('solo se ofrece en mancuernas con peso', () {
      expect(fit.canPair(fit.matchExerciseByName('Bench Press')!.id), isFalse);
      expect(fit.canPair('plank-hold'), isFalse);
    });
  });

  group('#433 tendencia', () {
    final day0 = DateTime(2026, 1, 1);
    List<({DateTime date, double value})> line(List<double> ys, {int every = 7}) => [
          for (final (i, y) in ys.indexed) (date: day0.add(Duration(days: i * every)), value: y),
        ];

    test('la recta sale de los puntos y mide lo que sube por día', () {
      final pts = line([100, 101, 102, 103, 104]);
      final f = fitTrend(pts)!;
      expect(f.slopePerDay, closeTo(1 / 7, 1e-9));
      expect(f.at(day0), closeTo(100, 1e-9));
      expect(trendIsFlat(f, pts), isFalse);
    });

    test('un valor que apenas cambia cuenta como estable y uno solo no da recta', () {
      final pts = line([100, 100.5, 99.8, 100.2]);
      expect(trendIsFlat(fitTrend(pts)!, pts), isTrue);
      expect(fitTrend(line([100])), isNull);
    });

    test('un año de días se lee como una media por semana', () {
      final monday = DateTime(2026, 11, 2);
      final days = [for (var i = 0; i < 10; i++) (date: shiftDays(monday, i), value: (i + 1) * 100.0)];
      expect(weekAverages(days, fit.weekStartOf), [
        (date: monday, value: 400.0),
        (date: DateTime(2026, 11, 9), value: 900.0),
      ]);
      expect(weekAverages(const [], fit.weekStartOf), isEmpty);
    });

    test('el rango deja solo los días de dentro', () {
      final now = DateTime(2026, 3, 1, 18);
      final pts = [
        (date: DateTime(2026, 1, 1), value: 1.0),
        (date: DateTime(2026, 2, 1), value: 2.0),
        (date: DateTime(2026, 2, 28), value: 3.0),
      ];
      expect(pointsSince(pts, 30, now).length, 2);
      expect(pointsSince(pts, 0, now).length, 3);
    });

    test('cada ejercicio da las métricas que tienen sentido y sus valores', () {
      final bench = fit.matchExerciseByName('Bench Press')!.id;
      fit.sessions
        ..add(LoggedSession(DateTime.now().subtract(const Duration(days: 8)), 1800,
            [LoggedExercise(bench, 'Bench Press', 'chest', [LoggedSet(10, 60), LoggedSet(8, 70)])]))
        ..add(LoggedSession(DateTime.now().subtract(const Duration(days: 1)), 1800, [
            LoggedExercise(bench, 'Bench Press', 'chest',
                [LoggedSet(5, 40, kind: SetKind.warmup), LoggedSet(6, 80), LoggedSet(6, 80), LoggedSet(5, 80)])
          ]));
      expect(fit.trendKindsFor(bench), [TrendKind.oneRm, TrendKind.top, TrendKind.reps, TrendKind.volume, TrendKind.sets]);
      expect(fit.exerciseSeries(bench, TrendKind.top).map((p) => p.value), [70, 80]);
      expect(fit.exerciseSeries(bench, TrendKind.sets).map((p) => p.value), [2, 3], reason: 'sin calentamiento');
      expect(fit.exerciseSeries(bench, TrendKind.volume).last.value, 80 * 17);
      expect(fit.exerciseSeries(bench, TrendKind.reps).map((p) => p.value), [10, 6]);
    });
  });
}
