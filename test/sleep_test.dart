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
    expect(n.shareIn({SleepStage.deep}), 19);
    expect(n.shareIn({SleepStage.deep, SleepStage.light, SleepStage.rem}), 100);
    expect(n.shareIn({SleepStage.awake}), 2, reason: 'of the whole night, not only the sleep');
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

  group('QA-576 a waking around midnight does not cut the night in two', () {
    List<double> piece(double from, double to, [double stage = 2]) => [from, to, from, to, stage];
    Map<String, int> nights(List<List<double>> rows) => {
          for (final e in SleepNight.fromRows(rows, HealthMetrics.dayKey).entries) e.key: e.value.totalMinutes,
        };

    test('up to 90 minutes awake it is one night, of the day of the last waking', () {
      final first = piece(ms(22, 0, -1), ms(23, 50, -1));
      final n = SleepNight.fromRows([first, piece(ms(0, 15), ms(6, 30))], HealthMetrics.dayKey);
      expect(n.keys, ['2026-12-10']);
      final one = n.values.single;
      expect((one.start, one.end), (DateTime(2026, 12, 9, 22), DateTime(2026, 12, 10, 6, 30)));
      expect((one.totalMinutes, one.awakeMinutes, one.napMinutes), (485, 25, 0));
      expect(nights([first, piece(ms(1, 20), ms(6, 30))]), {'2026-12-10': 420});
      expect(nights([first, piece(ms(1, 21), ms(6, 30))]), {'2026-12-09': 110, '2026-12-10': 309});
      expect(nights([piece(ms(22, 0, -1), ms(0, 10)), piece(ms(0, 35), ms(6, 30))]), {'2026-12-10': 485});
    });

    test('three pieces, over the end of a month, next to the night before and a nap', () {
      final all = [
        piece(ms(23, 0, -11), ms(7, 0, -10)),
        piece(ms(15, 0, -10), ms(15, 40, -10)),
        piece(ms(21, 30, -10), ms(23, 0, -10)),
        piece(ms(23, 40, -10), ms(0, 30, -9)),
        piece(ms(1, 30, -9), ms(6, 0, -9)),
      ];
      expect(nights(all), {'2026-11-30': 520, '2026-12-01': 410});
    });

    test('the piece that was saved in the evening is gone when the night is whole, old nights stay as they are', () {
      Map<String, SleepNight> read(List<List<double>> rows) => SleepNight.fromRows(rows, HealthMetrics.dayKey);
      final evening = piece(ms(22, 0, -1), ms(23, 50, -1)), morning = piece(ms(0, 15), ms(6, 30));
      final old = {
        ...read([piece(ms(22, 0, -41), ms(23, 50, -41))]),
        ...read([piece(ms(0, 15, -40), ms(6, 30, -40))]),
        ...read([evening]),
      };
      expect(old, hasLength(3));
      final merged = HealthState.mergeNights(old, read([evening, morning]), DateTime(2026, 12, 8), quick: true);
      final all = SleepNight.withoutPieces(merged, HealthMetrics.dayKey);
      expect({for (final e in all.entries) e.key: e.value.totalMinutes},
          {'2026-10-30': 110, '2026-10-31': 375, '2026-12-10': 485});
      fit.healthShown.add(HealthMetric.sleep);
      fit.healthNights.addAll({for (final e in old.entries) e.key: e.value});
      fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(old);
      fit
        ..persistNow()
        ..loadFromStore();
      expect({for (final e in fit.healthNights.entries) e.key: e.value.totalMinutes},
          {'2026-10-30': 110, '2026-10-31': 375, '2026-12-09': 110}, reason: 'opening the app changes nothing');
    });
  });

  test('a night with no stages still has its length', () {
    final n = SleepNight.fromRows([
      [ms(0, 0), ms(6, 0), ms(0, 0), ms(6, 0), 0],
    ], HealthMetrics.dayKey)['2026-12-10']!;
    expect(n.staged, isFalse);
    expect(n.totalMinutes, 360);
  });

  test('nights are saved and loaded', () {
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

  test('the sleep goal is kept, and stays within what makes sense', () {
    fit.setSleepGoal(420);
    expect(fit.healthJson()['sleepGoal'], 420);
    fit.setSleepGoal(60);
    expect(fit.sleepGoal, 300);
    fit.setSleepGoal(900);
    expect(fit.sleepGoal, 660);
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
