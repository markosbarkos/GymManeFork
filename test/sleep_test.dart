import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/sleep_night.dart';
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
    fit.onboarded = true;
  });

  final day = DateTime(2026, 12, 10);
  double ms(int hour, int minute, [int add = 0]) =>
      DateTime(2026, 12, 10 + add, hour, minute).millisecondsSinceEpoch.toDouble();

  List<List<double>> night({int add = 0}) {
    final s = ms(23, 0, add - 1), e = ms(7, 0, add);
    return [
      [s, e, s, ms(1, 0, add), 2],
      [s, e, ms(1, 0, add), ms(2, 30, add), 3],
      [s, e, ms(2, 30, add), ms(2, 40, add), 1],
      [s, e, ms(2, 40, add), ms(4, 40, add), 4],
      [s, e, ms(4, 40, add), e, 2],
    ];
  }

  test('a staged night adds up, without the time awake', () {
    final n = SleepNight.fromRows(night(), HealthMetrics.dayKey)['2026-12-10']!;
    expect(n.staged, isTrue);
    expect(n.inBed, 480);
    expect(n.minutesOf(SleepStage.light), 260);
    expect(n.minutesOf(SleepStage.deep), 90);
    expect(n.minutesOf(SleepStage.rem), 120);
    expect(n.awakeMinutes, 10);
    expect(n.asleepMinutes, 470);
    expect(n.awakenings, 1);
    expect(n.efficiency, 98);
    expect(n.shareOf(SleepStage.deep), 19);
  });

  test('the same night from two apps counts once and keeps the one with stages', () {
    final rows = [
      [ms(22, 50, -1), ms(7, 5), ms(22, 50, -1), ms(7, 5), 0.0],
      ...night(),
    ];
    final n = SleepNight.fromRows(rows, HealthMetrics.dayKey)['2026-12-10']!;
    expect(n.staged, isTrue);
    expect(n.totalMinutes, 470);
  });

  test('a nap is kept apart and a short gap joins the night', () {
    final nap = [ms(15, 0), ms(15, 30), ms(15, 0), ms(15, 30), 2.0];
    final late = [ms(7, 30), ms(8, 0), ms(7, 30), ms(8, 0), 2.0];
    final n = SleepNight.fromRows([...night(), nap, late], HealthMetrics.dayKey)['2026-12-10']!;
    expect(n.napMinutes, 30);
    expect(n.naps, [(start: DateTime(2026, 12, 10, 15), end: DateTime(2026, 12, 10, 15, 30))]);
    expect(n.end, DateTime(2026, 12, 10, 8));
    expect(n.asleepMinutes, 500);
    expect(n.awakeMinutes, 40);
    expect(n.totalMinutes, 530);
  });

  test('a night with no stages still has its length', () {
    final n = SleepNight.fromRows([
      [ms(0, 0), ms(6, 0), ms(0, 0), ms(6, 0), 0],
    ], HealthMetrics.dayKey)['2026-12-10']!;
    expect(n.staged, isFalse);
    expect(n.totalMinutes, 360);
  });

  test('nights are saved, loaded and compared with the usual', () {
    for (var i = 0; i < 5; i++) {
      fit.healthNights.addAll(SleepNight.fromRows(night(add: -i), HealthMetrics.dayKey));
    }
    fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(fit.healthNights);
    fit.healthShown.add(HealthMetric.sleep);
    fit.persistNow();
    fit.healthNights.clear();
    fit.loadFromStore();
    expect(fit.healthNights.length, 5);
    expect(fit.nightOn(day)!.minutesOf(SleepStage.rem), 120);
    expect(fit.healthOnDay(HealthMetric.sleep, day), [470]);
    expect(fit.sleepVsUsual(day), 0);
    expect(fit.bedtimes(day), isNull, reason: 'the same bedtime every night says nothing');
  });

  test('a nap keeps its times when it is saved, and older saves without them still open', () {
    final nap = [ms(15, 0), ms(15, 30), ms(15, 0), ms(15, 30), 2.0];
    final n = SleepNight.fromRows([...night(), nap], HealthMetrics.dayKey)['2026-12-10']!;
    final json = n.toJson();
    expect(SleepNight.fromJson(json)!.naps, n.naps);
    expect(SleepNight.fromJson({...json}..remove('p'))!.naps, isEmpty);
    expect(SleepNight.fromJson({...json}..remove('p'))!.totalMinutes, n.totalMinutes);
    expect(SleepNight.fromJson({...json, 'p': [[1], 'x', null]})!.naps, isEmpty);
  });

  test('the stage at any minute of the night', () {
    final n = SleepNight.fromRows(night(), HealthMetrics.dayKey)['2026-12-10']!;
    expect(n.stageAt(DateTime(2026, 12, 9, 23)), SleepStage.light);
    expect(n.stageAt(DateTime(2026, 12, 10, 1)), SleepStage.deep);
    expect(n.stageAt(DateTime(2026, 12, 10, 2, 35)), SleepStage.awake);
    expect(n.stageAt(DateTime(2026, 12, 10, 4)), SleepStage.rem);
    expect(n.stageAt(DateTime(2026, 12, 10, 7)), SleepStage.light);
    expect(n.stageAt(DateTime(2026, 12, 9, 22, 59)), isNull);
    expect(n.stageAt(DateTime(2026, 12, 10, 7, 1)), isNull);
  });

  test('the week’s bedtimes run from the earliest to the latest, past midnight too', () {
    void bed(int ago, int hour, int minute) {
      final wake = DateTime(2026, 12, 10 - ago, 9);
      final start = DateTime(2026, 12, 10 - ago - (hour >= 12 ? 1 : 0), hour, minute);
      fit.healthNights[HealthMetrics.dayKey(wake)] =
          SleepNight(start: start, end: wake, parts: [(start: start, end: wake, stage: SleepStage.light)]);
    }

    bed(0, 4, 1);
    bed(1, 23, 30);
    expect(fit.bedtimes(day), isNull);
    bed(2, 21, 28);
    bed(3, 0, 15);
    expect(fit.bedtimes(day), (from: DateTime(2026, 12, 7, 21, 28), to: DateTime(2026, 12, 10, 4, 1)));
  });

  test('an old resting estimate is dropped, a real reading stays', () {
    fit.loadHealth({
      'on': ['restingHr'],
      'days': {
        'restingHr': {'2026-12-10': [53, 1], '2026-12-11': [57]},
      },
    });
    expect(fit.healthByDay[HealthMetric.restingHr], {'2026-12-11': [57.0]});
  });

  test('HRV and breathing rate stay out of sight until there is data', () {
    fit.loadHealth({
      'on': ['sleep', 'hrv', 'respiration'],
    });
    expect(fit.healthMetrics, [HealthMetric.sleep]);
    expect(fit.healthWaiting(HealthMetric.hrv), isTrue);
    expect(fit.healthJson()['on'], contains('hrv'));
    fit.healthByDay[HealthMetric.hrv] = {'2026-12-10': [48]};
    expect(fit.healthMetrics, [HealthMetric.hrv, HealthMetric.sleep]);
  });

  test('the sleep goal counts the nights the band recorded', () {
    final today = todayDate();
    void sleep(int ago, int minutes) {
      final end = DateTime(today.year, today.month, today.day - ago, 7);
      fit.healthNights[HealthMetrics.dayKey(end)] = SleepNight.fromRows([
        [
          for (final d in [end.subtract(Duration(minutes: minutes)), end, end.subtract(Duration(minutes: minutes)), end])
            d.millisecondsSinceEpoch.toDouble(),
          2,
        ],
      ], HealthMetrics.dayKey).values.single;
    }

    sleep(0, 480);
    sleep(1, 420);
    sleep(3, 500);
    sleep(9, 600);
    expect(fit.sleepGoalWeek, (hit: 2, nights: 3));
    fit.setSleepGoal(420);
    expect(fit.sleepGoalWeek, (hit: 3, nights: 3));
    expect(fit.healthJson()['sleepGoal'], 420);
    fit.setSleepGoal(60);
    expect(fit.sleepGoal, 300);
  });

  test('metrics the band never sends leave the list', () {
    fit.loadHealth({
      'on': ['sleep', 'floors', 'temperature', 'heartRate'],
      'days': {
        'floors': {'2026-12-10': [3]},
        'bloodPressure': {'2026-12-10': [120, 80]},
      },
    });
    expect(fit.healthMetrics, [HealthMetric.heartRate, HealthMetric.sleep]);
    expect(fit.healthByDay.keys, [HealthMetric.bloodPressure]);
  });
}
