import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/recovery.dart';
import 'package:gymmane/screens/help_topics.dart';
import 'package:gymmane/screens/recovery_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_colors.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
  });

  tearDown(() {
    fit.setUnits('kg');
    fit.setThemePref('dark');
    ProgressReminder.instance.enabled = true;
    TrainReminder.instance.enabled = true;
  });

  Future<void> settle(WidgetTester tester, [int n = 6]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Future<void> open(WidgetTester tester, void Function(BuildContext) show,
      {double width = 412, double height = 892, double scale = 1}) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = Size(width, height) * 2;
    addTearDown(tester.view.reset);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      theme: fit.dark ? AppTheme.dark : AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(body: Builder(builder: (c) => TextButton(onPressed: () => show(c), child: const Text('open')))),
    ));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(tester.takeException(), isNull, reason: '$width x $scale');
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  Finder word(String text) => find.byWidgetPredicate((w) => w is Text && w.data?.toLowerCase() == text.toLowerCase());

  testWidgets('QA-510 the four recovery icons look like the icon of Stretches below them', (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(412, 892) * 2;
    addTearDown(tester.view.reset);
    fit.resetRoute('home');
    fit.route = 'recovery';
    await tester.pumpWidget(const GymManeApp());
    await settle(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await settle(tester);
    Icon icon(IconData data) => tester.widget<Icon>(find.byIcon(data));
    final like = icon(PhosphorIconsBold.personSimpleTaiChi);
    for (final data in [
      PhosphorIconsBold.thermometerHot,
      PhosphorIconsBold.snowflake,
      PhosphorIconsBold.circleHalf,
      PhosphorIconsBold.wind,
    ]) {
      expect((icon(data).size, icon(data).color), (like.size, like.color));
    }
    expect(find.descendant(of: find.byType(RecoveryScreen), matching: find.byType(Image)), findsNothing);
    expect(Directory('assets/img').listSync().where((f) => f.path.contains('recovery-')), isEmpty);
    await close(tester);
  });

  testWidgets('QA-511 sauna, cold and contrast open with the values, the ruler and two buttons only', (tester) async {
    fit.addRecovery(kind: 'cold', sec: 150);
    for (final (kind, names) in [
      ('sauna', [t.recoveryMinutes, t.recoveryRest, t.recoveryTemp, t.recoveryRounds]),
      ('cold', [t.recoveryGoal, t.recoveryTemp]),
      ('contrast', [t.recoveryHeat, t.recoveryCold, t.recoveryRounds]),
    ]) {
      await open(tester, (c) => showRecoverySheet(c, kind));
      final said = [
        for (final e in find.byType(Text).evaluate())
          if ((e.widget as Text).data case final String s when s != 'open' && !RegExp(r'^\d').hasMatch(s)) s
      ];
      expect(said.toSet(), {
        recoveryKindName(kind),
        ...names,
        t.recoveryAdd,
        titleCase(t.recoveryStart),
        t.recoveryJustLog,
      }.difference({if (kind == 'contrast') t.recoveryAdd}), reason: kind);
      expect(find.byType(TextField), findsNothing, reason: kind);
      await close(tester);
    }
  });

  testWidgets('QA-511 a note can still be added without the timer and to a past session', (tester) async {
    await open(tester, (c) => showRecoverySheet(c, 'sauna'));
    await tester.tap(find.text(t.recoveryJustLog));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'Calm');
    await tester.tap(find.text(titleCase(t.save)));
    await settle(tester);
    expect(fit.recovery.single.note, 'Calm');
    await close(tester);
    await open(tester, showRecoveryPast);
    await tester.tap(find.text(t.recoveryKindSauna));
    await settle(tester);
    expect(find.text('Calm'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Very calm');
    await tester.tap(find.text(titleCase(t.save)));
    await settle(tester);
    expect(fit.recovery.single.note, 'Very calm');
    await close(tester);
  });

  testWidgets('QA-512 the value boxes are equally high and their letters equally big', (tester) async {
    for (final units in ['kg', 'lb']) {
      fit.setUnits(units);
      for (final width in [320.0, 360.0, 384.0, 412.0, 480.0]) {
        for (final scale in [1.0, 1.15]) {
          for (final entry in [
            null,
            RecoveryEntry(id: 'a', kind: 'sauna', date: DateTime(2026, 12, 1), sec: 3300, restSec: 1500, rounds: 1, tempC: 110),
          ]) {
            await open(tester, (c) => showRecoverySheet(c, 'sauna', entry: entry), width: width, scale: scale);
            final reason = '$units $width x $scale ${entry == null ? 'new' : 'past'}';
            final boxes = <Rect>[], names = <double>[], values = <double>[];
            for (final name in [t.recoveryMinutes, t.recoveryRest, t.recoveryTemp, t.recoveryRounds]) {
              final box = find.ancestor(of: word(name), matching: find.byType(AnimatedContainer)).first;
              final texts = find.descendant(of: box, matching: find.byType(Text));
              boxes.add(tester.getRect(box));
              names.add(tester.getRect(texts.first).height);
              values.add(tester.getRect(texts.last).height);
              for (final e in texts.evaluate()) {
                final p = find.descendant(of: find.byWidget(e.widget), matching: find.byType(RichText));
                final line = tester.renderObject<RenderParagraph>(p);
                expect(line.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(line.size.width + 0.5), reason: reason);
                expect(boxes.last.contains(tester.getRect(p).topLeft), isTrue, reason: reason);
                expect(boxes.last.contains(tester.getRect(p).bottomRight), isTrue, reason: reason);
              }
            }
            for (final list in [boxes.map((b) => b.height), boxes.map((b) => b.top), names, values]) {
              expect(list.every((v) => (v - list.first).abs() < 0.6), isTrue, reason: '$reason $list');
            }
            await close(tester);
          }
        }
      }
    }
  });

  testWidgets('QA-516 the value boxes can be pressed by a screen reader or a switch', (tester) async {
    final handle = tester.ensureSemantics();
    fit.addRecovery(kind: 'cold', sec: 150, date: DateTime(2026, 12, 1, 9));
    final past = fit.recovery.single;
    SemanticsNode box(String name) => tester.getSemantics(find.bySemanticsLabel(name));
    for (final (kind, entry, names) in [
      ('sauna', null, [t.recoveryMinutes, t.recoveryRest, t.recoveryTemp, t.recoveryRounds]),
      ('cold', null, [t.recoveryGoal, t.recoveryTemp]),
      ('contrast', null, [t.recoveryHeat, t.recoveryCold, t.recoveryRounds]),
      ('cold', past, [t.recoveryMinutes, t.recoveryTemp]),
    ]) {
      await open(tester, (c) => showRecoverySheet(c, kind, entry: entry));
      for (final name in names.reversed) {
        final reason = '$kind ${entry == null ? 'new' : 'past'} $name';
        final before = box(name);
        expect(before.getSemanticsData().hasAction(SemanticsAction.tap), isTrue, reason: reason);
        if (name == t.recoveryTemp) expect(before.value, t.recoveryAdd, reason: reason);
        tester.semantics.tap(find.semantics.byLabel(name));
        await settle(tester, 2);
        final after = box(name);
        expect(after.flagsCollection.isSelected, Tristate.isTrue, reason: reason);
        for (final other in names.where((n) => n != name)) {
          expect(box(other).flagsCollection.isSelected, Tristate.isFalse, reason: '$reason, $other');
        }
        if (name == t.recoveryTemp) expect(after.value, matches(RegExp(r'^\d+ °C$')), reason: reason);
      }
      await close(tester);
    }
    handle.dispose();
  });

  testWidgets('QA-513 the picked breathing pattern is whole at every width, text size and look', (tester) async {
    for (final theme in ['dark', 'light']) {
      fit.setThemePref(theme);
      for (final width in [320.0, 344.0, 360.0, 384.0, 412.0, 448.0, 480.0]) {
        for (final scale in [1.0, 1.15]) {
          await open(tester, showBreathSheet, width: width, scale: scale);
          final sheet = tester.getRect(find.byType(PrimaryButton));
          final ember = tester.element(find.byType(PrimaryButton)).gc.ember;
          for (final name in [t.breathBox, t.breathRelax, t.breathEven, t.breathRetention]) {
            await tester.tap(word(name).first, warnIfMissed: false);
            await settle(tester, 3);
            final reason = '$theme $width x $scale $name';
            final pill = tester.getRect(find
                .byWidgetPredicate((w) =>
                    w is DecoratedBox &&
                    w.decoration is BoxDecoration &&
                    (w.decoration as BoxDecoration).color == ember &&
                    w.child == null)
                .first);
            final label = tester.getRect(word(name).first);
            expect(pill.left, greaterThanOrEqualTo(sheet.left), reason: reason);
            expect(pill.right, lessThanOrEqualTo(sheet.right), reason: reason);
            expect(label.left, greaterThan(pill.left), reason: reason);
            expect(label.right, lessThan(pill.right), reason: reason);
          }
          expect(find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.horizontal), findsNothing);
          await close(tester);
        }
      }
    }
  });

  testWidgets('QA-514 the words in the breathing ring stay inside its smallest circle', (tester) async {
    void inside(String reason) {
      final ring = find.byWidgetPredicate((w) =>
          w is Container && w.decoration is BoxDecoration && (w.decoration! as BoxDecoration).shape == BoxShape.circle);
      final outer = tester.getRect(ring.first);
      final reach = outer.width / 2 * 0.56;
      final stack = find.ancestor(of: ring.first, matching: find.byType(Stack)).first;
      final texts = find.descendant(of: stack, matching: find.byType(RichText));
      expect(texts, findsWidgets);
      for (final e in texts.evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        final length = p.text.toPlainText().length;
        for (final b in p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: length))) {
          final r = b.toRect();
          final mid = r.height * 0.3;
          for (final corner in [
            Offset(r.left, r.top + mid),
            Offset(r.right, r.top + mid),
            Offset(r.left, r.bottom - mid),
            Offset(r.right, r.bottom - mid),
          ]) {
            expect((p.localToGlobal(corner) - outer.center).distance, lessThanOrEqualTo(reach + 1),
                reason: '$reason: ${p.text.toPlainText()}');
          }
        }
      }
    }

    for (final (width, scale) in [(412.0, 1.0), (360.0, 1.15), (320.0, 1.15)]) {
      await open(tester, showBreathSheet, width: width, scale: scale);
      for (final name in [t.breathRelax, t.breathEven, t.breathRetention, t.breathBox]) {
        await tester.tap(word(name).first, warnIfMissed: false);
        await settle(tester, 3);
        inside('$width $name');
      }
      await tester.tap(find.byType(PrimaryButton));
      for (var i = 0; i < 17; i++) {
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 1));
        inside('$width box $i s');
      }
      await close(tester);
      await open(tester, showBreathSheet, width: width, scale: scale);
      await tester.tap(word(t.breathRetention).first, warnIfMissed: false);
      await settle(tester, 3);
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(PrimaryButton));
      for (var i = 0; i < 99; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text(t.breathHoldOut), findsOneWidget);
      inside('$width hold');
      await tester.ensureVisible(find.text(titleCase(t.breathRelease)));
      await tester.tap(find.text(titleCase(t.breathRelease)));
      await settle(tester, 3);
      expect(find.text(t.breathRecover), findsOneWidget);
      inside('$width recover');
      await tester.ensureVisible(find.text(titleCase(t.recoveryFinish)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(titleCase(t.recoveryFinish)));
      await settle(tester, 3);
      expect(find.textContaining('Longest hold'), findsOneWidget);
      inside('$width done');
      await close(tester);
    }
  });

  test('QA-515 the safety words are found in Help', () {
    List<HelpTopic> find(String q) => [for (final h in helpTopics()) if (h.matches(q)) h];
    for (final q in ['sauna', 'dizzy', 'cold alone', 'hold breath water', 'blood pressure']) {
      expect(find(q).map((h) => h.id), contains('recovery'), reason: q);
    }
    find('sauna').firstWhere((h) => h.id == 'recovery').go!();
    expect(fit.route, 'recovery');
    fit.setRecoveryOn(false);
    expect(find('sauna'), isEmpty);
    fit.resetRoute('home');
  });
}
