import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/alarm_store.dart';
import 'package:gymmane/services/backup_zip.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/state/fit_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/shared_preferences');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final disk = <String, Object>{};
  late Directory dir;
  ProgressReminder.instance.enabled = false;
  var fail = false;
  var throws = false;

  setUp(() async {
    fail = throws = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method.startsWith('getAll')) return disk;
      final args = call.arguments as Map;
      if (args['key'] == 'flutter.gymmane_v1' && fail) {
        if (throws) throw PlatformException(code: 'storage_full');
        return false;
      }
      disk[args['key'] as String] = args['value'] as Object;
      return true;
    });
    await Store.instance.init();
    dir = await Directory.systemTemp.createTemp('restore');
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    await AlarmStore.init();
    MediaStore.directory = (await Directory('${dir.path}/photos').create()).path;
    fit.resetAllData();
  });

  tearDown(() async {
    fail = false;
    await fit.persistNow();
    MediaStore.directory = null;
    await dir.delete(recursive: true);
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
  });

  test('QA-050 JSON imports fail closed on write failure and exclude overlapping imports', () async {
    fit.updateProfile(name: 'Before');
    await fit.persistNow();
    const raw = '{"profile":{"name":"New"},"sessions":[]}';
    fail = true;
    expect(await restoreBackupJson(raw), isFalse);
    expect(fit.profile.name, 'Before');
    expect(Store.instance.load()['profile']['name'], 'Before');
    fail = false;
    final first = restoreBackupJson(raw);
    expect(await restoreBackupJson(raw), isFalse);
    expect(await first, isTrue);
    expect(Store.instance.load()['profile']['name'], 'New');
  });

  test('QA-050 a failed merge stays eligible for retry', () async {
    fit.updateProfile(name: 'Incoming');
    final zip = await buildBackupZip();
    fit.updateProfile(name: 'Before');
    await fit.persistNow();
    fail = true;
    expect(await mergeBackupZip(zip, incomingNewer: true), isNull);
    expect(fit.profile.name, 'Before');
    fail = false;
    expect(await mergeBackupZip(zip, incomingNewer: true), isTrue);
    expect(Store.instance.load()['profile']['name'], 'Incoming');
  });

  test('QA-058 a failed restore removes only the incoming alarm', () async {
    final source = File('${dir.path}/tone.wav')..writeAsBytesSync([1, 2]);
    fit.setAlarmSound((await AlarmStore.importSound(source.path))!, 'Incoming');
    final zip = await buildBackupZip();
    source.writeAsBytesSync([3, 4]);
    final original = (await AlarmStore.importSound(source.path))!;
    fit.setAlarmSound(original, 'Before');
    await fit.persistNow();
    fail = true;
    expect(await restoreBackupZip(zip), isFalse);
    expect(fit.alarmSound, original);
    expect(fit.alarmSoundName, 'Before');
    expect(File(fit.alarmSoundPath!).readAsBytesSync(), [3, 4]);
    expect(Directory('${dir.path}/alarm').listSync(), hasLength(1));
  });

  void restart() => fit.loadFromStore(jsonDecode(disk['flutter.gymmane_v1'] as String) as Map<String, dynamic>);

  Future<String> source(int byte) async => (await File('${dir.path}/source.png').writeAsBytes([byte])).path;

  for (final refused in [false, true]) {
    test('QA-100 a photo leaves the disk only when the change is saved (refused $refused)', () async {
      final day = DateTime(2026, 5, 5);
      await fit.attachExerciseMedia('bench', await source(1));
      await fit.addMoment(await source(2));
      await fit.attachShot(day, 'front', await source(3));
      fit.setAlarmSound((await AlarmStore.importSound(await source(4)))!, 'Old');
      final photo = (await MediaStore.importFor('food', await source(5)))!;
      final food = fit.saveFood(name: 'Oats', photo: photo);
      await fit.persistNow();
      final before = MediaStore.names();
      expect(before, hasLength(4));

      fail = refused;
      Future<void> change() async {
        await fit.attachExerciseMedia('bench', await source(11));
        fit.deleteMoments([fit.moments.single.file]);
        await fit.attachShot(day, 'front', await source(13));
        fit.setAlarmSound((await AlarmStore.importSound(await source(14)))!, 'New');
        fit.deleteFood(food.id);
        if (fail) expect(await fit.persistNow(), isFalse);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }

      await change();
      restart();
      expect(MediaStore.names(), containsAll(before));
      expect(await MediaStore.readBytes(fit.mediaFor('bench')), [1]);
      expect(await MediaStore.readBytes(fit.moments.single.file), [2]);
      expect(await MediaStore.readBytes(fit.shots.single.shot('front')!), [3]);
      expect(fit.alarmSoundName, 'Old');
      expect(await MediaStore.readBytes(fit.foods.single.photo), [5]);

      fail = false;
      await change();
      expect(await fit.persistNow(), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      restart();
      expect(await MediaStore.readBytes(fit.mediaFor('bench')), [11]);
      expect(fit.moments, isEmpty);
      expect(await MediaStore.readBytes(fit.shots.single.shot('front')!), [13]);
      expect(fit.alarmSoundName, 'New');
      expect(MediaStore.names().intersection(before), isEmpty);
      expect(Directory('${dir.path}/alarm').listSync(), hasLength(1));
    });
  }

  test('QA-100 Delete everything keeps the files until it is saved', () async {
    await fit.addMoment(await source(1));
    fit.setAlarmSound((await AlarmStore.importSound(await source(2)))!, 'Mine');
    await fit.setBgPhoto(await source(3));
    await fit.persistNow();
    fail = true;
    fit.resetAllData();
    expect(await fit.persistNow(), isFalse);
    restart();
    expect(await MediaStore.readBytes(fit.moments.single.file), [1]);
    expect(await MediaStore.readBytes(fit.bgPhoto!), [3]);
    expect(fit.alarmSoundName, 'Mine');
    fail = false;
    fit.resetAllData();
    expect(await fit.persistNow(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(MediaStore.names(), isEmpty);
    expect(Directory('${dir.path}/alarm').listSync(), isEmpty);
    expect((fit.alarmSound, fit.alarmSoundName, fit.bgPattern), (null, null, 'dots'));
  });

  test('QA-101 a backup made while photos come and go holds exactly the moment it began', () async {
    for (var i = 0; i < 6; i++) {
      await fit.addMoment(await source(i));
      await fit.attachExerciseMedia('e$i', await source(i));
    }
    final making = buildBackupZip();
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(Duration.zero);
      await fit.attachExerciseMedia('later$i', await source(40));
      fit.deleteMoments([fit.moments.first.file]);
      fit.toggleFavorite('later$i');
    }
    final zip = await making;
    for (var i = 0; i < 100 && MediaStore.names().length > 12; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(MediaStore.names(), hasLength(12), reason: 'the photos taken out are gone once the copy is ready');
    fit.resetAllData();
    expect(await restoreBackupZip(zip), isTrue);
    expect([for (final m in fit.moments) (await MediaStore.readBytes(m.file))!.single], [0, 1, 2, 3, 4, 5]);
    expect(fit.exerciseMedia.keys, {for (var i = 0; i < 6; i++) 'e$i'});
    expect(fit.favorites, isEmpty);
  });

  test('QA-101 two progress photos of the same day and side both stay in the backup', () async {
    await fit.attachShot(DateTime(2026, 5, 5), 'front', await source(1));
    await fit.attachShot(DateTime(2026, 5, 6), 'front', await source(2));
    final data = localSyncState();
    (data['shots'][1] as Map)['d'] = data['shots'][0]['d'];
    expect(fit.tryApplyBackup(data), isTrue);
    expect(await restoreBackupZip(await buildBackupZip()), isTrue);
    expect({for (final s in fit.shots) (await MediaStore.readBytes(s.shot('front')!))!.single}, {1, 2});
  });

  for (final error in [false, true]) {
    test('QA-050 a rejected preference write keeps the old photos and data (throws $error)', () async {
      fit.updateProfile(name: 'Incoming');
      final incoming = await MediaStore.saveBytes('new', 'png', Uint8List.fromList([1, 2]));
      fit.exerciseMedia['bench'] = incoming!;
      final zip = await buildBackupZip();
      await MediaStore.delete(incoming);
      final old = await MediaStore.saveBytes('old', 'png', Uint8List.fromList([3, 4]));
      fit.exerciseMedia['bench'] = old!;
      fit.updateProfile(name: 'Before');
      await fit.persistNow();
      final before = disk['flutter.gymmane_v1'] as String;
      expect(jsonDecode(before)['profile']['name'], 'Before');
      fail = true;
      throws = error;
      expect(await restoreBackupZip(zip), isFalse);
      expect(fit.profile.name, 'Before');
      expect(fit.exerciseMedia['bench'], old);
      expect(MediaStore.names(), {old});
      expect(await MediaStore.readBytes(old), [3, 4]);
      expect(disk['flutter.gymmane_v1'], before);
      expect(Store.instance.load()['profile']['name'], 'Before');
      expect(Store.instance.troubled.value, isTrue);
      fail = false;
      expect(await restoreBackupZip(zip), isTrue);
      expect(fit.profile.name, 'Incoming');
      expect(await MediaStore.readBytes(fit.exerciseMedia['bench']!), [1, 2]);
      expect(MediaStore.names(), isNot(contains(old)));
      expect(Store.instance.troubled.value, isFalse);
    });
  }
}
