import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/desktop.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/exercise_picker.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/routine_folder.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

const bench = 'EIeI8Vf', push = 'I4hDWkc', pull = 'lBDjFxJ', squat = '6YUfHPL';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var clipboard = '';

  setUpAll(() async {
    await loadFonts();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
  });

  setUp(() {
    clipboard = '';
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setCalmMotion(true);
    fit.resetRoute('routines');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      return call.method == 'Clipboard.getData' ? {'text': clipboard} : null;
    });
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, {Size size = const Size(412, 892), double text = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const GymManeApp());
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await settle(tester);
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
  }

  Routine made(String name, List<String> ids, {String group = ''}) {
    final id = fit.createRoutine(name);
    for (final ex in ids) {
      fit.addRoutineSlot(id, ex);
    }
    if (group.isNotEmpty) fit.setRoutineGroup(id, group);
    return fit.routineById(id)!;
  }

  final create = find.widgetWithText(WayTile, 'Create\ncustom');
  final ai = find.widgetWithText(WayTile, 'Generate\nwith AI');
  final more = find.byWidgetPredicate((w) => w is TopKey && w.label == t.moreOptions);

  testWidgets('QA-490 the page opens with two big ways, side by side, and nothing else', (tester) async {
    await open(tester);
    expect(find.text('Custom workouts'), findsOneWidget);
    final left = tester.getRect(create), right = tester.getRect(ai);
    expect((left.top, left.height, left.width), (right.top, right.height, right.width));
    expect(left.right, lessThan(right.left));
    expect(left.height, greaterThan(300));
    expect(find.byType(WorkoutRow), findsNothing);
    expect(find.text(t.yourWeek), findsNothing);
    fit.toggleAi();
    await settle(tester);
    expect(find.byType(WayTile), findsOneWidget);
    expect(tester.getSize(find.byType(WayTile)).width, 412 - 24);
    await close(tester);
  });

  testWidgets('QA-491 "Create custom" asks for the exercises, then the name, and makes nothing before Save', (tester) async {
    await open(tester);
    await tap(tester, create);
    expect(fit.route, 'make-workout');
    expect(find.text(t.whichExercises), findsOneWidget);
    await tap(tester, find.byType(DockKey));
    expect(find.text(t.whichExercises), findsOneWidget, reason: 'nothing is picked yet');
    final rows = find.byType(PickRow);
    final ids = [for (final i in [1, 0]) tester.widget<PickRow>(rows.at(i)).ex.id];
    await tap(tester, rows.at(1));
    await tap(tester, rows.at(0));
    expect(find.text(t.itemsPicked(2)), findsOneWidget);
    await tap(tester, find.byType(DockKey));
    expect(find.text(t.nameIt), findsOneWidget);
    expect(find.text(fit.workoutNameFor(ids)), findsOneWidget);
    await back(tester);
    expect((fit.route, find.text(t.itemsPicked(2)).evaluate().length), ('make-workout', 1));
    await back(tester);
    expect((fit.route, fit.routines.length), ('routines', 0));

    await tap(tester, create);
    expect(find.text(t.itemsPicked(2)), findsOneWidget);
    await tap(tester, find.byType(DockKey));
    await tester.enterText(find.byType(TextField), 'Friday');
    await tap(tester, find.byType(DockKey));
    expect(fit.route, 'my-workout');
    final r = fit.routines.single;
    expect((r.name, r.exerciseIds.join(',')), ('Friday', ids.join(',')));
    await back(tester);
    expect(fit.route, 'routines');
    expect(find.text('Friday'), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-491 a picked exercise stays picked while searching and comes first afterwards', (tester) async {
    fit.resetRoute('make-workout');
    await open(tester);
    await tester.enterText(find.byType(TextField), 'barbell bench press');
    await settle(tester);
    await tap(tester, find.byType(PickRow).first);
    final id = tester.widget<PickRow>(find.byType(PickRow).first).ex.id;
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    final first = tester.widget<PickRow>(find.byType(PickRow).first);
    expect((first.ex.id, first.selected), (id, true));
    await tap(tester, find.byType(PickRow).first);
    expect(find.text(t.whereLine), findsOneWidget);
    await close(tester);
  });

  const answer = '{"routines": [{"name": "Day A", "exercises": [{"name": "Barbell Full Squat", "sets": 3, "reps": 8}, '
      '{"name": "Moon walk"}]}]}';

  testWidgets('QA-492 "Generate with AI": copy, paste, done, and the request itself is never taken for an answer',
      (tester) async {
    await open(tester);
    await tap(tester, ai);
    expect(fit.route, 'ai-plan');
    await tap(tester, find.text(t.mealAiCopy));
    expect(clipboard, fit.planRequestText());
    expect(find.text(t.pasteAnswer), findsOneWidget);
    await tap(tester, find.text(t.pasteAction));
    expect(find.text(t.askAiWrong), findsOneWidget);
    expect(fit.routines, isEmpty);
    await tester.enterText(find.byType(TextField), answer);
    await settle(tester);
    expect(find.text(t.askAiWrong), findsNothing);
    await tap(tester, find.text(t.importAction));
    expect(find.text(t.allDone), findsOneWidget);
    expect(find.text('Moon walk'), findsOneWidget);
    expect(fit.routines.single.name, 'Day A');
    await tap(tester, find.byType(DockKey));
    expect(fit.route, 'routines');
    expect(find.byType(WorkoutRow), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-492 coming back with the answer copied fills it in by itself', (tester) async {
    fit.resetRoute('ai-plan');
    await open(tester);
    await tap(tester, find.text(t.mealAiCopy));
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    clipboard = answer;
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text(t.allDone), findsOneWidget);
    expect(fit.routines, hasLength(1));
    await close(tester);
  });

  testWidgets('QA-493 everything else is one tap behind the three dots', (tester) async {
    made('Push', [bench]);
    await open(tester);
    Future<void> choose(String label) async {
      await tap(tester, more.first);
      await tester.ensureVisible(find.text(label).last);
      await settle(tester);
      await tap(tester, find.text(label).last);
    }

    for (final (label, muscles) in [
      (t.familyPush, 'chest'),
      (t.familyPull, 'back'),
      (t.familyLegs, 'quads'),
      (t.familyCore, 'abdomen'),
    ]) {
      await choose(label);
      expect((fit.route, fit.selectedMuscles.first), ('train', muscles));
      fit.popRoute(fallback: 'routines');
      await settle(tester);
    }
    await choose(t.pickExercisesOption);
    expect((fit.route, fit.trainStep), ('train', 'review'));
    Navigator.of(tester.element(find.byType(PickRow).first)).pop();
    await settle(tester);
    fit.popRoute(fallback: 'routines');
    await settle(tester);
    await choose(t.pickMuscles);
    expect((fit.route, fit.trainStep), ('train', 'select'));
    fit.popRoute(fallback: 'routines');
    await settle(tester);
    await choose(t.yourWeek);
    expect(fit.route, 'week-plan');
    await back(tester);
    for (final (label, sign) in [
      (t.templates, t.templatesHint),
      (t.newTimedCircuit, t.newCircuit),
      (t.importRoutines, t.importPasteHint),
      (t.shareWeek, t.pdfPlan),
    ]) {
      await choose(label);
      expect(find.text(sign), findsWidgets, reason: label);
      Navigator.of(tester.element(find.text(sign).last)).pop();
      await settle(tester);
    }
    expect(fit.route, 'routines');
    await close(tester);
  });

  testWidgets('QA-604 a second plan says that the week stays as it is', (tester) async {
    await open(tester, size: const Size(360, 780), text: 1.3);
    Future<void> add(String name) async {
      await tap(tester, more.first);
      for (final label in [t.templates, name]) {
        await Scrollable.ensureVisible(tester.element(find.text(label).last), alignment: 0.5);
        await settle(tester);
        await tap(tester, find.text(label).last);
      }
    }

    await tap(tester, more.first);
    await Scrollable.ensureVisible(tester.element(find.text(t.templates).last), alignment: 0.5);
    await settle(tester);
    await tap(tester, find.text(t.templates).last);
    expect(find.text('6 workouts'), findsNWidgets(2));
    Navigator.of(tester.element(find.text(t.templatesHint))).pop();
    await settle(tester);
    await add('Full Body');
    expect(find.text(t.templateWeekKept), findsNothing);
    final week = {...fit.weeklyPlan};
    await tester.pump(const Duration(seconds: 6));
    await add('No Kit');
    expect(find.text('Your week stays as it is.'), findsOneWidget);
    expect(fit.weeklyPlan, week);
    await close(tester);
  });

  testWidgets('QA-605 the exercise page shows and steps the reps that the workout really asks for', (tester) async {
    await open(tester);
    fit.openExercise(pull);
    await settle(tester);
    await tap(tester, more.last);
    Finder reps(String value) => find.byWidgetPredicate((w) => w is BigStepper && w.value == value);
    expect(reps('12'), findsNothing);
    await tap(tester, find.descendant(of: reps('6'), matching: find.byIcon(PhosphorIconsBold.plus)));
    expect(fit.openingSets(pull).first.aim, 7);
    for (var i = 0; i < 5; i++) {
      await tap(tester, find.descendant(of: reps('${7 + i}'), matching: find.byIcon(PhosphorIconsBold.plus)));
    }
    expect((fit.ownReps[pull], fit.openingSets(pull).first.aim), (12, 12));
    await close(tester);
  });

  testWidgets('QA-494 a running plan shows on the page and opens in one tap', (tester) async {
    final a = made('Alpha', [bench]), b = made('Beta', [squat]);
    fit.togglePlanDay(todayDate().weekday, a.id);
    await open(tester);
    expect(find.text('Today: Alpha'), findsOneWidget);
    expect(find.text('Today · 1 exercise'), findsOneWidget);
    fit.togglePlanDay(todayDate().weekday, a.id);
    fit.togglePlanDay(shiftDays(todayDate(), 1).weekday, b.id);
    await settle(tester);
    expect(find.text('Tomorrow: Beta'), findsOneWidget);
    fit.setRotation(true);
    fit.toggleRotationRoutine(a.id);
    await settle(tester);
    expect(find.text('1 of 2 · Next: Beta'), findsOneWidget);
    fit.skipRotation();
    await settle(tester);
    expect(find.text('2 of 2 · Next: Alpha'), findsOneWidget);
    await tap(tester, find.text(t.planRotation));
    expect(fit.route, 'week-plan');
    expect(find.text(t.rotationSkip), findsOneWidget);
    await tap(tester, find.text(t.rotationSkip));
    expect(fit.rotationStep, 0);
    await back(tester);
    expect(find.text('1 of 2 · Next: Beta'), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-495 twelve workouts, a folder and the archive: each starts with one tap', (tester) async {
    for (var i = 1; i <= 12; i++) {
      made('Workout $i', [bench], group: i < 4 ? 'Summer' : '');
    }
    fit.archiveRoutine(fit.routines.last.id, true);
    await open(tester);
    expect(find.byType(WorkoutRow), findsNWidgets(11));
    await tap(tester, find.text('Summer'));
    expect(find.byType(WorkoutRow), findsNWidgets(8));
    await tester.ensureVisible(find.text(t.archivedRoutines));
    await settle(tester);
    await tap(tester, find.text(t.archivedRoutines));
    expect(find.byType(WorkoutRow), findsNWidgets(9));
    final start = find.bySemanticsLabel('${t.startWorkout} · Workout 11');
    await tester.ensureVisible(start);
    await settle(tester);
    await tap(tester, start);
    expect((fit.route, fit.session!.routineId), ('session', fit.routines[10].id));
    fit.discardSession();
    await close(tester);
  });

  testWidgets('QA-498 the keyboard on a small screen takes neither the letters nor the place to write', (tester) async {
    for (final size in const [Size(360, 640), Size(740, 360)]) {
      fit.keepNewWorkout(const [], '');
      fit.resetRoute('make-workout');
      await open(tester, size: size);
      Future<void> type(String words) async {
        await tester.tap(find.byType(TextField));
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        await settle(tester);
        expect(tester.testTextInput.hasAnyClients, isTrue);
        await tester.enterText(find.byType(TextField), words);
        await settle(tester);
        expect(find.text(words), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$words at $size');
        tester.view.resetViewInsets();
        await settle(tester);
        expect(find.text(words), findsOneWidget, reason: 'after the keyboard, at $size');
      }

      await type('push');
      await tester.enterText(find.byType(TextField), '');
      await settle(tester);
      await tap(tester, find.byType(PickRow).first);
      await tap(tester, find.byType(DockKey));
      await type('Friday');
      fit.resetRoute('ai-plan');
      fit.setThemePref('dark');
      await settle(tester);
      await tap(tester, find.text(t.mealAiCopy));
      await type('hello');
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
    await close(tester);
  });

  testWidgets('QA-500 the picks and the typed name of an unfinished workout wait for the next time', (tester) async {
    await open(tester);
    await tap(tester, create);
    await back(tester);
    expect((fit.route, fit.toJson().containsKey('newWorkout')), ('routines', false), reason: 'an empty start leaves nothing');

    await tap(tester, create);
    final rows = find.byType(PickRow);
    final ids = [for (final i in [2, 0, 1]) tester.widget<PickRow>(rows.at(i)).ex.id];
    for (final i in [2, 0, 1]) {
      await tap(tester, rows.at(i));
    }
    await tap(tester, find.byType(DockKey));
    await back(tester);
    await back(tester);
    expect((fit.route, fit.routines.length), ('routines', 0));
    expect(fit.toJson()['newWorkout'], {'ids': ids}, reason: 'the name that the app filled in is not kept');
    await tap(tester, create);
    expect(find.text(t.itemsPicked(3)), findsOneWidget);
    expect([for (var i = 0; i < 3; i++) tester.widget<PickRow>(rows.at(i)).ex.id], ids);

    await tap(tester, find.byType(DockKey));
    await tester.enterText(find.byType(TextField), 'Friday');
    await fit.persistNow();
    await close(tester);
    fit.resetAllData();
    expect(fit.newPicks, isEmpty);
    fit.completeOnboarding();
    fit.resetRoute('make-workout');
    await open(tester);
    expect(find.text(t.whereLine), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-500 a closed app and a paused workout keep them too, Save clears them', (tester) async {
    fit.resetRoute('make-workout');
    fit.keepNewWorkout([bench, 'gone', squat], 'Friday');
    await fit.persistNow();
    fit.keepNewWorkout(const [], '');
    fit.loadFromStore(Store.instance.load());
    expect((fit.newPicks.join(','), fit.newName), ('$bench,gone,$squat', 'Friday'));
    fit.completeOnboarding();
    fit.setCalmMotion(true);
    fit.startRoutine(made('Other', [push]));
    fit.parkSession();
    fit.resetRoute('make-workout');
    await open(tester);
    expect(find.text(t.itemsPicked(2)), findsOneWidget, reason: 'an exercise that is gone does not count');
    await tap(tester, find.byType(PickRow).at(2));
    expect(find.text(t.itemsPicked(3)), findsOneWidget);
    await tap(tester, find.text(t.paused));
    expect(fit.route, 'session');
    await back(tester);
    expect(fit.route, 'make-workout');
    expect(find.text(t.itemsPicked(3)), findsOneWidget);
    await tap(tester, find.byType(DockKey).last);
    expect(find.text('Friday'), findsOneWidget);
    await tap(tester, find.byType(DockKey).last);
    expect((fit.routines.last.name, fit.routines.last.exerciseIds.length), ('Friday', 3));
    expect((fit.newPicks.length, fit.newName, fit.toJson().containsKey('newWorkout')), (0, '', false));
    fit.discardSession();
    await close(tester);
  });

  test('QA-500 an unfinished workout is in a backup, and odd values in one do no harm', () {
    fit.keepNewWorkout([bench, squat], 'Friday');
    final backup = fit.exportJson();
    fit.keepNewWorkout(const [], '');
    expect(fit.importJson(backup), isTrue);
    expect((fit.newPicks.join(','), fit.newName), ('$bench,$squat', 'Friday'));
    for (final odd in [null, 3, [], {'ids': 'x', 'name': 4}, {'ids': [1, null, bench, bench]}]) {
      fit.keepNewWorkout([squat], 'Friday');
      expect(fit.tryApplyBackup({...fit.toJson(), 'newWorkout': odd}), isTrue, reason: '$odd');
      expect((fit.newPicks.join(','), fit.newName), (odd is Map && odd['ids'] is List ? bench : '', ''));
    }
  });

  testWidgets('QA-501 after an answer that did not work the next one can be pasted, or is read on return', (tester) async {
    const bad = '{"routines": [{"name": "Day X", "exercises": [{"name": "Moon walk"}]}]}';
    Future<void> away(String copied) async {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      clipboard = copied;
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
    }

    for (final byButton in [true, false]) {
      fit.resetRoute('ai-plan');
      await open(tester);
      await tap(tester, find.text(t.mealAiCopy));
      await away(bad);
      expect(find.text(t.planNothing), findsOneWidget);
      expect((find.text(t.importAction).evaluate().length, find.text(t.pasteAction).evaluate().length), (0, 1));
      await tester.enterText(find.byType(TextField), '$bad ');
      await settle(tester);
      expect(find.text(t.planNothing), findsNothing);
      expect(find.text('Moon walk'), findsNothing);
      await tap(tester, find.text(t.importAction));
      expect(find.text(t.planNothing), findsOneWidget);
      await away(bad);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '$bad ',
          reason: 'the answer that failed is not read again');
      if (byButton) {
        clipboard = 'something else';
        await tap(tester, find.text(t.pasteAction));
        expect(find.text(t.askAiWrong), findsOneWidget);
        clipboard = answer;
        await tap(tester, find.text(t.pasteAction));
      } else {
        await away(answer);
      }
      expect(find.text(t.allDone), findsOneWidget, reason: 'by button: $byButton');
      expect(fit.routines.single.name, 'Day A');
      fit.deleteRoutine(fit.routines.single.id);
      await close(tester);
    }
  });

  testWidgets('QA-502 an own exercise made while picking stands first, with its check mark', (tester) async {
    fit.resetRoute('make-workout');
    await open(tester);
    final rows = find.byType(PickRow);
    await tap(tester, rows.at(1));
    await tester.enterText(find.byType(TextField), 'Zebra carry');
    await settle(tester);
    await tap(tester, find.bySemanticsLabel(sentenceCase(t.newExercise)));
    await tester.ensureVisible(find.text(titleCase(t.addExercise)).last);
    await settle(tester);
    await tap(tester, find.text(titleCase(t.addExercise)).last);
    expect(find.text(t.itemsPicked(2)), findsOneWidget);
    expect(find.text('Zebra carry'), findsOneWidget);
    final first = tester.widget<PickRow>(rows.first);
    expect((first.ex.name, first.selected, tester.widget<PickRow>(rows.at(1)).selected), ('Zebra carry', true, true));
    await tap(tester, rows.first);
    expect(find.text(t.itemsPicked(1)), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-503 a workout without exercises has its menu behind three dots in the editor', (tester) async {
    final r = made('Empty one', const []);
    made('Other', [bench]);
    await open(tester);
    await tap(tester, find.text('Empty one'));
    expect(fit.route, 'routine-edit');
    final dots = find.byWidgetPredicate((w) => w is Semantics && w.properties.label == t.moreOptions);
    await tap(tester, dots);
    for (final label in [t.shareRoutine, t.routinesOrder, t.archiveRoutine]) {
      expect(find.text(label), findsOneWidget);
    }
    expect((find.text(t.editEntry).evaluate().length, find.text(t.delete).evaluate().length), (0, 0));
    await tap(tester, find.text(t.archiveRoutine));
    expect((r.archived, fit.route), (true, 'routines'));
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    if (!fit.showArchivedRoutines) await tap(tester, find.text(t.archivedRoutines));
    await tap(tester, find.text('Empty one'));
    await tap(tester, dots);
    await tap(tester, find.text(t.restoreExercise));
    expect((r.archived, fit.route), (false, 'routine-edit'));
    fit.addRoutineSlot(r.id, bench);
    await settle(tester);
    expect(dots, findsNothing);
    await close(tester);
  });

  testWidgets('QA-504 archive and delete on the page of a workout lead back to the list, never to an empty page',
      (tester) async {
    made('Alpha', [bench]);
    final b = made('Beta', [squat]), c = made('Gamma', [push]);
    await open(tester);
    await tap(tester, find.text('Alpha'));
    expect(fit.route, 'my-workout');
    await tap(tester, more.last);
    await tap(tester, find.text(t.archiveRoutine));
    expect((fit.route, fit.routines.first.archived), ('routines', true));
    expect(create, findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    await tap(tester, find.text('Beta'));
    await tap(tester, more.last);
    await tap(tester, find.text(t.delete));
    await tap(tester, find.text(t.delete).last);
    expect((fit.route, fit.routineById(b.id)), ('routines', null));
    await tap(tester, find.text('Gamma'));
    fit.openRoutine(c.id);
    fit.toggleRoutineExercise(c.id, push);
    await settle(tester);
    expect(c.exerciseIds, isEmpty);
    await back(tester);
    expect(fit.route, 'routines', reason: 'the page of a workout without exercises would be empty');
    await close(tester);
  });

  test('QA-496 the name that is filled in says what the workout trains, and is never used twice', () {
    expect(fit.workoutNameFor([bench]), 'Chest');
    expect(fit.workoutNameFor([bench, squat]), 'Chest and quads');
    expect(fit.workoutNameFor([squat, squat, bench]), 'Quads and chest');
    expect(fit.workoutNameFor([bench, pull, squat]), 'Chest, back and quads');
    fit.createRoutine('Chest');
    expect(fit.workoutNameFor([bench]), 'Chest 2');
    fit.createRoutine('Chest 2');
    expect(fit.workoutNameFor([bench]), 'Chest 3');
    expect(fit.workoutNameFor(const []), t.newRoutineName);
  });

  test('QA-497 the page has one name in every text and check', () {
    final texts = File('lib/l10n/app_en.arb').readAsStringSync();
    expect(RegExp('My workouts', caseSensitive: false).allMatches(texts), hasLength(1),
        reason: 'only the question about bringing workouts from another app');
    for (final f in Directory('test/on_android').listSync().whereType<File>()) {
      expect(f.readAsStringSync(), isNot(contains('My workouts')), reason: f.path);
    }
  });

  testWidgets('QA-498 nothing spills over on the new pages, small, large, sideways and on a desktop', (tester) async {
    for (final many in [false, true]) {
      if (many) {
        for (var i = 1; i <= 6; i++) {
          made('A workout with a rather long name to fit $i', [bench, push, squat], group: i < 3 ? 'A folder with a long name' : '');
        }
        fit.saveCircuit(fit.newCircuit()..name = 'Short');
        fit.togglePlanDay(todayDate().weekday, fit.routines.first.id);
      }
      for (final (size, text, theme) in const [
        (Size(320, 568), 1.3, 'dark'),
        (Size(360, 740), 1.3, 'light'),
        (Size(412, 892), 1.0, 'amoled'),
        (Size(844, 390), 1.0, 'dark'),
        (Size(1280, 800), 1.0, 'light'),
      ]) {
        DesktopScope.forceWide = size.width > 1000;
        fit.setThemePref(theme);
        for (final route in ['home', 'routines', 'week-plan', 'make-workout', 'ai-plan']) {
          fit.keepNewWorkout(const [], '');
          fit.resetRoute(route);
          await open(tester, size: size, text: text);
          expect(tester.takeException(), isNull, reason: '$route at $size');
          if (route == 'make-workout') {
            await tap(tester, find.byType(PickRow).first);
            await tap(tester, find.byType(DockKey));
            expect(find.text(t.nameIt), findsOneWidget);
          } else if (route == 'ai-plan') {
            await tap(tester, find.text(t.mealAiCopy));
            await tap(tester, find.text(t.pasteAction));
          } else if (route == 'routines') {
            await tap(tester, more.first);
          }
          expect(tester.takeException(), isNull, reason: '$route at $size, one step on');
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
    DesktopScope.forceWide = false;
    await close(tester);
  });

  testWidgets('QA-499 the two doors on Home have letters of the same size', (tester) async {
    fit.resetRoute('home');
    await open(tester, size: const Size(360, 740), text: 1.3);
    final a = tester.getSize(find.text(t.yourCourse)), b = tester.getSize(find.text(t.myWorkouts));
    expect(a.height, closeTo(b.height, 0.5));
    final box = tester.getRect(find.ancestor(of: find.text(t.myWorkouts), matching: find.byType(FittedBox)).first);
    expect(tester.getRect(find.text(t.myWorkouts)).right, lessThanOrEqualTo(box.right + 0.5));
    await close(tester);
  });
}
