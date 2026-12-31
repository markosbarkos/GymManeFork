import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/alarm_store.dart';
import 'package:gymmane/services/host.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';

class StorageRig {
  final disk = <String, Object>{};
  final health = <String, Object? Function(Map<dynamic, dynamic> args)>{};
  final workouts = <String, Map<dynamic, dynamic>>{};
  final foods = <String, Map<dynamic, dynamic>>{};
  final granted = <String>{};
  Future<void> Function(String method, Map<dynamic, dynamic> args)? slow;
  bool refuseMain = false;
  bool refuseHealth = false;
  int saves = 0;
  String? keys;
  late Directory dir;
  late Directory folder;

  static const _main = 'flutter.gymmane_v1';

  TestDefaultBinaryMessenger get _messenger => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void _on(String name, Future<Object?> Function(MethodCall call)? handler) =>
      _messenger.setMockMethodCallHandler(MethodChannel(name), handler);

  Future<void> open() async {
    asAndroid = true;
    refuseMain = refuseHealth = false;
    slow = null;
    keys = null;
    for (final m in [workouts, foods, health]) {
      m.clear();
    }
    granted.clear();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    dir = await Directory.systemTemp.createTemp('storage_rig');
    folder = await Directory('${dir.path}/folder').create();
    _on('plugins.flutter.io/path_provider', (call) async => dir.path);
    _on('plugins.flutter.io/shared_preferences', (call) async {
      if (call.method.startsWith('getAll')) return disk;
      final args = call.arguments as Map;
      if (args['key'] == _main) {
        if (refuseMain) return false;
        saves++;
      }
      disk[args['key'] as String] = args['value'] as Object;
      return true;
    });
    _on('gymmane/health', _health);
    _on('gymmane/xiaomi', (call) async {
      switch (call.method) {
        case 'load':
          return keys ?? '';
        case 'save':
          keys = (call.arguments as Map)['keys'] as String;
          return true;
        case 'forget':
          keys = null;
          return true;
      }
      return null;
    });
    _on('gymmane/backup', _backup);
    await Store.instance.init();
    await AlarmStore.init();
    MediaStore.directory = (await Directory('${dir.path}/exercise_media').create()).path;
    fit.readOnly = false;
    fit.resetAllData();
    await fit.persistNow();
  }

  Future<void> close() async {
    refuseMain = false;
    slow = null;
    fit.resetAllData();
    await fit.persistNow();
    await settle();
    asAndroid = null;
    MediaStore.directory = null;
    for (final name in [
      'plugins.flutter.io/path_provider',
      'gymmane/health',
      'gymmane/xiaomi',
      'gymmane/backup',
    ]) {
      _on(name, null);
    }
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }

  Future<void> settle([int ms = 20]) => Future<void>.delayed(Duration(milliseconds: ms));

  Map<String, dynamic> get saved => jsonDecode(disk[_main] as String) as Map<String, dynamic>;

  void restart() => fit.loadFromStore(saved);

  Future<String> file(List<int> bytes, [String name = 'source.png']) async =>
      (await File('${dir.path}/$name').writeAsBytes(bytes)).path;

  Future<Object?> _health(MethodCall call) async {
    final args = call.arguments is Map ? call.arguments as Map : const <dynamic, dynamic>{};
    await slow?.call(call.method, args);
    switch (call.method) {
      case 'status':
        return granted.contains('steps') ? 'granted' : 'denied';
      case 'metricsGranted':
        return [...granted];
      case 'requestMetrics':
        granted.addAll((args['metrics'] as List).cast<String>());
        return true;
      case 'writeWorkout':
        if (refuseHealth) return false;
        workouts[args['id'] as String] = args;
        return true;
      case 'deleteWorkout':
        if (refuseHealth) return false;
        workouts.remove(args['id']);
        return true;
      case 'writeFoods':
        if (refuseHealth) return false;
        for (final f in args['foods'] as List) {
          foods[(f as Map)['id'] as String] = f;
        }
        return true;
      case 'deleteFoods':
        if (refuseHealth) return false;
        (args['ids'] as List).forEach(foods.remove);
        return true;
      case 'readMetric':
        return health[args['metric']]?.call(args) ?? const <Object>[];
      case 'readSteps':
        return health['steps']?.call(args) ?? [for (final _ in args['ranges'] as List) 0];
      case 'sources':
        return const <String, Object?>{};
    }
    return null;
  }

  Future<Object?> _backup(MethodCall call) async {
    final args = call.arguments is Map ? call.arguments as Map : const <dynamic, dynamic>{};
    await slow?.call(call.method, args);
    List<String> names(String prefix) => [
          for (final f in folder.listSync())
            if (f.uri.pathSegments.last.startsWith(prefix)) f.uri.pathSegments.last,
        ]..sort();
    switch (call.method) {
      case 'check':
        return true;
      case 'pick':
        return {'uri': 'content://folder', 'name': 'folder'};
      case 'write':
        File(args['path'] as String).copySync('${folder.path}/${args['name']}');
        final all = names(args['prefix'] as String).reversed.toList();
        for (final old in all.skip(args['keep'] as int)) {
          File('${folder.path}/$old').deleteSync();
        }
        return true;
      case 'list':
        return names(args['prefix'] as String);
      case 'read':
        File('${folder.path}/${args['name']}').copySync(args['path'] as String);
        return true;
    }
    return null;
  }
}
