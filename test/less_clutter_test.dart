import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/settings_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/ui_kit.dart' show Pressable;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
  });

  Future<void> open(WidgetTester tester, String route, {bool still = true}) async {
    tester.view.physicalSize = const Size(1170, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    fit.route = route;
    await tester.pumpWidget(const GymManeApp());
    if (still) await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('settings are six pages, without a beta or a support page', (tester) async {
    await open(tester, 'preferences');
    for (final id in ['general', 'training', 'alerts', 'home', 'data', 'about']) {
      expect(find.text(SettingsScreen.sectionTitleOf(id)), findsOneWidget, reason: id);
    }
    expect(find.text('Beta'), findsNothing);
  });

  testWidgets('the rarely used rows wait behind "More options"', (tester) async {
    await open(tester, 'preferences/training');
    expect(find.text(t.restTimer), findsOneWidget);
    expect(find.text(t.miniRest), findsNothing);
    await tester.tap(find.text(t.moreOptions).first);
    await tester.pumpAndSettle();
    expect(find.text(t.miniRest), findsOneWidget);
    await tester.tap(find.text(t.fewerOptions));
    await tester.pumpAndSettle();
    expect(find.text(t.miniRest), findsNothing);
  });

  testWidgets('searching for a hidden row opens it', (tester) async {
    await open(tester, 'preferences');
    await tester.tap(find.bySemanticsLabel(t.settingsSearch));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), t.dayStartSetting);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(Pressable), matching: find.text(t.dayStartSetting)).first);
    await tester.pumpAndSettle();
    expect(fit.route, 'preferences/general');
    expect(find.text(t.dayStartSetting), findsOneWidget);
  });

  testWidgets('recovery is a switch under Home', (tester) async {
    await open(tester, 'preferences/home');
    final was = fit.recoveryOn;
    await tester.tap(find.text(t.recoveryTitle));
    await tester.pumpAndSettle();
    expect(fit.recoveryOn, !was);
    fit.setRecoveryOn(was);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('about credits the original app', (tester) async {
    await open(tester, 'about');
    expect(find.text(t.basedOnGymmane), findsOneWidget);
    expect(find.text('markosbarkos/GymManeFork'), findsOneWidget);
  });

  testWidgets('nutrition does not invent a body weight', (tester) async {
    await open(tester, 'nutrition', still: false);
    await tester.tap(find.text(t.weekAverage));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Weight'), findsOneWidget);
    expect(find.textContaining(' kg'), findsNothing);
    fit.addBodyweight(82);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('82 kg'), findsOneWidget);
  });

  test('changing the weight in the profile is a weigh-in everywhere', () {
    fit.addBodyweight(80);
    fit.bodyweight[0] = BodyweightEntry(DateTime.now().subtract(const Duration(days: 3)), 80);
    fit.updateProfile(weightDelta: 0.5);
    fit.updateProfile(weightDelta: 0.5);
    expect(fit.bodyweight.length, 2, reason: 'two taps in a row are one weigh-in');
    expect(fit.latestBodyweight!.kg, 81);
    expect(fit.nutritionWeightKg, 81);
    expect(fit.calWeight, 81);
  });
}
