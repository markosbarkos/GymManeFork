import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/desktop.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/pick_bar.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('kg');
    fit.clearExFilters();
    fit.resetRoute('home');
    fit.goExercises();
  });

  tearDown(() {
    if (fit.session != null) fit.discardSession();
    fit.resetAllData();
  });

  String name(String id) => fit.exerciseById(id)!.name;

  Future<List<String>> open(WidgetTester tester, {Size size = const Size(412, 892)}) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await tester.pumpAndSettle();
    return [for (final ex in fit.exercisesFiltered.take(4)) ex.id];
  }

  Finder tab(String label) => find.bySemanticsLabel(label);

  Future<void> press(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> away(WidgetTester tester, [Finder? what]) async {
    if (what != null) await tester.tap(what);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> hold(WidgetTester tester, String id) async {
    await tester.longPress(find.text(name(id)).first);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String id) => press(tester, find.text(name(id)).first);

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  }

  testWidgets('QA-530 holding an exercise picks it, taps pick more, and Play starts them in that order', (tester) async {
    final ids = await open(tester);
    expect(find.byIcon(PhosphorIconsRegular.star), findsWidgets);
    await hold(tester, ids[2]);
    expect((fit.choosing, fit.route), (true, 'exercises'));
    expect(find.text('1 picked'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsRegular.star), findsNothing);
    expect(tab(t.healthTitle), findsNothing, reason: 'the bar takes the place of the tabs');

    await tap(tester, ids[0]);
    await tap(tester, ids[3]);
    await tap(tester, ids[1]);
    await tap(tester, ids[3]);
    expect(find.text('3 picked'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsFill.checkCircle), findsNWidgets(3));

    await away(tester, tab(t.startNow));
    expect(fit.route, 'session');
    expect(fit.session!.exercises.map((e) => e.id), [ids[2], ids[0], ids[1]]);
    expect(fit.session!.exercises.map((e) => e.sets.length), everyElement(greaterThan(1)));
    expect(fit.choosing, isFalse);
    fit.discardSession();
    await end(tester);
  });

  testWidgets('QA-531 the picks stay while searching, filtering and changing the area', (tester) async {
    final ids = await open(tester);
    await hold(tester, ids[0]);
    await press(tester, find.text(t.familyLegs));
    final leg = fit.exercisesFiltered.first.id;
    await tap(tester, leg);
    await press(tester, tab(t.searchExercises).first);
    await tester.enterText(find.byType(TextField), 'plank');
    await tester.pumpAndSettle();
    final plank = fit.exercisesFiltered.first.id;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(find.byType(PickBar), findsNothing);
    await tester.tap(find.text(name(plank)));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse, reason: 'a pick closes the keyboard, so the bar can be seen');
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    fit.clearExFilters();
    await tester.pumpAndSettle();
    expect(fit.sessionPicks.toList(), [ids[0], leg, plank]);
    expect(find.text('3 picked'), findsOneWidget);
    await end(tester);
  });

  testWidgets('QA-532 X, back, the last one taken away and leaving the page end it', (tester) async {
    final ids = await open(tester);
    void over(String why) {
      expect((fit.choosing, fit.route), (false, 'exercises'), reason: why);
      expect(tab(t.healthTitle), findsOneWidget, reason: why);
      expect(find.byType(PickBar), findsNothing, reason: why);
    }

    await hold(tester, ids[0]);
    await press(tester, tab(t.cancel));
    over('X');

    await hold(tester, ids[0]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    over('back');

    await hold(tester, ids[0]);
    await tap(tester, ids[0]);
    over('the last one');

    await hold(tester, ids[0]);
    fit.goHome();
    await tester.pumpAndSettle();
    fit.goExercises();
    await tester.pumpAndSettle();
    over('another page');

    await away(tester, find.text(name(ids[0])));
    expect((fit.route, fit.activeExerciseId), ('exercise-detail', ids[0]), reason: 'a tap opens it again');
    await end(tester);
  });

  for (final byTime in [false, true]) {
    testWidgets('QA-533 with a workout open Play adds them to it, ${byTime ? 'by time' : 'by sets'}', (tester) async {
      final ids = await open(tester);
      fit.setBySets(!byTime);
      final old = ids.sublist(2);
      fit.startWithExercises(old);
      fit.parkSession();
      await tester.pumpAndSettle();
      expect((fit.route, fit.sessionParked), ('exercises', true));

      await hold(tester, ids[1]);
      await tap(tester, old.first);
      await tap(tester, ids[0]);
      await away(tester, tab(t.startAdd));
      expect(fit.route, 'session');
      final now = [for (final e in fit.session!.exercises) e.id];
      expect(now, unorderedEquals([...old, ids[1], ids[0]]), reason: 'no one twice, none lost');
      expect(now.indexOf(ids[0]), now.indexOf(ids[1]) + 1, reason: 'in the order they were picked');
      expect(fit.currentExercise!.id, ids[1], reason: 'it goes on with the first new one');

      fit.parkSession();
      await tester.pumpAndSettle();
      final before = [for (final e in fit.session!.exercises) e.sets.length];
      await hold(tester, ids[0]);
      await away(tester, tab(t.resumeWorkout).last);
      expect(fit.route, 'session');
      expect(fit.currentExercise!.id, ids[0]);
      expect([for (final e in fit.session!.exercises) e.sets.length], before);
      fit.discardSession();
      await end(tester);
    });
  }

  test('QA-533 what was done before stays with its exercise when several are added in front', () {
    final ids = [for (final ex in fit.exercisesFiltered.take(5)) ex.id];
    fit.startWithExercises([ids[0], ids[1]]);
    fit.guideJump(1);
    fit.session!.trail.add((ex: 1, set: 0));
    fit.guideJump(0);
    fit.addExercisesToSession([ids[2], ids[3]]);
    final s = fit.session!;
    expect([for (final p in s.trail) if (p.ex >= 0) s.exercises[p.ex].id], contains(ids[1]));
    expect([for (final p in s.trail) s.exercises[p.ex].id], isNot(contains(ids[2])));
    expect([for (final p in s.trail) s.exercises[p.ex].id], isNot(contains(ids[3])));
  });

  testWidgets('QA-534 Save asks for a name only and puts them into the own workouts', (tester) async {
    final ids = await open(tester);
    await hold(tester, ids[1]);
    await tap(tester, ids[0]);
    await press(tester, tab('Save'));
    expect(find.byType(TextField), findsOneWidget);
    await press(tester, find.widgetWithText(TextButton, 'Cancel'));
    expect((fit.routines.length, fit.sessionPicks.length, fit.choosing), (0, 2, true), reason: 'nothing is lost');

    await press(tester, tab('Save'));
    await tester.enterText(find.byType(TextField), 'Garden');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Garden'), findsOneWidget, reason: 'a short message with the name');
    expect(fit.routines.single.name, 'Garden');
    expect(fit.routines.single.exerciseIds, [ids[1], ids[0]]);
    expect((fit.choosing, fit.session, fit.route), (false, null, 'exercises'));
    await end(tester);
    await tester.runAsync(fit.persistNow);
    fit.loadFromStore();
    expect(fit.routines.single.exerciseIds, [ids[1], ids[0]]);
  });

  test('QA-534 the name says what is in it, and never twice the same', () {
    String of(String muscle, [int skip = 0]) =>
        fit.allExercises.where((e) => e.primary == muscle).elementAt(skip).id;
    String named(List<String> ids) {
      fit.stopChoosing();
      ids.forEach(fit.startChoosing);
      return fit.chosenName;
    }

    expect(named([of('chest')]), 'Chest');
    expect(named([of('triceps'), of('chest'), of('chest', 1)]), 'Chest and triceps');
    expect(named([of('chest'), of('shoulders'), of('triceps')]), 'Push');
    expect(named([of('chest'), of('back'), of('quads')]), 'Chest, back and quads');
    expect(named([of('chest'), of('back'), of('quads'), of('calves')]), 'Full body');
    expect(named([of('chest')]), 'Chest');
    fit.saveChosen('Chest');
    expect(named([of('chest', 1)]), 'Chest 2');
    fit.saveChosen('Chest 2');
    expect(named([of('chest', 2)]), 'Chest 3');
  });

  testWidgets('QA-535 a screen reader hears that holding picks, and what is picked', (tester) async {
    final reader = tester.ensureSemantics();
    final ids = await open(tester);
    SemanticsData data(String id) => tester.getSemantics(find.bySemanticsLabel(name(id)).first).getSemanticsData();
    expect(data(ids[0]).hasAction(SemanticsAction.longPress), isTrue);
    expect(data(ids[0]).customSemanticsActionIds!.map((i) => CustomSemanticsAction.getAction(i)!.hint),
        contains(t.pickSeveral));
    expect(data(ids[0]).flagsCollection.isChecked, CheckedState.none);
    await hold(tester, ids[0]);
    expect(data(ids[0]).flagsCollection.isChecked, CheckedState.isTrue);
    expect(data(ids[1]).flagsCollection.isChecked, CheckedState.isFalse);
    expect(tester.getSemantics(find.text('1 picked')).getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    for (final label in ['Save', t.startNow, t.cancel]) {
      expect(tester.getSemantics(tab(label)).getSemanticsData().hasAction(SemanticsAction.tap), isTrue, reason: label);
      expect(tester.getSize(tab(label)).height, greaterThanOrEqualTo(48), reason: label);
    }
    reader.dispose();
    await end(tester);
  });

  testWidgets('QA-536 a second tap on X does not land on the tab that comes back', (tester) async {
    fit.setNutritionBeta(true);
    final ids = await open(tester);
    await hold(tester, ids[0]);
    final at = tester.getCenter(tab(t.cancel));
    await tester.tapAt(at);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect((fit.route, fit.choosing), ('exercises', false));
    await press(tester, tab(t.healthTitle));
    expect(fit.route, 'health', reason: 'the tabs work as before afterwards');
    await end(tester);
  });

  testWidgets('QA-537 the bar is as high and wide as the tabs, and fits narrow screens with large text', (tester) async {
    final ids = await open(tester, size: const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    fit.setTextSize('large');
    await tester.pumpAndSettle();
    final was = tester.getRect(find.byType(BarGlass));
    await hold(tester, ids[0]);
    expect(tester.getRect(find.byType(BarGlass)), was);
    for (final id in fit.exercisesFiltered.skip(1).take(120)) {
      fit.togglePick(id.id);
    }
    await tester.pumpAndSettle();
    expect(find.text('121 picked'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(PickBar)).right, was.right);
    await end(tester);
  });

  testWidgets('QA-538 calm motion changes the bar at once', (tester) async {
    fit.setCalmMotion(true);
    final ids = await open(tester);
    await tester.longPress(find.text(name(ids[0])));
    await tester.pump();
    expect(tab(t.healthTitle), findsNothing);
    final fades = find.ancestor(of: find.byType(PickBar), matching: find.byType(FadeTransition));
    expect(tester.widgetList<FadeTransition>(fades).every((f) => f.opacity.value == 1), isTrue);
    await tester.pumpAndSettle();
    await press(tester, tab(t.cancel));
    expect(tab(t.healthTitle), findsOneWidget);
    await end(tester);
  });

  testWidgets('QA-539 on a wide screen the bar is at the bottom of the page', (tester) async {
    DesktopScope.forceWide = true;
    addTearDown(() => DesktopScope.forceWide = false);
    final ids = await open(tester, size: const Size(1280, 800));
    expect(find.byType(PickBar), findsNothing);
    await hold(tester, ids[0]);
    await tap(tester, ids[1]);
    expect(tester.getRect(find.byType(PickBar)).bottom, inInclusiveRange(700, 800));
    await away(tester, find.descendant(of: find.byType(PickBar), matching: find.byIcon(PhosphorIconsFill.play)));
    expect(fit.session!.exercises.map((e) => e.id), [ids[0], ids[1]]);
    fit.discardSession();
    await end(tester);
  });

  testWidgets('QA-540 an exercise made while picking is picked too', (tester) async {
    final ids = await open(tester);
    await hold(tester, ids[0]);
    await press(tester, tab(t.newExercise));
    await tester.enterText(find.byType(TextField).first, 'Garden carry');
    await tester.pumpAndSettle();
    final make = find.byType(PrimaryButton).last;
    await tester.ensureVisible(make);
    await tester.pumpAndSettle();
    await press(tester, make);
    expect(fit.route, 'exercises');
    expect(fit.sessionPicks.map((id) => name(id)), [name(ids[0]), 'Garden carry']);
    expect(find.text('2 picked'), findsOneWidget);
    await end(tester);
  });

  testWidgets('QA-541 the bar of the paused workout waits while picking, so no tap there throws the picks away', (tester) async {
    final ids = await open(tester);
    fit.startWithExercises([ids[3]]);
    fit.parkSession();
    await tester.pumpAndSettle();
    final paused = find.bySemanticsLabel(RegExp('^${t.resumeWorkout}'));
    final place = tester.getCenter(find.text(t.paused.toUpperCase()));
    expect(paused, findsOneWidget);

    await hold(tester, ids[0]);
    await tap(tester, ids[1]);
    expect(find.text(t.paused.toUpperCase()), findsNothing);
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    expect((fit.route, fit.choosing), ('exercises', true));
    expect(fit.sessionPicks, containsAll([ids[0], ids[1]]));

    await press(tester, tab(t.cancel));
    expect(find.text(t.paused.toUpperCase()), findsOneWidget, reason: 'X brings it back');
    await hold(tester, ids[0]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(t.paused.toUpperCase()), findsOneWidget, reason: 'back brings it back');
    await away(tester, find.text(t.paused.toUpperCase()));
    expect(fit.route, 'session');
    fit.discardSession();
    await end(tester);
  });

  for (final wide in [false, true]) {
    testWidgets('QA-542 the bar keeps its number while it goes, and is not read any more${wide ? ', wide' : ''}', (tester) async {
      DesktopScope.forceWide = wide;
      addTearDown(() => DesktopScope.forceWide = false);
      final reader = tester.ensureSemantics();
      final ids = await open(tester, size: wide ? const Size(1280, 800) : const Size(412, 892));
      final bar = find.byType(PickBar);
      Finder key(String label) => find.descendant(of: bar, matching: find.bySemanticsLabel(label));
      for (final (way, go) in [
        ('X', () => tester.tap(key(t.cancel))),
        ('back', () => tester.binding.handlePopRoute()),
        ('Save', () async => fit.saveChosen('Garden')),
      ]) {
        await hold(tester, ids[0]);
        await tap(tester, ids[1]);
        expect(find.semantics.byLabel('2 picked'), findsOne, reason: way);
        await go();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(fit.choosing, isFalse, reason: way);
        expect(find.descendant(of: bar, matching: find.text('2 picked')), findsOneWidget, reason: way);
        expect(find.text('0 picked'), findsNothing, reason: way);
        expect(find.semantics.byLabel(RegExp(' picked')), findsNothing, reason: way);
        await tester.pumpAndSettle();
        expect(bar, findsNothing, reason: way);
      }
      await hold(tester, ids[2]);
      expect(find.text('1 picked'), findsOneWidget, reason: 'the next time it counts from the start');
      reader.dispose();
      await end(tester);
    });

    testWidgets('QA-543 a screen reader reads the bar from left to right${wide ? ', wide' : ''}', (tester) async {
      DesktopScope.forceWide = wide;
      addTearDown(() => DesktopScope.forceWide = false);
      final reader = tester.ensureSemantics();
      final ids = await open(tester, size: wide ? const Size(1280, 800) : const Size(412, 892));
      await hold(tester, ids[0]);
      final read = [for (final n in tester.semantics.simulatedAccessibilityTraversal()) n.label];
      final at = read.indexOf('1 picked');
      expect(read.sublist(at, at + 4), ['1 picked', 'Save', t.startNow, t.cancel]);
      expect(read.indexWhere((l) => l.contains(name(ids[1]))), lessThan(at), reason: 'the exercises come first');
      reader.dispose();
      await end(tester);
    });
  }

  test('QA-544 cardio only is called Cardio, and beside other work it does not count for the name', () {
    final run = [for (final e in fit.allExercises) if (fit.isCardio(e.id)) e.id];
    final chest = fit.allExercises.firstWhere((e) => e.primary == 'chest' && !fit.isCardio(e.id)).id;
    String named(List<String> ids) {
      fit.stopChoosing();
      ids.forEach(fit.startChoosing);
      return fit.chosenName;
    }

    expect(run.length, greaterThan(2));
    expect(named(run.take(1).toList()), 'Cardio');
    expect(named(run), 'Cardio');
    expect(named([run[0], chest, run[1]]), 'Chest');
    named(run);
    fit.saveChosen(fit.chosenName);
    expect(named(run), 'Cardio 2');
  });
}
