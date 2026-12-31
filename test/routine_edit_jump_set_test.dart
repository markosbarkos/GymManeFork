import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/circuit.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/circuit_screen.dart';
import 'package:gymmane/screens/ladder_sheet.dart';
import 'package:gymmane/screens/routine_edit_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/ui_kit.dart' show titleCase;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('jump set desde el editor de rutina', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
    });

    testWidgets('el enlace pasa de nada a superserie, a jump set y vuelve a nada', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final id = fit.createRoutine('Par');
      final ids = fit.allExercises.take(2).map((e) => e.id).toList();
      for (final ex in ids) {
        fit.toggleRoutineExercise(id, ex);
      }
      fit.openRoutine(id);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: AnimatedBuilder(
          animation: fit,
          builder: (_, _) => Scaffold(body: RoutineEditScreen()),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      final r = fit.routines.single;

      await tester.tap(find.bySemanticsLabel('Chain with the next one'));
      await tester.pump(const Duration(seconds: 1));
      expect(fit.chainsToNext(r, ids[0]), isTrue);
      expect(fit.jumpsToNext(r, ids[0]), isFalse);
      expect(find.text('SUPERSET'), findsNWidgets(2));

      await tester.tap(find.bySemanticsLabel('Make it a jump set'));
      await tester.pump(const Duration(seconds: 1));
      expect(fit.jumpsToNext(r, ids[0]), isTrue);
      expect(find.text('JUMP SET'), findsNWidgets(2));
      expect(find.text('SUPERSET'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Unchain from the next one'));
      await tester.pump(const Duration(seconds: 1));
      expect(fit.chainsToNext(r, ids[0]), isFalse);
      expect(r.jumped, isEmpty);
      expect(find.text('JUMP SET'), findsNothing);
    });

    testWidgets('en una cadena de tres cada tarjeta describe el enlace que sale de ella', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final id = fit.createRoutine('Tres');
      final ids = fit.allExercises.take(3).map((e) => e.id).toList();
      for (final ex in ids) {
        fit.toggleRoutineExercise(id, ex);
      }
      fit.toggleChain(id, ids[0]);
      fit.toggleJump(id, ids[0]);
      fit.toggleChain(id, ids[1]);
      fit.openRoutine(id);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: AnimatedBuilder(
          animation: fit,
          builder: (_, _) => Scaffold(body: RoutineEditScreen()),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));

      final pills = tester
          .widgetList<Text>(find.byWidgetPredicate((w) => w is Text && (w.data == 'JUMP SET' || w.data == 'SUPERSET')))
          .map((w) => w.data)
          .toList();
      expect(pills, ['JUMP SET', 'SUPERSET', 'SUPERSET']);
      expect(find.bySemanticsLabel('Unchain from the next one'), findsOneWidget);
      expect(find.bySemanticsLabel('Make it a jump set'), findsOneWidget);
    });

    testWidgets('QA-049 delete tapped while the page is already leaving still asks', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final keep = fit.createRoutine('Keep'), id = fit.createRoutine('Push');
      fit.openRoutine(id);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: AnimatedBuilder(
          animation: fit,
          builder: (_, _) =>
              Scaffold(body: fit.route == 'routine-edit' ? RoutineEditScreen() : const SizedBox.expand()),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byIcon(PhosphorIconsRegular.trash).first);
      fit.closeRoutineEdit();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text(t.deleteRoutine), findsOneWidget);
      await tester.tap(find.text(t.delete));
      await tester.pump(const Duration(seconds: 1));
      expect(fit.routines.single.id, keep);
    });

    testWidgets('el plan va en la unidad del ejercicio y borrar la rutina pide confirmación', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final id = fit.createRoutine('Libras');
      final ex = fit.matchExerciseByName('Barbell Bench Press')!.id;
      fit.toggleRoutineExercise(id, ex);
      fit.setExerciseUnits(ex, 'lb');
      fit.setPlannedSets(id, ex, [PlannedSet(reps: 5, weightKg: fit.fromShownFor(ex, 100))]);
      fit.openRoutine(id);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: AnimatedBuilder(
          animation: fit,
          builder: (_, _) => fit.route == 'routine-edit' ? const Scaffold(body: RoutineEditScreen()) : const SizedBox(),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('100 lb'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(t.deleteRoutine));
      await tester.pumpAndSettle();
      expect(fit.routines, hasLength(1));
      await tester.tap(find.text(t.delete));
      await tester.pumpAndSettle();
      expect(fit.routines, isEmpty);
    });

    testWidgets('QA-164 a double tap on the bin or on copy counts once, the keyboard slides the buttons away', (tester) async {
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = const Size(768, 1664);
      addTearDown(tester.view.reset);
      final id = fit.createRoutine('Mine');
      for (final ex in fit.allExercises.take(5)) {
        fit.toggleRoutineExercise(id, ex.id);
      }
      fit.openRoutine(id);
      await tester.pumpWidget(const GymManeApp());
      Future<void> wait() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> twice(Finder what, int ms) async {
        final at = tester.getCenter(what);
        for (var i = 0; i < 2; i++) {
          await tester.tapAt(at);
          await tester.pump(Duration(milliseconds: ms));
        }
        await wait();
      }

      await wait();
      for (final (i, ms) in [0, 70, 300].indexed) {
        await twice(find.bySemanticsLabel(t.removeFromRoutine).at(1), ms);
        expect(fit.routines.single.exerciseIds.length, 4 - i);
      }
      double seen() => tester
          .widget<AnimatedOpacity>(
              find.ancestor(of: find.text(titleCase(t.startWorkout)), matching: find.byType(AnimatedOpacity)).first)
          .opacity;
      expect(seen(), 1);
      tester.view.viewInsets = const FakeViewPadding(bottom: 600);
      await tester.tap(find.byType(TextField).first);
      await wait();
      expect(seen(), 0);
      FocusManager.instance.primaryFocus?.unfocus();
      tester.view.viewInsets = FakeViewPadding.zero;
      await wait();
      expect(seen(), 1);
      await twice(find.bySemanticsLabel(t.duplicateRoutine), 80);
      expect([for (final r in fit.routines) r.exerciseIds.length], [2, 2]);
      expect(fit.activeRoutineId, fit.routines.last.id);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('QA-164b a double tap takes away one set, one step of a progression, one step of a circuit', (tester) async {
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = const Size(768, 1664);
      addTearDown(tester.view.reset);
      final id = fit.createRoutine('Mine'), ex = fit.allExercises.first;
      fit.toggleRoutineExercise(id, ex.id);
      final steps = [ex.id, for (final e in fit.allExercises.skip(1).take(4)) e.id];
      fit
        ..setPlannedSets(id, ex.id, [for (var i = 0; i < 5; i++) PlannedSet(reps: 6 + i)])
        ..setLadder(id, ex.id, steps)
        ..openRoutine(id);
      await tester.pumpWidget(const GymManeApp());
      Future<void> wait() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> twice(Finder what) async {
        final at = tester.getCenter(what);
        for (var i = 0; i < 2; i++) {
          await tester.tapAt(at);
          await tester.pump(const Duration(milliseconds: 70));
        }
        await wait();
      }

      final r = fit.routines.single;
      BuildContext page() => tester.element(find.byType(RoutineEditScreen));
      await wait();
      await tester.tap(find.byIcon(PhosphorIconsRegular.slidersHorizontal).first);
      await wait();
      await twice(find.bySemanticsLabel(t.removeSet).at(1));
      expect([for (final p in fit.plannedSets(r, ex.id)) p.reps], [6, 8, 9, 10]);
      Navigator.of(page()).pop();
      await wait();
      showLadderSheet(page(), id, ex);
      await wait();
      await twice(find.byIcon(PhosphorIconsRegular.x).first);
      expect(r.ladders.single.length, 4);
      Navigator.of(page()).pop();
      await wait();
      final c = fit.newCircuit()..name = 'Mix';
      c.steps.addAll([for (final step in steps) CircuitStep(step)]);
      fit.saveCircuit(c);
      showCircuitEditor(page(), circuit: c);
      await wait();
      await twice(find.byIcon(PhosphorIconsRegular.x).first);
      await twice(find.byIcon(PhosphorIconsRegular.copy).first);
      await tester.tap(find.text(titleCase(t.save)).last);
      await wait();
      expect(fit.circuits.single.steps.length, 5);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
