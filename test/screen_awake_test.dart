import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/circuit.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/screens/circuit_screen.dart';
import 'package:gymmane/screens/gym_pass_screen.dart';
import 'package:gymmane/screens/recovery_player.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/screen_awake.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('QA-149 the screen stays on during a circuit, breathing and a pass, whatever arrives from the band',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    var on = false;
    const channel = MethodChannel('gymmane/screen');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'keepOn') on = (call.arguments as Map)['on'] as bool;
      return null;
    });
    void follow() => ScreenAwake.keepOn(fit.screenStaysOn);
    fit.addListener(follow);
    addTearDown(() {
      fit.removeListener(follow);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });
    follow();
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: Text('below'))));
    final below = tester.element(find.text('below'));
    Future<void> wait([int seconds = 1]) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final circuit = Circuit('c', 'Short', rounds: 1, steps: [CircuitStep(kExercises.first.id, work: 30, rest: 5)]);
    for (final open in <void Function()>[
      () => startCircuit(below, circuit),
      () => showBreathSheet(below, minute: true),
      () => showGymPass(below, const GymPass(id: 'p', name: 'Gym', code: '123', format: PassFormat.qr)),
    ]) {
      open();
      await wait();
      expect(on, isTrue);
      fit.notifyListeners();
      await wait();
      expect(on, isTrue);
      Navigator.of(below).pop();
      await wait();
      expect(on, isFalse);
    }

    unawaited(showBreathSheet(below, minute: true));
    await wait(55);
    expect(on, isTrue);
    await wait(7);
    expect(fit.recovery.length, 1);
    expect(on, isFalse, reason: 'the minute is over, the phone may sleep');
    Navigator.of(below).pop();
    await wait();
    fit.resetAllData();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
