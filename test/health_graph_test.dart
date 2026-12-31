import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/screens/night_screen.dart';
import 'package:gymmane/screens/trend_screen.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/vital_scale.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/day_graph.dart';
import 'package:gymmane/screens/health_screen.dart';
import 'package:gymmane/widgets/health_cards.dart';
import 'package:gymmane/widgets/sleep_graph.dart';
import 'package:gymmane/widgets/sleep_sheet.dart';
import 'package:gymmane/widgets/steps_card.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:gymmane/widgets/vital_sheet.dart';
import 'package:gymmane/widgets/vital_zones.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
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

final _clockChange = [for (var d = 0; d < 7; d++) _at(d - 1, 0).difference(_at(d, 0)).inHours].any((h) => h != 24);

String _key(int ago) => HealthMetrics.dayKey(_at(ago, 0));

Finder _weekday(int ago) {
  String letter(int d) => t.weekdayInitial(_at(d, 0).weekday);
  return find.text(letter(ago)).at([for (var d = 6; d > ago; d--) letter(d)].where((l) => l == letter(ago)).length);
}

SleepNight _night(int ago, {List<SleepSpan> naps = const []}) {
  final start = _at(ago, 0, 30), end = _at(ago, 6, 30);
  final asleep = naps.fold(0, (n, s) => n + s.end.difference(s.start).inMinutes);
  return SleepNight(start: start, end: end, naps: naps, napMinutes: asleep, parts: [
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

class _NightHost extends StatelessWidget {
  const _NightHost(this.night, {this.full = false});

  final SleepNight night;
  final bool full;

  @override
  Widget build(BuildContext context) => Center(
        child: ListenableBuilder(
          listenable: fit,
          builder: (context, _) => Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              height: full ? 300 : null,
              child: SleepGraph(night: night, back: Colors.black, full: full),
            ),
            NightPicks(night: night),
          ]),
        ),
      );
}

final _nightPaint = find.descendant(of: find.byType(SleepGraph), matching: find.byType(CustomPaint));

