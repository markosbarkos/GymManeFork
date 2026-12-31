import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('QA-149e during a timed set only the ring and the drawing are painted again', (tester) async {
    await tester.runAsync(Figures.load);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    fit.guided = true;
    fit.setBySets(false);
    var now = DateTime(2026, 6, 15, 18);
    guideNow = () => now;
    addTearDown(() => guideNow = DateTime.now);
    Future<void> pass(int ms) {
      now = now.add(Duration(milliseconds: ms));
      return tester.pump(Duration(milliseconds: ms));
    }

    await tester.pumpWidget(const GymManeApp());
    fit.startWithExercise(fit.allExercises.firstWhere((e) => e.art.isNotEmpty && !fit.goesBySets(e.id)).id);
    await pass(1000);
    fit
      ..guideSkip()
      ..guideSkip();
    expect((fit.guide?.phase, fit.guide?.counted), (Phase.work, false));
    for (var i = 0; i < 26; i++) {
      await pass(100);
    }
    var words = 0, frames = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (r) {
      if (r is RenderParagraph) words++;
      if (r is RenderCustomPaint) frames++;
    };
    for (var i = 0; i < 22; i++) {
      await pass(16);
    }
    debugOnProfilePaint = null;
    debugProfilePaintsEnabled = false;
    expect(frames, greaterThan(10));
    expect(words, lessThan(40), reason: 'not every text of the page in every frame');
    fit.discardSession();
    fit.resetAllData();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
