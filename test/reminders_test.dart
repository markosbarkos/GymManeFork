import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/circuit.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];

  setUp(() {
    tzdata.initializeTimeZones();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'canScheduleExactNotifications' ? true : null;
    });
    TrainReminder.instance.enabled = true;
  });

  tearDown(() {
    TrainReminder.instance.enabled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  int planned() => calls.where((c) => c.method == 'zonedSchedule').length;

  Future<void> plan({int minute = 23 * 60 + 59, bool Function(DateTime day)? rest, int again = 0}) => TrainReminder.instance
      .schedule(minuteOfDay: minute, restOn: rest ?? (_) => false, skipToday: true, againMinutes: again);

  test('QA-039 the same plan is not written twice, a new one is', () async {
    await TrainReminder.instance.cancel();
    await plan();
    expect(planned(), 14);
    calls.clear();
    await plan();
    expect(planned(), 0);
    expect(calls.where((c) => c.method == 'cancel'), isEmpty, reason: 'the old ones stay');
    await plan(minute: 18 * 60);
    expect(planned(), 14);
    calls.clear();
    await plan(minute: 18 * 60, rest: (day) => day.weekday > 5);
    expect(planned(), 14);
    calls.clear();
    await plan(minute: 18 * 60, rest: (day) => day.weekday > 5, again: 60);
    expect(planned(), 28);
    calls.clear();
    await TrainReminder.instance.cancel();
    await plan(minute: 18 * 60, rest: (day) => day.weekday > 5, again: 60);
    expect(planned(), 28, reason: 'after turning it off and on it is planned again');
    await TrainReminder.instance.cancel();
  });

  test('QA-351 a reminder that is off is cancelled once, and again only when that failed', () async {
    var broken = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (broken && call.method == 'cancel') throw PlatformException(code: 'busy');
      return call.method == 'canScheduleExactNotifications' ? true : null;
    });
    await plan();
    calls.clear();
    await TrainReminder.instance.cancel();
    final all = calls.where((c) => c.method == 'cancel').length;
    broken = false;
    calls.clear();
    await TrainReminder.instance.cancel();
    expect((all, calls.length), (14, 28), reason: 'what failed is tried again');
    calls.clear();
    await TrainReminder.instance.cancel();
    expect(calls, isEmpty);
    await plan();
    expect(planned(), 14);
    await TrainReminder.instance.cancel();
  });

  group('the app', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      ProgressReminder.instance.enabled = false;
      fit.resetAllData();
      fit.completeOnboarding();
    });

    testWidgets('QA-039 plans the reminders again when it comes back', (tester) async {
      await tester.pumpWidget(const GymManeApp());
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() async {
        fit.setTrainReminder(23 * 60 + 58);
        await TrainReminder.instance.cancel();
        calls.clear();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(planned(), greaterThan(0));
        fit.setTrainReminder(null);
        await TrainReminder.instance.cancel();
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    test('QA-069d a circuit counts as trained today, a deleted workout does not', () async {
      Future<int> first() async {
        await TrainReminder.instance.cancel();
        final at = calls.where((c) => c.method == 'zonedSchedule').map((c) => (c.arguments as Map)['scheduledDateTime'] as String);
        final days = at.isEmpty ? -1 : daysBetween(todayDate(), DateTime.parse('${at.first}Z').toLocal());
        calls.clear();
        return days;
      }

      final now = DateTime.now();
      if (now.hour == 23 && now.minute > 56) return;
      fit.setTrainReminder(23 * 60 + 59);
      expect(await first(), 0);
      final done = fit.logCircuit(Circuit('k', 'Mix', steps: [CircuitStep('plank-hold')]),
          [(step: 0, seconds: 40, to: now)], now.subtract(const Duration(minutes: 1)), now)!;
      expect(await first(), 1);
      fit.deleteSession(done);
      expect(await first(), 0);
      fit.setTrainReminder(null);
      await TrainReminder.instance.cancel();
    });

    testWidgets('QA-040 a save that fails is said, once until it works again', (tester) async {
      await tester.pumpWidget(const GymManeApp());
      await tester.pump(const Duration(seconds: 1));
      Store.instance.troubled.value = true;
      var said = false;
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 200));
        said |= find.textContaining(t.saveTrouble, findRichText: true).evaluate().isNotEmpty;
      }
      expect(said, isTrue);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      fit.toggleMiniBody();
      await tester.pump(const Duration(seconds: 1));
      expect(Store.instance.troubled.value, isFalse, reason: 'the next save worked');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
