import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:gymmane/widgets/guide_art.dart';
import 'package:gymmane/widgets/guide_kit.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

const fly = 'yz9nUhF';
const push = 'I4hDWkc';
const plank = 'side-plank-hold';
const bench = 'EIeI8Vf';

Future<void> open(WidgetTester tester, {Size size = const Size(390, 844), bool sets = false}) async {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2;
  addTearDown(tester.view.reset);
  guideNow = tester.binding.clock.now;
  fit.resetAllData();
  fit.onboarded = true;
  fit.setBySets(sets);
}

Future<void> show(WidgetTester tester) async {
  await tester.pumpWidget(const GymManeApp());
  await wait(tester, 1);
}

Future<void> wait(WidgetTester tester, double seconds) async {
  for (var i = 0; i < seconds * 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tap(WidgetTester tester, Finder what, [double after = 0.6]) async {
  await tester.tap(what);
  await wait(tester, after);
}

Future<void> close(WidgetTester tester) async {
  if (fit.session != null) fit.saveAndExit();
  fit.resetAllData();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 30));
  guideNow = DateTime.now;
}

Future<List<int>> drawing(WidgetTester tester) async {
  final board = find.descendant(of: find.byType(GuideArt), matching: find.byType(RepaintBoundary)).first;
  final dots = await tester.runAsync(() async {
    final image = await tester.renderObject<RenderRepaintBoundary>(board).toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return dots!;
}

void run(List<String> ids) {
  if (fit.session != null) fit.saveAndExit();
  fit.startPicking();
  ids.forEach(fit.togglePick);
  fit.startSession();
}

void main() {
  testWidgets('pick a muscle, press Start, and the rest needs one hand at most', (tester) async {
    await open(tester);
    fit.startWorkout(['chest']);
    fit.trainContinue();
    fit.sessionPicks.where((id) => !fit.canPickSets(id)).toList().forEach(fit.togglePick);
    if (fit.sessionPicks.isEmpty) fit.togglePick(push);
    await show(tester);

    expect(find.text('Chest'), findsWidgets);
    expect(fit.sessionPicks, isNotEmpty);
    final first = fit.exerciseById(fit.sessionPicks.first)!;
    await tap(tester, find.text('Easy'));
    expect(fit.level, 0);
    await tap(tester, find.text('Hard'));
    expect(fit.level, 2);
    await tap(tester, find.text('Start'));

    expect(find.text(first.name), findsOneWidget);
    expect(find.text('Get ready'), findsOneWidget);
    await wait(tester, 5);
    expect(find.text('Set 1 of 4'), findsOneWidget);

    await tap(tester, find.byIcon(PhosphorIconsFill.pause));
    final left = fit.guide!.left;
    await wait(tester, 7);
    expect(fit.guide!.left, left, reason: 'paused means paused');
    await tap(tester, find.byIcon(PhosphorIconsFill.play));
    await wait(tester, 5);
    expect(fit.guide!.left, lessThan(left));

    await tap(tester, find.byIcon(PhosphorIconsFill.skipForward));
    expect(find.text('Rest'), findsOneWidget);
    expect(find.text('Next: set 2 of 4'), findsOneWidget);
    expect(find.text('Rest over'), findsNothing);
    expect(fit.session!.exercises.first.sets.first.done, true);

    await tap(tester, find.byIcon(PhosphorIconsFill.skipForward), 3.2);
    expect(find.text('Set 2 of 4'), findsOneWidget);
    expect(find.text('Rest over'), findsNothing, reason: 'the page itself says it');
    await tap(tester, find.byIcon(PhosphorIconsFill.skipBack), 0.4);
    expect(find.text('Set 1 of 4'), findsOneWidget, reason: 'back right away means the set before');
    await wait(tester, 6);

    await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
    expect(fit.sessionPaused, true, reason: 'the list waits for you');
    expect(find.text('End workout'), findsOneWidget);
    await tap(tester, find.text('End workout'), 1);
    expect(find.text('End workout?'), findsOneWidget);
    await tap(tester, find.text('Just stopping'), 2);
    expect(fit.session!.complete, true);
    expect(fit.session!.ended, EndWhy.just);
    expect(find.text('What you did counts'), findsOneWidget);
    await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
    expect(find.text('Keep training'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('by sets there is no clock: do the reps, tap Continue, rest', (tester) async {
    await open(tester, sets: true);
    run([push, fly]);
    await show(tester);

    final first = fit.session!.exercises.first;
    expect(find.text('Set 1 of 3'), findsOneWidget);
    expect(find.text('Exercise 1 of 2'), findsOneWidget);
    expect(find.text('Get ready'), findsNothing);
    expect(find.text('${first.sets.first.aim}'), findsOneWidget);
    await wait(tester, 90);
    expect(find.text('Set 1 of 3'), findsOneWidget, reason: 'a set waits for you');

    await tap(tester, find.text('Continue'));
    expect(find.text('Rest'), findsOneWidget);
    expect(find.text('Next: set 2 of 3'), findsOneWidget);
    expect((first.sets.first.done, first.sets.first.reps), (true, first.sets.first.aim));
    await tap(tester, find.text('Continue'));
    expect(find.text('Set 2 of 3'), findsOneWidget);

    await tap(tester, find.byType(RepRing));
    expect(find.text('How many did you do?'), findsOneWidget);
    await tap(tester, find.byIcon(PhosphorIconsBold.minus), 0.2);
    await tap(tester, find.byIcon(PhosphorIconsBold.minus), 0.2);
    await tap(tester, find.text('Save'), 1);
    expect((first.sets[1].done, first.sets[1].reps), (true, first.sets[1].aim! - 2));
    expect(find.text('Rest'), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-069e two quick taps on Continue or back count as one', (tester) async {
    await open(tester, sets: true);
    final id = fit.createRoutine('Pair');
    for (final ex in [push, fly]) {
      fit.toggleRoutineExercise(id, ex);
    }
    fit.toggleChain(id, push);
    fit.startRoutine(fit.routineById(id)!);
    await show(tester);
    int done() => fit.session!.exercises.expand((e) => e.sets).where((st) => st.done).length;
    Future<void> twice(Finder what) async {
      await tester.tap(what);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(what);
      await wait(tester, 0.6);
    }

    await twice(find.text('Continue'));
    expect((done(), fit.currentExercise!.id, fit.guide!.phase), (1, fly, Phase.work), reason: 'nobody did the second one');
    await twice(find.text('Continue'));
    expect((done(), fit.guide!.phase), (2, Phase.rest), reason: 'the break is not skipped');
    await tap(tester, find.text('Continue'));
    expect((done(), fit.currentExercise!.id, fit.guide!.phase), (2, push, Phase.work));
    await twice(find.byIcon(PhosphorIconsFill.skipBack));
    expect((done(), fit.currentExercise!.id), (1, fly));
    await tap(tester, find.text('Continue'));
    expect(fit.guide!.phase, Phase.rest);
    await wait(tester, fit.guide!.leftMs / 1000 + 0.1);
    expect((done(), fit.guide!.phase), (2, Phase.work));
    await tap(tester, find.text('Continue'), 0.1);
    expect((done(), fit.guide!.phase), (2, Phase.work), reason: 'the break ended just before the tap that should end it');
    await close(tester);
  });

  testWidgets('QA-163 skipping ahead on purpose counts every tap, a double tap counts once', (tester) async {
    await open(tester);
    final id = fit.createRoutine('Pair');
    fit.toggleRoutineExercise(id, push);
    fit.bumpRoutineSets(id, push, 3);
    fit.startRoutine(fit.routineById(id)!);
    await show(tester);
    final skip = find.byIcon(PhosphorIconsFill.skipForward);
    (Phase, int) at() => (fit.guide!.phase, fit.guide!.set);
    Future<void> taps(int n, int ms) async {
      for (var i = 0; i < n; i++) {
        await tester.tap(skip);
        await tester.pump(Duration(milliseconds: ms));
      }
    }

    while (fit.guide!.phase != Phase.work) {
      await taps(1, 400);
    }
    expect(at(), (Phase.work, 0));
    await taps(6, 250);
    expect(at(), (Phase.work, 2), reason: 'work, break shortened, next set: three taps a set');
    await tester.tap(find.byIcon(PhosphorIconsFill.skipBack));
    await tester.pump(const Duration(milliseconds: 100));
    final back = fit.guide;
    await tester.tap(skip);
    await tester.pump(const Duration(milliseconds: 400));
    expect(identical(fit.guide, back), isFalse, reason: 'forward right after back works');
    while (fit.guide!.phase != Phase.work) {
      await taps(1, 400);
    }
    await taps(2, 80);
    expect(fit.guide!.phase, Phase.rest);
    await close(tester);
  });
  testWidgets('QA-169c with calm motion the weight opens and closes at once, without an error', (tester) async {
    await open(tester);
    fit.setCalmMotion(true);
    run([fly]);
    await show(tester);
    final chip = find.byIcon(PhosphorIconsFill.barbell);
    final shut = tester.getSize(find.ancestor(of: chip, matching: find.byType(DecoratedBox)).first).width;
    await tap(tester, chip);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.ancestor(of: chip, matching: find.byType(DecoratedBox)).first).width, greaterThan(shut + 60));
    await tap(tester, chip);
    expect(tester.takeException(), isNull);
    await close(tester);
  });
  testWidgets('QA-078 a second quick tap on Start or on the last Continue does nothing on the next page', (tester) async {
    await open(tester, size: const Size(412, 892), sets: true);
    Future<void> twiceAt(Finder what) async {
      final at = tester.getCenter(what);
      for (var i = 0; i < 2; i++) {
        await tester.tapAt(at);
        await tester.pump(const Duration(milliseconds: 80));
      }
      await wait(tester, 0.6);
    }

    fit.startPicking();
    fit.togglePick(push);
    await show(tester);
    await twiceAt(find.text(t.circuitStart));
    expect((fit.guide!.phase, fit.guide!.set, fit.guideDidWork), (Phase.work, 0, false), reason: 'no set is done yet');
    while (fit.session!.exercises.single.sets.where((st) => st.open).length > 1 || fit.guide!.phase != Phase.work) {
      await tap(tester, find.text('Continue'), 0.4);
    }
    await twiceAt(find.text('Continue'));
    expect((fit.isSessionComplete, fit.sessions.length), (true, 1), reason: 'the end is still there to look at');
    await tap(tester, find.text(titleCase(t.done)));
    expect((fit.session, fit.sessions.length), (null, 1));
    await close(tester);
  });

  testWidgets('QA-079c two quick taps on an exercise or on "Make one" do it once', (tester) async {
    await open(tester, size: const Size(412, 892));
    await show(tester);
    fit.openExercise(push);
    await tester.pump(const Duration(milliseconds: 80));
    final play = find.byWidgetPredicate((w) => w is DockKey && w.label == t.startNow);
    await tester.tapAt(tester.getCenter(play));
    await wait(tester, 0.6);
    expect((fit.session, fit.route), (null, 'exercise-detail'), reason: 'the second tap on the row starts nothing');
    await tap(tester, play);
    expect((fit.isSessionActive, fit.route), (true, 'session'));
    fit.discardSession();
    fit.goRoutines();
    await wait(tester, 1);
    final depth = fit.routeDepth;
    final make = tester.getCenter(find.bySemanticsLabel(t.createCustom));
    await tester.tapAt(make);
    await tester.tapAt(make);
    await wait(tester, 0.6);
    expect((fit.routines.length, fit.route, fit.routeDepth), (0, 'make-workout', depth + 1));
    await close(tester);
  });

  testWidgets('with weights there is a button for doing fewer', (tester) async {
    await open(tester, sets: true);
    run([bench]);
    await show(tester);
    final sets = fit.session!.exercises.first.sets;
    await tap(tester, find.text('I did fewer'), 1);
    expect(find.text('${sets.first.aim! - 1}'), findsOneWidget);
    await tap(tester, find.text('Save'), 1);
    expect((sets.first.done, sets.first.reps), (true, sets.first.aim! - 1));
    expect(find.text('I did fewer'), findsNothing);
    await close(tester);
  });

  testWidgets('a set can be skipped, and one exercise ends on All done', (tester) async {
    await open(tester, sets: true);
    run([push]);
    await show(tester);
    await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
    await tap(tester, find.text('Skip this set'), 1);
    expect(find.text('Set 2 of 3'), findsOneWidget, reason: 'nothing to rest from');
    expect(fit.session!.exercises.first.sets.first.done, false);
    await tap(tester, find.text('Continue'));
    await tap(tester, find.text('Continue'));
    await tap(tester, find.text('Continue'), 2);
    expect(fit.session!.complete, true);
    expect(find.text('All done'), findsOneWidget);
    expect(find.text('2 sets done'), findsOneWidget);
    await tap(tester, find.text('Done'), 1.5);
    expect((fit.session, fit.sessions.length), (null, 1));
    await close(tester);
  });

  testWidgets('the weight opens, changes and says what goes on each side', (tester) async {
    await open(tester);
    fit.startPicking();
    fit.togglePick(bench);
    fit.startSession();
    await show(tester);

    expect(find.text('20 kg'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsRegular.plus), findsNothing);
    await tap(tester, find.text('20 kg'));
    for (var i = 0; i < 4; i++) {
      await tap(tester, find.byIcon(PhosphorIconsRegular.plus), 0.2);
    }
    expect(find.text('30 kg'), findsOneWidget);
    expect(find.textContaining('Per side:'), findsOneWidget);
    expect([for (final st in fit.session!.exercises.first.sets) st.weight], everyElement(30));
    await tap(tester, find.text('30 kg'));
    expect(find.byIcon(PhosphorIconsRegular.plus), findsNothing);
    await close(tester);
  });

  testWidgets('leaving pauses, the small bar brings it back where it was', (tester) async {
    await open(tester);
    run([fly, push]);
    await show(tester);
    await wait(tester, 9);
    await tap(tester, find.byIcon(PhosphorIconsRegular.caretDown), 1.5);
    expect((fit.route, fit.sessionPaused), ('home', true));
    final left = fit.guide!.left;
    await wait(tester, 20);
    expect(fit.guide!.left, left);
    expect(find.text(t.stoppedHalfway), findsOneWidget);
    fit.goExercises();
    await wait(tester, 1);
    expect(find.textContaining('min left'), findsOneWidget);
    await tap(tester, find.textContaining('min left'), 1.5);
    expect((fit.route, fit.sessionPaused), ('session', false));
    expect(find.text('Set 1 of 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('by sets the small bar says which exercise, or which set', (tester) async {
    await open(tester, sets: true);
    run([push, fly]);
    await show(tester);
    await tap(tester, find.byIcon(PhosphorIconsRegular.caretDown), 1.5);
    fit.goExercises();
    await wait(tester, 1);
    await tap(tester, find.text('Exercise 1 of 2'), 1.5);
    expect((fit.route, fit.sessionPaused), ('session', false));
    run([push]);
    await wait(tester, 1);
    await tap(tester, find.byIcon(PhosphorIconsRegular.caretDown), 1.5);
    expect(fit.route, 'exercises');
    expect(find.text('Set 1 of 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('ending asks why, once', (tester) async {
    await open(tester);
    run([fly]);
    await show(tester);
    Future<void> ask() async {
      await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
      await tap(tester, find.text('End workout'), 1);
      expect(find.text('End workout?'), findsOneWidget);
    }

    await ask();
    await tester.tapAt(const Offset(20, 60));
    await wait(tester, 1);
    expect((fit.guiding, fit.sessionPaused), (true, false), reason: 'closing it goes on');

    await ask();
    await tap(tester, find.text('No time'), 1.5);
    expect((fit.route, fit.sessionPaused, fit.sessionParked), ('home', true, true), reason: 'it waits for later today');
    await tap(tester, find.text(t.carryOn), 1.5);
    expect(fit.route, 'session');

    await ask();
    await tap(tester, find.text('I’m sick'), 1);
    expect(find.text('Get well first'), findsOneWidget);
    await tap(tester, find.text('Done'), 2);
    expect(fit.session, isNull);
    expect(fit.sessions, isEmpty, reason: 'nothing was done');
    await close(tester);
  });

  testWidgets('the list jumps to another exercise', (tester) async {
    await open(tester);
    run([fly, plank]);
    await show(tester);
    await wait(tester, 6);
    await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('3 × 30 s each\u00a0side'), findsOneWidget);
    await tap(tester, find.text('Side Plank'), 1);
    expect(fit.session!.currentIndex, 1);
    expect(fit.sessionPaused, false);
    await wait(tester, 5);
    expect(find.text('Set 1 of 3 · Left side'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the drawing moves with the clock and stops with it', (tester) async {
    await open(tester);
    await tester.runAsync(Figures.load);
    run(['tuck-jump', push]);
    await show(tester);
    await wait(tester, 5.5);
    expect(fit.guide!.phase, Phase.work);

    final first = await drawing(tester);
    expect(first.where((v) => v > 200).length, greaterThan(2000), reason: 'something is drawn');
    await wait(tester, 0.4);
    final second = await drawing(tester);
    expect(listEquals(first, second), isFalse, reason: 'it moves');

    await tap(tester, find.byIcon(PhosphorIconsFill.pause), 0.2);
    expect(tester.takeException(), isNull);
    final paused = await drawing(tester);
    await wait(tester, 2);
    expect(listEquals(paused, await drawing(tester)), isTrue, reason: 'it stops');

    await tap(tester, find.byIcon(PhosphorIconsFill.play), 0.5);
    expect(listEquals(paused, await drawing(tester)), isFalse, reason: 'it goes on');
    for (final icon in [PhosphorIconsFill.skipForward, PhosphorIconsFill.skipBack]) {
      await tap(tester, find.byIcon(icon), 0.3);
      expect(tester.takeException(), isNull);
    }
    await close(tester);
  });

  testWidgets('nothing spills over, for every exercise', (tester) async {
    await open(tester, size: const Size(320, 568));
    run([fly]);
    await show(tester);
    Future<void> look(String id, Phase phase) async {
      final e = fit.currentExercise!;
      fit.session!.guide = GuideClock(phase, 40, own: 0);
      fit.sessionPaused = true;
      fit.notifyListeners();
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.takeException(), isNull, reason: '${e.name} ${phase.name}');
    }

    final ids = [for (final e in fit.allExercises) e.id];
    for (final id in ids) {
      run([id]);
      await look(id, Phase.work);
    }
    for (final id in ids.take(60)) {
      run([id]);
      for (final phase in Phase.values) {
        await look(id, phase);
      }
    }

    fit.setBySets(true);
    Future<void> counted(String id) async {
      run([id]);
      for (final paused in [false, true]) {
        fit.sessionPaused = paused;
        fit.notifyListeners();
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.takeException(), isNull, reason: '${fit.currentExercise!.name} by sets');
      }
    }

    for (final id in ids) {
      await counted(id);
    }

    ids.sort((a, b) => fit.exerciseById(b)!.name.length - fit.exerciseById(a)!.name.length);
    for (final size in const [Size(360, 640), Size(844, 390), Size(640, 360), Size(800, 1280)]) {
      tester.view.physicalSize = size * 2;
      for (final id in ids.take(25)) {
        run([id]);
        for (final phase in Phase.values) {
          await look(id, phase);
        }
        await counted(id);
      }
    }

    tester.view.physicalSize = const Size(360, 640) * 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final id in ids.take(25)) {
      run([id]);
      for (final phase in Phase.values) {
        await look(id, phase);
      }
      await counted(id);
    }
    await close(tester);
  });
}
