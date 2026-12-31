import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/history_screen.dart';
import 'package:gymmane/screens/workout_view_screen.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/heart_rate.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/band_sheet.dart';
import 'package:gymmane/widgets/day_graph.dart';
import 'package:gymmane/widgets/workout_heart.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _heart = HealthMetric.heartRate;

DateTime _at(int ago, int hour, [int minute = 0]) {
  final n = todayDate();
  return DateTime(n.year, n.month, n.day - ago, hour, minute);
}

LoggedSession _lift({int? hrAvg, int? hrMax, int? kcal, BandHeart band = BandHeart.all}) => LoggedSession(
      _at(1, 19),
      3600,
      [LoggedExercise('barbell-bench-press', 'Bench press', 'chest', [LoggedSet(8, 60)])],
      hrAvg: hrAvg,
      hrMax: hrMax,
      kcal: kcal,
      band: band,
    );

Future<void> _open(WidgetTester tester, Widget child, {double text = 1}) async {
  tester.view.physicalSize = const Size(384, 1400) * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Scaffold(body: child)));
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
  });

  group('the heart rate of a workout', () {
    testWidgets('shows its graph, average, highest and calories', (tester) async {
      final s = _lift(hrAvg: 126, hrMax: 158, kcal: 402);
      fit.sessions.add(s);
      fit.healthShown.add(_heart);
      fit.healthReadings[_heart] = [
        for (var m = 0; m <= 60; m += 5) (at: _at(1, 18, m), value: m == 30 ? 158.0 : 120.0 + m / 10),
      ];
      fit.viewedSession = s;
      await _open(tester, const WorkoutViewScreen());
      expect(find.byType(WorkoutHeart), findsOneWidget);
      expect(find.byType(DayGraph), findsOneWidget);
      for (final text in ['126', '158', '402', 'Mi Band']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final graph = find.byType(DayGraph);
      await tester.tapAt(tester.getTopLeft(graph) + const Offset(10, 60));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.widget<DayGraph>(graph).picked!.at, _at(1, 18));
      expect(tester.takeException(), isNull);
    });

    testWidgets('has no graph when there are only two numbers, and no card without any', (tester) async {
      final s = _lift(hrAvg: 131, hrMax: 170, band: BandHeart.none);
      fit.sessions.add(s);
      fit.viewedSession = s;
      await _open(tester, const WorkoutViewScreen(), text: 1.4);
      expect(find.byType(WorkoutHeart), findsOneWidget);
      expect(find.byType(DayGraph), findsNothing);
      expect(find.text('Mi Band'), findsNothing, reason: 'this one was measured live');
      s.hrAvg = null;
      await _open(tester, WorkoutViewScreen(key: UniqueKey()));
      expect(find.byType(WorkoutHeart), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows in the history too', (tester) async {
      await _open(tester, WorkoutHistoryCard(session: _lift(hrAvg: 126, hrMax: 158, kcal: 402)));
      expect(find.textContaining('126', findRichText: true), findsOneWidget);
      expect(find.textContaining('402 kcal', findRichText: true), findsOneWidget);
    });
  });

  group('the graph over a stretch of time', () {
    test('marks round times inside it', () {
      final hour = GraphSpan.between(_at(1, 18, 7), _at(1, 19, 9));
      expect(hour.marks, [_at(1, 18, 20), _at(1, 18, 40), _at(1, 19)]);
      expect(GraphSpan.between(_at(1, 18), _at(1, 18, 12)).marks, [_at(1, 18, 5), _at(1, 18, 10)]);
      expect(GraphSpan.between(_at(1, 8), _at(1, 20)).marks.length, 3);
      expect((hour.partOf(_at(1, 18, 38)), hour.partOf(_at(1, 5)), hour.partOf(_at(1, 23))), (0.5, 0.0, 1.0));
      expect(hour.timeAt(0.5), _at(1, 18, 38));
    });

    test('a whole day is the same as before', () {
      final day = GraphSpan.day(_at(1, 9), DateTime.now());
      expect((day.from, day.until), (_at(1, 0), _at(0, 0)));
      expect(day.marks, [_at(1, 0), _at(1, 6), _at(1, 12), _at(1, 18)]);
    });
  });

  group('the band page', () {
    void signedIn() {
      fit.xiaomiOn = true;
      fit.xiaomi.at = DateTime.now();
      fit.xiaomi.days[HealthMetric.stress] = {HealthMetrics.dayKey(_at(0, 0)): [30, 10, 50]};
      fit.xiaomi.last['stress'] = DateTime.now();
      fit.xiaomiLanded();
    }

    Future<void> openBand(WidgetTester tester) async {
      await _open(tester, Builder(builder: (context) {
        return TextButton(onPressed: () => showBandSheet(context), child: const Text('open'));
      }));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('a missing number tells where to turn it on, once asked', (tester) async {
      signedIn();
      await openBand(tester);
      expect(find.textContaining('swipe up'), findsNothing);
      await tester.tap(find.text('HRV'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('On the band: Sleep › swipe up › Sleep HRV'), findsOneWidget);
      await tester.tap(find.text('Breathing'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('On the band: Sleep › swipe up › Breathing rate monitoring'), findsOneWidget);
      await tester.tap(find.text('Breathing'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('swipe up'), findsNothing);
      await tester.tap(find.text('Stress').first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('swipe up'), findsNothing, reason: 'that one is already there');
      expect(tester.takeException(), isNull);
    });

    testWidgets('live heart rate goes from pairing to a number', (tester) async {
      final calls = <String>[];
      const channel = MethodChannel('gymmane/strap');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'pair') await Future<void>.delayed(const Duration(milliseconds: 200));
        return switch (call.method) {
          'canPair' || 'permission' || 'available' || 'granted' || 'start' => true,
          'pair' => {'id': 'AA:BB', 'name': 'Smart Band 11'},
          _ => null,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await HeartStrap.init();
      signedIn();
      await openBand(tester);
      expect(fit.strapLook, isTrue);
      expect(find.text('On the band: Settings › Share HR'), findsOneWidget);
      await tester.tap(find.text('Connect'));
      await tester.tap(find.text('Connect'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls.where((c) => c == 'pair'), hasLength(1), reason: 'QA-193 two quick taps ask the phone once');
      expect((fit.strapId, fit.strapName), ('AA:BB', 'Smart Band 11'));
      expect(find.text('Connecting…'), findsOneWidget);
      HeartRate.strap.bpm.value = 77;
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('77 bpm now'), findsOneWidget);
      HeartRate.strap.bpm.value = null;
      await tester.pump(const Duration(seconds: 13));
      expect(find.text('On the band: Settings › Share HR'), findsOneWidget);
      Navigator.of(tester.element(find.text('Live heart rate'))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(fit.strapLook, isFalse, reason: 'the band is only listened to while the page is open');
      expect(tester.takeException(), isNull);
    });
  });
}
