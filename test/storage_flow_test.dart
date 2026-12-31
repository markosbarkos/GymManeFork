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
import 'package:gymmane/services/train_reminder.dart';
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
    TrainReminder.instance.enabled = true;
    addTearDown(() => ProgressReminder.instance.enabled = TrainReminder.instance.enabled = false);

    final later = noon.add(const Duration(hours: 1));
    x.put('steps', later, {'steps': 500, 'time': later.millisecondsSinceEpoch ~/ 1000});
    final saves = rig.saves;
    await BandJob.run();
    await rig.settle(500);
    expect(notices, isEmpty);
    expect((ProgressReminder.instance.enabled, TrainReminder.instance.enabled), (false, false),
        reason: 'QA-407 the hourly job leaves the planned reminders alone');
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

  test('QA-576 the evening piece of a night goes away when the whole night arrives', () async {
    rig.granted.add('sleep');
    fit.healthShown.add(HealthMetric.sleep);
    double ms(int back, int h, int m) => atClock(day(back), h, m).millisecondsSinceEpoch.toDouble();
    List<double> piece(double from, double to) => [from, to, from, to, 2.0];
    final evening = piece(ms(1, 22, 0), ms(1, 23, 50));
    rig.health['sleepStages'] = (_) => [evening];
    await fit.refreshHealth();
    expect(fit.healthByDay[HealthMetric.sleep], {key(1): [110.0]});
    rig.health['sleepStages'] = (_) => [evening, piece(ms(0, 0, 15), ms(0, 6, 30))];
    await fit.refreshHealth(quick: true);
    expect(fit.healthNights.keys, [key(0)]);
    expect(fit.healthByDay[HealthMetric.sleep], {key(0): [485.0]});
    await fit.persistNow();
    rig.restart();
    expect((fit.sleptOn(todayDate()), fit.healthByDay[HealthMetric.sleep]!.length), (485, 1));
  });

  group('QA-180 a health value that is switched off', () {
    const heart = HealthMetric.heartRate, sleep = HealthMetric.sleep, stress = HealthMetric.stress;

    SleepNight night(int back) {
      final end = day(back).add(const Duration(hours: 7)), start = end.subtract(const Duration(hours: 8));
      return SleepNight(start: start, end: end, parts: [(start: start, end: end, stage: SleepStage.light)]);
    }

    Future<void> fill() async {
      rig.granted.addAll(['heartRate', 'sleep', 'spo2']);
      fit.healthShown.addAll([heart, sleep, stress, HealthMetric.spo2]);
      for (var i = 0; i < 100; i++) {
        (fit.healthByDay[heart] ??= {})[key(i)] = [60.0 + i, 50, 120];
        (fit.healthByDay[stress] ??= {})[key(i)] = [30, 10, 50];
        (fit.healthByDay[sleep] ??= {})[key(i)] = [480];
        fit.healthNights[key(i)] = night(i);
      }
      fit.healthByDay[HealthMetric.spo2] = {key(0): [97, 96, 98]};
      await fit.persistNow();
      rig.restart();
    }

    void isOff() {
      expect(fit.healthMetrics, [HealthMetric.spo2]);
      for (final m in [heart, sleep, stress]) {
        expect(fit.healthOnDay(m, day(3)), isNull, reason: m.name);
        expect(fit.healthLatest(m), isNull, reason: m.name);
      }
      expect((fit.nightOn(day(0)), fit.lastNight, fit.sleptOn(day(0)), fit.nightLines.length), (null, null, null, 0));
      expect(fit.stressLately, isNull);
    }

    Future<void> all(bool on) async {
      for (final m in [heart, sleep, stress]) {
        expect(await fit.setHealthMetric(m, on), isTrue);
      }
      await fit.persistNow();
    }

    void isWhole() {
      expect({for (final m in [heart, sleep, stress]) fit.healthByDay[m]?.length}, {100});
      expect(fit.healthNights, hasLength(100));
      expect(fit.healthOnDay(heart, day(99)), [159, 50, 120]);
      expect(fit.nightOn(day(99))?.totalMinutes, 480);
      expect(jsonEncode(fit.healthJson()), isNot(contains('aside')));
    }

    test('is used nowhere and brings its whole history back, also over a restart, a refresh and a backup', () async {
      await fill();
      expect(fit.nightLines, isNotEmpty);
      await all(false);
      isOff();
      rig.restart();
      await fit.refreshHealth();
      isOff();
      expect((fit.healthJson()['days'] as Map).keys, ['spo2']);
      expect(fit.healthJson(), isNot(contains('nights')));
      expect(fit.healthKnown(stress), isTrue, reason: 'its switch stays in the list');

      final zip = await buildBackupZip();
      fit.resetAllData();
      expect(fit.healthJson(), isNot(contains('aside')));
      expect(await restoreBackupZip(zip), isTrue);
      isOff();
      rig.health['workoutHr'] = rig.health['heartRate'] =
          (_) => [[day(1).add(const Duration(hours: 9)).millisecondsSinceEpoch.toDouble(), 77]];
      await all(true);
      expect(fit.healthOnDay(heart, day(1))?.first, 77, reason: 'read again');
      expect(fit.healthOnDay(heart, day(2)), [62, 50, 120], reason: 'kept');
      expect(fit.healthByDay[heart], hasLength(99), reason: 'today is not in Health Connect any more');
      rig.health.clear();
      expect(fit.nightOn(day(99))?.totalMinutes, 480);

      await fill();
      await all(false);
      await all(true);
      isWhole();
      await all(false);
      rig.granted.add('steps');
      await fit.allowAllHealth();
      await fit.persistNow();
      isWhole();
    });

    test('goes with "Delete everything"', () async {
      await fill();
      await all(false);
      fit.resetAllData();
      await fit.persistNow();
      expect(jsonEncode(rig.saved['health']), isNot(contains(key(50))));
      rig.restart();
      await all(true);
      expect(fit.healthByDay[heart] ?? const {}, isEmpty);
      expect(fit.healthNights, isEmpty);
    });

    test('stays off when the band brings a new night', () async {
      await fill();
      fit.xiaomiOn = true;
      await all(false);
      fit.xiaomi.nights[key(0)] = night(0);
      fit.xiaomi.days[heart] = {key(0): [58, 50, 90]};
      fit.xiaomiLanded();
      isOff();
      await all(true);
      isWhole();
      expect(fit.healthOnDay(heart, day(0)), [58, 50, 90]);
    });

    test('is also off on the other device of a shared folder, and comes back on both', () async {
      final b = AutoBackup.instance;
      b.device = 'phonea';
      await b.pickFolder();
      b.forgetHistory();
      fit.completeOnboarding();
      await fill();
      final other = SyncLedger();
      other.observe(localSyncState(), 1);
      b.ledger.observe(localSyncState(), 1);
      final before = localSyncState();
      await all(false);
      final off = localSyncState();

      Future<void> meet(Map<String, dynamic> theirs, int minute) async {
        final mine = localSyncState();
        fit.applyBackup(theirs, publish: false);
        other.observe(theirs, DateTime.now().add(Duration(minutes: minute)).millisecondsSinceEpoch);
        final zip = await buildBackupZip(ledger: other.exportJson());
        fit.applyBackup(mine, publish: false);
        File('${rig.folder.path}/${syncName('tablet', DateTime.now().add(Duration(minutes: minute)))}')
            .writeAsBytesSync(zip);
        await b.pull();
      }

      final health = before['health'] as Map;
      ((health['days'] as Map)['heartRate'] as Map)[key(0)] = [99, 50, 130];
      await meet(before, 1);
      isOff();
      expect(jsonEncode(localSyncState()['health']), contains('aside'));
      expect((off['health'] as Map)['aside'], isNotNull);
      await all(true);
      isWhole();
    });
  });

  group('Workouts in Health Connect', () {
    setUp(() {
      rig.granted.add('writeWorkouts');
      fit.hcWrite = true;
    });

    Future<LoggedSession> bandRun(DateTime at) async {
      rig.granted.add('workouts');
      rig.health['workouts'] = (_) => [
            [for (final m in [0, 30]) at.add(Duration(minutes: m)).millisecondsSinceEpoch.toDouble(), 0],
          ];
      await fit.setHcWorkouts(true);
      await fit.refreshHealth();
      return fit.sessions.single;
    }

    test('QA-181 a workout of the band never gets a copy in Health Connect, however it is changed', () async {
      final morning = day(1).add(const Duration(hours: 9, milliseconds: 137));
      final edits = <String, void Function(LoggedSession s, LoggedExercise e)>{
        'two taps on plus': (s, e) => fit
          ..bumpLoggedSec(e, 0, 1)
          ..bumpLoggedSec(e, 0, 1),
        'two names': (s, e) => fit
          ..renameSession(s, 'Run')
          ..renameSession(s, 'Morning run'),
        'length and name': (s, e) => fit
          ..setSessionDuration(s, 1500)
          ..renameSession(s, 'Run'),
        'distance and a set': (s, e) => fit
          ..setLoggedKmShown(e, 0, 5)
          ..addLoggedSet(e)
          ..setLoggedKmShown(e, 0, 6),
        'opened again': (s, e) => fit
          ..resumeLoggedSession(s)
          ..finishSession()
          ..saveAndExit(),
      };
      for (final MapEntry(key: what, value: edit) in edits.entries) {
        final s = await bandRun(morning);
        edit(s, s.exercises.single);
        await rig.settle();
        rig.restart();
        await fit.refreshHealth();
        expect(fit.sessions, hasLength(1), reason: what);
        expect(rig.workouts, isEmpty, reason: what);
        fit.sessions.clear();
        fit.hcSeenWorkouts.clear();
      }

      final now = DateTime.now();
      final s = await bandRun(now.subtract(const Duration(minutes: 40)));
      fit.resumeLoggedSession(s);
      final open = {...rig.saved, 'liveSpent': 2600};
      fit.loadFromStore(open);
      fit.finishSession();
      await rig.settle();
      expect(fit.sessions.single.durationSec, 1800, reason: 'only opened again, no new set');
      expect(rig.workouts, isEmpty);

      fit.saveAndExit();
      final own = LoggedSession(now.subtract(const Duration(minutes: 9)), 2400, [
        LoggedExercise('outdoor-run', 'Run', 'cardio', [
          LoggedSet(0, 0, sec: 2400, span: (from: now.subtract(const Duration(minutes: 49)), to: now)),
        ]),
      ]);
      fit.sessions.add(own);
      fit.healthSave(own);
      await rig.settle();
      expect(rig.workouts, hasLength(1), reason: 'a run that was led by the app is still sent');
    });

    test('QA-212 a strength workout of one exercise written down by hand is sent, also with a band workout inside it', () async {
      final s = LoggedSession(DateTime.now().subtract(const Duration(hours: 1)), 3600, [
        LoggedExercise('squat', 'Squat', 'quads', [LoggedSet(5, 100), LoggedSet(5, 100)]),
      ]);
      fit.hcSeenWorkouts.add(s.day.millisecondsSinceEpoch ~/ 60000 + 10);
      fit.sessions.add(s);
      fit.healthSave(s);
      await rig.settle();
      expect(rig.workouts, hasLength(1));
      fit.renameSession(s, 'Legs');
      await rig.settle();
      expect(rig.workouts.values.single['title'], 'Legs');
    });

    test('QA-213 after a restore Health Connect gets the workouts that came back and loses none', () async {
      final kept = workout(2), gone = workout(3), old = workout(50);
      fit.sessions.addAll([old, gone, kept]);
      [old, gone, kept].forEach(fit.healthSave);
      await rig.settle();
      final before = await buildBackupZip();
      fit.deleteSession(gone);
      fit.renameSession(kept, 'Later');
      final late = workout(1);
      fit.sessions.add(late);
      fit.healthSave(late);
      await rig.settle();
      final after = await buildBackupZip();
      Set<String> ids(List<LoggedSession> all) => {for (final s in all) HealthState.healthWorkoutId(s)};
      expect(rig.workouts.keys.toSet(), ids([old, kept, late]));

      expect(await restoreBackupZip(before), isTrue);
      await rig.settle(700);
      expect(rig.workouts.keys.toSet(), ids([old, gone, kept, late]), reason: 'a restore deletes nothing there');
      expect([for (final w in rig.workouts.values) w['title']], isNot(contains('Later')));
      expect(await restoreBackupZip(after), isTrue);
      await rig.settle(700);
      expect(rig.workouts.keys.toSet(), ids([old, gone, kept, late]), reason: 'and back again');
    });

    test('QA-214 a backup restored on a new phone asks for the permissions of its switches and then sends', () async {
      rig.granted.add('writeNutrition');
      await fit.setHcFood(true);
      fit.sessions.add(workout(1));
      fit.logQuick('Soup', const Macros(kcal: 500));
      final zip = await buildBackupZip();
      Future<List<Object?>> onNewPhone({required bool allow}) async {
        fit.resetAllData();
        await fit.persistNow();
        await rig.settle();
        rig.granted.clear();
        rig.workouts.clear();
        rig.foods.clear();
        rig.refuseHealth = !allow;
        final asked = <Object?>[];
        rig.slow = (method, args) async {
          if (method == 'requestMetrics') asked.add(args['metrics']);
        };
        expect(await restoreBackupZip(zip), isTrue);
        await rig.settle(700);
        await fit.syncFoodToHealth();
        return asked;
      }

      expect(await onNewPhone(allow: true), [
        ['writeWorkouts', 'writeNutrition'],
      ]);
      expect((rig.workouts.length, rig.foods.length), (1, 1));
      await onNewPhone(allow: false);
      expect((rig.workouts.length, rig.foods.length), (0, 0));
      rig.refuseHealth = false;
      await fit.refreshHealth();
      await fit.syncFoodToHealth();
      expect((rig.workouts.length, rig.foods.length), (1, 1), reason: 'allowed later in the settings of Android');
      rig.granted.addAll(['writeWorkouts', 'writeNutrition']);
      final again = <Object?>[];
      rig.slow = (method, args) async {
        if (method == 'requestMetrics') again.add(method);
      };
      expect(await restoreBackupZip(zip), isTrue);
      await rig.settle(700);
      expect(again, isEmpty, reason: 'nothing is missing on this phone');
    });

    test('QA-182 a workout that was refused is still sent after it was opened from the history and left again', () async {
      final s = workout(1);
      rig.refuseHealth = true;
      fit.sessions.add(s);
      fit.healthSave(s);
      await rig.settle();
      fit.resumeLoggedSession(s);
      await fit.refreshHealth();
      rig.refuseHealth = false;
      await fit.refreshHealth();
      expect(rig.workouts, isEmpty, reason: 'it is open');
      fit.discardSession();
      await fit.refreshHealth();
      expect((fit.sessions.length, rig.workouts.length), (1, 1));

      rig.refuseHealth = true;
      fit.renameSession(s, 'Chest');
      await rig.settle();
      fit.resumeLoggedSession(s);
      await fit.persistNow();
      rig.restart();
      await fit.refreshHealth();
      rig.refuseHealth = false;
      fit.discardSession();
      await fit.refreshHealth();
      expect(rig.workouts.values.single['title'], 'Chest', reason: 'also over a restart');
      expect(rig.disk['flutter.gm_pendingWorkouts'], '');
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

  test('QA-205 a food moved more than 30 days back moves in Health Connect too, older food is not sent', () async {
    fit.completeOnboarding();
    rig.granted.add('writeNutrition');
    final egg = fit.saveFood(name: 'Egg', grams: 50, macros: const Macros(kcal: 72, protein: 6));
    final old = fit.logFood(egg);
    fit.moveEntryToDay(old.id, shiftDays(todayDate(), -40));
    await fit.setHcFood(true);
    final e = fit.logFood(egg);
    await fit.syncFoodToHealth();
    expect(rig.foods.keys, ['gymmane-food-${e.id}']);
    fit.moveEntryToDay(e.id, shiftDays(todayDate(), -31));
    final at = fit.foodLog.firstWhere((x) => x.id == e.id).at.millisecondsSinceEpoch;
    await fit.syncFoodToHealth();
    expect((rig.foods.keys.single, rig.foods.values.single['at']), ('gymmane-food-${e.id}', at));
    expect(fit.hcFoodChanges(DateTime.now()).put, isEmpty);
    fit.removeEntry(old.id);
    fit.removeEntry(e.id);
    await fit.syncFoodToHealth();
    expect(rig.foods, isEmpty);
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
      var read = 0;
      rig.slow = (method, _) async {
        if (method == 'read') read++;
      };
      expect(await b.pull(), 0);
      expect(await b.pull(), 0);
      expect(fit.sessions, isEmpty);
      expect(read, 0, reason: 'QA-185 the old file is not copied again at every look');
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

    test('QA-185e looking at a band that has nothing new makes no new copy in the folder', () async {
      b.setKeep(20);
      addTearDown(() => b.setKeep(5));
      fit.completeOnboarding();
      final x = FakeXiaomi(DateTime.now()), noon = day(1).add(const Duration(hours: 12));
      XiaomiCloud.web = x.send;
      rig.keys = jsonEncode(x.keys.toJson());
      void walked(int hour, int n) {
        final at = noon.add(Duration(hours: hour));
        x.put('steps', at, {'steps': n, 'time': at.millisecondsSinceEpoch ~/ 1000});
      }

      walked(0, 1234);
      await fit.startXiaomi();
      for (var i = 0; i < 4; i++) {
        expect(await b.run(), isTrue);
        await rig.settle();
        final before = fit.xiaomi.at;
        await fit.refreshXiaomi(force: true);
        expect(fit.xiaomi.at, isNot(before));
      }
      expect(rig.folder.listSync(), hasLength(1));
      walked(1, 500);
      await fit.refreshXiaomi(force: true);
      expect(await b.run(), isTrue);
      expect(rig.folder.listSync(), hasLength(2), reason: 'new steps are saved');
    });

    test('QA-215 a copy after a workout that was refused or cut off is made at the next look', () async {
      b.setMode(AutoBackupMode.workout);
      b.init();
      fit.completeOnboarding();
      await rig.settle();
      expect(b.due, isFalse);
      var broken = true;
      rig.slow = (method, _) async {
        if (method == 'write' && broken) throw PlatformException(code: 'full');
      };
      fit.sessions.add(workout(5));
      fit.setStepsGoal(9000);
      expect(b.due, isTrue, reason: 'the app may be closed before the copy starts');
      b.onLeave();
      await rig.until(() => b.failed);
      expect((rig.folder.listSync().length, b.failed, b.due), (0, true, true));
      broken = false;
      b.init();
      expect(b.due, isTrue, reason: 'also after a restart');
      b.onLeave();
      await rig.until(() => !b.due);
      expect((rig.folder.listSync().length, b.failed, b.due), (1, false, false));
      fit.setStepsGoal(9500);
      b.onLeave();
      await rig.settle(100);
      expect(rig.folder.listSync(), hasLength(1), reason: 'only a workout asks for a copy');
    });

    test('QA-216 a phone that was not opened for weeks does not throw the course of the other one back', () async {
      fit.completeOnboarding();
      final now = DateTime.now(), made = day(200);
      Map<String, dynamic> withCourse(Map<String, dynamic> course, int goal) {
        final state = localSyncState();
        return {
          ...state,
          'profile': {...state['profile'] as Map, 'goal': goal},
          'course': {
            'v': 1,
            'made': made.toIso8601String(),
            'easy': fit.weekStartOf(todayDate()).toIso8601String(),
            'spot': 'home',
            ...course,
          },
        };
      }

      int log(int back) => day(back).millisecondsSinceEpoch ~/ 1000;
      for (final (idle, step) in [(12, 9), (40, 9), (100, 9)]) {
        final then = withCourse({
          'at': step, 'best': step, 'n': 40, 'goal': 3, 'due': day(idle).toIso8601String(),
          'log': [[log(idle + 9), 'step', step]],
        }, 3);
        final today = withCourse({
          'at': 14, 'best': 14, 'n': 40 + idle ~/ 2, 'goal': 4, 'due': day(-1).toIso8601String(),
          'log': [[log(idle + 9), 'step', step], [log(2), 'step', 14]],
        }, 4);
        final used = SyncLedger()
          ..observe(jsonDecode(jsonEncode(then)) as Map<String, dynamic>, now.millisecondsSinceEpoch - idle * 86400000)
          ..observe(jsonDecode(jsonEncode(today)) as Map<String, dynamic>, now.millisecondsSinceEpoch - 86400000);
        fit.applyBackup(today, publish: false);
        final right = localSyncState();
        final inFolder = await buildBackupZip(ledger: used.exportJson());

        b.ledger.forget();
        b.ledger.observe(jsonDecode(jsonEncode(then)) as Map<String, dynamic>, now.millisecondsSinceEpoch - idle * 86400000);
        fit.loadFromStore(then);
        expect(fit.course!.log.last[1], 'missed', reason: '$idle days');
        put('tablet', now.add(Duration(minutes: idle)), inFolder);
        expect(await b.pull(), 1);
        void same(String who) {
          final now = localSyncState();
          expect(now['course'], right['course'], reason: '$who, $idle days');
          expect((now['profile'] as Map)['goal'], (right['profile'] as Map)['goal'], reason: '$who, $idle days');
        }

        same('the phone that was closed');
        b.ledger.observe(localSyncState(), now.millisecondsSinceEpoch + 1000);
        final back = await buildBackupZip(ledger: b.ledger.exportJson());
        fit.applyBackup(right, publish: false);
        await mergeBackupZip(back, incomingNewer: true, ledger: used);
        same('the phone in use');
        await rig.settle();
      }
    });

    test('QA-186c a workout of the history that is open while the folder is read is not deleted on the other phone', () async {
      fit.completeOnboarding();
      fit.sessions.addAll([workout(3), workout(2, kg: 70), workout(1)]);
      final start = localSyncState();
      final there = SyncLedger()..observe(start, 1);
      b.ledger.observe(start, 1);
      fit.resumeLoggedSession(fit.sessions[1]);
      expect(fit.sessions, hasLength(2));
      await b.run(force: true);
      final file = rig.folder.listSync().whereType<File>().single.readAsBytesSync();
      final open = localSyncState();
      final live = fit.toJson();
      fit.discardSession();
      fit.applyBackup(start, publish: false);
      await mergeBackupZip(file, incomingNewer: true, ledger: there);
      expect(fit.sessions, hasLength(3), reason: 'the other phone keeps it');
      fit.sessions.add(workout(0));
      there.observe(localSyncState(), DateTime.now().millisecondsSinceEpoch);
      put('tablet', DateTime.now().add(const Duration(minutes: 5)), await buildBackupZip(ledger: there.exportJson()));
      fit.loadFromStore(jsonDecode(jsonEncode(live)) as Map<String, dynamic>);
      expect(localSyncState()['sessions'], hasLength((open['sessions'] as List).length));
      if (!fit.sessionPaused) fit.toggleSessionPause();
      expect(await b.pull(), 1);
      expect(fit.sessions, hasLength(3), reason: 'one is open');
      fit.discardSession();
      expect([for (final s in fit.sessions) s.dayKey], [day(3), day(2), day(1), day(0)]);
    });

    test('QA-108 the weekly backup goes on after the clock was ahead', () {
      b.setMode(AutoBackupMode.weekly);
      b.lastAt = DateTime.now().add(const Duration(days: 300));
      expect(b.due, isTrue);
      b.lastAt = DateTime.now().subtract(const Duration(days: 6));
      expect(b.due, isFalse);
    });

    test('QA-185b a device whose clock was ahead is read again once its clock is right', () async {
      fit.completeOnboarding();
      final empty = await buildBackupZip();
      fit.sessions.add(workout(1));
      final one = await buildBackupZip();
      fit.sessions.add(workout(2));
      final two = await buildBackupZip();
      expect(await restoreBackupZip(empty), isTrue);
      final ahead = DateTime.now().add(const Duration(days: 40));
      put('tablet', ahead, one);
      expect(await b.pull(), 1);
      expect(await b.pull(), 0);
      File('${rig.folder.path}/${syncName('tablet', ahead)}').deleteSync();
      final right = DateTime.now().add(const Duration(minutes: 2));
      put('tablet', right, two);
      expect(await b.pull(), 1);
      expect(fit.sessions, hasLength(2));
      expect(await b.pull(), 0);

      for (var i = 0; i < 9; i++) {
        expect(await b.run(force: true), isTrue);
      }
      final own = [for (final f in rig.folder.listSync()) SyncFile.parse(f.uri.pathSegments.last)!]
          .where((f) => f.device == 'phonea');
      expect({for (final f in own) f.at}, hasLength(b.keep), reason: 'each one is newer than the one before');
      expect(own.map((f) => f.at).reduce((x, y) => x.isAfter(y) ? x : y), b.lastAt!.toUtc().copyWith(millisecond: 0, microsecond: 0));
    });

    test('QA-189 a picture that was changed on one phone also changes on the other, and the last one wins', () async {
      const id = 'EIeI8Vf';
      fit.completeOnboarding();
      await fit.attachExerciseMedia(id, await rig.file([1, 1]));
      await fit.persistNow();
      final here = Directory(MediaStore.directory!), there = await Directory('${rig.dir.path}/there').create();
      for (final f in here.listSync().whereType<File>()) {
        f.copySync('${there.path}/${f.uri.pathSegments.last}');
      }
      var other = (state: localSyncState(), ledger: SyncLedger()..observe(localSyncState(), 1), dir: there.path);
      b.ledger.observe(localSyncState(), 1);
      var minute = 0;

      Future<void> onOther(Future<void> Function() work) async {
        final mine = localSyncState(), at = MediaStore.directory;
        MediaStore.directory = other.dir;
        fit.applyBackup(other.state, publish: false);
        await work();
        other.ledger.observe(localSyncState(), DateTime.now().millisecondsSinceEpoch);
        other = (state: localSyncState(), ledger: other.ledger, dir: other.dir);
        put('tablet', DateTime.now().add(Duration(minutes: ++minute)), await buildBackupZip(ledger: other.ledger.exportJson()));
        MediaStore.directory = at;
        fit.applyBackup(mine, publish: false);
      }

      List<int> shown() => File(MediaStore.pathFor(fit.mediaFor(id))!).readAsBytesSync();
      await onOther(() async => fit.attachExerciseMedia(id, await rig.file([2, 2])));
      expect(await b.pull(), 1);
      expect(shown(), [2, 2]);
      await rig.settle();
      expect(here.listSync(), hasLength(1), reason: 'the old one is gone');
      await fit.attachExerciseMedia(id, await rig.file([3, 3]));
      await fit.persistNow();
      b.ledger.observe(localSyncState(), DateTime.now().millisecondsSinceEpoch);
      await onOther(() async {});
      await b.pull();
      expect(shown(), [3, 3], reason: 'the newer one stays');
      await rig.settle();
      await onOther(() async => fit.clearExerciseMedia(id));
      expect(await b.pull(), 1);
      expect(fit.mediaFor(id), '');
    });

    test('QA-185c a restore that starts while the folder is being read waits for it', () async {
      fit.completeOnboarding();
      final start = await buildBackupZip();
      fit.sessions.add(workout(1));
      final kept = await buildBackupZip();
      fit.sessions.add(workout(2));
      final more = await buildBackupZip(), text = jsonEncode(localSyncState());
      expect(await restoreBackupZip(start), isTrue);
      final merging = mergeBackupZip(more, incomingNewer: true);
      expect(await restoreBackupZip(kept), isTrue);
      expect((await merging, fit.sessions.length), (true, 1));
      final again = mergeBackupZip(start, incomingNewer: true), restoring = restoreBackupJson(text);
      expect(await mergeBackupZip(more, incomingNewer: true), isNull, reason: 'tried again at the next look');
      expect(await restoreBackupJson(text), isFalse, reason: 'two restores at once stay excluded');
      expect((await restoring, fit.sessions.length), (true, 2));
      await again;
    });

    test('QA-185d a backup that was cut off goes with the next one and never counts as a copy to keep', () async {
      const cut = 'gymmane-auto-phonea-2020-01-01-000000.zip';
      put('phonea', DateTime.utc(2020), [1, 2]);
      expect(File('${rig.folder.path}/$cut').existsSync(), isTrue);
      final during = <Object?>[];
      rig.slow = (method, args) async {
        if (method == 'write') during.add([jsonDecode(rig.disk['flutter.gm_autoBackup'] as String)['open'], args['cut']]);
      };
      final note = {...jsonDecode(Store.instance.note('autoBackup')!) as Map<String, dynamic>, 'open': [cut]};
      await Store.instance.setNote('autoBackup', jsonEncode(note));
      b.init();
      expect(await b.run(force: true), isTrue);
      final name = rig.folder.listSync().single.uri.pathSegments.last;
      expect(during.first, [[cut, name], [cut]]);
      expect(jsonDecode(rig.disk['flutter.gm_autoBackup'] as String), isNot(contains('open')));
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
        await rig.settle();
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

  test('QA-186 copies that the camera, the file picker and a share leave behind are cleared', () async {
    const uuid = '0c1f9f0e-6b1f-4c5e-9f0b-2a6f3b7c8d9e';
    final names = ['share_plus/gymmane-backup.zip', 'file_picker/1735600000000/gymmane-backup.zip', '$uuid/IMG_1.jpg',
        '${uuid}123456.jpg', 'scaled_${uuid}123456.jpg', 'gymmane-backup-2026-12-01.zip', 'gm_tick2.wav', 'WebView/x'];
    final dirs = [for (final n in names) if (n.contains('/')) n.split('/').first];
    void fill(Duration age) {
      for (final n in names) {
        File('${rig.dir.path}/$n')
          ..createSync(recursive: true)
          ..writeAsBytesSync([1]);
        final top = '${rig.dir.path}/${n.split('/').first}';
        final at = DateTime.now().subtract(age).toString().split('.').first;
        expect(Process.runSync('touch', ['-d', at, top]).exitCode, 0);
      }
    }

    List<String> left() => [
          for (final n in names)
            if (File('${rig.dir.path}/$n').existsSync()) n,
        ];
    await rig.settle(50);
    fill(const Duration(hours: 20));
    expect(dirs, hasLength(4));
    await clearHanded(older: const Duration(days: 1));
    expect(left(), names, reason: 'a share may still be reading');
    fill(const Duration(hours: 30));
    await clearHanded(older: const Duration(days: 1));
    expect(left(), ['gm_tick2.wav', 'WebView/x']);
    fill(const Duration(minutes: 2));
    fit.resetAllData();
    await rig.settle(50);
    expect(left(), ['share_plus/gymmane-backup.zip', 'gm_tick2.wav', 'WebView/x'],
        reason: 'QA-217 the backup that was shared just before may still be read');
    fill(const Duration(minutes: 90));
    fit.resetAllData();
    await rig.settle(50);
    expect(left(), ['gm_tick2.wav', 'WebView/x'], reason: 'Delete everything takes them at once');
    fill(Duration.zero);
    fit.resetAllData();
    await rig.settle(50);
    expect(left(), ['share_plus/gymmane-backup.zip', 'gymmane-backup-2026-12-01.zip', 'gm_tick2.wav', 'WebView/x'],
        reason: 'the folder sync may be writing right now');
    expect(Directory('${rig.dir.path}/exercise_media').existsSync(), isTrue);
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

  for (final finish in [true, false]) {
    test('QA-186b a workout that is open again from the history is in every backup, and once after a restore ($finish)', () async {
      fit.completeOnboarding();
      fit.sessions.addAll([workout(3), workout(2), workout(1)]);
      final before = await buildBackupZip();
      void leave() => finish ? fit.finishSession() : fit.discardSession();
      fit.resumeLoggedSession(fit.sessions[1]);
      expect(fit.sessions, hasLength(2));
      final during = await buildBackupZip();
      expect(jsonDecode(fit.exportJson())['sessions'], hasLength(3));
      expect(await restoreBackupZip(before), isTrue);
      expect(await mergeBackupZip(before, incomingNewer: true), isFalse);
      leave();
      expect([for (final s in fit.sessions) s.dayKey], [day(3), day(2), day(1)]);
      fit.saveAndExit();

      fit.resumeLoggedSession(fit.sessions[1]);
      rig.refuseMain = true;
      expect(await restoreBackupZip(before), isFalse);
      rig.refuseMain = false;
      leave();
      expect(fit.sessions, hasLength(3), reason: 'also when the restore was taken back');
      fit.saveAndExit();
      fit.resetAllData();
      expect(await restoreBackupZip(during), isTrue);
      expect(fit.sessions, hasLength(3), reason: 'on another phone');
    });
  }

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
