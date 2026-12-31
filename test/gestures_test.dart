import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/screens/moments_screen.dart';
import 'package:gymmane/screens/routine_edit_screen.dart';
import 'package:gymmane/screens/settings_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/glass.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cerrar hojas', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
    });

    testWidgets('#227 una hoja larga se cierra tirando hacia abajo', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      })));
      showAppSheet<void>(
        context: ctx,
        builder: (_) => SingleChildScrollView(
          child: Column(children: [for (var i = 0; i < 60; i++) SizedBox(height: 40, child: Text('fila $i'))]),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('fila 0'), findsOneWidget);
      await tester.drag(find.text('fila 2'), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.text('fila 0'), findsNothing);
    });
  });

  testWidgets('QA-131 a sheet that may not close yet stands still, and closes later', (tester) async {
    late BuildContext ctx;
    var busy = true;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    showAppSheet<void>(
      context: ctx,
      builder: (_) => StatefulBuilder(builder: (_, s) {
        set = s;
        return PopScope(
          canPop: !busy,
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(children: [for (var i = 0; i < 60; i++) SizedBox(height: 40, child: Text('row $i'))]),
          ),
        );
      }),
    );
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text('row 0'));
    await tester.drag(find.text('row 2'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('row 0')), top);
    set(() => busy = false);
    await tester.pumpAndSettle();
    await tester.drag(find.text('row 2'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('row 0'), findsNothing);
  });

  testWidgets('QA-176 a sheet that may not close yet is not dragged away by its head either', (tester) async {
    late BuildContext ctx;
    var busy = true;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    showAppSheet<void>(
      context: ctx,
      builder: (_) => StatefulBuilder(builder: (_, s) {
        set = s;
        return PopScope(
          canPop: !busy,
          child: const SizedBox(height: 300, width: double.infinity, child: Center(child: Text('timer'))),
        );
      }),
    );
    await tester.pumpAndSettle();
    final head = Offset(400, tester.getRect(find.byWidgetPredicate((w) => w is PopScope)).top + 10);
    for (final from in [head, tester.getCenter(find.text('timer'))]) {
      await tester.dragFrom(from, const Offset(0, 250));
      await tester.pumpAndSettle();
      await tester.flingFrom(from, const Offset(0, 100), 2000);
      await tester.pumpAndSettle();
      expect(find.text('timer'), findsOneWidget);
    }
    set(() => busy = false);
    await tester.pumpAndSettle();
    await tester.dragFrom(head, const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(find.text('timer'), findsNothing);
  });

  group('arrastrar en la rutina', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
      fit.setUnits('kg');
    });

    testWidgets('#251 arrastrar al borde de abajo desplaza la lista de la rutina', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final id = fit.createRoutine('Larga');
      for (final ex in fit.allExercises.take(15)) {
        fit.toggleRoutineExercise(id, ex.id);
      }
      fit.openRoutine(id);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: AnimatedBuilder(
          animation: fit,
          builder: (_, _) => const Scaffold(body: RoutineEditScreen()),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));

      final handle = find.byType(ReorderableDragStartListener).first;
      await tester.ensureVisible(handle);
      await tester.pump(const Duration(milliseconds: 300));
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      final start = scroll.pixels;

      final drag = await tester.startGesture(tester.getCenter(handle));
      await drag.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(milliseconds: 100));
      await drag.moveTo(const Offset(200, 790));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(scroll.pixels, greaterThan(start + 100));
      await drag.up();
      await tester.pump(const Duration(seconds: 1));
    });
  });

  for (final still in [false, true]) {
    group(still ? 'QA-132 the same with the animations of Android off' : 'QA-123 a double tap does one thing', () {
      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        await Store.instance.init();
        fit.resetAllData();
        fit.onboarded = true;
        fit.nutritionBeta = false;
      });

      Future<void> settle(WidgetTester tester) async {
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> twice(WidgetTester tester, Offset at, {int gap = 80}) async {
        await tester.tapAt(at);
        await tester.pump();
        await tester.pump(Duration(milliseconds: gap));
        await tester.tapAt(at);
        await settle(tester);
      }

      Future<void> start(WidgetTester tester, String route) async {
        tester.view.physicalSize = const Size(384, 832);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        if (still) {
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        fit.resetRoute('home');
        fit.pushRoute(route);
        await tester.pumpWidget(const GymManeApp());
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> close(WidgetTester tester) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }

      testWidgets('on Save in a sheet, nothing of the page below is tapped', (tester) async {
        var below = 0, saved = 0;
        late BuildContext ctx;
        await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Builder(builder: (c) {
          ctx = c;
          return GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => below++, child: const SizedBox.expand());
        })));
        for (final gap in [40, 80, 120]) {
          saved = 0;
          for (final show in [showAppSheet<void>, showAppDialog<void>]) {
            show(
              context: ctx,
              builder: (sheet) => Center(
                child: PrimaryButton(
                    label: 'Save',
                    onTap: () {
                      saved++;
                      Navigator.of(sheet).pop();
                    }),
              ),
            ).ignore();
            await settle(tester);
            await twice(tester, tester.getCenter(find.text('Save')), gap: gap);
            expect(find.text('Save'), findsNothing);
          }
          expect((saved, below), (2, 0), reason: 'after $gap ms');
        }
      });

      testWidgets('on a card, the sheet that opens stays open', (tester) async {
        await start(tester, 'settings');
        for (final gap in [40, 80, 160]) {
          await twice(tester, tester.getCenter(find.text(t.male).first), gap: gap);
          expect(find.byType(AppSheet), findsOneWidget, reason: 'after $gap ms');
          Navigator.of(tester.element(find.byType(AppSheet))).pop();
          await settle(tester);
        }
        await close(tester);
      });

      testWidgets('on a door to another page, nothing on that page is tapped', (tester) async {
        await start(tester, 'preferences');
        for (final (id, door) in [
          ('general', t.sectionGeneral),
          ('training', t.sectionTraining),
          ('data', t.sectionData),
          ('home', t.sectionHome),
        ]) {
          await tester.scrollUntilVisible(find.text(door), 120, scrollable: find.byType(Scrollable).first);
          await tester.pump();
          final before = jsonEncode(fit.toJson());
          await twice(tester, tester.getCenter(find.text(door)));
          expect(fit.route, 'preferences/$id');
          expect(glassOpen.value, 0, reason: door);
          expect(jsonEncode(fit.toJson()), before, reason: door);
          expect(await tester.binding.handlePopRoute(), isTrue);
          await settle(tester);
          expect(fit.route, 'preferences');
        }
        await close(tester);
      });

      testWidgets('on Back, even before the next picture, goes back one page', (tester) async {
        await start(tester, 'preferences');
        fit.goAbout();
        await settle(tester);
        final back = tester.getCenter(find.byType(RoundBtn).first);
        await tester.tapAt(back);
        await tester.tapAt(back);
        await settle(tester);
        expect(fit.route, 'preferences');
        await tester.tap(find.text(t.sectionGeneral));
        await settle(tester);
        expect(fit.route, 'preferences/general', reason: 'taps work again');
        await close(tester);
      });

      testWidgets('on Done at the bottom, the bar that comes back is not tapped', (tester) async {
        await start(tester, 'setup/free');
        for (final gap in [40, 80, 160]) {
          await twice(tester, tester.getCenter(find.byIcon(PhosphorIconsBold.check).last), gap: gap);
          expect(fit.route, 'home', reason: 'after $gap ms');
          fit.pushRoute('setup/free');
          await settle(tester);
        }
        await close(tester);
      });

      testWidgets('QA-190 a swipe right after a page change scrolls, and a tap elsewhere counts', (tester) async {
        await start(tester, 'preferences');
        ScrollPosition list() => tester
            .state<ScrollableState>(find.descendant(of: find.byType(SettingsScreen).last, matching: find.byType(Scrollable)).first)
            .position;
        for (final wait in [60, 130, 200, 250]) {
          await tester.scrollUntilVisible(find.text(t.sectionGeneral), -120, scrollable: find.byType(Scrollable).first);
          await tester.tap(find.text(t.sectionGeneral));
          await tester.pump();
          await tester.pump(Duration(milliseconds: wait));
          await tester.dragFrom(const Offset(190, 700), const Offset(0, -400));
          await tester.pump();
          expect(list().pixels, greaterThan(60), reason: 'swipe after $wait ms');
          await settle(tester);
          expect(await tester.binding.handlePopRoute(), isTrue);
          await settle(tester);
          await tester.tap(find.text(t.sectionGeneral));
          await tester.pump();
          await tester.pump(Duration(milliseconds: wait));
          await tester.tap(find.byType(RoundBtn).last);
          await settle(tester);
          expect(fit.route, wait == 60 && !still ? 'preferences/general' : 'preferences', reason: 'back after $wait ms');
          fit.resetRoute('home');
          fit.pushRoute('preferences');
          await settle(tester);
        }
        await close(tester);
      });

      testWidgets('QA-190 beside a sheet that is opening closes it, and the page takes a tap elsewhere at once',
          (tester) async {
        var low = 0, high = 0;
        late BuildContext ctx;
        await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Builder(builder: (c) {
          ctx = c;
          return Column(children: [
            for (final tap in [() => high++, () => low++])
              Expanded(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: tap, child: const SizedBox.expand())),
          ]);
        })));
        await tester.tapAt(const Offset(400, 590));
        expect(low, 1);
        showAppSheet<void>(context: ctx, builder: (_) => const SizedBox(height: 200, child: Text('sheet'))).ignore();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tapAt(const Offset(400, 100));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(const Offset(400, 100));
        expect(high, 0, reason: 'the second tap of a double tap');
        await tester.tapAt(const Offset(40, 260));
        expect(high, 1);
        await settle(tester);
        expect(find.text('sheet'), findsNothing);
      });

      testWidgets('QA-190 four tabs, one after the other, all open', (tester) async {
        await start(tester, 'home');
        fit.setNutritionBeta(true);
        fit.resetRoute('home');
        await settle(tester);
        final bar = [
          for (final icon in [PhosphorIconsRegular.barbell, PhosphorIconsRegular.heartbeat])
            if (find.byIcon(icon).evaluate().isNotEmpty) tester.getCenter(find.byIcon(icon).last),
        ];
        expect(bar, isNotEmpty);
        final seen = <String>[];
        for (final at in const [Offset(150, 784), Offset(235, 784), Offset(320, 784), Offset(60, 784)]) {
          await tester.tapAt(at);
          await tester.pump(const Duration(milliseconds: 100));
          seen.add(fit.route);
        }
        expect(seen.toSet(), hasLength(4), reason: '$seen');
        await settle(tester);
        await close(tester);
      });

      testWidgets('QA-190 on a button of a window, the page below stays as it is, also after 160 ms', (tester) async {
        await start(tester, 'preferences');
        final nav = tester.element(find.byType(SettingsScreen).last);
        final page = tester.getCenter(find.text(t.sectionGeneral));
        for (final gap in [80, 160, 240]) {
          showAppDialog<void>(
            context: nav,
            builder: (d) => Stack(children: [
              Positioned(
                left: page.dx - 30,
                top: page.dy - 30,
                width: 60,
                height: 60,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(d).pop(),
                  child: const Text('OK'),
                ),
              ),
            ]),
          ).ignore();
          await settle(tester);
          await twice(tester, page, gap: gap);
          expect(find.text('OK'), findsNothing);
          expect(fit.route, 'preferences', reason: 'after $gap ms');
        }
        await close(tester);
      });

      testWidgets('on Undo brings the pass back once', (tester) async {
        fit.gymPasses.add(const GymPass(id: 'p', name: 'City gym', code: '123456789012', format: PassFormat.qr));
        await start(tester, 'passes');
        for (final gap in [0, 40]) {
          await tester.tap(find.bySemanticsLabel(t.moreOptions));
          await settle(tester);
          await tester.tap(find.text(t.delete));
          await settle(tester);
          expect(fit.gymPasses, isEmpty);
          await tester.pump(const Duration(milliseconds: 500));
          final undo = tester.getCenter(find.text(t.undo));
          await tester.tapAt(undo);
          if (gap > 0) await tester.pump(Duration(milliseconds: gap));
          await tester.tapAt(undo);
          await settle(tester);
          expect(fit.gymPasses, hasLength(1), reason: '$gap ms');
        }
        await close(tester);
        fit.gymPasses.clear();
      });

      testWidgets('on a gym pass and on a photo opens it once, and closes it once', (tester) async {
        fit.gymPasses.add(const GymPass(id: 'p', name: 'City gym', code: '123456789012', format: PassFormat.qr));
        final folder = Directory.systemTemp.createTempSync('double');
        addTearDown(() => folder.deleteSync(recursive: true));
        MediaStore.directory = folder.path;
        File('${folder.path}/a.jpg').writeAsBytesSync(base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));
        fit.moments.add(Moment(DateTime.now(), 'a.jpg'));
        await start(tester, 'passes');
        int pages() => find.byType(ModalBarrier, skipOffstage: false).evaluate().length;
        await twice(tester, tester.getCenter(find.byType(AspectRatio).first));
        expect(pages(), 2, reason: 'the pass is open');
        await twice(tester, const Offset(190, 200));
        expect(pages(), 1, reason: 'closed, and not opened again');

        fit.resetRoute('home');
        await settle(tester);
        fit.goMoments();
        await settle(tester);
        final photo = tester.getCenter(find.byType(Hero).first);
        final page = tester.element(find.byType(MomentsScreen));
        await tester.runAsync(() async {
          openMoment(page, fit.moments.single).ignore();
          openMoment(page, fit.moments.single).ignore();
          await Future<void>.delayed(const Duration(milliseconds: 300));
        });
        await settle(tester);
        expect(pages(), 2, reason: 'one photo page over the app');
        await twice(tester, photo);
        expect(pages(), 1);
        await close(tester);
        fit.moments.clear();
        fit.gymPasses.clear();
      });
    });
  }
}
