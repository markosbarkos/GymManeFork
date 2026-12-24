import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:gymmane/widgets/guide_art.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

const fly = 'yz9nUhF';
const push = 'I4hDWkc';
const plank = 'side-plank-hold';
const bench = 'EIeI8Vf';

Future<void> open(WidgetTester tester, {Size size = const Size(390, 844)}) async {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2;
  addTearDown(tester.view.reset);
  guideNow = tester.binding.clock.now;
  fit.resetAllData();
  fit.onboarded = true;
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
    await tap(tester, find.text('End workout'), 2);
    expect(fit.session!.complete, true);
    expect(find.text('Keep training'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    expect(find.textContaining('min left'), findsOneWidget);
    await tap(tester, find.textContaining('min left'), 1.5);
    expect((fit.route, fit.sessionPaused), ('session', false));
    expect(find.text('Set 1 of 3'), findsOneWidget);
    await close(tester);
  });

  testWidgets('ending with nothing done asks first', (tester) async {
    await open(tester);
    run([fly]);
    await show(tester);
    await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
    await tap(tester, find.text('End workout'), 1);
    expect(find.text('Discard workout?'), findsOneWidget);
    await tap(tester, find.text('Keep training'), 1);
    expect((fit.guiding, fit.sessionPaused), (true, false));
    await tap(tester, find.byIcon(PhosphorIconsBold.dotsThree));
    await tap(tester, find.text('End workout'), 1);
    await tap(tester, find.text('Discard'), 2);
    expect(fit.session, isNull);
    expect(fit.sessions, isEmpty);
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

    ids.sort((a, b) => fit.exerciseById(b)!.name.length - fit.exerciseById(a)!.name.length);
    for (final size in const [Size(360, 640), Size(844, 390), Size(640, 360), Size(800, 1280)]) {
      tester.view.physicalSize = size * 2;
      for (final id in ids.take(25)) {
        run([id]);
        for (final phase in Phase.values) {
          await look(id, phase);
        }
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
    }
    await close(tester);
  });
}
