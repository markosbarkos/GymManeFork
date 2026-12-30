import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/glass.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart';

void main() {
  testWidgets('QA-042 pages, sheets and windows clean up after themselves', (tester) async {
    await tester.runAsync(loadFonts);
    loadFoods();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fillEverything();
    final left = Map<Object, String>.identity();
    void note(ObjectEvent e) {
      final o = e.object;
      if (o is! TextPainter && o is! CurvedAnimation && o is! ui.Picture) return;
      if (e is ObjectDisposed) left.remove(o);
      if (e is! ObjectCreated) return;
      final by = StackTrace.current.toString().split('\n').where((l) => l.contains('package:')).skip(1).take(9);
      final ours = by.where((l) => l.contains('package:gymmane/')).firstOrNull;
      if (ours != null) left[o] = '${o.runtimeType} $ours';
    }

    FlutterMemoryAllocations.instance.addListener(note);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(note));
    await tester.pumpWidget(const GymManeApp());
    for (final page in ['progress', 'history', 'health', 'nutrition', 'routines', 'settings', 'home']) {
      fit.resetRoute(page);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 120));
      }
    }
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    for (final show in [showAppSheet<void>, showAppDialog<void>]) {
      show(
        context: nav.context,
        builder: (_) => const SizedBox(
            width: 300, height: 200, child: NameFit('A long name of a move', sizes: [(30, 1), (22, 2)])),
      ).ignore();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      nav.pop();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    expect(left.values.toSet(), isEmpty);
  });
}
