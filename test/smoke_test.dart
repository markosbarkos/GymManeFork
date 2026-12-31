import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/share_sheet.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_colors.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/dialogs.dart';
import 'package:gymmane/widgets/gym_pass_card.dart';
import 'package:gymmane/widgets/share_cards.dart';
import 'package:gymmane/widgets/ui_kit.dart';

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

  testWidgets('QA-191 1,234.5 in the number window is a number, words are not', (tester) async {
    late BuildContext page;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Scaffold(body: Builder(builder: (c) {
      page = c;
      return const SizedBox();
    }))));
    for (final (typed, value) in const [
      ('1,234.5', 1234.5),
      ('1.234,5', 1234.5),
      ('82,5', 82.5),
      (' 82.5 ', 82.5),
      ('1,234,567.5', 1234567.5),
      ('', null),
      ('NaN', null),
      ('Infinity', null),
    ]) {
      final asked = askNumber(page, title: 'Weight', initial: '80', decimal: true);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), typed);
      await tester.tap(find.text(t.set));
      await tester.pumpAndSettle();
      expect(await asked, value, reason: typed);
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('QA-192 long words on a switch become smaller instead of losing their end', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Center(
        child: SizedBox(
          width: 240,
          child: SegToggle([
            for (final word in ['Short', 'Rather long word', 'Another long word']) SegOption(word, word == 'Short', () {}),
          ]),
        ),
      ),
    ));
    final part = 240 / 3;
    for (final word in ['Short', 'Rather long word', 'Another long word']) {
      expect(tester.getRect(find.text(word)).width, lessThanOrEqualTo(part), reason: word);
      final text = tester.renderObject<RenderParagraph>(find.descendant(of: find.text(word), matching: find.byType(RichText)));
      expect(text.size.width, greaterThanOrEqualTo(text.getMaxIntrinsicWidth(double.infinity)), reason: word);
    }
  });

  testWidgets('QA-129 a long name fits on the share picture and on a gym pass', (tester) async {
    final (name, handle) = (fit.profile.name, fit.profile.handle);
    const long = 'Dr. Alexandra-Marie Wolfeschlegelsteinhausen the Second of Somewhere';
    fit.updateProfile(name: long);
    fit.setProfileHandle('alexandramariewolfeschlegelsteinhausen');
    for (final card in [
      ShareCard(kind: ShareKind.streak, gc: GymColors.dark),
      const SizedBox(
        width: 328,
        child: GymPassCard(
            pass: GymPass(id: 'x', name: long, code: '123456789', format: PassFormat.code128, member: long), hero: false),
      ),
    ]) {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Scaffold(body: Center(child: card))));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
    fit.updateProfile(name: name);
    fit.setProfileHandle(handle);
    await tester.pump(const Duration(seconds: 1));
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
