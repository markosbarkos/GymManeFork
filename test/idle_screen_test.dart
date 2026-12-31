import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('QA-149b the screen only runs at its fastest while a drawing moves', (tester) async {
    await tester.runAsync(Figures.load);
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    var smooth = false;
    const channel = MethodChannel('gymmane/screen');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'smooth') smooth = (call.arguments as Map)['on'] as bool;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    Future<void> wait() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    bool moving() => SchedulerBinding.instance.transientCallbackCount > 0;

    await tester.pumpWidget(const GymManeApp());
    await wait();
    fit.openExercise(kExercises.firstWhere((e) => e.art.isEmpty).id);
    await wait();
    expect((moving(), smooth), (false, false), reason: 'a sport only has an icon');
    fit.resetRoute('home');
    fit.openExercise('EIeI8Vf');
    await wait();
    expect((moving(), smooth), (true, true));
    fit.resetRoute('home');
    fit.guided = true;
    fit.startWithExercise('EIeI8Vf');
    await wait();
    expect((moving(), smooth), (true, true));
    fit.toggleSessionPause();
    await wait();
    expect((moving(), smooth), (false, false), reason: 'the workout is paused');
    fit.toggleSessionPause();
    await wait();
    expect((moving(), smooth), (true, true));
    fit.discardSession();
    fit.pushRoute('about');
    await wait();
    expect((moving(), smooth), (false, false));
    fit.resetAllData();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
