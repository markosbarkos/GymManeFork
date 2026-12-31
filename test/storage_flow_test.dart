import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/gym_pass.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/alarm_store.dart';
import 'package:gymmane/services/auto_backup.dart';
import 'package:gymmane/services/backup_zip.dart';
import 'package:gymmane/services/band_job.dart';
import 'package:gymmane/services/file_share.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/rest_alarm.dart';
import 'package:gymmane/services/xiaomi_cloud.dart';
import 'package:gymmane/services/xiaomi_health.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:sync/sync.dart';

import 'storage_rig.dart';
import 'xiaomi_test.dart' show FakeXiaomi;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rig = StorageRig();
  setUp(rig.open);
  tearDown(rig.close);

  DateTime day(int back) => shiftDays(todayDate(), -back);
  String key(int back) => HealthMetrics.dayKey(day(back));
  LoggedSession workout(int back, {double kg = 60}) =>
      LoggedSession(day(back).add(const Duration(hours: 10)), 1800, [
        LoggedExercise('bench', 'Bench press', 'chest', [LoggedSet(8, kg)]),
      ]);

  group('Xiaomi and backups', () {
    final noon = day(1).add(const Duration(hours: 12));

    Future<void> signIn() async {
      final x = FakeXiaomi(DateTime.now());
      XiaomiCloud.web = x.send;
      rig.keys = jsonEncode(x.keys.toJson());
      x.put('steps', noon, {'steps': 1234, 'time': noon.millisecondsSinceEpoch ~/ 1000});
      await fit.startXiaomi();
      expect(fit.xiaomi.steps[key(1)], 1234);
    }

    test('QA-103 a backup of another account never mixes with the one that is signed in', () async {
      await signIn();
      final data = localSyncState();
      data['health'] = {
        'xiaomi': {
          'on': true,
          'again': true,
          'owner': XiaomiCloud.ownerOf('77'),
          'steps': {key(1): 9999, key(20): 777},
        },
      };
      expect(await restoreBackupJson(jsonEncode(data)), isTrue);
      expect(fit.xiaomiOn, isTrue);
      expect(fit.xiaomiAgain, isFalse, reason: 'the keys on this phone still work');
      expect(fit.xiaomi.owner, XiaomiCloud.ownerOf('42'));
      await fit.refreshXiaomi(force: true);
      expect(fit.xiaomi.steps, {key(1): 1234});
      await fit.persistNow();
      expect(rig.saved['health']['xiaomi']['steps'], {key(1): 1234});
    });

    test('QA-103 a backup from before the sign-in leaves the band switched on', () async {
      final before = await buildBackupZip();
      await signIn();
      expect(await restoreBackupZip(before), isTrue);
      expect(fit.xiaomiOn, isTrue);
      expect(fit.stepsOn, isTrue);
      expect(fit.healthShown, containsAll(HealthMetric.listed));
      await fit.refreshXiaomi(force: true);
      expect(fit.stepsOnDay(day(1)), 1234);
    });
  });

  test('QA-113 a restore while the band is being read leaves no days out', () async {
    final x = FakeXiaomi(DateTime.now());
    var slow = false;
    XiaomiCloud.web = (method, url, headers, [form]) async {
      if (slow) await Future<void>.delayed(const Duration(milliseconds: 10));
      return x.send(method, url, headers, form);
    };
    rig.keys = jsonEncode(x.keys.toJson());
    for (var i = 1; i <= 25; i++) {
      final noon = day(i).add(const Duration(hours: 12));
      x
        ..put('steps', noon, {'steps': 1000 + i, 'time': noon.millisecondsSinceEpoch ~/ 1000})
        ..put('heart_rate', noon, {'bpm': 60 + i, 'time': noon.millisecondsSinceEpoch ~/ 1000});
    }
    await fit.startXiaomi();
    final steps = {...fit.stepsByDay}, heart = fit.xiaomi.days[HealthMetric.heartRate]!.length;
    expect(steps, {for (var i = 1; i <= 25; i++) key(i): 1000 + i});
    final data = localSyncState(), band = (data['health'] as Map)['xiaomi'] as Map;
    final then = day(24).add(const Duration(hours: 12)).millisecondsSinceEpoch;
    for (final days in [(data['steps'] as Map)['days'], band['steps'], ...(band['days'] as Map).values]) {
      (days as Map).removeWhere((k, _) => (k as String).compareTo(key(24)) > 0);
    }
    for (final marks in [band['last'] as Map, band['done'] as Map]) {
      marks.updateAll((_, _) => then);
    }
    band['at'] = then;
    for (var wait = 0; wait < 120; wait += 8) {
      slow = true;
      final running = fit.refreshXiaomi(force: true);
      await rig.settle(wait);
      expect(await restoreBackupJson(jsonEncode(data)), isTrue);
      await running;
      slow = false;
      await rig.settle();
      await fit.refreshXiaomi(force: true);
      expect(fit.stepsByDay, steps, reason: 'restored after $wait ms');
      expect(fit.xiaomi.days[HealthMetric.heartRate], hasLength(heart), reason: 'restored after $wait ms');
    }
  });

  test('QA-116 the band is read again after the clock of the phone had been ahead', () async {
    final x = FakeXiaomi(DateTime.now());
    XiaomiCloud.web = x.send;
    rig.keys = jsonEncode(x.keys.toJson());
    await fit.startXiaomi();
    final ahead = DateTime.now().add(const Duration(days: 40));
    fit.xiaomi.done.updateAll((_, _) => ahead);
    final noon = day(1).add(const Duration(hours: 12));
    x.put('steps', noon, {'steps': 1234, 'time': noon.millisecondsSinceEpoch ~/ 1000});
    final sync = XiaomiSync(XiaomiCloud(x.keys, keep: (_) async {}), fit.xiaomi);
    expect(await sync.pull(DateTime.now()), isTrue);
    expect(fit.xiaomi.steps, {key(1): 1234});
  });

  test('QA-114 steps of the weeks in which the app stayed closed are read later', () async {
    rig.granted.add('steps');
    var asked = 0;
    rig.health['steps'] = (args) {
      asked = (args['ranges'] as List).length;
      return [for (final _ in args['ranges'] as List) 5000];
    };
    fit.stepsOn = true;
    fit.stepsByDay[key(20)] = 7000;
    fit.stepsBandDays.add(key(20));
    await fit.persistNow();
    rig.restart();
    await fit.refreshSteps();
    expect(fit.stepsByDay, {for (var i = 0; i <= 20; i++) key(i): 5000});
    await fit.refreshSteps();
    expect(asked, 7);
  });

  test('QA-109g the hourly job leaves the data, the fast and its alert alone, and the app takes its find over once', () async {
    final noon = day(1).add(const Duration(hours: 12));
    final x = FakeXiaomi(DateTime.now());
    XiaomiCloud.web = x.send;
    rig.keys = jsonEncode(x.keys.toJson());
    x.put('steps', noon, {'steps': 1000, 'time': noon.millisecondsSinceEpoch ~/ 1000});
    await fit.startXiaomi();
    fit.setTracker(Tracker.fasting, true);
    fit.startFast(at: DateTime.now().subtract(const Duration(hours: 2)));
    await fit.persistNow();
    final keys = rig.keys, disk = Map.of(rig.disk);
    await fit.signOutXiaomi();
    await rig.settle(500);
    rig
      ..keys = keys
      ..disk.addAll(disk);

    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final notices = <String>[];
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      notices.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    ProgressReminder.instance.enabled = true;
    addTearDown(() => ProgressReminder.instance.enabled = false);

    final later = noon.add(const Duration(hours: 1));
    x.put('steps', later, {'steps': 500, 'time': later.millisecondsSinceEpoch ~/ 1000});
    final saves = rig.saves;
    await BandJob.run();
    await rig.settle(500);
    expect(notices, isEmpty);
    expect(rig.saves, saves);
    expect(jsonEncode(rig.disk), jsonEncode(disk));
    final inbox = File('${rig.dir.path}/xiaomi_inbox.json');
    expect(inbox.existsSync(), isTrue);

    ProgressReminder.instance.enabled = false;
    fit.readOnly = false;
    await fit.signOutXiaomi();
    rig
      ..keys = keys
      ..disk.addAll(disk);
    final left = jsonEncode(fit.xiaomi.toJson(recent: true));
    inbox.writeAsStringSync(left);
    x.offline = true;
    rig.restart();
    expect(fit.stepsOnDay(day(1)), 1000);
    await fit.startXiaomi();
    expect(fit.stepsOnDay(day(1)), 1500);
    expect(inbox.existsSync(), isFalse);
    x.offline = false;
    await fit.refreshXiaomi(force: true);
    expect(fit.stepsOnDay(day(1)), 1500);
  });

  test('QA-109h a fast or a photo reminder that is taken back at once leaves no alert', () async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final shown = <int>{};
    messenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments;
      switch (call.method) {
        case 'initialize':
          return true;
        case 'cancel':
          shown.remove((args as Map)['id']);
        case 'show' || 'zonedSchedule':
          shown.add((args as Map)['id'] as int);
      }
      return Future<Object?>.delayed(const Duration(milliseconds: 2), () => null);
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await RestAlarm.instance.init();
    final alerts = ProgressReminder.instance..enabled = true;
    addTearDown(() => alerts.enabled = false);
    final now = DateTime.now();
    for (var wait = 0; wait < 16; wait++) {
      final showing = alerts.showFast(now, now.add(const Duration(hours: 16)));
      final planning = alerts.scheduleFor(shiftDays(now, 30), 30);
      await Future<void>.delayed(Duration(milliseconds: wait));
      await Future.wait([alerts.cancelFast(), alerts.cancel(), showing, planning]);
      expect(shown, isEmpty, reason: 'taken back after $wait ms');
    }
    await Future.wait([
      for (var i = 0; i < 2; i++) ...[
        alerts.showFast(now, now.add(const Duration(hours: 16))),
        alerts.scheduleFor(shiftDays(now, 30), 30),
      ],
    ]);
    expect(shown, {1002, 1004, 1005});
  });

  for (final gate in ['readMetric', 'readSteps', 'metricsGranted']) {
    test('QA-104 health data on its way ($gate) stays out after Delete everything', () async {
      rig.granted.addAll(['spo2', 'steps', 'weight']);
      final at = day(1).add(const Duration(hours: 12)).millisecondsSinceEpoch.toDouble();
      rig.health['spo2'] = (_) => [[at, 97.0]];
      rig.health['weight'] = (_) => [[at, 80.0]];
      rig.health['steps'] = (args) => [for (final _ in args['ranges'] as List) 5000];
      fit.healthShown.add(HealthMetric.spo2);
      fit.hcWeights = fit.stepsOn = true;
      final hold = Completer<void>(), reached = Completer<void>();
      rig.slow = (method, _) async {
        if (method != gate) return;
        if (!reached.isCompleted) reached.complete();
        await hold.future;
      };
      final running = Future.wait([fit.refreshHealth(), fit.refreshSteps()]);
      await reached.future;
      fit.resetAllData();
      hold.complete();
      await running;
      await rig.settle();
      await fit.persistNow();
      expect([fit.healthByDay, fit.healthReadings, fit.stepsByDay, fit.bodyweight], everyElement(isEmpty));
      expect([for (final k in ['health', 'steps', 'bodyweight']) rig.saved[k]], everyElement(isEmpty));
    });
  }

  test('QA-105 a restored history survives the first look into a new Health Connect', () async {
    rig.granted.addAll(['spo2', 'sleep', 'distance']);
    fit.healthShown.addAll([HealthMetric.spo2, HealthMetric.sleep, HealthMetric.distance]);
    for (var i = 1; i <= 60; i++) {
      (fit.healthByDay[HealthMetric.spo2] ??= {})[key(i)] = [97, 95, 99];
      (fit.healthByDay[HealthMetric.distance] ??= {})[key(i)] = [4000];
      final end = day(i).add(const Duration(hours: 7)), start = end.subtract(const Duration(hours: 8));
      fit.healthNights[key(i)] =
          SleepNight(start: start, end: end, parts: [(start: start, end: end, stage: SleepStage.asleep)]);
      (fit.healthByDay[HealthMetric.sleep] ??= {})[key(i)] = [480];
    }
    final wake = day(0).add(const Duration(hours: 7)).millisecondsSinceEpoch.toDouble();
    rig.health['spo2'] = (_) => [[wake, 98.0]];
    await fit.refreshHealth();
    rig.health['sleepStages'] = (_) => [[wake - 7 * 3600000, wake, wake - 7 * 3600000, wake, 2.0]];
    await fit.refreshHealth();
    expect(fit.healthByDay[HealthMetric.spo2], hasLength(61));
    expect(fit.healthByDay[HealthMetric.distance], hasLength(60));
    expect(fit.healthNights, hasLength(61));
    expect(fit.healthByDay[HealthMetric.sleep], hasLength(61));

    rig.health['spo2'] = (_) => [
          for (final i in [0, 1, 3]) [day(i).add(const Duration(hours: 7)).millisecondsSinceEpoch.toDouble(), 98.0],
        ];
    fit.healthFailed.clear();
    await fit.persistNow();
    rig.restart();
    await fit.refreshHealth();
    expect(fit.healthByDay[HealthMetric.spo2], isNot(contains(key(2))), reason: 'taken out in Health Connect');
    expect(fit.healthByDay[HealthMetric.spo2], hasLength(60));
  });

  group('Workouts in Health Connect', () {
    setUp(() {
      rig.granted.add('writeWorkouts');
      fit.hcWrite = true;
    });

    test('QA-106 a workout deleted while Health Connect refused goes on the next refresh, also after a restart', () async {
      final s = workout(1);
      fit.sessions.add(s);
      fit.healthSave(s);
      await rig.settle();
      expect(rig.workouts, hasLength(1));
      rig.refuseHealth = true;
      fit.sessions.remove(s);
      fit.healthForget(s);
      await rig.settle();
      await fit.persistNow();
      expect(rig.workouts, hasLength(1));
      rig.refuseHealth = false;
      rig.restart();
      await fit.refreshHealth();
      expect(rig.workouts, isEmpty);
      await fit.refreshHealth();
      expect(fit.exportJson(), isNot(contains('goneWorkouts')));
      expect(rig.disk['flutter.gm_goneWorkouts'], '');
    });

    test('QA-106 deleting and undoing while a write is slow ends right', () async {
      final s = workout(1);
      fit.sessions.add(s);
      var hold = Completer<void>();
      rig.slow = (method, _) => method == 'writeWorkout' ? hold.future : Future.value();
      fit.healthSave(s);
      await rig.settle();
      fit.sessions.remove(s);
      fit.healthForget(s);
      await rig.settle();
      hold.complete();
      await rig.settle();
      expect(rig.workouts, isEmpty, reason: 'the late write is taken back');

      fit.sessions.add(s);
      rig.slow = null;
      fit.healthSave(s);
      await rig.settle();
      hold = Completer<void>();
      rig.slow = (method, _) => method == 'deleteWorkout' ? hold.future : Future.value();
      fit.sessions.remove(s);
      fit.healthForget(s);
      await rig.settle();
      fit.sessions.add(s);
      fit.healthSave(s);
      await rig.settle();
      hold.complete();
      await rig.settle();
      expect(rig.workouts, hasLength(1), reason: 'undone, so it is there again');
    });
  });

  group('Health Connect holds what the history holds (QA-109k)', () {
    setUp(() async {
      rig.granted.addAll(['writeWorkouts', 'writeNutrition']);
      await fit.setHcWrite(true);
    });

    void same() =>
        expect(rig.workouts.keys.toSet(), {for (final s in fit.sessions) HealthState.healthWorkoutId(s)});

    test('when the app closes in the middle of sending', () async {
      final hold = Completer<void>();
      rig.slow = (_, _) => hold.future;
      fit.sessions.add(workout(1));
      fit.healthSave(fit.sessions.single);
      await fit.persistNow();
      await rig.settle();
      expect(rig.disk['flutter.gm_pendingWorkouts'], HealthState.healthWorkoutId(fit.sessions.single));
      final reopened = FitState()..loadFromStore(rig.saved);
      rig.slow = null;
      await reopened.syncHealthExtras();
      same();
      hold.complete();
      await rig.settle();
      reopened.dispose();
    });

    test('when it refuses while the data is read again', () async {
      rig
        ..refuseHealth = true
        ..slow = (_, _) => Future<void>.delayed(const Duration(milliseconds: 10));
      fit.sessions.add(workout(1));
      fit.healthSave(fit.sessions.single);
      await fit.persistNow();
      rig.restart();
      await rig.settle(30);
      rig.refuseHealth = false;
      await fit.refreshHealth();
      same();
    });

    test('when a workout is deleted while the older ones are still being sent', () async {
      fit.sessions.addAll([workout(3), workout(2)]);
      rig.slow = (method, _) =>
          method == 'writeWorkout' ? Future<void>.delayed(const Duration(milliseconds: 60)) : Future.value();
      await fit.setHcWrite(false);
      await rig.settle(700);
      await fit.setHcWrite(true);
      await rig.settle(630);
      fit.deleteSession(fit.sessions.last);
      await rig.settle(200);
      expect(rig.workouts, hasLength(1));
      same();
    });

    for (final seed in [1, 5, 9, 14]) {
      test('after random changes, refusals and restarts ($seed)', () async {
        final r = Random(seed), wait = Random(seed + 99);
        await fit.setHcFood(true);
        rig.slow = (_, _) => Future<void>.delayed(Duration(milliseconds: wait.nextInt(6)));
        final food = fit.saveFood(name: 'Oats', grams: 100, macros: const Macros(kcal: 380));
        for (var i = 0; i < 60; i++) {
          rig.refuseHealth = r.nextInt(3) == 0;
          final s = fit.sessions.isEmpty ? null : fit.sessions[r.nextInt(fit.sessions.length)];
          switch (r.nextInt(9)) {
            case 0 || 1:
              final n = LoggedSession(DateTime.now().subtract(Duration(minutes: 200 + i * 90)), 1800, workout(0).exercises);
              fit.sessions.add(n);
              fit.healthSave(n);
            case 2 when s != null:
              fit.deleteSession(s);
            case 3 when s != null:
              fit.setSessionDuration(s, 600 + r.nextInt(3000));
            case 4:
              await fit.refreshHealth();
            case 5:
              await fit.persistNow();
              rig.restart();
            case 6:
              fit.logFood(food, servings: 1);
            case 7 when fit.foodLog.isNotEmpty:
              fit.removeEntry(fit.foodLog.first.id);
            case 8 when s != null:
              fit.deleteSession(s);
              await rig.settle(r.nextInt(8));
              fit.sessions.add(s);
              fit.healthSave(s);
          }
          if (r.nextBool()) await rig.settle(r.nextInt(6));
        }
        rig.refuseHealth = false;
        await rig.settle(40);
        await fit.persistNow();
        await fit.refreshHealth();
        await fit.refreshHealth();
        await fit.syncFoodToHealth();
        same();
        for (final s in fit.sessions) {
          final w = rig.workouts[HealthState.healthWorkoutId(s)]!;
          expect((w['end'] as int) - (w['start'] as int), s.durationSec * 1000);
        }
        expect(rig.foods, hasLength(fit.foodLog.length));
      });
    }
  });

  test('a meal deleted right before the app closes also goes in Health Connect', () async {
    rig.granted.add('writeNutrition');
    await fit.setHcFood(true);
    final food = fit.saveFood(name: 'Oats', grams: 100, macros: const Macros(kcal: 380));
    fit.logFood(food, servings: 1);
    await fit.persistNow();
    await fit.syncFoodToHealth();
    expect(rig.foods, hasLength(1));
    fit.removeEntry(fit.foodLog.single.id);
    await fit.persistNow();
    final reopened = FitState()..loadFromStore(rig.saved);
    await reopened.syncFoodToHealth();
    expect(rig.foods, isEmpty);
    expect(rig.disk['flutter.gm_foodLeft'], '');
    reopened.dispose();
  });

  test('QA-178 food planned for a day goes to Health Connect also when the app stayed closed for days', () async {
    rig.granted.add('writeNutrition');
    await fit.setHcFood(true);
    fit.setNutritionDay(day(-1));
    fit.logQuick('Soup', const Macros(kcal: 500));
    await fit.persistNow();
    await fit.syncFoodToHealth();
    expect(rig.foods, isEmpty);
    final later = rig.saved;
    ((later['nutrition'] as Map)['log'] as List).single['at'] = day(3).add(const Duration(hours: 12)).toIso8601String();
    final reopened = FitState()..loadFromStore(later);
    await reopened.syncFoodToHealth();
    expect(rig.foods.values.single['kcal'], 500);
    reopened.dispose();
  });

  test('QA-178 a backup restored on a new phone sends the last 30 days of food', () async {
    rig.granted.add('writeNutrition');
    await fit.setHcFood(true);
    for (final back in [0, 1, 3, 10, 40]) {
      fit.setNutritionDay(day(back));
      fit.logQuick('Meal $back', const Macros(kcal: 100));
    }
    await fit.persistNow();
    await fit.syncFoodToHealth();
    final zip = await buildBackupZip();
    fit.resetAllData();
    await fit.persistNow();
    rig.foods.clear();
    expect(await restoreBackupZip(zip), isTrue);
    await fit.syncFoodToHealth();
    expect({for (final f in rig.foods.values) f['name']}, {'Meal 0', 'Meal 1', 'Meal 3', 'Meal 10'});
  });

  test('QA-178 the day you look at and a fast you edit survive news from the other phone', () async {
    fit.completeOnboarding();
    fit.startFast(at: DateTime.now().subtract(const Duration(hours: 20)));
    final fast = fit.endFast()!;
    await fit.persistNow();
    final mine = rig.saved;
    fit.logQuick('Theirs', const Macros(kcal: 50));
    final zip = await buildBackupZip();
    fit.loadFromStore(mine);
    fit.setNutritionDay(day(1));
    expect(await mergeBackupZip(zip, incomingNewer: true), isTrue);
    expect(fit.foodLog.single.name, 'Theirs');
    expect(fit.nutritionDay, day(1));
    fit.logQuick('Late', const Macros(kcal: 10));
    expect(fit.totalOn(day(1)).kcal, 10);
    final end = fast.end.subtract(const Duration(minutes: 30));
    expect(fit.fastProblem(fast.start, end, editing: fast), isNull);
    expect(fit.saveFast(fast.start, end, replacing: fast)?.end, end);
    expect(fit.fasts, hasLength(1));
    fit.resetAllData();
    expect(fit.nutritionDay, todayDate());
  });

  test('QA-179 glasses of a past day and the steps of two dishes stay when two phones share a folder', () async {
    fit.completeOnboarding();
    fit.setNutritionDay(day(1));
    for (var i = 0; i < 3; i++) {
      fit.addWater(250);
    }
    await fit.persistNow();
    final mine = rig.saved;
    final water = ((mine['nutrition'] as Map)['water'] as List).cast<Map>();
    for (final w in water) {
      w['at'] = water.first['at'];
    }
    fit.loadFromStore(mine);
    fit.setNutritionDay(day(1));
    expect(fit.waterOn(day(1)), 750);
    void dish(String name, Meal meal) {
      fit.logQuick(name, const Macros(kcal: 100), meal: meal);
      fit.keepGuide(meal, const ['Cook.'], name: name);
    }

    dish('Theirs', Meal.dinner);
    fit.addWater(250);
    final zip = await buildBackupZip();
    fit.loadFromStore(mine);
    fit.setNutritionDay(day(1));
    dish('Mine', Meal.lunch);
    expect(await mergeBackupZip(zip, incomingNewer: true), isTrue);
    expect(fit.waterOn(day(1)), 1000);
    expect([for (final m in [Meal.lunch, Meal.dinner]) fit.guidesFor(m).single.name], ['Mine', 'Theirs']);
  });

  test('QA-109l a deleted band workout does not return through the other source', () async {
    final at = day(1).add(const Duration(hours: 9));
    rig.granted.add('workouts');
    rig.health['workouts'] = (_) => [
          [at.millisecondsSinceEpoch.toDouble(), at.add(const Duration(minutes: 30)).millisecondsSinceEpoch.toDouble(), 0],
        ];
    final x = FakeXiaomi(DateTime.now());
    XiaomiCloud.web = x.send;
    rig.keys = jsonEncode(x.keys.toJson());
    await fit.startXiaomi();
    await fit.setHcWorkouts(true);
    await fit.refreshHealth();
    await fit.syncHealthExtras();
    expect(fit.sessions, hasLength(1));
    fit.deleteSession(fit.sessions.single);
    x.putSport('outdoor_running', at.add(const Duration(seconds: 130)), 28, {'calories': 300, 'distance': 5000});
    await fit.refreshXiaomi(force: true);
    await rig.settle();
    expect(fit.xiaomi.workouts, hasLength(1));
    expect(fit.sessions, isEmpty);
    x.putSport('outdoor_running', at.add(const Duration(minutes: 40)), 20, {'calories': 200, 'distance': 3000});
    await fit.refreshXiaomi(force: true);
    await rig.settle();
    expect(fit.sessions, hasLength(1), reason: 'a real second one still comes');
  });

  group('Auto backup', () {
    final b = AutoBackup.instance;
    void put(String device, DateTime at, List<int> zip) =>
        File('${rig.folder.path}/${syncName(device, at)}').writeAsBytesSync(zip);

    setUp(() async {
      b.device = 'phonea';
      await b.pickFolder();
      b.forgetHistory();
    });

    tearDown(() => b.setMode(AutoBackupMode.off));

    test('QA-107 Delete everything is not undone by an older copy in the backup folder', () async {
      fit.completeOnboarding();
      fit.sessions.add(workout(1));
      put('oldone', DateTime.now().subtract(const Duration(days: 3)), await buildBackupZip());
      fit.resetAllData();
      await fit.persistNow();
      b.forgetHistory();
      expect(await b.pull(), 0);
      expect(fit.sessions, isEmpty);
      fit.sessions.add(workout(2));
      fit.completeOnboarding();
      final later = await buildBackupZip();
      fit.sessions.clear();
      put('tablet', DateTime.now().add(const Duration(minutes: 5)), later);
      expect(await b.pull(), 1, reason: 'what another device saves from now on still arrives');
      expect(fit.sessions, hasLength(1));
    });

    test('QA-109i two taps on "Sync now" make one backup and both say it worked', () async {
      fit.completeOnboarding();
      fit.sessions.add(workout(1));
      expect(await Future.wait([b.run(force: true), b.run(force: true)]), [true, true]);
      expect(rig.folder.listSync(), hasLength(1));
      expect((b.failed, b.running), (false, false));
    });

    test('QA-115 a restored backup is not mixed with a copy of an earlier installation that was read long ago', () async {
      b.setMode(AutoBackupMode.daily);
      fit.completeOnboarding();
      fit.sessions.addAll([workout(9), workout(8)]);
      put('oldone', DateTime.now().add(const Duration(minutes: 5)), await buildBackupZip());
      fit.sessions.clear();
      expect(await b.pull(), 1);
      fit.deleteSession(fit.sessions.first);
      final kept = await buildBackupZip();
      fit.sessions.add(workout(1));
      expect(await restoreBackupZip(kept), isTrue);
      b.forgetHistory();
      expect(await b.pull(), 0);
      expect(fit.sessions, hasLength(1), reason: 'the workout that was deleted stays deleted');
      fit.sessions.add(workout(3));
      put('oldone', DateTime.now().add(const Duration(minutes: 9)), await buildBackupZip());
      fit.sessions.removeLast();
      expect(await b.pull(), 1, reason: 'something newer still joins');
      expect(fit.sessions, hasLength(2));
    });

    test('QA-111 what changes while a backup is being written is in the next one, not forgotten', () async {
      b.init();
      fit.completeOnboarding();
      fit.sessions.add(workout(5));
      final hold = Completer<void>(), reached = Completer<void>();
      rig.slow = (method, _) async {
        if (method != 'write' || reached.isCompleted) return;
        reached.complete();
        await hold.future;
      };
      final first = b.run(force: true);
      await reached.future;
      fit.sessions.add(workout(2));
      fit.setStepsGoal(9000);
      final second = b.run(), third = b.run(force: true);
      hold.complete();
      expect(await Future.wait([first, second, third]), [true, true, true]);
      final names = [for (final f in rig.folder.listSync()) f.uri.pathSegments.last]..sort();
      expect(names, hasLength(2), reason: 'also within the same second');
      expect(names.map(SyncFile.parse), everyElement(isNotNull));
      fit.sessions.clear();
      expect(await restoreBackupZip(File('${rig.folder.path}/${names.last}').readAsBytesSync()), isTrue);
      expect(fit.sessions, hasLength(2));
    });

    test('QA-108 the weekly backup goes on after the clock was ahead', () {
      b.setMode(AutoBackupMode.weekly);
      b.lastAt = DateTime.now().add(const Duration(days: 300));
      expect(b.due, isTrue);
      b.lastAt = DateTime.now().subtract(const Duration(days: 6));
      expect(b.due, isFalse);
    });

    test('QA-109 a workout that is open stays connected when another device brings changes', () async {
      fit.completeOnboarding();
      fit.sessions.add(workout(1));
      final here = await buildBackupZip();
      fit.sessions.add(workout(2, kg: 70));
      final more = await buildBackupZip();
      expect(await restoreBackupZip(here), isTrue);
      fit.viewedSession = fit.sessions.single;
      put('tablet', DateTime.now().add(const Duration(minutes: 9)), more);
      expect(await b.pull(), 1);
      expect(fit.sessions, hasLength(2));
      expect(fit.sessions, contains(fit.viewedSession));
      fit.renameSession(fit.viewedSession!, 'Morning');
      await fit.persistNow();
      expect([for (final s in rig.saved['sessions'] as List) s['n']], contains('Morning'));
    });
  });

  for (final seed in [1, 2, 3]) {
    test('QA-100 random changes, refused saves, restarts and restores never cost a picture ($seed)', () async {
      final r = Random(seed);
      final zips = <Uint8List>[];
      Set<String> named() => {
            ...fit.exerciseMedia.values,
            for (final m in fit.moments) m.file,
            for (final s in fit.shots) ...s.media,
            for (final f in fit.foods) f.photo,
          };
      for (var step = 0; step < 100; step++) {
        rig.refuseMain = r.nextInt(6) == 0;
        final photo = await rig.file([seed, step, 1, 1]);
        switch (r.nextInt(12)) {
          case 0:
            await fit.attachExerciseMedia('e${r.nextInt(2)}', photo);
          case 1:
            await fit.addMoment(photo);
          case 2 when fit.moments.isNotEmpty:
            fit.deleteMoments([fit.moments.first.file]);
          case 3:
            await fit.attachShot(day(r.nextInt(3)), 'front', photo);
          case 4 when fit.shots.isNotEmpty:
            fit.deleteEntry(fit.shots.first.id);
          case 5:
            fit.saveFood(name: 'Food', photo: (await MediaStore.importFor('food', photo))!);
          case 6 when fit.foods.isNotEmpty:
            fit.deleteFood(fit.foods.first.id);
          case 7:
            fit.setAlarmSound((await AlarmStore.importSound(photo))!, 'Tone');
          case 8:
            zips.add(await buildBackupZip());
          case 9 when zips.isNotEmpty:
            await restoreBackupZip(zips[r.nextInt(zips.length)]);
          case 10 when zips.isNotEmpty:
            await mergeBackupZip(zips[r.nextInt(zips.length)], incomingNewer: r.nextBool());
          case 11:
            rig.restart();
          default:
            await fit.persistNow();
        }
        for (final name in named()) {
          expect(await MediaStore.readBytes(name), hasLength(4), reason: 'step $step');
        }
        if (fit.alarmSound != null) expect(fit.alarmSoundPath, isNotNull, reason: 'step $step');
      }
      rig.refuseMain = false;
      await fit.persistNow();
      await rig.settle();
      await MediaStore.dropStray(older: Duration.zero);
      expect(MediaStore.names(), named());
    });
  }

  test('QA-100 a picture that two foods share stays until the last one is gone', () async {
    final photo = (await MediaStore.importFor('food', await rig.file([7, 7])))!;
    final one = fit.saveFood(name: 'One', photo: photo), two = fit.saveFood(name: 'Two', photo: photo);
    await fit.persistNow();
    fit.deleteFood(one.id);
    await fit.persistNow();
    await rig.settle();
    expect(await MediaStore.readBytes(fit.foods.single.photo), [7, 7]);
    expect(Store.instance.leaving, 0);
    fit.deleteFood(two.id);
    expect(Store.instance.leaving, 1);
    await fit.persistNow();
    await rig.settle();
    expect((MediaStore.names().length, Store.instance.leaving), (0, 0));
  });

  group('A full phone', () {
    Future<void> photos(int seed) async {
      await fit.attachExerciseMedia('bench', await rig.file([seed, 1, 1, 1]));
      await fit.addMoment(await rig.file([seed, 2, 2, 2]));
      for (final pose in ['front', 'side']) {
        await fit.attachShot(day(3), pose, await rig.file([seed, 3, 3, 3]));
      }
      fit.saveFood(name: 'Oats', photo: (await MediaStore.importFor('food', await rig.file([seed, 4, 4, 4])))!);
      fit.setAlarmSound((await AlarmStore.importSound(await rig.file([seed, 5, 5, 5], 'tone.mp3')))!, 'Tone $seed');
      fit.updateProfile(name: 'Person $seed');
    }

    test('QA-109c a restore or merge that stops at any file leaves nothing half written behind', () async {
      await photos(1);
      final zip = await buildBackupZip();
      fit.resetAllData();
      await photos(2);
      await fit.persistNow();
      final files = rig.files, saved = jsonEncode(rig.saved);
      expect(files, hasLength(6));
      Future<void> untouched() async {
        await fit.persistNow();
        expect(jsonEncode(rig.saved), saved);
        expect(rig.files, files);
      }

      for (var n = 0; n < 6; n++) {
        expect(await onFullDisk(n, () => restoreBackupZip(zip)), isFalse);
        await untouched();
      }
      for (var n = 0; n < 4; n++) {
        expect(await onFullDisk(n, () => mergeBackupZip(zip, incomingNewer: true)), isNull);
        await untouched();
      }
      expect(await mergeBackupZip(zip, incomingNewer: true), isTrue);
      expect(rig.files, hasLength(10));
      expect(rig.files.values, everyElement(hasLength(4)));
      expect(fit.moments, hasLength(2));
      expect(await mergeBackupZip(zip, incomingNewer: true), isFalse, reason: 'nothing comes twice');
      expect(await restoreBackupZip(zip), isTrue);
      expect(rig.files, hasLength(6));
      expect([for (final f in rig.files.values) f.first], everyElement(1));
      expect(fit.profile.name, 'Person 1');
    });

    test('QA-109c a photo that does not fit leaves no half file', () async {
      final path = await rig.file([1, 2, 3, 4]);
      expect(await onFullDisk(0, () => fit.addMoment(path)), isFalse);
      expect(await onFullDisk(0, () => MediaStore.saveBytes('x', 'png', Uint8List(8))), isNull);
      expect(fit.moments, isEmpty);
      expect(rig.files, isEmpty);
    });

    test('QA-109c files that nothing names are cleared a day later, the others stay', () async {
      await photos(1);
      await fit.persistNow();
      final before = rig.files;
      final old = DateTime.now().subtract(const Duration(days: 2));
      for (final f in Directory('${rig.dir.path}/exercise_media').listSync().whereType<File>()) {
        f.setLastModifiedSync(old);
      }
      final media = '${rig.dir.path}/exercise_media';
      File('$media/lost-1.png')
        ..writeAsBytesSync([9])
        ..setLastModifiedSync(old);
      File('$media/half-2.png.part')
        ..writeAsBytesSync([9])
        ..setLastModifiedSync(old);
      File('$media/fresh-3.png').writeAsBytesSync([9]);
      await MediaStore.dropStray();
      expect(rig.files.keys.toSet().difference(before.keys.toSet()), {'exercise_media/fresh-3.png'});
      expect(before.keys.toSet().difference(rig.files.keys.toSet()), isEmpty);
    });
  });

  test('QA-110 Delete everything also takes the copy of data that could not be opened, and its photos', () async {
    await fit.addMoment(await rig.file([1, 2, 3]));
    await fit.persistNow();
    Store.instance.setAside();
    await rig.settle();
    rig.refuseMain = true;
    fit.resetAllData();
    await rig.settle();
    expect((Store.instance.aside == null, rig.files.length), (false, 1), reason: 'nothing goes while it can not be saved');
    rig.refuseMain = false;
    fit.resetAllData();
    await rig.settle();
    expect(rig.disk.keys, isNot(contains('flutter.gymmane_v1_aside')));
    expect((Store.instance.aside, rig.files.length), (null, 0));
  });

  test('QA-112 a gym pass that is taken back right after the start still has its picture', () async {
    final name = (await MediaStore.saveBytes('pass', 'png', Uint8List(4)))!;
    fit.addGymPass(name: 'Gym', code: name, format: PassFormat.photo);
    await fit.persistNow();
    File(MediaStore.pathFor(name)!).setLastModifiedSync(DateTime.now().subtract(const Duration(days: 9)));
    final clearing = MediaStore.dropStray(wait: const Duration(milliseconds: 50));
    final undo = fit.removeGymPass(fit.gymPasses.single.id)!;
    await fit.persistNow();
    await clearing;
    undo();
    await fit.persistNow();
    expect(await MediaStore.readBytes(fit.gymPasses.single.code), hasLength(4));
  });

  test('QA-109j a shared backup does not stay behind in the app', () async {
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final handed = <List<int>>[];
    var fail = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      for (final path in (call.arguments as Map)['paths'] as List) {
        handed.add(File(path as String).readAsBytesSync());
      }
      if (fail) throw PlatformException(code: 'busy');
      return 'dev.fluttercommunity.plus/share/unavailable';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final before = Directory(rig.dir.path).listSync().length;
    await shareFile('gymmane-backup.zip', Uint8List.fromList([1, 2, 3]), mime: 'application/zip');
    fail = true;
    await expectLater(shareFile('gymmane-backup.zip', Uint8List.fromList([4]), mime: 'application/zip'), throwsA(anything));
    expect(handed, [[1, 2, 3], [4]]);
    expect(Directory(rig.dir.path).listSync(), hasLength(before));
  });

  test('QA-109f steps that arrive while a backup is unpacked do not stop the restore', () async {
    fit.updateProfile(name: 'Backup');
    await fit.addMoment(await rig.file([1, 1]));
    final zip = await buildBackupZip();
    fit.resetAllData();
    fit.updateProfile(name: 'Here');
    await fit.addMoment(await rig.file([2, 2]));
    await fit.persistNow();
    final running = restoreBackupZip(zip);
    await Future<void>.delayed(Duration.zero);
    fit.stepsByDay[key(0)] = 4321;
    expect(await running, isTrue);
    expect((fit.profile.name, fit.stepsOnDay(day(0))), ('Backup', 0));
    expect([for (final f in rig.files.values) f], [[1, 1]]);

    rig.refuseMain = true;
    fit.updateProfile(name: 'Later');
    final refused = restoreBackupZip(zip);
    await Future<void>.delayed(Duration.zero);
    fit.stepsByDay[key(0)] = 99;
    expect(await refused, isFalse);
    expect((fit.profile.name, fit.stepsOnDay(day(0))), ('Later', 99), reason: 'nothing of the last second is lost');
  });

  test('QA-109b a restore takes the automatic height unit and the first day over', () async {
    fit.sessions.add(workout(40));
    final data = localSyncState()..remove('lengthUnits');
    (data['profile'] as Map).remove('since');
    fit.setLengthUnits('in');
    expect(await restoreBackupJson(jsonEncode(data)), isTrue);
    expect(fit.lengthUnits, '');
    expect(dayOf(fit.memberSince), day(40));
  });
}
