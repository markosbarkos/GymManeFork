import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/alarm_store.dart';
import 'package:gymmane/services/backup_zip.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/state/fit_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/shared_preferences');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final disk = <String, Object>{};
  late Directory dir;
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
