// ignore_for_file: avoid_print, depend_on_referenced_packages

import 'dart:developer';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vm_service/vm_service_io.dart';

import 'robot.dart' as r;

final _pages = <(WeakReference<State>, String)>[];
final _helpers = Map<Object, String>.identity();

void _note(ObjectEvent e) {
  final o = e.object;
  if (e is ObjectDisposed) _helpers.remove(o);
  if (e is! ObjectCreated) return;
  if (o is State) _pages.add((WeakReference(o), '${o.runtimeType}'));
  if (o is Element || o is RenderObject || o is State) return;
  final by = StackTrace.current.toString().split('\n').where((l) => l.contains('package:gymmane/')).firstOrNull;
  if (by != null) _helpers[o] = '${o.runtimeType} ${by.replaceAll(RegExp(r'^#\d+\s+'), '')}';
}

Map<String, int> _counted(Iterable<String> all) {
  final m = <String, int>{};
  for (final x in all) {
    m[x] = (m[x] ?? 0) + 1;
  }
  return Map.fromEntries(m.entries.toList()..sort((a, b) => b.value - a.value));
}

void main() {
  setUpAll(() => FlutterMemoryAllocations.instance.addListener(_note));
  r.seed += 60;
  r.wide = 412;
  r.high = 892;
  r.robot();
  tearDownAll(() async {
    FlutterMemoryAllocations.instance.removeListener(_note);
    final uri = (await Service.getInfo()).serverUri;
    if (uri == null) {
      print('LEFT unknown: run it with --enable-vmservice');
      return;
    }
    final vm = await vmServiceConnectUri('${uri.toString().replaceFirst('http', 'ws')}ws');
    for (var i = 0; i < 2; i++) {
      await vm.getAllocationProfile(Service.getIsolateId(Isolate.current)!, gc: true);
    }
    final held = [
      for (final (w, name) in _pages)
        if (w.target case final s? when !s.mounted) name,
    ];
    print('LEFT ${held.length} of ${_pages.length} page parts: ${_counted(held)}');
    for (final e in _counted(_helpers.values).entries.where((e) => e.value > 2)) {
      print('LEFT ${e.value} ${e.key}');
    }
    await vm.dispose();
  });
}
