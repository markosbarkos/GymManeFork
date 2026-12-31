import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/heart_rate.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/vital_scale.dart';
import 'package:gymmane/services/xiaomi_cloud.dart';
import 'package:gymmane/services/xiaomi_entry.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/band_sheet.dart';
import 'package:gymmane/widgets/health_cards.dart';
import 'package:gymmane/widgets/vital_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _WorkoutWriter extends FitState {
  final writes = <String>[];
  bool accept = false;
  Completer<bool>? delayed;

  @override
  Future<bool> writeHealthWorkout(LoggedSession s) async {
    writes.add(HealthState.healthWorkoutId(s));
    return delayed?.future ?? Future.value(accept);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
  });

  test('QA-055 a rejected workout retries on this phone after restart, once', () async {
    final writer = _WorkoutWriter()..hcWrite = true;
    final s = LoggedSession(DateTime(2026, 12, 22, 14), 300, []);
    writer.sessions.add(s);
    writer.healthSave(s);
    await Future<void>.delayed(Duration.zero);
    expect(writer.writes, [HealthState.healthWorkoutId(s)]);
    await writer.persistNow();
    expect(writer.exportJson(), isNot(contains('pendingWorkouts')));
    final reopened = _WorkoutWriter()..loadFromStore();
    reopened.accept = true;
    await Future.wait([reopened.syncHealthExtras(), reopened.syncHealthExtras()]);
    await reopened.syncHealthExtras();
    expect(reopened.writes, writer.writes);
    final later = _WorkoutWriter()..loadFromStore();
    await later.syncHealthExtras();
    expect(later.writes, isEmpty);
  });

  test('QA-055 deletion, opt out and a late response cannot restart sharing', () async {
    final writer = _WorkoutWriter()..hcWrite = true;
    final s = LoggedSession(DateTime(2026, 12, 23, 14), 300, []);
    writer.sessions.add(s);
    writer.healthSave(s);
    await Future<void>.delayed(Duration.zero);
    writer.sessions.clear();
    await writer.syncHealthExtras();
    expect(writer.writes, hasLength(1));
    writer.sessions.add(s);
    writer.delayed = Completer<bool>();
    writer.healthSave(s);
    await writer.setHcWrite(false);
    writer.delayed!.complete(false);
    await Future<void>.delayed(Duration.zero);
    writer.hcWrite = true;
    await writer.syncHealthExtras();
    expect(writer.writes, hasLength(2));
    await writer.persistNow();
  });

  double at(int daysAgo, int hour) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day - daysAgo, hour).millisecondsSinceEpoch.toDouble();
  }

  String key(int daysAgo) {
    final n = DateTime.now();
    return HealthMetrics.dayKey(DateTime(n.year, n.month, n.day - daysAgo));
  }

  group('#281 datos de salud por día', () {
    test('las medidas sueltas se promedian por día', () {
      final days = HealthMetrics.byDay(HealthMetric.spo2, [
        [at(0, 8), 96],
        [at(0, 20), 98],
        [at(1, 9), 95],
      ]);
      expect(days[key(0)], [97, 96, 98]);
      expect(days[key(1)], [95, 95, 95]);
    });

    test('la tensión promedia la alta y la baja por separado', () {
      final days = HealthMetrics.byDay(HealthMetric.bloodPressure, [
        [at(0, 8), 120, 80],
        [at(0, 21), 130, 84],
      ]);
      expect(days[key(0)], [125, 82]);
    });

    test('el sueño de un día se suma y cuenta en el día en que acaba', () {
      final days = HealthMetrics.byDay(HealthMetric.sleep, [
        [at(0, 7), 420],
        [at(0, 16), 30],
      ]);
      expect(days[key(0)], [450]);
      expect(days.containsKey(key(1)), isFalse);
    });

    test('#426 la misma noche de dos fuentes no se suma dos veces', () {
      final days = HealthMetrics.byDay(HealthMetric.sleep, [
        [at(0, 7), 418],
        [at(0, 7), 418],
        [at(0, 6), 340],
        [at(0, 16), 30],
      ]);
      expect(days[key(0)], [448]);
    });

    test('los totales diarios se quedan tal cual', () {
      final days = HealthMetrics.byDay(HealthMetric.floors, [
        [at(1, 0), 12],
        [at(0, 0), 4],
      ]);
      expect(days[key(1)], [12]);
      expect(days[key(0)], [4]);
    });
  });

  group('#281 estado de salud', () {
    test('lo elegido y los datos se guardan y vuelven al reabrir', () {
      fit.healthShown.addAll({HealthMetric.sleep, HealthMetric.restingHr});
      fit.healthByDay[HealthMetric.restingHr] = {key(0): [58], key(2): [61]};
      fit.persistNow();
      fit.healthShown.clear();
      fit.healthByDay.clear();
      fit.loadFromStore();

      expect(fit.healthMetrics, [HealthMetric.restingHr, HealthMetric.sleep]);
      expect(fit.healthOnDay(HealthMetric.restingHr, DateTime.now()), [58]);
      expect(fit.healthLatest(HealthMetric.restingHr)!.values, [58]);
      final week = [for (final d in fit.healthLastDays(7)) fit.healthOnDay(HealthMetric.restingHr, d)?.first];
      expect(week.length, 7);
      expect(week.last, 58);
      expect(week[4], 61);
      expect(week[5], isNull);
    });

    test('borrar todo deja la salud vacía', () {
      fit.healthShown.add(HealthMetric.hrv);
      fit.healthByDay[HealthMetric.hrv] = {key(0): [42]};
      fit.resetAllData();
      expect(fit.healthShown, isEmpty);
      expect(fit.healthByDay, isEmpty);
    });

    test('lo último es el día más reciente con datos', () {
      fit.healthByDay[HealthMetric.spo2] = {key(5): [95], key(1): [97], key(3): [96]};
      final last = fit.healthLatest(HealthMetric.spo2)!;
      expect(last.values, [97]);
      expect(HealthMetrics.dayKey(last.day), key(1));
    });
  });

  group('la cuenta de Xiaomi', () {
    final today = todayDate();
    DateTime when(int back, int hour, [int minute = 0]) =>
        DateTime(today.year, today.month, today.day - back, hour, minute);

    SleepNight night(int back, {int hours = 7, SleepStage stage = SleepStage.light}) {
      final end = when(back, 7), start = end.subtract(Duration(hours: hours));
      return SleepNight(start: start, end: end, parts: [(start: start, end: end, stage: stage)]);
    }

    setUp(() {
      fit.xiaomiOn = true;
      fit.xiaomiJoined();
    });

    test('al entrar se enciende todo y solo se ve lo que llega', () {
      expect(fit.stepsOn, isTrue);
      expect(fit.stepsReady, isTrue);
      expect(fit.healthShown, containsAll(HealthMetric.listed));
      expect(fit.healthMetrics, isNot(contains(HealthMetric.hrv)));
      fit.xiaomi.days[HealthMetric.hrv] = {key(0): [48, 30, 70]};
      fit.xiaomi.readings[HealthMetric.hrv] = [(at: when(0, 0, 5), value: 48)];
      fit.xiaomiLanded();
      expect(fit.healthMetrics, contains(HealthMetric.hrv));
      expect(fit.vital(HealthMetric.hrv)!.values, [48]);
      expect(fit.healthAllowed(HealthMetric.hrv), isTrue);
      expect(vitalAverageName(HealthMetric.hrv), t.healthHrv, reason: 'ya es la media de la noche');
    });

    test('gana el número más completo de cada día', () {
      fit.healthByDay[HealthMetric.activeKcal] = {key(0): [300], key(1): [500]};
      fit.healthByDay[HealthMetric.restingHr] = {key(1): [60], key(2): [61]};
      fit.xiaomi.days[HealthMetric.activeKcal] = {key(0): [350], key(1): [400]};
      fit.xiaomi.days[HealthMetric.restingHr] = {key(0): [56], key(1): [57]};
      fit.xiaomiLanded();
      expect(fit.healthByDay[HealthMetric.activeKcal], {key(0): [350], key(1): [500]});
      expect(fit.healthByDay[HealthMetric.restingHr], {key(0): [56], key(1): [57], key(2): [61]});
      fit.xiaomiLanded();
      expect(fit.healthByDay[HealthMetric.activeKcal], {key(0): [350], key(1): [500]}, reason: 'repetir no suma');
    });

    test('las lecturas de los dos sitios se juntan sin repetirse', () {
      fit.keepReadings(HealthMetric.heartRate, [(at: when(0, 0, 1), value: 60), (at: when(0, 0, 2), value: 70)], when(1, 0));
      fit.xiaomi.days[HealthMetric.heartRate] = {key(0): [75, 70, 80]};
      fit.xiaomi.readings[HealthMetric.heartRate] = [
        (at: when(0, 0, 2), value: 70),
        (at: when(0, 0, 3), value: 80),
      ];
      fit.xiaomiLanded();
      expect(fit.readingsOn(HealthMetric.heartRate, today).map((r) => r.value), [60, 70, 80]);
      expect(fit.healthOnDay(HealthMetric.heartRate, today), [70, 60, 80]);
      expect(fit.vital(HealthMetric.heartRate)!.values, [80]);
    });

    test('la noche con fases gana y una más corta que acaba antes no la pisa', () {
      fit.healthNights[key(0)] = night(0, stage: SleepStage.asleep);
      fit.healthNights[key(1)] = night(1, hours: 8);
      fit.xiaomi.nights[key(0)] = night(0, hours: 6);
      final early = night(1, hours: 5);
      fit.xiaomi.nights[key(1)] = SleepNight(
          start: early.start, end: early.end.subtract(const Duration(hours: 1)), parts: early.parts);
      fit.xiaomi.nights[key(2)] = night(2);
      fit.xiaomiLanded();
      expect(fit.nightOn(when(0, 0))!.staged, isTrue);
      expect(fit.healthOnDay(HealthMetric.sleep, when(0, 0)), [360]);
      expect(fit.healthOnDay(HealthMetric.sleep, when(1, 0)), [480]);
      expect(fit.healthOnDay(HealthMetric.sleep, when(2, 0)), [420]);
      expect(fit.sleptOn(when(2, 9)), 420);
    });

    test('los pasos de la banda ganan a los del teléfono y nunca bajan', () {
      fit.stepsByDay.addAll({key(0): 9000, key(1): 7000, key(2): 4000});
      fit.stepsBandDays.addAll([key(1), key(2)]);
      fit.stepsWaiting = true;
      fit.xiaomi.steps.addAll({key(0): 6200, key(1): 6500, key(2): 4800});
      fit.xiaomiLanded();
      expect(fit.stepsOnDay(when(0, 0)), 6200, reason: 'el teléfono contaba de más');
      expect(fit.stepsOnDay(when(1, 0)), 7000);
      expect(fit.stepsOnDay(when(2, 0)), 4800);
      expect(fit.stepsFromBand(when(0, 0)), isTrue);
      expect(fit.stepsWaiting, isFalse);
      expect(StepsState.withXiaomiSteps((5000, true), null), (5000, true));
    });

    test('dice cuándo llegó lo último, venga de donde venga', () {
      fit.bandSources = {
        'sleep': (at: when(0, 0), app: 'Mi Fitness', band: true),
        'spo2': (at: null, app: '', band: false),
      };
      fit.xiaomi.last.addAll({'sleep': when(1, 0), 'stress': when(0, 0, 4)});
      fit.xiaomiLanded();
      expect(fit.bandSources['sleep']!.app, 'Mi Fitness');
      expect(fit.bandLastAt, when(0, 0, 4));
      fit.bandSources = {};
    });

    test('todo vuelve al reabrir y salir deja lo ya guardado', () async {
      fit.xiaomi.days[HealthMetric.stress] = {key(0): [34, 20, 50]};
      fit.xiaomi.at = when(0, 0);
      fit.xiaomiLanded();
      final saved = fit.healthJson();
      fit.loadHealth(null);
      expect(fit.xiaomiOn, isFalse);
      fit.loadHealth(saved);
      expect(fit.xiaomiOn, isTrue);
      expect(fit.vital(HealthMetric.stress)!.values.first, 34);
      expect(fit.xiaomi.at, when(0, 0));
      await fit.signOutXiaomi();
      expect(fit.xiaomiOn, isFalse);
      expect(fit.vital(HealthMetric.stress)!.values.first, 34);
    });

    test('signing out keeps what synced, even after Health Connect syncs again', () async {
      fit.xiaomi.days[HealthMetric.hrv] = {key(1): [48, 30, 70]};
      fit.xiaomi.nights[key(1)] = night(1);
      fit.xiaomi.steps[key(1)] = 6200;
      fit.xiaomi.at = when(0, 0);
      fit.xiaomiLanded();
      await fit.signOutXiaomi();
      expect(fit.xiaomiHeld, isTrue);
      expect(fit.withXiaomi(HealthMetric.hrv, const {}), {key(1): [48, 30, 70]});
      expect(fit.withXiaomiNights(const {}).keys, [key(1)]);
      final saved = fit.healthJson();
      expect((saved['xiaomi'] as Map).containsKey('on'), isFalse);
      fit.loadHealth(null);
      expect(fit.xiaomiHeld, isFalse);
      fit.loadHealth(saved);
      expect(fit.xiaomiOn, isFalse);
      expect(fit.withXiaomi(HealthMetric.hrv, const {}), {key(1): [48, 30, 70]});
      fit.resetAllData();
      expect(fit.xiaomiHeld, isFalse);
      expect(fit.healthJson()['xiaomi'], isNull);
    });

    test('each number names the place it really came from', () {
      fit.bandSources = {
        for (final m in [HealthMetric.activeKcal, HealthMetric.distance, HealthMetric.heartRate])
          m.name: (at: when(0, 0, 2), app: 'Mi Fitness', band: true),
      };
      fit.healthByDay[HealthMetric.activeKcal] = {key(0): [300]};
      fit.healthByDay[HealthMetric.distance] = {key(0): [5200]};
      fit.xiaomi.days[HealthMetric.activeKcal] = {key(0): [350]};
      fit.xiaomi.days[HealthMetric.distance] = {key(0): [5100]};
      fit.xiaomi.days[HealthMetric.stress] = {key(0): [34, 20, 50]};
      fit.xiaomi.last.addAll({
        HealthMetric.activeKcal.name: when(0, 0, 1),
        HealthMetric.distance.name: when(0, 0, 3),
        HealthMetric.stress.name: when(0, 0, 3),
      });
      fit.xiaomiLanded();
      expect(fit.healthOnDay(HealthMetric.activeKcal, when(0, 0)), [350]);
      expect(valueSourceName(HealthMetric.activeKcal), t.xiaomiAccount, reason: 'the bigger number is Xiaomi’s');
      expect(fit.healthOnDay(HealthMetric.distance, when(0, 0)), [5200]);
      expect(valueSourceName(HealthMetric.distance), isNot(t.xiaomiAccount), reason: 'newer, but not the number shown');
      expect(dataSourceName(HealthMetric.distance.name), t.xiaomiAccount);
      expect(valueSourceName(HealthMetric.stress), t.xiaomiAccount);
      expect(valueSourceName(HealthMetric.hrv), isNull);
      fit.bandSources = {};
    });

    test('the Xiaomi steps say what is happening, and signing out clears a sync problem', () async {
      expect(fit.xiaomiStep, XiaomiStep.idle);
      fit.xiaomiBusy = true;
      expect(fit.xiaomiStep, XiaomiStep.firstSync);
      fit.xiaomi.at = when(0, 0);
      expect(fit.xiaomiStep, XiaomiStep.syncing);
      fit.xiaomiBusy = false;
      expect(fit.xiaomiStep, XiaomiStep.idle);
      fit.xiaomiProblem = XiaomiTrouble.offline;
      await fit.signOutXiaomi();
      expect(fit.xiaomiProblem, isNull);
    });

    test('the Xiaomi device id is kept between sign-in tries, and only a real one', () {
      const device = 'wb_0123456789abcdef0123456789abcdef';
      fit.loadHealth({
        'xiaomi': {'device': device},
      });
      expect(fit.xiaomiOn, isFalse);
      expect((fit.healthJson()['xiaomi'] as Map)['device'], device);
      fit.loadHealth({
        'xiaomi': {'device': 'not-a-device'},
      });
      expect(fit.healthJson()['xiaomi'], isNull);
      fit.loadHealth({
        'xiaomi': {'device': device},
      });
      fit.resetAllData();
      expect(fit.healthJson()['xiaomi'], isNull);
    });

    test('borrar todo también cierra la cuenta', () {
      fit.xiaomi.steps[key(0)] = 10;
      fit.resetAllData();
      expect(fit.xiaomiOn, isFalse);
      expect(fit.xiaomi.isEmpty, isTrue);
    });
  });

  group('la última lectura de verdad', () {
    VitalReading r(int daysAgo, int hour, double v) =>
        (at: DateTime.fromMillisecondsSinceEpoch(at(daysAgo, hour).round()), value: v);

    test('enseña la última medida y su hora, no la media del día', () {
      final rows = [
        for (var h = 0; h < 12; h++) [at(0, h), 96.0],
        [at(0, 12), 98.0],
      ];
      fit.healthByDay[HealthMetric.spo2] = HealthMetrics.byDay(HealthMetric.spo2, rows);
      fit.keepReadings(HealthMetric.spo2, HealthMetrics.readingsOf(rows), DateTime.now().subtract(const Duration(days: 1)));
      final now = fit.vital(HealthMetric.spo2)!;
      expect(now.values, [98]);
      expect(now.kind, VitalKind.reading);
      expect(now.at.hour, 12);
      expect(fit.healthOnDay(HealthMetric.spo2, DateTime.now())!.first, closeTo(96.15, 0.01));
      expect(fit.readingsOn(HealthMetric.spo2, DateTime.now()).length, 13);
    });

    test('sin lecturas sueltas avisa de que es la media de ese día', () {
      fit.healthByDay[HealthMetric.spo2] = {key(1): [96.4, 94, 98]};
      expect(fit.vital(HealthMetric.spo2)!.kind, VitalKind.daily);
      expect(vitalWhen(HealthMetric.spo2, fit.vital(HealthMetric.spo2)!), startsWith(t.vitalAverage));
      expect(fit.vital(HealthMetric.heartRate), isNull);
    });

    test('lo que no llega solo no se menciona ni se escribe a mano', () {
      fit.healthShown.addAll([HealthMetric.hrv, HealthMetric.stress, HealthMetric.spo2]);
      expect(fit.healthMetrics, [HealthMetric.spo2]);
      expect(fit.healthKnown(HealthMetric.hrv), isFalse);
      expect(fit.healthKnown(HealthMetric.spo2), isTrue);
      fit.healthByDay[HealthMetric.hrv] = {key(0): [48]};
      expect(fit.healthMetrics, [HealthMetric.hrv, HealthMetric.spo2]);
      fit.loadHealth({
        'on': ['hrv'],
        'stress': true,
        'own': {
          'hrv': {key(0): [at(0, 8), 60]},
        },
      });
      expect(fit.vital(HealthMetric.hrv), isNull, reason: 'lo escrito a mano ya no cuenta');
      expect(fit.healthJson().containsKey('own'), isFalse);
    });

    test('el estrés sigue la escala de Xiaomi y nunca se pide a Health Connect', () {
      expect(HealthMetric.offered, isNot(contains(HealthMetric.stress)));
      expect(healthValue(HealthMetric.stress, [34, 5, 80]), t.stressMild);
      expect(healthUnit(HealthMetric.stress), '');
      expect([for (final v in [1, 25, 26, 50, 51, 80, 81, 100]) VitalScale.stress.zoneOf(v.toDouble()).word], [
        ZoneWord.relaxed,
        ZoneWord.relaxed,
        ZoneWord.mild,
        ZoneWord.mild,
        ZoneWord.moderate,
        ZoneWord.moderate,
        ZoneWord.severe,
        ZoneWord.severe,
      ]);
    });

    test('quien ya usaba Salud gana el estrés una vez y puede quitarlo', () {
      fit.loadHealth({'on': ['sleep']});
      expect(fit.healthShown, {HealthMetric.sleep, HealthMetric.stress});
      fit.healthShown.remove(HealthMetric.stress);
      fit.loadHealth(fit.healthJson());
      expect(fit.healthShown, {HealthMetric.sleep});
      fit.loadHealth(null);
      expect(fit.healthShown, isEmpty);
    });

    test('la última lectura vuelve al reabrir', () {
      fit.keepReadings(HealthMetric.heartRate, [r(0, 1, 60), r(0, 2, 71)], DateTime.fromMillisecondsSinceEpoch(at(1, 0).round()));
      fit.persistNow();
      fit.healthReadings.clear();
      fit.loadFromStore();
      expect(fit.healthReadings[HealthMetric.heartRate], [r(0, 2, 71)]);
    });

    test('guarda las de ayer y hoy, y si no hay, la más nueva', () {
      final edge = DateTime.fromMillisecondsSinceEpoch(at(1, 0).round());
      expect(fit.keepReadings(HealthMetric.spo2, [r(5, 8, 95), r(4, 8, 97)], edge), isTrue);
      expect(fit.healthReadings[HealthMetric.spo2], [r(4, 8, 97)]);
      expect(fit.keepReadings(HealthMetric.spo2, [r(4, 8, 97), r(1, 8, 96), r(0, 1, 98)], edge), isTrue);
      expect(fit.healthReadings[HealthMetric.spo2], [r(1, 8, 96), r(0, 1, 98)]);
      expect(fit.keepReadings(HealthMetric.spo2, [r(1, 8, 96), r(0, 1, 98)], edge), isFalse);
      expect(fit.keepReadings(HealthMetric.spo2, const [], edge), isFalse);
      expect(fit.healthReadings[HealthMetric.spo2]!.length, 2);
    });

    test('lee del teléfono qué comparte la app de la banda', () {
      final got = HealthMetrics.parseSharing({
        'app': 'Mi Fitness',
        'state': {'spo2': 'on', 'hrv': 'never', 'distance': 'off', 'x': 'raro'},
      });
      expect(got.app, 'Mi Fitness');
      expect(got.state, {'spo2': BandShare.on, 'hrv': BandShare.never, 'distance': BandShare.off});
      expect(HealthMetrics.parseSharing({}).state, isEmpty);
    });

    test('las calorías quemadas salen de la banda y, si no, se marcan como estimadas', () {
      final today = DateTime.now();
      expect(fit.burnedShown(today), (kcal: 0, exact: false));
      fit.healthByDay[HealthMetric.activeKcal] = {key(0): [312.4]};
      expect(fit.burnedShown(today), (kcal: 312, exact: true));
      fit.addBurned = true;
      expect(fit.burnedShown(today).exact, isFalse);
      fit.addBurned = false;
    });
  });

  group('un año de historia', () {
    test('los días que ya no se leen se guardan hasta un año', () {
      final now = DateTime.now();
      final days = {key(400): [91.0], key(200): [94.0], key(40): [95.0], key(3): [80.0]};
      expect(HealthState.keptDays(days, [key(0), key(29)], now), {key(200): [94.0], key(40): [95.0]});
      expect(HealthState.keptDays<List<double>>(null, const [], now), isEmpty);
    });

    test('QA-105 a phone with an empty or wrong history keeps the days that were saved', () {
      final now = DateTime.now();
      final days = {for (var i = 0; i < 365; i++) key(i): [90.0]};
      expect(HealthState.keptDays(days, const [], now), hasLength(365));
      expect(HealthState.keptDays(days, [key(0)], now), hasLength(364));
      expect(HealthState.keptDays(days, const [], shiftDays(now, 900)), hasLength(365));
      expect(HealthState.keptDays(days, const [], shiftDays(now, -900)), hasLength(365));
    });

    test('las noches viejas siguen ahí y la primera del mes no se queda a medias', () {
      SleepNight night(int daysAgo, int hours) {
        final end = at(daysAgo, 7), start = end - hours * 3600000;
        return SleepNight.fromRows([
          [start, end, start, end, 2],
        ], HealthMetrics.dayKey)
            .values
            .single;
      }

      final n = DateTime.now(), from = DateTime(n.year, n.month, n.day - 29);
      final old = {key(60): night(60, 8), key(29): night(29, 8), key(1): night(1, 5)};
      final found = {key(29): night(29, 3), key(1): night(1, 7), key(0): night(0, 6)};
      final all = HealthState.mergeNights(old, found, from);
      expect({for (final e in all.entries) e.key: e.value.totalMinutes},
          {key(60): 480, key(29): 480, key(1): 420, key(0): 360});
      final quick = HealthState.mergeNights(old, found, DateTime(n.year, n.month, n.day - 2), quick: true);
      expect(quick[key(29)]!.totalMinutes, 480);
      expect(quick[key(1)]!.totalMinutes, 420);
    });
  });

  group('#281 cómo se enseñan', () {
    test('sueño en horas y minutos, tensión alta/baja', () {
      expect(healthValue(HealthMetric.sleep, [452]), '7:32');
      expect(healthValue(HealthMetric.bloodPressure, [121.4, 79.6]), '121/80');
      expect(healthValue(HealthMetric.restingHr, [57.6]), '58');
    });

    test('distancia, desnivel y temperatura siguen las unidades', () {
      fit.setUnits('kg');
      expect(healthValue(HealthMetric.distance, [5230]), '5.23');
      expect(healthUnit(HealthMetric.distance), 'km');
      expect(healthValue(HealthMetric.temperature, [36.64]), '36.6');
      expect(healthUnit(HealthMetric.temperature), '°C');
      fit.setUnits('lb');
      expect(healthUnit(HealthMetric.distance), 'mi');
      expect(healthValue(HealthMetric.temperature, [37]), '98.6');
      expect(healthUnit(HealthMetric.elevation), 'ft');
      expect(healthValue(HealthMetric.elevation, [100]), '328');
    });
  });

  group('Health Connect con tus entrenos', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
    });

    test('los pesajes de otras apps entran una vez y no pisan los tuyos', () {
      final n = DateTime(2026, 10, 20, 8);
      fit.bodyweight.add(BodyweightEntry(n, 80));
      final rows = <List<double>>[
        [n.add(const Duration(minutes: 30)).millisecondsSinceEpoch.toDouble(), 80.02],
        [n.add(const Duration(days: 1)).millisecondsSinceEpoch.toDouble(), 79.6],
        [n.add(const Duration(days: 2)).millisecondsSinceEpoch.toDouble(), 900.0],
      ];
      expect(fit.importWeighIns(rows), isTrue);
      expect(fit.bodyweight.map((b) => b.kg), [80, 79.6]);
      fit.bodyweight.removeLast();
      expect(fit.importWeighIns(rows), isFalse, reason: 'uno que borraste no vuelve');
      expect(fit.bodyweight.length, 1);
    });

    test('los entrenos del reloj entran como sesiones, sin repetir ni pisar los tuyos #591', () {
      double at(int day, int hour) => DateTime(2026, 10, day, hour).millisecondsSinceEpoch.toDouble();
      final run = HealthState.hcWorkoutKinds.indexOf('outdoor-run').toDouble();
      final bike = HealthState.hcWorkoutKinds.indexOf('outdoor-cycling').toDouble();
      fit.sessions.add(LoggedSession(DateTime(2026, 10, 12, 19), 3600, const []));
      final rows = <List<double>>[
        [at(10, 8), at(10, 9), run],
        [at(11, 8), at(11, 8) + 60000, bike],
        [at(12, 18), at(12, 19), bike],
        [at(13, 8), at(13, 9), 999],
      ];
      expect(fit.importWatchWorkouts(rows), 1);
      final s = fit.sessions.firstWhere((s) => s.exercises.isNotEmpty);
      expect(s.exercises.single.id, 'outdoor-run');
      expect(s.durationSec, 3600);
      expect(s.exercises.single.sets.single.sec, 3600);
      expect(fit.isWatchImport(s), isTrue);
      expect(fit.isWatchImport(fit.sessions.firstWhere((x) => x.exercises.isEmpty)), isFalse);
      fit.sessions.remove(s);
      expect(fit.importWatchWorkouts(rows), 0, reason: 'uno que borraste no vuelve');
    });

    test('los interruptores se guardan', () {
      fit.hcWeights = true;
      fit.hcSeenWeights.add(42);
      final j = fit.healthJson();
      fit.loadHealth(null);
      expect(fit.hcWeights, isFalse);
      fit.loadHealth(j);
      expect((fit.hcWeights, fit.hcWorkouts), (true, false));
      expect(fit.hcSeenWeights, {42});
    });

    test('borrarlo todo borra también lo que se sabía de la pulsera', () {
      fit.bandSources = {'steps': (at: DateTime.now(), app: 'Mi Fitness', band: true)};
      expect(fit.bandLastAt, isNotNull);
      fit.resetAllData();
      expect(fit.bandLastAt, isNull);
    });

    test('quien pedía el pulso para sus entrenos lo sigue teniendo', () {
      fit.loadHealth({'hr': true});
      expect(fit.healthShown, contains(HealthMetric.heartRate));
      fit.loadHealth({'on': ['sleep']});
      expect(fit.healthShown, isNot(contains(HealthMetric.heartRate)));
    });

    test('un entreno guardado en Salud lleva un id fijo y el tipo que toca', () {
      final end = DateTime(2026, 11, 2, 19);
      LoggedExercise ex(String id) => LoggedExercise(id, id, 'legs', [LoggedSet(0, 0, sec: 1200, km: 3)]);
      final lift = LoggedSession(end, 3600, [ex('barbell-squat'), ex('running')]);
      final run = LoggedSession(end, 1800, [ex('running')]);
      final walk = LoggedSession(end, 1800, [ex('treadmill-incline-walk')]);
      expect(fit.healthWorkoutType(lift), 'strength');
      expect(fit.healthWorkoutType(run), 'running');
      expect(fit.healthWorkoutType(walk), 'treadmill');
      expect(fit.healthWorkoutType(LoggedSession(end, 60, const [])), 'strength');
      expect(HealthState.healthWorkoutId(lift), 'gymmane-${end.millisecondsSinceEpoch}');
      expect(HealthState.healthWorkoutId(lift), HealthState.healthWorkoutId(run),
          reason: 'mismo final, mismo registro: al reanudarlo se actualiza en vez de duplicarse');
      expect(fit.healthWorkoutNotes(lift), contains(' · '));
    });

    test('#595 cada ejercicio va a Salud como un tramo con su tipo y sus repeticiones', () {
      final end = DateTime(2026, 12, 14, 20);
      LoggedSet set(int reps) => LoggedSet(reps, 100);
      final legs = LoggedSession(end, 3000, [
        LoggedExercise('a', 'Leg Press', 'quads', [set(10), set(10), set(8)]),
        LoggedExercise('b', 'Barbell Front Squat', 'quads', [set(5), set(5)]),
        LoggedExercise('c', 'Lying Leg Curl', 'hamstrings', [set(12)]),
        LoggedExercise('d', 'Romanian Deadlift', 'hamstrings', [set(8), set(8)]),
        LoggedExercise('e', 'Hip Adduction Machine', 'adductors', const []),
        LoggedExercise('f', 'Barbell Seated Calf Raise', 'calves', [LoggedSet(0, 0, left: 12, right: 12)]),
      ]);
      final parts = fit.healthWorkoutSegments(legs);
      expect(parts.map((p) => p['type']), ['legPress', 'squat', 'legCurl', 'deadlift', 'weightlifting']);
      expect(parts.map((p) => p['reps']), [28, 10, 12, 16, 24]);
      expect(parts.first['start'], legs.day.millisecondsSinceEpoch);
      expect(parts.last['end'], end.millisecondsSinceEpoch);
      for (var i = 1; i < parts.length; i++) {
        expect(parts[i]['start'], parts[i - 1]['end'], reason: 'tramos seguidos, sin solaparse');
      }
      expect((parts[0]['end'] as int) - (parts[0]['start'] as int), 3000 * 1000 * 3 ~/ 9);
      final run = LoggedSession(end, 1800, [LoggedExercise('running', 'Running', 'cardio', [LoggedSet(0, 0, sec: 1800)])]);
      expect(fit.healthWorkoutSegments(run), isEmpty, reason: 'una carrera no lleva tramos de fuerza');
      expect(fit.healthWorkoutSegments(LoggedSession(end, 60, const [])), isEmpty);
      expect(HealthState.healthSegmentKind('Seated Dumbbell Curl'), 'armCurl');
      expect(HealthState.healthSegmentKind('Bulgarian Split Squat'), 'lunge');
      expect(HealthState.healthSegmentKind('Wide-Grip Lat Pulldown'), 'latPullDown');
      expect(HealthState.healthSegmentKind('Rope Tricep Pushdown'), 'doubleArmTricepsExtension');
      expect(HealthState.healthSegmentKind('Barbell Overhead Press'), 'barbellShoulderPress');
      expect(HealthState.healthSegmentKind('Hamstring Stretch'), 'unknown');
    });

    test('guardar en Salud se recuerda al reabrir', () {
      fit.hcWrite = true;
      final j = fit.healthJson();
      fit.loadHealth(null);
      expect(fit.hcWrite, isFalse);
      fit.loadHealth(j);
      expect(fit.hcWrite, isTrue);
    });
  });

  group('#452 pulsómetro Bluetooth', () {
    test('se sabe cuánto rato se oyó, sin contar los cortes', () async {
      final heart = HeartRate.strap..reset();
      final from = DateTime(2026, 12, 20, 18);
      heart.add(100, at: from);
      expect(heart.heard, Duration.zero, reason: 'fuera de un entreno no cuenta');
      await heart.sync(owner: Object(), live: false, allowed: false);
      for (final (s, v) in [(0, 100), (1, 102), (3, 104), (60, 120), (62, 122)]) {
        heart.add(v, at: from.add(Duration(seconds: s)));
      }
      expect(heart.heard, const Duration(seconds: 5));
      expect(heart.stats, (avg: 110, max: 122));
      await heart.sync(owner: Object(), live: false, allowed: false);
      expect((heart.heard, heart.stats), (Duration.zero, null));
      heart.reset();
    });

    test('un trozo suelto no habla por todo el entreno si la pulsera lo trae entero', () {
      fit.resetAllData();
      final id = fit.createRoutine('Push');
      fit.toggleRoutineExercise(id, 'EIeI8Vf');
      fit.startRoutine(fit.routineById(id)!);
      fit.toggleSet(0, 0);
      fit.finishSession();
      fit.setSessionDuration(fit.filedSession!, 3600);
      fit.healthShown.add(HealthMetric.heartRate);
      fit.bandSources = {'heartRate': (at: DateTime.now(), app: 'Mi Fitness', band: true)};
      fit.fileHeart((avg: 150, max: 160), heard: const Duration(minutes: 4));
      expect(fit.filedSession!.hrAvg, isNull);
      fit.fileHeart((avg: 128, max: 160), heard: const Duration(minutes: 40));
      expect(fit.filedSession!.hrAvg, 128);
      fit.filedSession!.hrAvg = null;
      fit.bandSources = {};
      fit.fileHeart((avg: 150, max: 160), heard: const Duration(minutes: 4));
      expect(fit.filedSession!.hrAvg, 150, reason: 'sin pulsera es mejor que nada');
      fit.saveAndExit();
      fit.resetAllData();
    });

    test('el pulsómetro elegido se recuerda y se olvida', () {
      expect(fit.strapId, isEmpty);
      fit.setStrap('AA:BB:CC:DD:EE:FF', 'HRM-Pro');
      fit.persistNow();
      fit.loadFromStore();
      expect(fit.strapId, 'AA:BB:CC:DD:EE:FF');
      expect(fit.strapName, 'HRM-Pro');
      fit.setStrap('', '');
      expect(fit.toJson().containsKey('strapId'), isFalse);
      fit.setStrap('AA:BB:CC:DD:EE:FF', 'HRM-Pro');
      fit.resetAllData();
      expect(fit.strapId, isEmpty);
    });

    test('se conecta al pulsómetro guardado, pide permiso una vez por entreno y limpia el pulso si se pierde',
        () async {
      const channel = MethodChannel('gymmane/strap');
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      var allow = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'available' => true,
          'granted' => allow,
          'permission' => allow,
          'start' => true,
          _ => null,
        };
      });
      final heart = HeartRate.strap..reset();
      final workout = Object();

      await heart.sync(owner: workout, live: true, allowed: true, args: 'AA:BB');
      await heart.sync(owner: workout, live: true, allowed: true, args: 'AA:BB');
      expect(calls.where((c) => c.method == 'permission').length, 1, reason: 'si dice que no, no se insiste');
      expect(calls.any((c) => c.method == 'start'), isFalse);

      allow = true;
      calls.clear();
      final next = Object();
      await heart.sync(owner: next, live: true, allowed: true, args: 'AA:BB');
      expect(calls.lastWhere((c) => c.method == 'start').arguments, 'AA:BB');

      heart.add(128);
      expect(heart.bpm.value, 128);
      await messenger.handlePlatformMessage(
          'gymmane/strap', const StandardMethodCodec().encodeMethodCall(const MethodCall('lost')), (_) {});
      expect(heart.bpm.value, isNull);

      await heart.sync(owner: next, live: false, allowed: true);
      expect(calls.last.method, 'stop');
      messenger.setMockMethodCallHandler(channel, null);
      heart.reset();
    });
  });
}
