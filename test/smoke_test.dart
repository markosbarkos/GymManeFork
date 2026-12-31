import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/share_sheet.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_colors.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/share_cards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    fit.onboarded = true;
    fit.session = null;
    fit.sessions
      ..clear()
      ..add(LoggedSession(DateTime.now(), 1800, [
        LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [
          LoggedSet(10, 60),
          LoggedSet(8, 65),
        ]),
      ]));
  });

  Future<void> visit(WidgetTester tester, String route) async {
    fit.route = route;
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull, reason: 'la pantalla $route reventó');
  }

  for (final route in const [
    'home',
    'progress',
    'exercises',
    'settings',
    'preferences',
    'routines',
    'tools',
    'train',
    'about',
    'notes',
    'note-edit',
    'timeline',
  ]) {
    testWidgets('$route draws without blowing up', (tester) async {
      await visit(tester, route);
    });
  }

  testWidgets('the share sheet builds a card for every kind', (tester) async {
    for (final kind in ShareKind.values) {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: Center(child: ShareCard(kind: kind, gc: GymColors.dark))),
      ));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: 'la lámina $kind reventó');
    }
  });

  testWidgets('QA-124 the kinds of the share sheet can be changed as fast as you like', (tester) async {
    tester.view.physicalSize = const Size(384, 832);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(body: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        }))));
    showShareSheet(ctx).ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    for (final kind in [t.shareBody, t.shareStreak, t.shareBody, t.shareStreak]) {
      await tester.tap(find.text(kind).first);
      await tester.pump(const Duration(milliseconds: 90));
      expect(tester.takeException(), isNull, reason: kind);
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<ShareCard>(find.byType(ShareCard)).kind, ShareKind.streak);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('the exercise detail opens on a real exercise', (tester) async {
    fit.activeExerciseId = 'EIeI8Vf';
    await visit(tester, 'exercise-detail');
  });

}
