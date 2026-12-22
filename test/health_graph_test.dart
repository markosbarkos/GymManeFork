import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/vital_scale.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/day_graph.dart';
import 'package:gymmane/widgets/health_cards.dart';
import 'package:gymmane/widgets/sleep_graph.dart';
import 'package:gymmane/widgets/sleep_sheet.dart';
import 'package:gymmane/widgets/steps_card.dart';
import 'package:gymmane/widgets/vital_sheet.dart';
import 'package:gymmane/widgets/vital_zones.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Phone extends FitState {
  final asked = <(HealthMetric, DateTime, DateTime)>[];
  List<VitalReading>? answer = const [];

  @override
  bool get onPhone => true;

  @override
  Future<List<VitalReading>?> xiaomiReadings(HealthMetric m, DateTime from, DateTime to) async {
    asked.add((m, from, to));
    return answer;
  }
}

DateTime _at(int ago, int hour, [int minute = 0]) {
  final n = todayDate();
  return DateTime(n.year, n.month, n.day - ago, hour, minute);
}

String _key(int ago) => HealthMetrics.dayKey(_at(ago, 0));

SleepNight _night(int ago) {
  final start = _at(ago, 0, 30), end = _at(ago, 6, 30);
  return SleepNight(start: start, end: end, parts: [
    (start: start, end: _at(ago, 2), stage: SleepStage.light),
    (start: _at(ago, 2), end: _at(ago, 3), stage: SleepStage.deep),
    (start: _at(ago, 3), end: _at(ago, 3, 20), stage: SleepStage.awake),
    (start: _at(ago, 3, 20), end: _at(ago, 5), stage: SleepStage.rem),
    (start: _at(ago, 5), end: end, stage: SleepStage.light),
  ]);
}

List<VitalReading> _every(int minutes, int ago, double Function(int i) value, {int from = 0, int to = 24 * 60}) => [
      for (var m = from, i = 0; m < to; m += minutes, i++) (at: _at(ago, 0, m), value: value(i)),
    ];

void _keep(HealthMetric m, List<VitalReading> all) {
  fit.healthShown.add(m);
  fit.healthReadings[m] = all;
  final v = [for (final r in all) r.value]..sort();
  (fit.healthByDay[m] ??= {})[HealthMetrics.dayKey(all.last.at)] = [
    v.reduce((a, b) => a + b) / v.length,
    v.first,
    v.last,
  ];
}

Future<void> _open(WidgetTester tester, Widget child, {Size size = const Size(384, 832), double text = 1}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Scaffold(body: child)));
  await tester.pump(const Duration(seconds: 2));
}

Future<void> _sheet(WidgetTester tester, HealthMetric metric) async {
  late BuildContext ctx;
  await _open(tester, Builder(builder: (c) {
    ctx = c;
    return const SizedBox();
  }));
  showVitalSheet(ctx, metric);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

class _NightHost extends StatefulWidget {
  const _NightHost(this.night, {this.only});

  final SleepNight night;
  final SleepStage? only;

  @override
  State<_NightHost> createState() => _NightHostState();
}

class _NightHostState extends State<_NightHost> {
  late SleepStage? only = widget.only;

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 344,
          child: ListenableBuilder(
            listenable: fit,
            builder: (context, _) =>
                SleepGraph(night: widget.night, only: only, onOnly: (s) => setState(() => only = s)),
          ),
        ),
      );
}

