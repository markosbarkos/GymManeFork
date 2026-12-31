import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/services/sticker_cutout.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/celebration.dart';
import 'package:gymmane/widgets/cutout_editor.dart';
import 'package:gymmane/widgets/exercise_media.dart';
import 'package:gymmane/widgets/exercise_preview.dart';
import 'package:gymmane/widgets/glass.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/note_kit.dart';
import 'package:gymmane/widgets/photo_crop.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import '../tool/robot/filled.dart';

class _Player extends VideoPlayerPlatform {
  final open = <int>{}, playing = <int>{}, odd = <String>[];
  final _events = <int, StreamController<VideoEvent>>{};
  int made = 0;
  bool broken = false;

  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = made++;
    open.add(id);
    final events = _events[id] = StreamController<VideoEvent>();
    Timer(const Duration(milliseconds: 150), () {
      broken
          ? events.addError(PlatformException(code: 'broken', message: 'broken'))
          : events.add(VideoEvent(
              eventType: VideoEventType.initialized, size: const Size(100, 50), duration: const Duration(seconds: 3)));
    });
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async {
    if (!open.remove(playerId)) odd.add('closed twice');
    playing.remove(playerId);
  }

  @override
  Future<void> play(int playerId) async {
    if (!open.contains(playerId)) odd.add('played after the end');
    playing.add(playerId);
  }

  @override
  Future<void> pause(int playerId) async => playing.remove(playerId);

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}

  @override
  Widget buildView(int playerId) => const SizedBox();

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();
}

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
    final board = find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter.runtimeType}' == '_CutoutPainter');

    Future<void> until(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 200 && !done(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      expect(done(), isTrue);
    }

    Future<void> crop(WidgetTester tester, int w, int h) async {
      final path = await photo(tester, w, h);
      final below = await home(tester);
      out = 'open';
      await tester.runAsync(() async {
        unawaited(showPhotoCrop(below, path).then((v) => out = v));
      });
      await until(tester, () => find.text('Use').evaluate().isNotEmpty);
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
      await until(tester, () => board.evaluate().isNotEmpty);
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

    testWidgets('QA-143 a cut that ends under another page can be made again', (tester) async {
      await crop(tester, 900, 600);
      await tester.tap(find.text('Use'));
      await tester.pump();
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(nav.push(PageRouteBuilder<void>(opaque: false, pageBuilder: (_, _, _) => const Text('above'))));
      await settle(tester, real: true);
      await settle(tester);
      expect(find.text('above'), findsOneWidget);
      nav.pop();
      await settle(tester);
      expect(out, 'open');
      await tester.tap(find.text('Use'));
      await until(tester, () => out != 'open');
      await settle(tester);
      expect(out, isA<Uint8List>());
      expect(alive, isEmpty);
    });

    testWidgets('QA-150 a line drawn after Done is neither in the sticker nor in its saved outline', (tester) async {
      final path = await photo(tester, 300, 260);
      final below = await home(tester);
      final draft = (await tester.runAsync(() => prepareCutout(File(path).readAsBytesSync())))!;
      ({Uint8List png, Uint8List mask})? got;
      unawaited(showCutoutEditor(below, draft).then((v) => got = v));
      await until(tester, () => board.evaluate().isNotEmpty);
      await settle(tester);
      await tester.tap(find.text('Done'));
      await tester.pump();
      await tester.timedDragFrom(
          tester.getCenter(board) - const Offset(60, 0), const Offset(120, 0), const Duration(milliseconds: 100));
      await until(tester, () => got != null);
      await settle(tester);
      expect(got!.mask, draft.mask);
      expect(alive, isEmpty);
    });

    testWidgets('QA-145b a line drawn while a tap is worked out stays visible', (tester) async {
      final path = await photo(tester, 300, 260);
      final below = await home(tester);
      final draft = (await tester.runAsync(() => prepareCutout(File(path).readAsBytesSync())))!;
      unawaited(showCutoutEditor(below, draft));
      await until(tester, () => board.evaluate().isNotEmpty);
      await settle(tester);
      int lines() => ((tester.widget<CustomPaint>(board).painter as dynamic).strokes as List).length;
      final middle = tester.getCenter(board);
      await tester.tapAt(middle);
      await tester.pump();
      final finger = await tester.startGesture(middle - const Offset(80, 60));
      for (var i = 0; i < 5; i++) {
        await finger.moveBy(const Offset(12, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(lines(), 1);
      await settle(tester, real: true);
      expect(lines(), 1);
      await finger.up();
      await until(tester, () => lines() == 0);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(alive, isEmpty);
    });

    testWidgets('QA-144 turning a photo keeps one picture, and closing keeps none', (tester) async {
      await crop(tester, 900, 600);
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.bySemanticsLabel('Rotate'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(alive.values, [i.isEven ? '600x900' : '900x600']);
      }
      await tester.tap(find.text('Use'));
      await until(tester, () => out != 'open');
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

  testWidgets('QA-044 every video is closed once, also a broken one and one whose page goes too early', (tester) async {
    final dir = Directory.systemTemp.createTempSync('gymmane_video');
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    final before = VideoPlayerPlatform.instance;
    final player = _Player();
    VideoPlayerPlatform.instance = player;
    MediaStore.directory = dir.path;
    addTearDown(() {
      VideoPlayerPlatform.instance = before;
      MediaStore.directory = null;
      fit.resetAllData();
      dir.deleteSync(recursive: true);
    });
    File('${dir.path}/clip.mp4').writeAsBytesSync([1]);
    final ex = fit.allExercises.first;
    fit.exerciseMedia[ex.id] = 'clip.mp4';
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: Text('below'))));
    final below = tester.element(find.text('below'));
    Future<void> wait(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final broken in [false, true]) {
      player.broken = broken;
      for (final stay in [1, 12]) {
        for (final show in <void Function()>[
          () => showExercisePreview(below, ex),
          () => showNoteMedia(below, ['clip.mp4'], 0),
          for (final live in [true, false])
            () => Navigator.of(below)
                .push(MaterialPageRoute<void>(builder: (_) => ExerciseMedia(ex: ex, live: live))),
        ]) {
          show();
          await wait(stay);
          if (stay > 1) expect(player.playing.length <= 1 && (broken || player.open.length == 1), isTrue);
          Navigator.of(below).pop();
          await wait(8);
          expect([...player.open, ...player.playing, ...player.odd], isEmpty);
        }
      }
    }
    expect(player.made, greaterThanOrEqualTo(16));

    player.broken = false;
    Future<void> cover(int before, int during) async {
      Navigator.of(below).push(MaterialPageRoute<void>(builder: (_) => ExerciseMedia(ex: ex, live: true))).ignore();
      await wait(before);
      Navigator.of(below).push(MaterialPageRoute<void>(builder: (_) => const Text('above'))).ignore();
      await wait(during);
      expect((player.open.length, player.playing.length), (1, 0), reason: 'QA-155 nobody sees it');
      Navigator.of(below).pop();
      await wait(8);
      expect(player.playing, hasLength(1));
      Navigator.of(below).pop();
      await wait(8);
      expect([...player.open, ...player.playing, ...player.odd], isEmpty);
    }

    await cover(12, 12);
    await cover(1, 24);
    await tester.pumpWidget(const SizedBox());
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
      snowOn = festive;
      addTearDown(() {
        seasonNow = () => DateTime(2026, 6, 15);
        snowOn = false;
      });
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
