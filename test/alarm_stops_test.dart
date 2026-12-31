import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/screens/settings_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/rest_alarm.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const audio = MethodChannel('xyz.luan/audioplayers'), all = MethodChannel('xyz.luan/audioplayers.global'),
      allEvents = MethodChannel('xyz.luan/audioplayers.global/events');
  final ringing = <String>{};

  setUp(() async {
    ringing.clear();
    messenger
      ..setMockMethodCallHandler(all, (_) async => null)
      ..setMockMethodCallHandler(allEvents, (_) async => null)
      ..setMockMethodCallHandler(audio, (call) async {
        final id = (call.arguments as Map)['playerId'] as String;
        final channel = 'xyz.luan/audioplayers/events/$id';
        switch (call.method) {
          case 'create':
            messenger.setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
          case 'setSourceUrl':
            scheduleMicrotask(() => messenger.handlePlatformMessage(
                channel,
                const StandardMethodCodec().encodeSuccessEnvelope({'event': 'audio.onPrepared', 'value': true}),
                (_) {}));
          case 'resume':
            ringing.add(id);
          case 'stop':
            ringing.remove(id);
        }
        return null;
      });
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    await RestAlarm.instance.init();
    RestAlarm.instance.customSoundPath = '/mine.mp3';
  });

  tearDown(() {
    fit.resetAllData();
    RestAlarm.instance.customSoundPath = null;
    messenger
      ..setMockMethodCallHandler(audio, null)
      ..setMockMethodCallHandler(all, null)
      ..setMockMethodCallHandler(allEvents, null);
  });

  test('QA-149d an own alarm sound stops ringing when the workout is paused, finished or thrown away', () async {
    fit.guided = true;
    for (final end in [fit.toggleSessionPause, fit.discardSession, fit.finishSession]) {
      fit.startWithExercise('EIeI8Vf');
      await RestAlarm.instance.fireNow();
      expect(ringing, hasLength(1));
      end();
      await pumpEventQueue();
      expect(ringing, isEmpty);
      fit.discardSession();
    }
  });

  test('QA-149d the alarm does not start any more when the workout stops in the moment the rest ends', () async {
    fit.guided = true;
    for (final end in [fit.toggleSessionPause, fit.discardSession, fit.finishSession]) {
      fit.startWithExercise('EIeI8Vf');
      final alarm = RestAlarm.instance.fireNow();
      end();
      await alarm;
      await pumpEventQueue();
      expect(ringing, isEmpty);
      fit.discardSession();
    }
  });

  testWidgets('QA-151 the alarm sound that is being tried stops when its sheet closes', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 1800);
    addTearDown(tester.view.reset);
    Future<void> wait() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: SettingsScreen(section: 'alerts'))));
    await wait();
    await tester.tap(find.text(t.alarmSound));
    await wait();
    await tester.tap(find.text(t.alarmPreview));
    await wait();
    expect(ringing, hasLength(1));
    await tester.binding.handlePopRoute();
    await wait();
    expect(find.text(t.alarmPreview), findsNothing);
    expect(ringing, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