Future<void> _choose(WidgetTester tester, String name) async {
  await tester.tap(find.text(name));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> _tapDay(WidgetTester tester, int ago) async {
  final graph = find.byType(GraphTouch).last;
  await tester.ensureVisible(graph);
  await tester.pump(const Duration(seconds: 1));
  final box = tester.getRect(graph);
  await tester.tapAt(Offset(box.left + box.width * (6.5 - ago) / 7, box.center.dy));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() => group('graphs', _tests, skip: _clockChange ? 'the clocks change this week' : null);

void _tests() {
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
      expect(phone.asked, [for (final m in kNightLines) (m, _at(5, 0), _at(3, 0))]);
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

    test('the line under the night is still there next time, the picked stages are not', () {
      expect((fit.nightLine, fit.nightStages.isEmpty), (HealthMetric.heartRate, true));
      expect(fit.healthJson().containsKey('nightLine'), isFalse);
      for (final (tapped, now) in [
        (HealthMetric.spo2, HealthMetric.spo2),
        (HealthMetric.stress, HealthMetric.stress),
        (HealthMetric.stress, null),
        (HealthMetric.heartRate, HealthMetric.heartRate),
        (HealthMetric.heartRate, null),
      ]) {
        fit.pickNightLine(tapped);
        fit.pickNightStage(SleepStage.rem);
        expect(fit.nightLine, now);
        fit.persistNow();
        fit.loadFromStore();
        expect((fit.nightLine, fit.nightStages.isEmpty), (now, true));
      }
      for (final odd in ['sleep', 7, null]) {
        fit.loadHealth({'nightLine': odd, 'night': ['rem']});
        expect((fit.nightLine, fit.nightStages.isEmpty), (HealthMetric.heartRate, true));
      }
    });

    test('one stage, more of them, and with the last one all of them again', () {
      fit.pickNightStage(SleepStage.rem);
      expect(fit.nightStages, [SleepStage.rem]);
      fit.pickNightStage(SleepStage.deep);
      expect(fit.nightStages, [SleepStage.rem, SleepStage.deep], reason: 'in the order they were picked');
      fit.pickNightStage(SleepStage.rem);
      expect(fit.nightStages, [SleepStage.deep]);
      fit
        ..pickNightStage(SleepStage.awake)
        ..pickNightStage(SleepStage.rem)
        ..pickNightStage(SleepStage.light);
      expect(fit.nightStages, isEmpty);
      expect(fit.nightLine, HealthMetric.heartRate, reason: 'a stage does not change the line');
    });
  });

  group('the time under the night', () {
    test('runs from falling asleep to waking up, and back from a place to its time', () {
      final axis = NightAxis(_night(0), 360);
      expect(axis.stretches.length, 1);
      expect(axis.x(_at(0, 0, 30)), 0);
      expect(axis.x(_at(0, 3, 30)), 180);
      expect(axis.x(_at(0, 6, 30)), 360);
      expect(axis.x(_at(0, 9)), 360);
      for (final x in [0.0, 90.0, 201.0, 360.0]) {
        expect(axis.x(axis.at(x).$2), closeTo(x, 0.6));
      }
      expect(axis.at(-40).$2, _at(0, 0, 30));
      expect(axis.at(900).$2, _at(0, 6, 30));
    });

    test('keeps a nap to scale and closes up the hours in between', () {
      final early = (start: _at(1, 21), end: _at(1, 21, 36)), late = (start: _at(0, 15), end: _at(0, 16, 12));
      final axis = NightAxis(_night(0, naps: [late, early]), 360);
      expect([for (final s in axis.stretches) s.nap], [true, false, true]);
      final [a, b, c] = axis.stretches;
      double each(NightStretch s) => (s.to - s.from) / s.end.difference(s.start).inMinutes;
      expect(each(a), closeTo(each(b), 1e-9));
      expect(each(c), closeTo(each(b), 1e-9));
      expect(b.from - a.to, closeTo(360 * 0.07, 1e-9));
      expect(c.from - b.to, closeTo(360 * 0.07, 1e-9));
      expect(c.to, closeTo(360, 1e-9));
      expect(axis.at(a.to - 1).$1, a);
      expect(axis.at(a.to + 3).$1, a);
      expect(axis.at(b.from - 3).$1, b);
      expect(axis.x(_at(0, 0, 30)), b.from);
      final alone = NightAxis(_night(0, naps: [late, early]), 360, naps: false);
      expect([for (final s in alone.stretches) (s.nap, s.from, s.to)], [(false, 0, 360)]);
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
      expect(find.byWidgetPredicate((w) => w is FactTile && w.value == t.stressModerate), findsOneWidget);
      expect(find.text('62'), findsNothing, reason: 'a word, never a number');
      expect(find.text(t.breatheMinute), findsNothing);
      expect(find.text(t.clockTime(_at(0, 0, 3))), findsOneWidget);
      expect(find.text(t.clockTime(_at(0, 0, 5))), findsWidgets, reason: 'the newest of the lowest ones');
      await _tapDay(tester, 2);
      expect(find.text('44'), findsNothing);
      expect(find.textContaining(t.shortDate(_at(2, 0))), findsOneWidget);
      expect(find.text(t.stressMild), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('high stress offers one minute of breathing that starts and ends by itself', (tester) async {
      _keep(HealthMetric.stress, _every(1, 0, (i) => 71, to: 6));
      await _sheet(tester, HealthMetric.stress);
      await tester.tap(find.text(t.breatheMinute));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text(t.breathIn), findsOneWidget);
      expect(find.text(t.breathStart), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(t.breathOut), findsOneWidget);
      await tester.pump(const Duration(seconds: 56));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(t.breathDone), findsWidgets);
      expect(fit.recovery.last.sec, inInclusiveRange(60, 63));
      expect(tester.takeException(), isNull);
      fit.recovery.clear();
      await tester.pump(const Duration(milliseconds: 500));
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

    testWidgets('nothing is picked at first, and one line at a time is under the night', (tester) async {
      for (final m in kNightLines) {
        _keep(m, _every(10, 0, (i) => 60.0 + i % 9, to: 400));
      }
      await _open(tester, _NightHost(_night(0)));
      double tall() => tester.getSize(find.byType(SleepGraph)).height;
      List<bool> picked() => [
            for (final name in [
              t.sleepStageDeep,
              t.sleepStageLight,
              t.sleepStageRem,
              t.sleepStageAwake,
              t.healthHeartRate,
              t.healthOxygen,
              t.healthStress,
            ])
              tester.getSemantics(find.text(name)).flagsCollection.isSelected == Tristate.isTrue,
          ];

      expect(picked(), [false, false, false, false, true, false, false]);
      final open = tall();
      await _choose(tester, t.sleepStageRem);
      await _choose(tester, t.healthOxygen);
      expect(picked(), [false, false, true, false, false, true, false]);
      expect(tall(), open);
      await _choose(tester, t.healthOxygen);
      expect(picked(), [false, false, true, false, false, false, false]);
      expect(tall(), open - 104, reason: 'no line, no empty space for one');
      await _choose(tester, t.healthStress);
      await _choose(tester, t.sleepStageRem);
      expect(picked(), [false, false, false, false, false, false, true]);
      expect(tall(), open);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap on the night reads out that moment, the same spot again takes it away', (tester) async {
      _keep(HealthMetric.heartRate, _every(10, 0, (i) => i == 15 ? 88 : 60, to: 400));
      await _open(tester, _NightHost(_night(0)));
      final plot = tester.getRect(find.byType(GraphTouch));
      Future<void> tap(double x) async {
        await tester.tapAt(Offset(plot.left + x, plot.center.dy));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
      }

      Matcher words(int n) => paintsExactlyCountTimes(#drawParagraph, n);
      expect(_nightPaint, words(4), reason: 'both times, the highest and the lowest');
      await tap(plot.width / 3);
      expect(_nightPaint, words(7), reason: 'the stage, the time and the heart rate');
      await _choose(tester, t.healthHeartRate);
      expect(_nightPaint, words(4), reason: 'without a line: the times, the stage and the time');
      await _choose(tester, t.healthHeartRate);
      await tap(plot.width / 3 + 4);
      expect(_nightPaint, words(4));
      await tap(plot.width - 1);
      expect(_nightPaint, words(7));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a nap has its own block in the full view only', (tester) async {
      final night = _night(0, naps: [(start: _at(1, 21), end: _at(1, 22, 10))]);
      _keep(HealthMetric.heartRate, _every(10, 0, (i) => i == 3 ? 90 : 60, to: 400));
      Matcher words(int n) => paintsExactlyCountTimes(#drawParagraph, n);
      await _open(tester, _NightHost(night));
      expect(_nightPaint, words(4));
      await _open(tester, _NightHost(night, full: true));
      expect(_nightPaint, words(5), reason: 'the nap has its name under it');
      final plot = tester.getRect(find.byType(GraphTouch));
      await tester.tapAt(plot.topLeft + const Offset(5, 100));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_nightPaint, words(7), reason: 'when the nap was, without a heart rate');
      await tester.tapAt(plot.topRight + const Offset(-5, 100));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_nightPaint, words(8));
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA-196 a nap that new data takes away while it is picked is let go', (tester) async {
      final night = ValueNotifier(_night(0, naps: [(start: _at(1, 21), end: _at(1, 22, 10))]));
      _keep(HealthMetric.heartRate, _every(10, 0, (_) => 60, to: 400));
      await _open(tester, ValueListenableBuilder(valueListenable: night, builder: (_, n, _) => _NightHost(n, full: true)));
      final plot = tester.getRect(find.byType(GraphTouch));
      await tester.tapAt(plot.topLeft + const Offset(5, 100));
      await tester.pump(const Duration(milliseconds: 400));
      for (final naps in [
        [(start: _at(1, 20, 40), end: _at(1, 22, 10))],
        <SleepSpan>[],
      ]) {
        night.value = _night(0, naps: naps);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }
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
      expect(fit.nightLine, isNull);
      expect(_nightPaint, paintsExactlyCountTimes(#drawParagraph, 2));
    });

    Future<BuildContext> openSleep(WidgetTester tester, {Size size = const Size(384, 1200)}) async {
      for (var i = 0; i < 4; i++) {
        fit.healthNights[_key(i)] = _night(i);
      }
      fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(fit.healthNights);
      fit.healthShown.add(HealthMetric.sleep);
      late BuildContext ctx;
      await _open(tester, Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }), size: size);
      showSleepSheet(ctx);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      return ctx;
    }

    testWidgets('the numbers on the sleep page follow the picked stages', (tester) async {
      fit.healthNights[_key(5)] = SleepNight(
        start: _at(5, 0),
        end: _at(5, 6),
        parts: [(start: _at(5, 0), end: _at(5, 6), stage: SleepStage.asleep)],
      );
      await openSleep(tester);
      void shows(String time, String average, String word) {
        expect(find.text(time), findsNWidgets(2), reason: 'the big number and the chosen night in the week');
        expect(find.text(t.sleepAverage(average)), findsOneWidget);
        expect(find.text(word), findsWidgets);
      }

      shows('5:40', '5:44', t.zoneShort);
      await _choose(tester, t.sleepStageRem);
      shows('1:40', '1:40', t.sleepStageRem);
      expect(find.text('29%'), findsOneWidget);
      await _choose(tester, t.sleepStageDeep);
      shows('2:40', '2:40', '${t.sleepStageRem} + ${t.sleepStageDeep}');
      expect(find.text('47%'), findsOneWidget);
      await tester.tap(_weekday(5));
      await tester.pump(const Duration(seconds: 1));
      shows('6:00', '5:44', t.sleepNoStages);
      expect(fit.nightStages, isEmpty, reason: 'nothing to pick from on a night without stages');
      await tester.tap(_weekday(0));
      await tester.pump(const Duration(seconds: 1));
      await _choose(tester, t.sleepStageRem);
      Navigator.of(tester.element(find.byType(SleepGraph))).pop();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await openSleep(tester);
      shows('5:40', '5:44', t.zoneShort);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA-199b "Full view" of the sleep is only there when there is one to show', (tester) async {
      late BuildContext ctx;
      await _open(tester, Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }), size: const Size(384, 1200));
      fit.healthShown.add(HealthMetric.sleep);
      for (final nights in [
        [0],
        [0, 12],
      ]) {
        fit.healthNights.addAll({for (final n in nights) _key(n): _night(n)});
        fit.healthByDay[HealthMetric.sleep] = HealthState.sleepDays(fit.healthNights);
        showSleepSheet(ctx);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(t.trendFullView), nights.length > 1 ? findsOneWidget : findsNothing);
        if (nights.length > 1) {
          await tester.tap(find.text(t.trendFullView));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(TrendScreen), findsOneWidget);
        }
        Navigator.of(ctx).popUntil((r) => r.isFirst);
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('a nap is told in words, with the right one before it', (tester) async {
      fit.healthNights[_key(0)] = _night(0, naps: [(start: _at(1, 21), end: _at(1, 21, 20))]);
      fit.healthNights[_key(1)] = _night(1, naps: [(start: _at(2, 21), end: _at(2, 21, 18))]);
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
      expect(find.text('6:00'), findsNWidgets(2));
      expect(find.text('with a 20 min nap'), findsOneWidget);
      final week = _weekday(1);
      await tester.tap(week);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('with an 18 min nap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the full view turns the phone on its side, and back when it is closed', (tester) async {
      final asked = <List<Object?>>[];
      final messages = tester.binding.defaultBinaryMessenger;
      messages.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') asked.add([...call.arguments as List]);
        return null;
      });
      addTearDown(() => messages.setMockMethodCallHandler(SystemChannels.platform, null));
      const tall = Size(384 * 3, 1200 * 3), flat = Size(1200 * 3, 384 * 3);
      final page = find.byType(NightScreen);
      double seen() => tester
          .widget<AnimatedOpacity>(find.descendant(of: page, matching: find.byType(AnimatedOpacity)).first)
          .opacity;
      Future<void> turn(Size size) async {
        tester.view.physicalSize = size;
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
      }

      await openSleep(tester);
      for (final turns in [true, false]) {
        asked.clear();
        await tester.tap(find.byIcon(PhosphorIconsRegular.arrowsOutSimple));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(asked, [
          ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'],
        ]);
        expect(page, findsOneWidget);
        expect(seen(), 0, reason: 'nothing jumps around while the phone is turning');
        if (turns) {
          await turn(flat);
        } else {
          await tester.pump(const Duration(milliseconds: 700));
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(seen(), 1);
        expect(find.descendant(of: page, matching: find.byType(SleepGraph)), findsOneWidget);
        await tester.tap(find.descendant(of: page, matching: find.byType(RoundBtn)));
        await tester.pump();
        if (turns) {
          expect(asked.last, ['DeviceOrientation.portraitUp']);
          expect(page, findsOneWidget);
          await turn(tall);
        }
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(page, findsNothing);
        expect(asked.last, isEmpty, reason: 'the phone decides again');
        expect(find.byType(SleepGraph), findsOneWidget, reason: 'the page it came from is still there');
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('the back button of the phone closes the full view once, even if the phone never turns back',
        (tester) async {
      await openSleep(tester);
      await tester.tap(find.byIcon(PhosphorIconsRegular.arrowsOutSimple));
      await tester.pump();
      tester.view.physicalSize = const Size(1200 * 3, 384 * 3);
      await tester.pump(const Duration(seconds: 1));
      await tester.binding.handlePopRoute();
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(NightScreen), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.binding.delayed(const Duration(milliseconds: 400));
      expect(tester.binding.hasScheduledFrame, isTrue, reason: 'it closes by itself, without a touch');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(NightScreen), findsNothing);
      expect(find.byType(SleepGraph), findsOneWidget);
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
        final naps = <SleepSpan>[
          for (var i = luck.nextInt(4); i > 0; i--)
            (
              start: start.subtract(Duration(hours: i * 4)),
              end: start.subtract(Duration(minutes: i * 240 - 1 - luck.nextInt(170))),
            ),
          if (luck.nextInt(3) == 0)
            (start: parts.last.end.add(const Duration(hours: 5)), end: parts.last.end.add(const Duration(hours: 6))),
        ];
        final night = SleepNight(start: start, end: parts.last.end, parts: parts, naps: naps);
        fit.healthReadings.clear();
        for (final m in kNightLines) {
          final all = <VitalReading>[
            for (var at = start.subtract(const Duration(minutes: 5));
                at.isBefore(night.end) && luck.nextInt(60) != 0;
                at = at.add(Duration(seconds: 1 + luck.nextInt(round.isEven ? 90 : 7000))))
              (at: at, value: round % 5 == 0 ? 50 : 1 + luck.nextInt(m == HealthMetric.heartRate ? 239 : 100).toDouble()),
          ];
          if (all.isNotEmpty) _keep(m, all);
        }
        await _open(tester, _NightHost(night, full: round % 3 == 0));
        final plot = tester.getRect(find.byType(GraphTouch));
        for (var i = 0; i < 6; i++) {
          i.isEven ? fit.pickNightLine(kNightLines[luck.nextInt(3)]) : fit.pickNightStage(kSleepOrder[luck.nextInt(4)]);
          await tester.pump(Duration(milliseconds: 40 + luck.nextInt(300)));
          await tester.tapAt(Offset(plot.left + plot.width * luck.nextDouble(), plot.center.dy));
          await tester.pump(const Duration(milliseconds: 350));
        }
        for (final m in kNightLines) {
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
      await _open(tester, _NightHost(_night(0)));
      expect(find.text(t.healthHeartRate), findsNothing);
      expect(_nightPaint, paintsExactlyCountTimes(#drawParagraph, 2));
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
        for (final m in HealthMetric.listed) {
          expect(find.text(vitalName(m)), findsOneWidget);
        }
        for (final open in [
          () => showSleepSheet(ctx),
          () => openNight(ctx, todayDate()),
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
