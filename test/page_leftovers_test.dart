import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/screens/nutrition_screen.dart';
import 'package:gymmane/screens/pressure_screen.dart';
import 'package:gymmane/screens/progress_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart';

void main() {
  testWidgets('QA-149c the shaker and the big graphs give back their pictures and helpers', (tester) async {
    loadFoods();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fillEverything(workouts: 10);
    final left = Map<Object, String>.identity();
    void note(ObjectEvent e) {
      final o = e.object;
      if (o is! ImageInfo && o is! CurvedAnimation) return;
      if (e is ObjectDisposed) left.remove(o);
      if (e is! ObjectCreated) return;
      final by = StackTrace.current.toString().split('\n').where((l) => l.contains('package:gymmane/')).firstOrNull;
      if (by != null) left[o] = '${o.runtimeType} $by';
    }

    await tester.pumpWidget(const GymManeApp());
    Future<void> wait() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait();
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    showShakeBuilder(nav.context);
    await wait();
    nav.pop();
    await wait();
    FlutterMemoryAllocations.instance.addListener(note);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(note));
    for (final open in [showShakeBuilder, openPressureScreen, openBodyweightTrend]) {
      open(nav.context);
      await wait();
      if (open == showShakeBuilder) expect(left.values.where((v) => v.startsWith('ImageInfo')), isNotEmpty);
      nav.pop();
      await wait();
    }
    fit.resetAllData();
    expect(left.values.toSet(), isEmpty);
  });
}
