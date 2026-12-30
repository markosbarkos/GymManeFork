import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/recovery.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/state/fit_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DateTime ago(int days, [int hour = 0]) => shiftDays(todayDate(), -days).add(Duration(hours: hour));

  List<(DateTime, double)> levels(int n, double Function(int i) of) => [for (var i = 1; i <= n; i++) (ago(i), of(i))];

  List<StressFact> facts(List<(DateTime, double)> days, bool? Function(int day) had) => stressFacts(
      days, (help, day) => help == StressHelp.sauna ? had(daysBetween(day, todayDate())) : null);

  group('what lowers stress', () {
    test('compares the days with it to the other days', () {
      final all = levels(20, (i) => i.isEven ? 24 + i % 3 : 32 + i % 3);
      expect(facts(all, (i) => i.isEven).single, (help: StressHelp.sauna, percent: 24, days: 10));
    });

    test('needs five days of both', () {
      final all = levels(20, (i) => i <= 4 ? 20 : 40);
      expect(facts(all, (i) => i <= 4), isEmpty);
      expect(facts(levels(20, (i) => i <= 5 ? 20 : 40), (i) => i <= 5).single.percent, 50);
      expect(facts(levels(9, (i) => i <= 5 ? 20 : 40), (i) => i <= 5), isEmpty);
    });

    test('days that say nothing are left out', () {
      final all = levels(30, (i) => i <= 5 ? 20 : (i <= 10 ? 40 : 90));
      expect(facts(all, (i) => i <= 5 ? true : (i <= 10 ? false : null)).single.percent, 50);
    });

    test('a difference that can be just luck is not shown, nor is more stress', () {
      final jumpy = levels(20, (i) => i.isEven ? (i % 4 == 0 ? 10 : 58) : (i % 3 == 0 ? 12 : 60));
      expect(facts(jumpy, (i) => i.isEven), isEmpty);
      expect(facts(levels(20, (i) => i.isEven ? 50 : 30), (i) => i.isEven), isEmpty);
      expect(facts(levels(20, (_) => 30), (i) => i.isEven), isEmpty);
    });

    test('the biggest help comes first', () {
      final all = levels(24, (i) => 40.0 - (i.isEven ? 4 : 0) - (i % 3 == 0 ? 12 : 0));
      final got = stressFacts(all, (help, day) {
        final i = daysBetween(day, todayDate());
        return switch (help) {
          StressHelp.workout => i.isEven,
          StressHelp.breathing => i % 3 == 0,
          _ => null,
        };
      });
      expect(got.map((f) => f.help), [StressHelp.breathing, StressHelp.workout]);
    });
  });

  group('in the app', () {
    setUp(fit.resetAllData);

    test('uses the workouts, the breathing, the sauna and the sleep of each day', () {
      fit.healthByDay[HealthMetric.stress] = {
        for (var i = 1; i <= 30; i++)
          HealthMetrics.dayKey(ago(i)): [40.0 - (i.isEven ? 10 : 0) - (i % 5 == 0 ? 8 : 0) + i % 2, 5, 90],
      };
      expect(fit.stressHelps, isEmpty);
      for (var i = 2; i <= 30; i += 2) {
        fit.sessions.add(LoggedSession(ago(i, 18), 1800, [
          LoggedExercise('I4hDWkc', 'Push-up', 'chest', [LoggedSet(10, 0)]),
        ]));
      }
      expect(fit.stressHelps.single.help, StressHelp.workout);
      expect(fit.stressHelps.single.days, 15);
      for (var i = 5; i <= 30; i += 5) {
        fit.recovery.add(RecoveryEntry(id: 's$i', kind: 'contrast', date: ago(i, 20), sec: 600));
      }
      expect(fit.stressHelps.map((f) => f.help), [StressHelp.workout, StressHelp.sauna, StressHelp.cold]);
    });

    test('the stress of today counts in Ready to train, else the one of yesterday', () {
      expect(fit.stressLately, isNull);
      fit.healthByDay[HealthMetric.stress] = {HealthMetrics.dayKey(ago(1)): [44, 5, 90]};
      expect(fit.stressLately, 44);
      fit.healthByDay[HealthMetric.stress]![HealthMetrics.dayKey(ago(0))] = [21, 5, 60];
      expect(fit.stressLately, 21);
      fit.healthByDay[HealthMetric.stress] = {HealthMetrics.dayKey(ago(2)): [44, 5, 90]};
      expect(fit.stressLately, isNull);
    });
  });
}