Future<void> _tapDay(WidgetTester tester, int ago) async {
  final graph = find.byType(GraphTouch).last;
  await tester.ensureVisible(graph);
  await tester.pump(const Duration(seconds: 1));
  final box = tester.getRect(graph);
  await tester.tapAt(Offset(box.left + box.width * (6.5 - ago) / 7, box.center.dy));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
  });

  group('the reading under the finger', () {
    final all = <VitalReading>[(at: _at(0, 1), value: 10), (at: _at(0, 2), value: 20), (at: _at(0, 5), value: 50)];

    test('is the nearest one, on either side', () {
      expect(nearestReading(all, _at(0, 0))!.value, 10);
      expect(nearestReading(all, _at(0, 1, 29))!.value, 10);
      expect(nearestReading(all, _at(0, 1, 31))!.value, 20);
      expect(nearestReading(all, _at(0, 3, 29))!.value, 20);
      expect(nearestReading(all, _at(0, 3, 31))!.value, 50);
      expect(nearestReading(all, _at(0, 23))!.value, 50);
      expect(nearestReading(const [], _at(0, 1)), isNull);
    });

    test('is nothing when none was taken around then', () {
      const near = Duration(minutes: 15);
      expect(nearestReading(all, _at(0, 3, 30), within: near), isNull);
      expect(nearestReading(all, _at(0, 4, 50), within: near)!.value, 50);
    });

    test('a long gap is never bridged with a line', () {
      final runs = readingRuns(all, const Duration(hours: 2));
      expect([for (final r in runs) r.length], [2, 1]);
      expect(readingRuns(const [], const Duration(hours: 2)), isEmpty);
    });
  });

  group('normal ranges', () {
    ZoneWord word(HealthMetric m, double v) => VitalScale.of(m)!.zoneOf(v).word;

    test('follow the published numbers, edges included', () {
      expect(word(HealthMetric.spo2, 100), ZoneWord.normal);
      expect(word(HealthMetric.spo2, 95), ZoneWord.normal);
      expect(word(HealthMetric.spo2, 94.9), ZoneWord.below);
      expect(word(HealthMetric.spo2, 90), ZoneWord.below);
      expect(word(HealthMetric.spo2, 89.9), ZoneWord.low);
      expect(word(HealthMetric.restingHr, 59), ZoneWord.low);
      expect(word(HealthMetric.restingHr, 60), ZoneWord.normal);
      expect(word(HealthMetric.restingHr, 100), ZoneWord.normal);
      expect(word(HealthMetric.restingHr, 101), ZoneWord.high);
      expect(word(HealthMetric.respiration, 11.9), ZoneWord.slow);
      expect(word(HealthMetric.respiration, 12), ZoneWord.normal);
      expect(word(HealthMetric.respiration, 20), ZoneWord.normal);
      expect(word(HealthMetric.respiration, 20.1), ZoneWord.fast);
      expect(word(HealthMetric.sleep, 419), ZoneWord.short);
      expect(word(HealthMetric.sleep, 420), ZoneWord.enough);
      expect(word(HealthMetric.sleep, 540), ZoneWord.enough);
      expect(word(HealthMetric.sleep, 541), ZoneWord.long);
      expect(VitalScale.of(HealthMetric.heartRate), isNull, reason: 'a pulse while moving has no normal range');
    });

    test('a number off the scale stays on its edge', () {
      expect(VitalScale.oxygen.placeOf(70), 0);
      expect(VitalScale.oxygen.zoneOf(70).word, ZoneWord.low);
      expect(VitalScale.resting.placeOf(160), 1);
      expect(VitalScale.resting.zoneOf(160).word, ZoneWord.high);
      for (final s in [VitalScale.stress, VitalScale.oxygen, VitalScale.resting, VitalScale.breaths, VitalScale.sleep]) {
        expect([for (var i = 0; i < s.zones.length; i++) s.shareOf(i)].reduce((a, b) => a + b), closeTo(1, 1e-9));
      }
    });

    test('HRV is only compared with your own days, once there are a week of them', () {
      final today = todayDate();
      for (var i = 1; i <= 6; i++) {
        (fit.healthByDay[HealthMetric.hrv] ??= {})[_key(i)] = [i.isEven ? 44 : 50];
      }
      expect(fit.usualRange(HealthMetric.hrv, today), isNull);
      expect(vitalScale(HealthMetric.hrv, today), isNull);
      fit.healthByDay[HealthMetric.hrv]![_key(7)] = [47];
      fit.healthByDay[HealthMetric.hrv]![_key(0)] = [200];
      final usual = fit.usualRange(HealthMetric.hrv, today)!;
      expect(usual.low, closeTo(44, 0.7));
      expect(usual.high, closeTo(50, 0.7));
      final scale = vitalScale(HealthMetric.hrv, today)!;
      expect([for (final v in [30.0, 47.0, 70.0]) scale.zoneOf(v).word],
          [ZoneWord.lower, ZoneWord.usual, ZoneWord.higher]);
    });
  });

  group('past days', () {
    late _Phone phone;

    setUp(() {
      phone = _Phone()
        ..resetAllData()
        ..healthShown.addAll(HealthMetric.listed)
        ..xiaomiOn = true;
    });

    test('are asked for once and kept', () async {
      phone.answer = _every(60, 4, (i) => 20.0 + i);
      expect(phone.dayRead(HealthMetric.stress, _at(4, 0)), DayRead.empty);
      final run = phone.loadReadings(HealthMetric.stress, _at(4, 13));
      expect(phone.dayRead(HealthMetric.stress, _at(4, 0)), DayRead.loading);
      await Future.wait([run, phone.loadReadings(HealthMetric.stress, _at(4, 0))]);
      expect(phone.dayRead(HealthMetric.stress, _at(4, 0)), DayRead.ready);
      expect(phone.readingsOn(HealthMetric.stress, _at(4, 0)).length, 24);
      await phone.loadReadings(HealthMetric.stress, _at(4, 0));
      expect(phone.asked, [(HealthMetric.stress, _at(4, 0), _at(3, 0))]);
    });

    test('today and yesterday are already here, and daily numbers have nothing to ask', () async {
      await phone.loadReadings(HealthMetric.stress, _at(1, 0), _at(0, 9));
      await phone.loadReadings(HealthMetric.sleep, _at(5, 0));
      expect(phone.asked, isEmpty);
    });

    test('no connection says so and tries again when asked', () async {
      phone.answer = null;
      await phone.loadReadings(HealthMetric.heartRate, _at(3, 0));
      expect(phone.dayRead(HealthMetric.heartRate, _at(3, 0)), DayRead.failed);
      phone.answer = _every(30, 3, (_) => 60);
      await phone.loadReadings(HealthMetric.heartRate, _at(3, 0));
      expect(phone.dayRead(HealthMetric.heartRate, _at(3, 0)), DayRead.ready);
    });

    test('a day with nothing in it is not asked for again', () async {
      await phone.loadReadings(HealthMetric.spo2, _at(3, 0));
      await phone.loadReadings(HealthMetric.spo2, _at(3, 0));
      expect(phone.dayRead(HealthMetric.spo2, _at(3, 0)), DayRead.empty);
      expect(phone.asked.length, 1);
    });

    test('a night over midnight asks once for both days and splits them', () async {
      phone.answer = [..._every(60, 5, (_) => 70), ..._every(60, 4, (_) => 55)];
      final night = SleepNight(start: _at(5, 23), end: _at(4, 7), parts: const []);
      await phone.loadNight(night);
      expect(phone.asked, [for (final m in HealthState.nightLines) (m, _at(5, 0), _at(3, 0))]);
      final during = phone.readingsDuring(HealthMetric.heartRate, night.start, night.end);
      expect(during.first.at, _at(5, 23));
      expect(during.last.at, _at(4, 7));
      expect([for (final r in during) r.value], [70, 55, 55, 55, 55, 55, 55, 55, 55]);
    });

    test('an answer for the account that was signed out is dropped', () async {
      phone.answer = _every(60, 4, (_) => 44);
      final run = phone.loadReadings(HealthMetric.stress, _at(4, 0));
      await phone.signOutXiaomi(clear: true);
      await run;
      expect(phone.readingsOn(HealthMetric.stress, _at(4, 0)), isEmpty);
      expect(phone.dayRead(HealthMetric.stress, _at(4, 0)), DayRead.empty);
    });

    test('the lines picked on the sleep graph are still picked next time', () {
      expect(fit.nightLinesOn, isEmpty);
      fit.toggleNightLine(HealthMetric.stress);
      fit.persistNow();
      fit.nightLinesOn.clear();
      fit.loadFromStore();
      expect(fit.nightLinesOn, {HealthMetric.stress});
      fit.toggleNightLine(HealthMetric.stress);
      expect(fit.healthJson().containsKey('lines'), isFalse);
    });
  });

  group('opening the app', () {
    test('says it is updating until everything has been asked for', () async {
      final phone = _Phone()
        ..resetAllData()
        ..healthShown.add(HealthMetric.heartRate);
      final told = <bool>[];
      phone.addListener(() => told.add(phone.healthBusy));
      final run = phone.freshen();
      expect(phone.healthBusy, isTrue);
      expect(told, [true]);
      expect(phone.dayRead(HealthMetric.heartRate, _at(0, 0)), DayRead.loading);
      expect(identical(phone.freshen(), run), isTrue, reason: 'one at a time');
      await run;
      expect(told.last, isFalse);
      expect(phone.healthBusy, isFalse);
      expect(phone.dayRead(HealthMetric.heartRate, _at(0, 0)), DayRead.empty);
    });

    test('the first one at start does not redraw a screen that is still being built', () async {
      final phone = _Phone()
        ..resetAllData()
        ..healthShown.add(HealthMetric.heartRate);
      var told = 0;
      phone.addListener(() => told++);
      final run = phone.freshen(start: true);
      expect((phone.healthBusy, told), (true, 0));
      await run;
      expect(phone.healthBusy, isFalse);
      expect(told, greaterThan(0));
    });

    test('stays quiet for someone who uses no health data, and away from a phone', () async {
      final phone = _Phone()..resetAllData();
      final run = phone.freshen();
      expect(phone.healthBusy, isFalse);
      await run;
      fit.healthShown.add(HealthMetric.heartRate);
      final here = fit.freshen();
      expect(fit.healthBusy, isFalse);
      await here;
    });

    test('looks again only while the band is behind', () {
      expect(fit.bandBehind, isTrue);
      BandSource seen(int minutes) =>
          (at: DateTime.now().subtract(Duration(minutes: minutes)), app: 'Mi Fitness', band: true);
      fit.bandSources = {'heartRate': seen(3)};
      expect(fit.bandBehind, isFalse);
      fit.bandSources = {'heartRate': seen(12)};
      expect(fit.bandBehind, isTrue);
    });
  });

  group('the day graph', () {
    test('today only shows the hours so far, a past day shows all of it', () {
      final day = _at(0, 0);
      expect(DayGraph.hoursShown(day, _at(0, 0, 5)), 6);
      expect(DayGraph.hoursShown(day, _at(0, 8, 37)), 12);
      expect(DayGraph.hoursShown(day, _at(0, 12)), 18);
      expect(DayGraph.hoursShown(day, _at(0, 23, 59)), 24);
      expect(DayGraph.hoursShown(_at(1, 0), _at(0, 8)), 24);
    });

    testWidgets('a tap or a slide picks the reading there', (tester) async {
      final readings = _every(60, 3, (i) => i.toDouble());
      final picked = <double>[];
      await _open(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 256,
            child: StatefulBuilder(
              builder: (context, set) => DayGraph(
                day: _at(3, 0),
                readings: readings,
                color: Colors.blue,
                format: (v) => '$v',
                picked: picked.isEmpty ? null : readings[picked.last.toInt()],
                onPick: (r) => set(() => picked.add(r.value)),
              ),
            ),
          ),
        ),
      );
      await tester.tapAt(const Offset(8 + 120, 80));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked, [12]);
      final finger = await tester.startGesture(const Offset(8, 80));
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      await finger.up();
      expect(picked.last, 10);
      await tester.tapAt(const Offset(255, 80));
      await tester.pump(const Duration(milliseconds: 400));
      expect(picked.last, 23);
      expect(tester.takeException(), isNull);
    });
  });

  group('the sheets', () {
    testWidgets('stress shows when it was highest, and a day in the week opens that day', (tester) async {
      _keep(HealthMetric.stress, _every(1, 0, (i) => i == 3 ? 62 : 12, to: 6));
      fit.healthByDay[HealthMetric.stress]![_key(2)] = [44, 20, 80];
      fit.healthByDay[HealthMetric.stress]![_key(1)] = [31, 12, 50];
      await _sheet(tester, HealthMetric.stress);
      expect(find.text('62'), findsOneWidget);
      expect(find.text(t.clockTime(_at(0, 0, 3))), findsOneWidget);
      expect(find.text(t.clockTime(_at(0, 0, 5))), findsWidgets, reason: 'the newest of the lowest ones');
      await _tapDay(tester, 2);
      expect(find.text('44'), findsWidgets);
      expect(find.textContaining(t.shortDate(_at(2, 0))), findsOneWidget);
      expect(find.text(t.stressMild), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a day that cannot be loaded says so and can be tried again', (tester) async {
      fit.xiaomiOn = true;
      _keep(HealthMetric.heartRate, _every(1, 0, (i) => 60.0 + i, to: 6));
      fit.healthByDay[HealthMetric.heartRate]![_key(3)] = [71, 50, 120];
      await _sheet(tester, HealthMetric.heartRate);
      expect(find.text(t.dayFailed), findsNothing);
      await _tapDay(tester, 3);
      expect(find.text(t.dayFailed), findsOneWidget);
      expect(find.text('120'), findsOneWidget, reason: 'the day’s own numbers are still there');
      await tester.tap(find.text(t.nfcRetry));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(t.dayFailed), findsOneWidget);
      await _tapDay(tester, 0);
      expect(find.text(t.dayFailed), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the night starts with the stages alone, and one tap shows only what was picked', (tester) async {
      final night = _night(0);
      fit.healthNights[_key(0)] = night;
      _keep(HealthMetric.heartRate, _every(10, 0, (i) => i * 10 >= 200 && i * 10 < 300 ? 70 : 60, to: 400));
      _keep(HealthMetric.spo2, _every(30, 0, (i) => i.isEven ? 98 : 96, to: 400));
      _keep(HealthMetric.stress, _every(30, 0, (_) => 18, to: 400));
      await _open(tester, _NightHost(night));
      Future<void> pick(String name) async {
        await tester.tap(find.text(name));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
      }

      expect(find.text(t.sleepWakeUps(1)), findsOneWidget);
      expect(find.text('5:40'), findsOneWidget, reason: 'all of the sleep');
      expect(find.text('1:40'), findsOneWidget, reason: 'the REM sleep');
      await pick(t.sleepStageRem);
      expect(find.text(t.sleepShareUsual(29, 20, 25)), findsOneWidget);
      expect(find.text(t.sleepWakeUps(1)), findsNothing);
      await pick(t.healthHeartRate);
      expect(fit.nightLinesOn, {HealthMetric.heartRate});
      expect(find.text('${t.sleepStageRem} · 70 ${t.healthBpm}'), findsOneWidget, reason: 'the heart rate in REM');
      await pick(t.sleepStageRem);
      expect(find.text('60 – 70 ${t.healthBpm}'), findsOneWidget, reason: 'a second tap goes back to all of it');
      await pick(t.healthOxygen);
      expect(find.text('60 – 70 ${t.healthBpm}'), findsNothing);
      await pick(t.healthHeartRate);
      expect(find.text('96 – 98%'), findsOneWidget);
      await pick(t.sleepStageAwake);
      expect(find.textContaining(t.sleepStageAwake), findsWidgets);
      await pick(t.healthOxygen);
      expect(fit.nightLinesOn, isEmpty);
      expect(find.text(t.sleepShareUpTo(6, 5)), findsOneWidget);
      await pick(t.daysAll);
      expect(find.text(t.sleepWakeUps(1)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap on the night reads out that moment, the same spot again brings the averages back',
        (tester) async {
      final night = _night(0);
      fit.healthNights[_key(0)] = night;
      _keep(HealthMetric.heartRate, _every(10, 0, (i) => i == 15 ? 88 : 60, to: 400));
      _keep(HealthMetric.spo2, _every(30, 0, (i) => i == 5 ? 93 : 97, to: 400));
      await _open(tester, _NightHost(night));
      final plot = tester.getRect(find.byType(GraphTouch));
      final spot = Offset(plot.left + plot.width * 2 / 6, plot.center.dy);
      expect(find.text('61 ${t.healthBpm}'), findsOneWidget);
      await tester.tapAt(spot);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('88 ${t.healthBpm}'), findsOneWidget, reason: 'half past two');
      expect(find.text('93%'), findsOneWidget);
      expect(find.text(t.sleepWakeUps(1)), findsNothing);
      await tester.tapAt(spot + const Offset(4, 0));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('61 ${t.healthBpm}'), findsOneWidget);
      expect(find.text(t.sleepWakeUps(1)), findsOneWidget);
      await tester.tapAt(Offset(plot.right - 0.5, plot.center.dy));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('61 ${t.healthBpm}'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with motion turned off the graph changes at once', (tester) async {
      final night = _night(0);
      _keep(HealthMetric.heartRate, _every(10, 0, (_) => 60, to: 400));
      await _open(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: _NightHost(night),
          ),
        ),
      );
      await tester.tap(find.text(t.healthHeartRate));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      expect(fit.nightLinesOn, {HealthMetric.heartRate});
    });

    testWidgets('a stage picked on the sleep page is the one in the week too', (tester) async {
      for (var i = 0; i < 4; i++) {
        fit.healthNights[_key(i)] = _night(i);
      }
      fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(fit.healthNights);
      fit.healthShown.add(HealthMetric.sleep);
      late BuildContext ctx;
      await _open(tester, Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }), size: const Size(384, 1200));
      showSleepSheet(ctx);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.weekAvg('5:40')), findsOneWidget);
      expect(find.text('5:40'), findsNWidgets(6), reason: 'the big number, All and the four nights');
      await tester.tap(find.text(t.sleepStageRem));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.weekAvg('1:40')), findsOneWidget);
      expect(find.text('1:40'), findsNWidgets(5), reason: 'the button and the four nights');
      expect(tester.takeException(), isNull);
    });

    testWidgets('odd readings and odd nights never break a graph', (tester) async {
      final luck = math.Random(11);
      for (var round = 0; round < 40; round++) {
        final long = const [1, 9, 40, 300, 700, 1400][round % 6];
        final start = _at(1, 12 + luck.nextInt(12), luck.nextInt(60)).add(Duration(seconds: luck.nextInt(60)));
        final parts = <SleepPart>[];
        for (var at = start; at.isBefore(start.add(Duration(minutes: long))) || parts.isEmpty;) {
          final next = at.add(Duration(seconds: 20 + luck.nextInt(40 * 60)));
          parts.add((start: at, end: next, stage: SleepStage.values[luck.nextInt(SleepStage.values.length)]));
          at = next.add(Duration(seconds: luck.nextInt(3) == 0 ? luck.nextInt(900) : 0));
        }
        final night = SleepNight(start: start, end: parts.last.end, parts: parts);
        fit.healthReadings.clear();
        for (final m in HealthState.nightLines) {
          final all = <VitalReading>[
            for (var at = start.subtract(const Duration(minutes: 5));
                at.isBefore(night.end) && luck.nextInt(60) != 0;
                at = at.add(Duration(seconds: 1 + luck.nextInt(round.isEven ? 90 : 7000))))
              (at: at, value: round % 5 == 0 ? 50 : 1 + luck.nextInt(m == HealthMetric.heartRate ? 239 : 100).toDouble()),
          ];
          if (all.isNotEmpty) _keep(m, all);
        }
        fit.nightLinesOn
          ..clear()
          ..addAll([for (final m in HealthState.nightLines) if (luck.nextBool()) m]);
        final only = const [null, ...kSleepOrder][luck.nextInt(5)];
        await _open(tester, _NightHost(night, only: only));
        final plot = tester.getRect(find.byType(GraphTouch));
        for (var i = 0; i < 4; i++) {
          fit.toggleNightLine(HealthState.nightLines[luck.nextInt(3)]);
          await tester.pump(Duration(milliseconds: 40 + luck.nextInt(300)));
          await tester.tapAt(Offset(plot.left + plot.width * luck.nextDouble(), plot.center.dy));
          await tester.pump(const Duration(milliseconds: 350));
        }
        for (final m in HealthState.nightLines) {
          final readings = fit.readingsOn(m, night.end);
          if (readings.isEmpty) continue;
          await _open(
            tester,
            Center(
              child: SizedBox(
                width: 320,
                child: DayGraph(
                  day: night.end,
                  readings: readings,
                  color: Colors.blue,
                  scale: VitalScale.of(m),
                  band: m == HealthMetric.spo2 ? (95, 100) : null,
                  format: (v) => '$v',
                  picked: readings[luck.nextInt(readings.length)],
                  onPick: (_) {},
                ),
              ),
            ),
          );
        }
        expect(tester.takeException(), isNull, reason: 'round $round');
      }
    });

    testWidgets('a night without readings shows the stages alone', (tester) async {
      fit.healthShown.addAll(HealthMetric.listed);
      fit.nightLinesOn.add(HealthMetric.stress);
      await _open(tester, _NightHost(_night(0)));
      expect(find.text(t.healthOxygen), findsNothing);
      expect(find.text(t.sleepStageRem), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (size, text) in [(const Size(384, 832), 1.0), (const Size(320, 640), 1.3), (const Size(360, 700), 2.0)]) {
      testWidgets('everything fits at ${size.width.round()} wide with text ×$text', (tester) async {
        for (var i = 0; i < 10; i++) {
          fit.healthNights[_key(i)] = _night(i);
          (fit.healthByDay[HealthMetric.hrv] ??= {})[_key(i)] = [40.0 + i % 4];
          (fit.healthByDay[HealthMetric.restingHr] ??= {})[_key(i)] = [58.0 + i % 3];
          (fit.healthByDay[HealthMetric.respiration] ??= {})[_key(i)] = [14.5];
          (fit.healthByDay[HealthMetric.activeKcal] ??= {})[_key(i)] = [1234.0 + i];
          (fit.healthByDay[HealthMetric.distance] ??= {})[_key(i)] = [12345.0 + i];
          fit.stepsByDay[_key(i)] = 12000 + i;
        }
        fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(fit.healthNights);
        fit.healthShown.addAll(HealthMetric.listed);
        fit.stepsOn = true;
        _keep(HealthMetric.heartRate, _every(1, 0, (i) => 60.0 + i % 50, to: 300));
        _keep(HealthMetric.spo2, _every(10, 0, (i) => 90.0 + i % 10, to: 300));
        _keep(HealthMetric.stress, _every(10, 0, (i) => 5.0 + i * 3 % 90, to: 300));
        late BuildContext ctx;
        await _open(tester, Builder(builder: (c) {
          ctx = c;
          return const HealthScreen();
        }), size: size, text: text);
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(find.byType(HealthRow), findsNWidgets(HealthMetric.listed.length));
        for (final open in [
          () => showSleepSheet(ctx),
          () => showStepsSheet(ctx),
          for (final m in HealthMetric.listed) () => showHealthDetail(ctx, m),
        ]) {
          open();
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
          Navigator.of(ctx).pop();
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(seconds: 1));
        }
      });
    }
  });
}
