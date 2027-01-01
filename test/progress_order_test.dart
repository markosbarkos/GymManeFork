import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/body_map.dart';
import 'package:gymmane/widgets/charts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final bench = kExercises.firstWhere((e) => e.name == 'Barbell Bench Press');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
  });

  void logSessions() {
    for (var i = 1; i <= 6; i++) {
      fit.sessions.add(LoggedSession(
        DateTime.now().subtract(Duration(days: i * 3)),
        3600,
        [
          LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(8, 70)]),
        ],
      ));
    }
  }

  Future<void> pumpTall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 12000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
  }

  Future<double> yOf(WidgetTester tester, String text) async {
    final finder = find.text(text);
    expect(finder, findsWidgets, reason: 'no se encontró "$text"');
    return tester.getTopLeft(finder.first).dy;
  }

  testWidgets('time comes first, then the body, the grid, strength and body', (tester) async {
    logSessions();
    fit.route = 'progress';
    await pumpTall(tester);
    await tester.pumpAndSettle();

    final time = await yOf(tester, t.weekTab);
    final body = tester.getTopLeft(find.byType(BodyTintMap)).dy;
    final grid = await yOf(tester, t.gridWeeks(12));
    final strength = await yOf(tester, t.progressStrength);
    final last = await yOf(tester, t.progressBody);

    expect([time, body, grid, strength, last], orderedEquals([time, body, grid, strength, last]..sort()));
    expect(find.text(t.setupTitle), findsNothing, reason: 'the guide is only for the first workout');
  });

  testWidgets('a fresh install leads with what to fill in and still shows the empty grid', (tester) async {
    fit.route = 'progress';
    await pumpTall(tester);
    await tester.pumpAndSettle();

    final setup = await yOf(tester, t.setupTitle);
    final time = await yOf(tester, t.weekTab);

    expect(setup, lessThan(time));
    expect(find.text(t.gridWeeks(12)), findsOneWidget, reason: 'la rejilla vacía invita a rellenarla');
    expect(find.text(t.progressStrength), findsNothing, reason: 'no records yet');
  });

  testWidgets('QA-455 the strength page says the pounds that were lifted, without decimals nobody typed', (tester) async {
    fit.setUnits('lb');
    addTearDown(() => fit.setUnits('kg'));
    final raise = kExercises.firstWhere((e) => e.name == 'Dumbbell Rear Lateral Raise');
    final calf = kExercises.firstWhere((e) => e.name == 'Dumbbell Single Leg Calf Raise');
    for (var day = 6; day > 0; day--) {
      fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: day)), 900, [
        for (final (e, lb) in [(raise, day > 3 ? 2.5 : 5.0), (calf, day > 3 ? 12.5 : 17.5), (bench, 135.0)])
          LoggedExercise(e.id, e.name, e.primary, [LoggedSet(8, fit.fromShownFor(e.id, lb))]),
      ]));
    }
    fit
      ..persistNow()
      ..route = 'progress';
    await pumpTall(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.progressStrength));
    await tester.pumpAndSettle();
    List<String> said() => [
          for (final w in tester.widgetList<RichText>(find.byType(RichText)))
            if (w.text.toPlainText() case final s when RegExp(r'^\+?[\d.]+ lb$').hasMatch(s)) s,
        ];
    for (final (e, best, gain) in [(raise, '5 lb', '+2.5 lb'), (calf, '17.5 lb', '+5 lb'), (bench, '135 lb', null)]) {
      fit.setStrengthExercise(e.id);
      await tester.pumpAndSettle();
      final all = said();
      expect(all.first, best, reason: '$all');
      expect(all, containsAll(['5 lb', '17.5 lb', '135 lb', ?gain]), reason: '$all');
      final right = {'5 lb', '17.5 lb', '135 lb', '+2.5 lb', '+5 lb', if (DateTime.now().day == 1) '0 lb'};
      expect(all.where((s) => !right.contains(s)), isEmpty, reason: '$all');
    }
  });

  test('QA-455b help of a machine in pounds stays the number that was typed', () {
    fit.setUnits('lb');
    addTearDown(() => fit.setUnits('kg'));
    final help = kExercises.firstWhere((e) => fit.isAssisted(e.id));
    for (final (ago, lb) in [(2, 52.5), (1, 17.5)]) {
      fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: ago)), 900,
          [LoggedExercise(help.id, help.name, help.primary, [LoggedSet(8, fit.fromShownFor(help.id, lb))])]));
    }
    fit.persistNow();
    for (final all in [
      fit.exerciseSeries(help.id, TrendKind.top),
      fit.exerciseTrend(help.id),
      fit.oneRmByDay(help.id),
    ]) {
      expect([for (final p in all) fit.weightValueFor(help.id, p.value)], ['52.5', '17.5']);
    }
  });

  testWidgets('the weight scale shows clean numbers, not float noise', (tester) async {
    final labels = <String>[];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: SizedBox(
        width: 200,
        child: ChartScale(
          bounds: niceBounds([61.9, 62.2, 62.6]),
          stops: (0.15, 0.85),
          label: (v) => (labels..add('$v')).last,
          child: const SizedBox(height: 40),
        ),
      ),
    ));
    expect(labels, isNotEmpty);
    expect(labels.every((l) => l.length <= 5), isTrue, reason: '$labels');
  });
}
