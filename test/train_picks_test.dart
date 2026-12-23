import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/screens/exercise_picker.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

Future<void> open(WidgetTester tester, List<String> muscles) async {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = const Size(780, 1688);
  addTearDown(tester.view.reset);
  fit.resetAllData();
  fit.onboarded = true;
  fit.startWorkout(muscles);
  fit.trainContinue();
  await tester.pumpWidget(const GymManeApp());
  await tester.pumpAndSettle();
}

void main() {
  tearDown(fit.resetAllData);

  testWidgets('the workout is ready as soon as the muscles are picked', (tester) async {
    await open(tester, ['chest', 'triceps']);
    expect(find.text('Chest and triceps'), findsOneWidget);
    expect(fit.sessionPicks, hasLength(5));
    expect(find.textContaining('5 exercises · '), findsOneWidget);
    for (final id in fit.sessionPicks) {
      expect(find.text(fit.exerciseById(id)!.name), findsOneWidget);
    }
    expect(find.textContaining('3 × '), findsNWidgets(5));
    await tester.tap(find.text('Easy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 × '), findsNWidgets(5));
  });

  testWidgets('the arrows change one exercise for a similar one', (tester) async {
    await open(tester, ['chest']);
    final first = fit.sessionPicks.first;
    await tester.tap(find.byIcon(PhosphorIconsRegular.arrowsLeftRight).first);
    await tester.pumpAndSettle();
    expect(fit.sessionPicks.first, isNot(first));
    expect(fit.exerciseById(fit.sessionPicks.first)!.primary, 'chest');
    expect(fit.sessionPicks.toSet(), hasLength(fit.sessionPicks.length));
  });

  testWidgets('a tap on an exercise shows what to use instead, or takes it out', (tester) async {
    await open(tester, ['chest']);
    final first = fit.exerciseById(fit.sessionPicks.first)!;
    final many = fit.sessionPicks.length;
    await tester.tap(find.text(first.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(fit.sessionPicks, hasLength(many - 1));
    expect(find.text(first.name), findsNothing);
  });

  testWidgets('Add exercise lists the picked muscles first and adds as many as you like', (tester) async {
    await open(tester, ['triceps', 'forearm']);
    final many = fit.sessionPicks.length;
    await tester.scrollUntilVisible(find.text('Add exercise'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Add exercise'));
    await tester.pumpAndSettle();
    final pool = fit.pickPool();
    expect(['triceps', 'forearm'], contains(pool.first.primary));
    final free = pool.firstWhere((e) => !fit.isPicked(e.id));
    await tester.enterText(find.byType(TextField).last, free.name);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PickRow, free.name));
    await tester.pumpAndSettle();
    expect(fit.isPicked(free.id), true);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(fit.sessionPicks, hasLength(many + 1));
  });
}
