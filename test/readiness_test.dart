import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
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

  LoggedSession bench(int daysAgo, double kg) {
    final s = LoggedSession(
      shiftDays(DateTime.now(), -daysAgo).add(const Duration(hours: 18)),
      3600,
      [LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(5, kg)])],
    );
    fit.sessions.add(s);
    fit.sessions.sort((a, b) => a.date.compareTo(b.date));
    return s;
  }

  test('sueño y energía se guardan con el entreno y vuelven al cargar', () {
    final s = bench(1, 100);
    fit.rateSession(s, sleep: true, value: 2);
    fit.rateSession(s, sleep: false, value: 9);
    expect(s.sleep, 2);
    expect(s.energy, 5, reason: 'la escala acaba en 5');
    final back = LoggedSession.fromJson(s.toJson());
    expect(back.sleep, 2);
    expect(back.energy, 5);
    fit.rateSession(s, sleep: true, value: null);
    expect(LoggedSession.fromJson(s.toJson()).sleep, isNull);
  });

  test('sueño y energía puestos después de guardar el entreno no se pierden al recargar', () {
    final s = bench(1, 100);
    fit.persistNow();
    fit.rateSession(s, sleep: true, value: 4);
    fit.rateSession(s, sleep: false, value: 2);
    fit.persistNow();
    fit.loadFromStore();
    final back = fit.sessions.single;
    expect(back.sleep, 4);
    expect(back.energy, 2);
  });

  void sleep(int daysAgo, int minutes) {
    final day = shiftDays(DateTime.now(), -daysAgo);
    final end = DateTime(day.year, day.month, day.day, 7);
    final start = end.subtract(Duration(minutes: minutes));
    fit.healthNights[HealthMetrics.dayKey(end)] =
        SleepNight(start: start, end: end, parts: [(start: start, end: end, stage: SleepStage.light)]);
  }

  test('sin noches cortas y largas suficientes no se inventa nada', () {
    bench(3, 100);
    bench(1, 100);
    sleep(1, 300);
    expect(fit.readinessEffect, isNull);
  });

  test('QA-169h with an own start of the day a workout after midnight belongs to the night before it', () {
    dayCutoffHour = 4;
    addTearDown(() => dayCutoffHour = 0);
    void late(int daysAgo, double kg) => fit.sessions.add(LoggedSession(
        atClock(shiftDays(todayDate(), -daysAgo), 1, 30), 3600,
        [LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(5, kg)])]));
    late(20, 100);
    for (var i = 0; i < 6; i++) {
      late(18 - i * 2, i.isEven ? 100 : 90);
      sleep(18 - i * 2, i.isEven ? 480 : 360);
      sleep(17 - i * 2, i.isEven ? 360 : 480);
    }
    expect((fit.readinessEffect!.pct, fit.readinessEffect!.short), (-10, 3));
  });

  test('dormir poco se ve en las marcas, con las noches de la banda', () {
    bench(20, 100);
    for (var i = 0; i < 6; i++) {
      final good = i.isEven;
      bench(18 - i * 2, good ? 100 : 90);
      sleep(18 - i * 2, good ? 480 : 360);
    }
    final effect = fit.readinessEffect!;
    expect(effect.pct, -10);
    expect(effect.short, 3);
    expect(effect.long, 3);
  });

  for (final cutoff in [0, 4]) {
    test('QA-172 a workout after midnight is compared with the night before it (day start $cutoff)', () {
      if (cutoff > 0) fit.setDayCutoff(cutoff);
      void night(DateTime wake, int minutes) {
        final start = wake.subtract(Duration(minutes: minutes));
        fit.healthNights[HealthMetrics.dayKey(wake)] =
            SleepNight(start: start, end: wake, parts: [(start: start, end: wake, stage: SleepStage.light)]);
      }

      void lift(DateTime end, double kg) => fit.sessions.add(LoggedSession(end, 1800,
          [LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(5, kg)])]));
      final day = shiftDays(todayDate(), -40);
      lift(day.add(const Duration(hours: 18)), 100);
      for (var i = 0; i < 6; i++) {
        final good = i.isEven;
        final d = shiftDays(day, 4 + i * 4), next = shiftDays(d, 1);
        night(d.add(const Duration(hours: 7)), good ? 480 : 360);
        lift(next.add(const Duration(hours: 1)), good ? 100 : 90);
        night(next.add(const Duration(hours: 8)), good ? 360 : 480);
      }
      expect(fit.readinessEffect?.pct, -10);
    });
  }
}
