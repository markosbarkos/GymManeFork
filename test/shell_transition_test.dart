import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/home_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/photo_source_sheet.dart';
import 'package:gymmane/widgets/profile_facts.dart';
import 'package:gymmane/widgets/ui_kit.dart' show AppSheet, titleCase;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    fit.onboarded = true;
    fit.session = null;
    fit.sessions.clear();
    fit.resetRoute('home');
  });

  double homeOpacity(WidgetTester tester) {
    final fade = tester.widget<Opacity>(
      find.ancestor(of: find.byType(HomeScreen), matching: find.byType(Opacity)).first,
    );
    return fade.opacity;
  }

  testWidgets('the screen being left is gone before the new one shows up', (tester) async {
    await tester.pumpWidget(const GymManeApp());
    await tester.pump();

    fit.goProgress();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(homeOpacity(tester), 0, reason: 'la pantalla anterior se quedaba de fondo');

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('a first workout and a first meal bring nothing over the page', (tester) async {
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(seconds: 1));
    fit.sessions.add(LoggedSession(DateTime.now(), 1200, [
      LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(10, 60)]),
    ]));
    fit.logQuick('Eggs', const Macros(kcal: 300, protein: 20));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.bySemanticsLabel(titleCase(t.exercises)).last);
    await tester.pump(const Duration(milliseconds: 600));
    expect(fit.route, 'exercises');
    fit.persistNow();
  });

  testWidgets('holding a tab lets the pill slide to another one', (tester) async {
    await tester.pumpWidget(const GymManeApp());
    await tester.pump();

    final home = tester.getCenter(find.bySemanticsLabel(titleCase(t.home)));
    final food = tester.getCenter(find.bySemanticsLabel(t.foodTab));
    final gesture = await tester.startGesture(home);
    await tester.pump(const Duration(milliseconds: 700));
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(home, food, i / 10)!);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(fit.route, 'home');
    await gesture.up();
    await tester.pump();
    expect(fit.route, 'nutrition');
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('QA-122 a sheet that closes late never takes the whole app with it', (tester) async {
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(seconds: 1));
    final home = tester.element(find.byType(HomeScreen));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    showPictureSheet(home).ignore();
    await settle();
    await tester.tap(find.text(t.choosePhoto));
    await settle();
    expect(find.byType(PhotoSourceSheet), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle();
    expect(find.byType(PhotoSourceSheet), findsNothing);
    expect(find.byType(AppSheet), findsOneWidget, reason: 'one Back closes one sheet');

    await tester.tap(find.text(t.choosePhoto));
    await settle();
    Navigator.of(home).popUntil((r) => r.isFirst);
    await settle();
    expect(find.byType(HomeScreen), findsOneWidget);

    Navigator.of(home).pop();
    await settle();
    expect(find.byType(HomeScreen), findsOneWidget, reason: 'the page of the app is never taken away');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
