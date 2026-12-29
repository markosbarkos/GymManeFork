import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/measure.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/progress_screen.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:gymmane/screens/pressure_screen.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/workout_import.dart';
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

  Map<String, dynamic> entry(String key, double value, {int daysAgo = 0, Map<String, dynamic> more = const {}}) =>
      {'d': DateTime.now().subtract(Duration(days: daysAgo)).toIso8601String(), 'k': key, 'v': value, ...more};

  test('blood pressure keeps the whole reading, the pulse and several a day', () {
    final morning = DateTime.now().subtract(const Duration(hours: 3));
    fit.addPressure(128, 84, pulse: 66, note: 'after coffee', date: morning);
    fit.addPressure(118, 76);
    expect([for (final m in fit.measureHistory('bp')) fit.pressureLabel(m)], ['118/76 mmHg', '128/84 mmHg · 66 bpm']);
    fit.persistNow();
    fit.measures.clear();
    fit.loadFromStore();
    final first = fit.measureHistory('bp').last;
    expect((first.value, first.low, first.pulse, first.note), (128, 84, 66, 'after coffee'));
    fit.deleteMeasure(first);
    expect(fit.measureHistory('bp'), hasLength(1));
    fit.addPressure(0, 80);
    expect(fit.measureHistory('bp'), hasLength(1), reason: 'junk is turned away');
  });

  test('body fat from an import stays a percentage in kg and in lb', () {
    fit.importParsedWeights([ParsedWeight(DateTime.now(), 80, fat: 14.23)]);
    for (final units in ['kg', 'lb']) {
      fit.setUnits(units);
      expect(fit.bodyfatLabel(fit.measureHistory('bodyfat').single.value), '14.2 %');
    }
  });

  test('tape measurements saved before load without a trace, and stay in the file', () {
    final tape = [entry('waist', 82.5, daysAgo: 2), entry('arm', 36.5, daysAgo: 1, more: {'l': 36.0, 'r': 37.0}), entry('c1x', 17)];
    fit.addPressure(120, 80);
    final saved = {
      ...fit.toJson(),
      'measures': [...tape, entry('bodyfat', 15), entry('bp', 121, daysAgo: 1, more: {'lo': 79.0})],
      'customMeasures': [{'id': 'c1x', 'n': 'Wrist'}],
      'measureEvery': 14,
      'measureSides': ['arm'],
    };
    fit.resetAllData();
    fit.applyBackup(saved);
    expect(fit.measures.map((m) => m.key).toSet(), {'bodyfat', 'bp'});
    final again = (fit.toJson()['measures'] as List).cast<Map<String, dynamic>>();
    expect([for (final t in tape) again.any((m) => mapEquals(m, t))], [true, true, true]);
    fit.resetAllData();
    expect(fit.toJson()['measures'], isEmpty, reason: 'deleting everything takes them too');
  });

  test('blood pressure levels follow the AHA bands', () {
    expect(bpLevel(118, 76), BpLevel.normal);
    expect(bpLevel(124, 78), BpLevel.elevated);
    expect(bpLevel(118, 82), BpLevel.stage1);
    expect(bpLevel(134, 70), BpLevel.stage1);
    expect(bpLevel(142, 85), BpLevel.stage2);
    expect(bpLevel(120, 92), BpLevel.stage2);
    expect(bpLevel(185, 100), BpLevel.crisis);
  });

  test('the pressure page joins your readings and Health Connect in time order', () {
    final now = DateTime.now();
    fit.addPressure(128, 84, pulse: 66, note: 'after coffee', date: now.subtract(const Duration(days: 1)));
    fit.addPressure(118, 76, date: now);
    fit.healthByDay[HealthMetric.bloodPressure] = {
      HealthMetrics.dayKey(now.subtract(const Duration(days: 3))): [130, 85],
      HealthMetrics.dayKey(now.subtract(const Duration(days: 2))): [125],
    };
    final all = bpReadings();
    expect(all.map((r) => '${r.sys}/${r.dia}').toList(), ['130/85', '128/84', '118/76']);
    expect(all.first.synced, isTrue);
    expect(all[1].pulse, 66);
    expect(all[1].note, 'after coffee');
    expect(all.last.own, isNotNull);
    fit.healthByDay.clear();
  });

  testWidgets('the weight sheet shows the last 10 weigh-ins, body fat beside them and a way to see all', (tester) async {
    final now = DateTime.now();
    for (var d = 0; d < 14; d++) {
      fit.bodyweight.add(BodyweightEntry(now.subtract(Duration(days: d * 3)), 80 + d * 0.1));
    }
    fit.measures.add(BodyMeasure(now, 'bodyfat', 18));
    await tester.binding.setSurfaceSize(const Size(700, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => showBodyweightSheet(c), child: const Text('open')))),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(BodyweightRow), findsNWidgets(10));
    expect(find.textContaining(t.measureBodyfat), findsOneWidget);
    expect(find.text(sentenceCase(t.logBodyweight)), findsOneWidget);
    expect(find.text('${t.healthSeeAll} · 14'), findsOneWidget);
    await tester.ensureVisible(find.text('${t.healthSeeAll} · 14'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${t.healthSeeAll} · 14'));
    await tester.pumpAndSettle();
    expect(find.byType(BodyweightRow), findsNWidgets(24));
    fit.bodyweight.clear();
    fit.measures.clear();
  });
}
