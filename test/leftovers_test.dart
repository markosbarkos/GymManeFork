import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/sticker_cutout.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/celebration.dart';
import 'package:gymmane/widgets/cutout_editor.dart';
import 'package:gymmane/widgets/glass.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/photo_crop.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart';

void main() {
  testWidgets('QA-042 pages, sheets and windows clean up after themselves', (tester) async {
    await tester.runAsync(loadFonts);
    loadFoods();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fillEverything();
    final left = Map<Object, String>.identity();
    void note(ObjectEvent e) {
      final o = e.object;
      if (o is! TextPainter && o is! CurvedAnimation && o is! ui.Picture) return;
      if (e is ObjectDisposed) left.remove(o);
      if (e is! ObjectCreated) return;
      final by = StackTrace.current.toString().split('\n').where((l) => l.contains('package:')).skip(1).take(9);
      final ours = by.where((l) => l.contains('package:gymmane/')).firstOrNull;
      if (ours != null) left[o] = '${o.runtimeType} $ours';
    }

    FlutterMemoryAllocations.instance.addListener(note);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(note));
    await tester.pumpWidget(const GymManeApp());
    for (final page in ['progress', 'history', 'health', 'nutrition', 'routines', 'settings', 'home']) {
      fit.resetRoute(page);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    for (final show in [showAppSheet<void>, showAppDialog<void>]) {
      show(
        context: nav.context,
        builder: (_) => const SizedBox(
            width: 300, height: 200, child: NameFit('A long name of a move', sizes: [(30, 1), (22, 2)])),
      ).ignore();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      nav.pop();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    expect(left.values.toSet(), isEmpty);
  });

  group('pictures', () {
    late Directory dir;
    late Map<ui.Image, String> alive;
    late List<String> made;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('gymmane_pictures');
      alive = Map.identity();
      made = [];
      void note(ObjectEvent e) {
        final o = e.object;
        if (o is! ui.Image) return;
        if (e is ObjectDisposed) alive.remove(o);
        if (e is! ObjectCreated) return;
        made.add(alive[o] = '${o.width}x${o.height}');
      }

      FlutterMemoryAllocations.instance.addListener(note);
      addTearDown(() {
        FlutterMemoryAllocations.instance.removeListener(note);
        dir.deleteSync(recursive: true);
      });
    });

    Future<String> photo(WidgetTester tester, int w, int h) async => (await tester.runAsync(() async {
          final recorder = ui.PictureRecorder();
          Canvas(recorder)
            ..drawColor(Colors.white, BlendMode.src)
            ..drawCircle(Offset(w / 2, h / 2), h / 4, Paint()..color = Colors.red);
          final drawn = recorder.endRecording();
          final image = await drawn.toImage(w, h);
          drawn.dispose();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final file = File('${dir.path}/photo.png')..writeAsBytesSync(data!.buffer.asUint8List());
          made.clear();
          return file.path;
        }))!;

    Future<BuildContext> home(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: Text('below'))));
      return tester.element(find.text('below'));
    }

    Future<void> settle(WidgetTester tester, {bool real = false}) async {
      for (var i = 0; i < 12; i++) {
        if (real) await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(real ? Duration.zero : const Duration(milliseconds: 100));
      }
    }

    Object? out;

    Future<void> crop(WidgetTester tester, int w, int h) async {
      final path = await photo(tester, w, h);
      final below = await home(tester);
      out = 'open';
      await tester.runAsync(() async {
        unawaited(showPhotoCrop(below, path).then((v) => out = v));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await settle(tester);
    }

    testWidgets('QA-143 going back while the cut picture is being made closes only that page', (tester) async {
      await crop(tester, 900, 600);
      await tester.tap(find.text('Use'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 16));
      await settle(tester, real: true);
      await settle(tester);
      expect(find.text('below'), findsOneWidget);
      expect(out, isNull);
      expect(alive, isEmpty);
    });

    testWidgets('QA-143 going back while a sticker is being made closes only the cutter', (tester) async {
      final path = await photo(tester, 300, 260);
      final below = await home(tester);
      final draft = (await tester.runAsync(() => prepareCutout(File(path).readAsBytesSync())))!;
      out = 'open';
      unawaited(showCutoutEditor(below, draft).then((v) => out = v));
      await settle(tester, real: true);
      await settle(tester);
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 16));
      await settle(tester, real: true);
      await settle(tester);
      expect(find.text('below'), findsOneWidget);
      expect(out, isNull);
      expect(alive, isEmpty);
    });

    testWidgets('QA-144 turning a photo keeps one picture, and closing keeps none', (tester) async {
      await crop(tester, 900, 600);
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.bySemanticsLabel('Rotate'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(alive.values, [i.isEven ? '600x900' : '900x600']);
      }
      await tester.runAsync(() async {
        await tester.tap(find.text('Use'));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await settle(tester);
      expect(out, isA<Uint8List>());
      expect(alive, isEmpty);
    });

    testWidgets('QA-144 a photo that opens after its page is gone is let go', (tester) async {
      final path = await photo(tester, 900, 600);
      final below = await home(tester);
      final cropped = tester.runAsync(() => showPhotoCrop(below, path));
      await tester.pumpWidget(const SizedBox());
      expect(await cropped, isNull);
      expect(made, ['900x600']);
      expect(alive, isEmpty);
    });

    testWidgets('QA-145 a sticker reads its photo once, at the size it needs', (tester) async {
      final path = await photo(tester, 1800, 1200);
      final draft = (await tester.runAsync(() => prepareCutout(File(path).readAsBytesSync())))!;
      expect((draft.width, draft.height), (900, 600));
      expect(made, ['900x600']);
      expect(alive, isEmpty);
    });
  });

  testWidgets('QA-146 the end of a workout leaves nothing on top of the app', (tester) async {
    final left = Map<Object, String>.identity();
    void note(ObjectEvent e) {
      if (e.object is! OverlayEntry) return;
      e is ObjectDisposed ? left.remove(e.object) : left[e.object] = '${e.object}';
    }

    await tester.pumpWidget(const MaterialApp(home: Text('done')));
    FlutterMemoryAllocations.instance.addListener(note);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(note));
    for (final festive in [false, true]) {
      seasonNow = () => festive ? DateTime(2026, 12, 20) : DateTime(2026, 6, 15);
      addTearDown(() => seasonNow = () => DateTime(2026, 6, 15));
      celebrate(tester.element(find.text('done')), colors: const [Colors.white]);
      await tester.pump();
      expect(find.byType(festive ? Snowfall : Confetti), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.byType(festive ? Snowfall : Confetti), findsNothing);
    }
    expect(left, isEmpty);
  });
}
