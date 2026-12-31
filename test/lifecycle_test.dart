import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/screens/gym_pass_screen.dart';
import 'package:gymmane/services/beeper.dart';
import 'package:gymmane/services/heart_rate.dart';
import 'package:gymmane/services/live_channel.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/exercise_art.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:gymmane/widgets/stopwatch_card.dart';
import 'package:gymmane/widgets/ui_kit.dart' show titleCase;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  group('the heart rate sensor', () {
    const channel = MethodChannel('gymmane/strap');
    final heart = HeartRate.strap;
    late List<String> calls;
    late Completer<void> connecting;

    setUp(() {
      calls = [];
      connecting = Completer()..complete();
      heart.reset();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'start') await connecting.future;
        return const {'available': true, 'granted': true, 'start': true}[call.method];
      });
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      heart.reset();
    });

    Future<void> sync(Object? owner, {required bool live}) => heart.sync(owner: owner, live: live, allowed: true, args: 'A');

    test('QA-140 is started once, however often the workout changes meanwhile', () async {
      final workout = Object();
      await Future.wait([for (var i = 0; i < 5; i++) sync(workout, live: true)]);
      await sync(workout, live: true);
      expect(calls, ['available', 'granted', 'start']);
      await sync(workout, live: false);
      await sync(workout, live: false);
      expect(calls.where((c) => c == 'stop').length, 1);
    });

    test('QA-140 is switched off when the workout ends while it is still connecting', () async {
      connecting = Completer();
      final starting = sync(Object(), live: true);
      await pumpEventQueue();
      final ending = sync(null, live: false);
      connecting.complete();
      await Future.wait([starting, ending]);
      expect(calls, ['available', 'granted', 'start', 'stop']);
    });

    test('QA-140 goes on for a workout that starts while the last one is still connecting', () async {
      connecting = Completer();
      final next = Object();
      final first = sync(Object(), live: true);
      await pumpEventQueue();
      final ended = sync(null, live: false);
      final second = sync(next, live: true);
      connecting.complete();
      await Future.wait([first, ended, second]);
      expect(calls.last, 'start');
      await sync(next, live: false);
      expect(calls.last, 'stop');
    });

    test('QA-140 starts for a new workout although the last one ended before its start was sent', () async {
      final first = sync(Object(), live: true), ended = sync(null, live: false);
      final second = sync(Object(), live: true);
      await Future.wait([first, ended, second]);
      expect(calls.where((c) => c == 'start').length, 1);
      expect(calls.last, 'start');
    });

    test('QA-140 a beat that arrives after the end is not shown', () async {
      Future<void> beat() => messenger.handlePlatformMessage(
          channel.name, channel.codec.encodeMethodCall(const MethodCall('bpm', 99)), (_) {});
      final workout = Object();
      await sync(workout, live: true);
      await beat();
      expect(heart.bpm.value, 99);
      await sync(workout, live: false);
      await beat();
      expect(heart.bpm.value, isNull);
    });
  });

  test('QA-141 a notification that could not be closed is closed at the next try', () async {
    const channel = MethodChannel('gymmane/live_test');
    final calls = <String>[];
    var broken = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (broken && call.method == 'end') throw PlatformException(code: 'busy');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final live = LiveChannel(channel.name);
    await live.end();
    await live.end();
    live.changed('workout');
    await live.update({});
    broken = true;
    await live.end();
    broken = false;
    await live.end();
    await live.end();
    expect(calls, ['end', 'update', 'end', 'end']);
  });

  test('QA-142 two beeps at the same time share their players', () async {
    final dir = await Directory.systemTemp.createTemp('gymmane_beep');
    final made = <Object?>[], gone = <String>[];
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    const audio = MethodChannel('xyz.luan/audioplayers'), all = MethodChannel('xyz.luan/audioplayers.global');
    messenger
      ..setMockMethodCallHandler(paths, (_) async => dir.path)
      ..setMockMethodCallHandler(all, (_) async => null)
      ..setMockMethodCallHandler(audio, (call) async {
        if (call.method == 'create') made.add(call.arguments);
        if (call.method == 'setSourceUrl') {
          final path = (call.arguments as Map)['url'] as String;
          if (!File(path).existsSync()) gone.add(path);
        }
        return null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(paths, null)
        ..setMockMethodCallHandler(all, null)
        ..setMockMethodCallHandler(audio, null);
      dir.deleteSync(recursive: true);
    });
    unawaited(Beeper.instance.tick(sound: true));
    unawaited(Beeper.instance.go(sound: true));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(made.length, 2, reason: 'one for the beeps and one that holds the sound');

    for (final f in dir.listSync()) {
      f.deleteSync();
    }
    unawaited(Beeper.instance.tick(sound: true));
    unawaited(Beeper.instance.go(sound: true));
    unawaited(Beeper.instance.chime());
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(gone, isEmpty, reason: 'QA-156 the sounds are written again when Android emptied the cache');
    for (final f in dir.listSync()) {
      f.deleteSync();
    }
    await Future<void>.delayed(const Duration(milliseconds: 400));
    unawaited(Beeper.instance.chime());
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect((gone.length, made.length), (0, 3));
  });

  test('QA-152 a sentence that still waits for the speech engine is dropped when the workout stops', () {
    final kotlin = File('android/app/src/main/kotlin/com/gymmane/app/VoiceBridge.kt').readAsStringSync();
    String part(String from, String to) => kotlin.split('"$from" -> {')[1].split('"$to" -> {').first;
    expect(part('stop', 'check'), contains('turn++'));
    for (final said in [part('say', 'sayWait'), part('sayWait', 'stop')]) {
      expect(said, stringContainsInOrder(['turn++', 'val mine = turn', 'ensure(app)', 'mine == turn', 'speak(']));
    }
  });

  testWidgets('QA-148 a drawing under another page does not keep the screen at its fastest', (tester) async {
    await tester.runAsync(Figures.load);
    final calls = <Object?>[];
    const channel = MethodChannel('gymmane/screen');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'smooth') calls.add((call.arguments as Map)['on']);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Future<void> wait() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark, home: Center(child: ExerciseArt(slug: kExercises.first.art, live: true))));
    await wait();
    expect(calls, [true]);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(nav.push(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const ColoredBox(color: Colors.black))));
    await wait();
    expect(calls, [true, false]);
    nav.pop();
    await wait();
    expect(calls, [true, false, true]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(calls, [true, false, true, false]);
  });

  testWidgets('QA-157 the gym pass stays bright when a second one above it closes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    final calls = <Object?>[];
    const channel = MethodChannel('gymmane/screen');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'bright') calls.add((call.arguments as Map)['on']);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: Text('below'))));
    final below = tester.element(find.text('below'));
    Future<void> wait() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    const pass = GymPass(id: 'p', name: 'Gym', code: '123', format: PassFormat.qr);
    unawaited(showGymPass(below, pass));
    await wait();
    unawaited(showGymPass(below, pass));
    await wait();
    Navigator.of(below).pop();
    await wait();
    expect(calls, [true], reason: 'the first pass is still there');
    Navigator.of(below).pop();
    await wait();
    expect(calls, [true, false]);
    fit.resetAllData();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('QA-153 with calm motion a big drawing shows its still pose, and moves again without it', (tester) async {
    await tester.runAsync(Figures.load);
    final calls = <Object?>[];
    const channel = MethodChannel('gymmane/screen');
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'smooth') calls.add((call.arguments as Map)['on']);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final still = find.descendant(of: find.byType(ExerciseArt), matching: find.byType(RawImage));
    Future<void> show(bool calm, {int? loops}) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: calm),
          child: Center(child: ExerciseArt(slug: kExercises.first.art, live: true, loops: loops)),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await show(true);
    expect((tester.binding.transientCallbackCount, calls.length), (0, 0));
    expect(still, findsOneWidget);
    await show(false);
    expect((tester.binding.transientCallbackCount, calls.last), (1, true));
    expect(still, findsNothing);
    await show(true);
    expect((tester.binding.transientCallbackCount, calls.last), (0, false));
    expect(still, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await show(false, loops: 1);
    await tester.pump(const Duration(seconds: 30));
    expect((tester.binding.transientCallbackCount, calls.last), (0, false));
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(nav.push(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const ColoredBox(color: Colors.black))));
    await tester.pump(const Duration(seconds: 1));
    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect((tester.binding.transientCallbackCount, calls.last), (0, false), reason: 'its rounds are over');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('QA-148b the stopwatch counts the time the phone slept', (tester) async {
    var now = DateTime(2026, 6, 15, 18);
    guideNow = () => now;
    addTearDown(() => guideNow = DateTime.now);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: StopwatchCard())));
    Finder key(String what) => find.bySemanticsLabel('${t.stopwatch}, $what');
    Future<void> pass(int ms) async {
      now = now.add(Duration(milliseconds: ms));
      await tester.pump(const Duration(milliseconds: 200));
    }

    await tester.tap(key(t.liveResume));
    await pass(1500);
    expect(find.text('00:01'), findsOneWidget);
    await pass(88700);
    expect(find.text('01:30'), findsOneWidget);
    await tester.tap(key(t.livePause));
    await pass(60000);
    expect(find.text('01:30'), findsOneWidget);
    await tester.tap(key(t.liveResume));
    await pass(10000);
    expect(find.text('01:40'), findsOneWidget);
    now = now.subtract(const Duration(hours: 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('01:30'), findsOneWidget);
    await tester.tap(find.text(titleCase(t.reset)));
    await pass(5000);
    expect(find.text('00:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
