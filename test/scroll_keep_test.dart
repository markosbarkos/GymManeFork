import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('volver de un ejercicio deja la lista donde estaba', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => Store.instance.init());
    fit.resetAllData();
    fit.onboarded = true;
    fit.goExercises();
    await tester.pumpWidget(const GymManeApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }

    final list = find.byKey(const PageStorageKey('exercises'));
    double offset() => tester
        .state<ScrollableState>(find.descendant(of: find.byKey(const PageStorageKey('exercises')), matching: find.byType(Scrollable)))
        .position
        .pixels;
    await tester.drag(list, const Offset(0, -2500));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    final before = offset();
    expect(before, greaterThan(1000));

    fit.openExercise(fit.exercisesFiltered.first.id);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    fit.closeExerciseDetail();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    final after = offset();
    expect(after, closeTo(before, 1));
  });

  testWidgets('progress comes back on the same span and the same spot', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => Store.instance.init());
    fit.resetAllData();
    fit.onboarded = true;
    final now = DateTime.now();
    for (var d = 1; d < 30; d++) {
      fit.sessions.insert(0, LoggedSession(now.subtract(Duration(days: d)), 1800, [
        LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(8, 60)]),
      ]));
    }
    fit.resetRoute('home');
    fit.goProgress();
    await tester.pumpWidget(const GymManeApp());
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    await settle();
    String total() => [for (final x in tester.widgetList<RichText>(find.byType(RichText)).take(16)) x.text.toPlainText()].join('|');
    final week = total();
    await tester.tap(find.text('Month'));
    await settle();
    final month = total();
    expect(month, isNot(week));
    final page = find.byKey(const PageStorageKey('progress'));
    double offset() => tester.state<ScrollableState>(find.descendant(of: page, matching: find.byType(Scrollable)).first).position.pixels;
    await tester.drag(page, const Offset(0, -400));
    await settle();
    final before = offset();
    expect(before, greaterThan(100));

    for (final leave in [fit.goHistory, fit.goTimeline, fit.goRecovery]) {
      leave();
      await settle();
      expect(fit.route, isNot('progress'));
      await tester.binding.handlePopRoute();
      await settle();
      expect(fit.route, 'progress');
      expect(offset(), closeTo(before, 1));
      await tester.drag(page, const Offset(0, 2000));
      await settle();
      expect(total(), month, reason: 'still the month');
      await tester.drag(page, const Offset(0, -400));
      await settle();
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
