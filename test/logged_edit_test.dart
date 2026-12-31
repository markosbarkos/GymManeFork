import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/report_doc.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/progress_screen.dart';
import 'package:gymmane/screens/strava_sheet.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/report_content.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/entrance.dart' show RollIn;
import 'package:gymmane/widgets/rolling_text.dart' show RollingText;
import 'package:gymmane/widgets/ui_kit.dart' show PrimaryButton, StepperControl, titleCase;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final bench = kExercises.firstWhere((e) => e.equipment == 'Barbell');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.saveAndExit();
    fit.sessions.clear();
    fit.repsOnly.clear();
    fit.repsOnlyOff.clear();
    fit.setUnits('kg');
  });

  LoggedSession log({int daysAgo = 0, List<LoggedSet>? sets}) {
    final s = LoggedSession(
      DateTime.now().subtract(Duration(days: daysAgo)),
      1800,
      [
        LoggedExercise(bench.id, bench.name, bench.primary,
            sets ?? [LoggedSet(10, 60), LoggedSet(8, 70)])
      ],
    );
    fit.sessions.add(s);
    return s;
  }

  group('fixing a workout that was already saved', () {
    test('reps and weight can be corrected and the volume follows', () {
      final s = log();
      final e = s.exercises.single;
      fit.setLoggedReps(e, 0, 12);
      fit.setLoggedWeightShown(e, 0, 65);

      expect(e.sets[0].reps, 12);
      expect(e.sets[0].weight, 65);
      expect(s.volume, 12 * 65 + 8 * 70);
    });

    test('a set can be added and removed, and the last one takes the exercise', () {
      final s = log(sets: [LoggedSet(10, 60)]);
      final e = s.exercises.single;

      fit.addLoggedSet(e);
      expect(e.sets.length, 2);
      expect(e.sets[1].reps, 10, reason: 'copia la última serie');

      fit.removeLoggedSet(s, e, 1);
      expect(e.sets.length, 1);

      fit.removeLoggedSet(s, e, 0);
      expect(fit.sessions, isEmpty, reason: 'sin series no queda ejercicio ni sesión');
    });

    test('the correction survives a restart', () async {
      final s = log();
      fit.setLoggedReps(s.exercises.single, 1, 6);
      fit.persistNow();

      fit.sessions.clear();
      fit.loadFromStore();
      expect(fit.sessions.single.exercises.single.sets[1].reps, 6);
    });

    test('in pounds the typed number is converted, not stored raw', () {
      final s = log();
      fit.setUnits('lb');
      fit.setLoggedWeightShown(s.exercises.single, 0, 100);
      expect(s.exercises.single.sets[0].weight, closeTo(45.36, 0.01));
      expect(fit.weightValue(s.exercises.single.sets[0].weight), '100');
    });
  });

  group('picking a finished workout back up', () {
    test('it becomes the live session again with its sets already ticked', () {
      final s = log();
      fit.resumeLoggedSession(s);

      expect(fit.sessions, isEmpty, reason: 'sale del historial mientras se retoma');
      expect(fit.isSessionActive, true);
      expect(fit.route, 'session');
      final live = fit.session!.exercises.single;
      expect(live.sets.map((x) => x.done), everyElement(true));
      expect(live.sets.length, 2);
      expect(fit.sessionElapsed, greaterThanOrEqualTo(1800));
    });

    test('finishing it again files it on its original day, not today', () {
      final s = log(daysAgo: 3);
      final day = s.date;
      fit.resumeLoggedSession(s);
      fit.addSet(0);
      fit.toggleSet(0, 2);
      fit.finishSession();

      final saved = fit.sessions.single;
      expect(saved.date, day);
      expect(saved.exercises.single.sets.length, 3);
    });

    test('the history stays in order after finishing an older workout', () {
      log(daysAgo: 1);
      final old = log(daysAgo: 5);
      fit.resumeLoggedSession(old);
      fit.finishSession();

      final dates = fit.sessions.map((s) => s.date).toList();
      expect(dates, orderedEquals([...dates]..sort()));
      expect(fit.sessions.length, 2);
    });

    test('a workout in progress is never overwritten by a resume', () {
      fit.startWorkout();
      fit.toggleMuscle('chest');
      fit.trainContinue();
      fit.startSession();
      final live = fit.session;

      final s = log(daysAgo: 2);
      fit.resumeLoggedSession(s);
      expect(identical(fit.session, live), true);
      expect(fit.sessions.single, s);
    });
  });
  group('#540 #539 #507 history fixes', () {
    test('a past set can become a warm-up and stops counting', () {
      final s = log();
      final e = s.exercises.single;
      fit.setLoggedKind(e, 0, SetKind.warmup);
      expect(e.sets[0].kind, SetKind.warmup);
      expect(e.sets[0].reps, 10);
      expect(s.volume, 8 * 70);
    });

    test('a whole workout can be marked as warm-up and undone', () {
      final s = log();
      expect(fit.allWarmup(s), false);
      fit.setAllWarmup(s, true);
      expect(fit.allWarmup(s), true);
      expect(s.volume, 0);
      fit.setAllWarmup(s, false);
      expect(fit.allWarmup(s), false);
      expect(s.volume, 10 * 60 + 8 * 70);
    });

    test('a past workout becomes a routine with its sets planned', () {
      final s = log(sets: [LoggedSet(5, 40, kind: SetKind.warmup), LoggedSet(8, 70)]);
      final id = fit.routineFromLogged(s, 'Push');
      final r = fit.routines.firstWhere((r) => r.id == id);
      expect(r.name, 'Push');
      final slot = r.exerciseIds.single;
      final plan = fit.plannedSets(r, slot);
      expect(plan.length, 2);
      expect(plan[0].kind, SetKind.warmup);
      expect(plan[1].reps, 8);
      expect(plan[1].weightKg, 70);
    });

    test('QA-454 only the warm-up of the course is left out, the one of an own workout stays', () {
      List<int> saved({int? course}) {
        final s = LoggedSession(DateTime.now(), 600, [
          LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(20, 0, kind: SetKind.warmup)]),
          LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(5, 40, kind: SetKind.warmup), LoggedSet(8, 70)]),
        ], course: course);
        final id = fit.routineFromLogged(s, 'Mine'), r = fit.routines.firstWhere((r) => r.id == id);
        return [for (final slot in r.exerciseIds) fit.plannedSets(r, slot).length];
      }

      expect(saved(), [1, 2]);
      expect(saved(course: 45), [2]);
    });

    test('two workouts on the same day give one point with the best set', () {
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day, 9);
      fit.sessions.add(LoggedSession(day, 600, [LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(10, 20)])]));
      fit.sessions.add(LoggedSession(day.add(const Duration(hours: 1)), 1800,
          [LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(5, 100)])]));
      final top = fit.exerciseSeries(bench.id, TrendKind.top);
      expect(top.length, 1);
      expect(top.single.value, 100);
      final sets = fit.exerciseSeries(bench.id, TrendKind.sets);
      expect(sets.single.value, 2);
    });
  });

  testWidgets('QA-045 the last set of a past workout asks before everything goes', (tester) async {
    fit.resetAllData();
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final s = log();
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    final page = tester.element(find.byType(Scaffold).first);
    showDaySheet(page, s.dayKey);
    await wait();
    showEditLoggedSheet(page, s, s.exercises.single);
    await wait();
    Future<void> takeAway() async {
      await tester.tap(find.bySemanticsLabel(t.removeSet).first);
      await wait();
    }

    await takeAway();
    expect(s.exercises.single.sets.length, 1);
    expect(find.text(t.deleteWorkoutBody), findsNothing);
    await takeAway();
    expect(find.text(t.deleteWorkoutBody), findsOneWidget);
    await tester.tap(find.text(t.cancel));
    await wait();
    expect((fit.sessions.length, s.exercises.single.sets.length), (1, 1));
    await takeAway();
    await tester.tap(find.text(t.delete).last);
    await wait();
    expect(fit.sessions, isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.text(bench.name), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-065 QA-069 the day sheet leaves an open workout alone and shows records in the own unit', (tester) async {
    fit.resetAllData();
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    fit.setExerciseUnits(bench.id, 'lb');
    log(daysAgo: 3, sets: [LoggedSet(5, 60)]);
    final s = log(daysAgo: 1, sets: [LoggedSet(5, 100)]);
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    showDaySheet(tester.element(find.byType(Scaffold).first), s.dayKey);
    await wait();
    expect(find.text('220.5×5'), findsNWidgets(2), reason: 'the set and the record under it');
    expect(find.text(titleCase(t.logWorkoutAction)), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(t.moreOptions).last);
    await wait();
    expect(find.text(t.continueWorkout), findsOneWidget);
    Navigator.of(tester.element(find.text(t.continueWorkout))).pop();
    await wait();
    fit
      ..startWithExercise(bench.id)
      ..parkSession();
    await wait();
    expect(find.text(titleCase(t.logWorkoutAction)), findsNothing);
    await tester.tap(find.bySemanticsLabel(t.moreOptions).last);
    await wait();
    expect(find.text(t.deleteWorkout), findsOneWidget);
    expect(find.text(t.continueWorkout), findsNothing);
    fit.saveAndExit();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-069l the column with the last time shows the set that a tap takes over', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    log(daysAgo: 3, sets: [LoggedSet(10, 20, kind: SetKind.warmup), LoggedSet(8, 60), LoggedSet(7, 65)]);
    fit.startPicking(on: shiftDays(todayDate(), -1));
    fit.togglePick(bench.id);
    fit.startSession();
    fit.setSessionReps(0, 0, 3);
    expect([for (final st in fit.session!.exercises.single.sets) st.kind], everyElement(SetKind.normal));
    await tester.pumpWidget(const GymManeApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('8×60'), findsOneWidget);
    expect(find.text('10×20'), findsNothing);
    await tester.tap(find.text('8×60'));
    await tester.pump(const Duration(milliseconds: 300));
    final first = fit.session!.exercises.single.sets.first;
    expect((first.reps, first.weight), (8, 60));
    fit.saveAndExit();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-069p the history of a move without weight shows its reps, not 0 kg', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    const push = 'I4hDWkc';
    LoggedSession on(int daysAgo, LoggedExercise e) =>
        LoggedSession(DateTime.now().subtract(Duration(days: daysAgo)), 600, [e]);
    fit.sessions.addAll([
      on(3, LoggedExercise(push, 'Push-up', 'chest', [LoggedSet(9, 0), LoggedSet(13, 0)])),
      on(2, LoggedExercise(push, 'Push-up', 'chest', [LoggedSet(0, 0, sec: 40)])),
      on(1, LoggedExercise(bench.id, bench.name, bench.primary, [LoggedSet(5, 60)])),
    ]);
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<List<String>> progressOf(String id) async {
      fit.openExercise(id);
      await wait();
      await tester.tap(find.bySemanticsLabel(t.moreOptions).last);
      await wait();
      await tester.tap(find.text(titleCase(t.progress)).last);
      await wait();
      final words = [for (final e in find.byType(Text).evaluate()) (e.widget as Text).data ?? ''];
      Navigator.of(tester.element(find.text(t.goalSet))).pop();
      await wait();
      return words;
    }

    final words = await progressOf(push);
    expect(words, containsAll(['13 reps', '0:40']));
    expect(words.where((w) => w.contains('kg')), isEmpty);
    expect(await progressOf(bench.id), containsAll(['60 kg', t.volumeSuffix(fit.volumeLabel(300))]));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-069r a workout has the same length in the list, on the day and in the report', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final s = log(daysAgo: 1)..durationSec = 1550;
    fit.goHistory(month: s.dayKey);
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    expect(find.textContaining('26 min', findRichText: true), findsWidgets);
    showDaySheet(tester.element(find.byType(Scaffold).first), s.dayKey);
    await wait();
    expect(find.text('26m'), findsOneWidget);
    final report = reportMarkdown(reportBlocks(fit.rangeReport(s.dayKey, s.dayKey), ReportKind.training));
    expect(report, contains('26 min'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-169k start and length of a workout written down fit on a narrow screen with large text', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setTextSize('large');
    addTearDown(() => fit.setTextSize('normal'));
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    fit.startPicking(on: shiftDays(todayDate(), -2));
    fit.togglePick(bench.id);
    fit.startSession();
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text(t.manualDurationUnset), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-169m the pace of the body weight fits on a narrow screen with large text', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('lb');
    for (var i = 20; i >= 0; i--) {
      fit.bodyweight.add(BodyweightEntry(shiftDays(todayDate(), -i).add(const Duration(hours: 8)), 100 - i * 0.3));
    }
    tester.view.physicalSize = const Size(640, 1600);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    expect(fit.weightPace, isNotNull);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: SizedBox.expand())));
    showBodyweightSheet(tester.element(find.byType(Scaffold)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('/${t.weekShort}'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA-169n confirming the length without changing it leaves the workout alone', (tester) async {
    await tester.runAsync(loadFonts);
    for (final (sec, shown) in [(1590, 27), (24000, 400)]) {
      fit.resetAllData();
      fit.completeOnboarding();
      final s = log(daysAgo: 1)
        ..durationSec = sec
        ..kcal = 210;
      await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: SizedBox.expand())));
      showDaySheet(tester.element(find.byType(Scaffold)), s.dayKey);
      await tester.pumpAndSettle();
      await tester.tap(find.text('${shown}m'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PrimaryButton).last);
      await tester.pumpAndSettle();
      expect((s.durationSec, s.kcal), (sec, 210));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    }
  });

  testWidgets('QA-169o 120 reps and 330 minutes are taken as typed, 120 planned reps can become a range', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setTypeNumbers(true);
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    fit.startPicking(on: shiftDays(todayDate(), -2));
    fit.togglePick('I4hDWkc');
    fit.startSession();
    final st = fit.session!.exercises.single.sets.first..reps = 11;
    await tester.pumpWidget(const GymManeApp());
    await wait();
    await tester.tap(find.byWidgetPredicate((w) => w is RollingText && w.text == '11').first, warnIfMissed: false);
    await wait();
    await tester.enterText(find.byType(TextField).last, '120');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await wait();
    expect(st.reps, 120);
    await tester.tap(find.text(t.manualDurationUnset));
    await wait();
    await tester.tap(find.byIcon(PhosphorIconsRegular.keyboard));
    await wait();
    await tester.enterText(find.byType(TextField).last, '330');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await wait();
    expect(fit.manualMinutes, 330, reason: 'a long hike');
    fit.discardSession();
    final id = fit.createRoutine('A');
    fit
      ..toggleRoutineExercise(id, 'I4hDWkc')
      ..setPlannedSets(id, 'I4hDWkc', const [PlannedSet(reps: 120)])
      ..openRoutine(id);
    await wait();
    await tester.tap(find.byIcon(PhosphorIconsRegular.slidersHorizontal).first);
    await wait();
    await tester.longPress(find.byWidgetPredicate((w) => w is StepperControl && w.value == '120'));
    await wait();
    expect(tester.takeException(), isNull);
    expect(find.text(t.repsMaxTitle), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-164c a double tap on the x of a saved set takes away one set', (tester) async {
    final s = log(sets: [for (var i = 0; i < 4; i++) LoggedSet(10 + i, 60)]);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: SizedBox.expand())));
    showEditLoggedSheet(tester.element(find.byType(Scaffold)), s, s.exercises.single);
    await tester.pumpAndSettle();
    final at = tester.getCenter(find.bySemanticsLabel(t.removeSet).at(1));
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 70));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect([for (final x in s.exercises.single.sets) x.reps], [10, 12, 13]);
    await tester.tap(find.bySemanticsLabel(t.removeSet).at(1));
    await tester.pump(const Duration(milliseconds: 500));
    expect([for (final x in s.exercises.single.sets) x.reps], [10, 13], reason: 'the next one works again');
  });

  testWidgets('QA-161c the recap, the month and the Strava list round the minutes like the workout', (tester) async {
    await tester.runAsync(loadFonts);
    fit.resetAllData();
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final s = log()..durationSec = 1590, month = DateTime(s.dayKey.year, s.dayKey.month);
    final recap = fit.recapFor(month), year = fit.recapForYear(month.year);
    expect([recap.minutes, recap.avgMinutes, ...recap.sessionMinutes], [27, 27, 27]);
    expect(year.sessionMinutes[month.month - 1], 27);
    fit.goHistory(month: month);
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait([int n = 10]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    expect(find.byWidgetPredicate((w) => w is RollIn && w.text == '27m'), findsOneWidget);
    showStravaSheet(tester.element(find.byType(Scaffold).first));
    await wait();
    expect(find.text('${t.setCount(2)} · 27 min'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
