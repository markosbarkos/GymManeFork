import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/file_thumb.dart';
import 'package:gymmane/widgets/ui_kit.dart' show titleCase;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
  });

  testWidgets('fotos: con muchas fotos solo se construyen las que se ven', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    for (var i = 0; i < 120; i++) {
      fit.moments.add(Moment(now.subtract(Duration(days: i)), 'missing-$i.jpg'));
    }
    fit.goMoments();
    await tester.pumpWidget(const GymManeApp());
    await tester.pumpAndSettle();

    final built = find.byType(FileThumb).evaluate().length;
    expect(built, greaterThan(0));
    expect(built, lessThan(60));
    fit.moments.clear();
    fit.persistNow();
  });

  testWidgets('QA-134 a photo that cannot be saved says so, on Photos, the profile and the timeline', (tester) async {
    tester.view.physicalSize = const Size(384, 832);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final folder = Directory.systemTemp.createTempSync('photos');
    addTearDown(() => folder.deleteSync(recursive: true));
    File('${folder.path}/good.jpg').writeAsBytesSync(const [1, 2, 3]);
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    var path = '${folder.path}/gone.jpg';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => path);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    MediaStore.directory = folder.path;

    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(const GymManeApp());
    for (final (route, open) in [
      ('moments', find.bySemanticsLabel(t.snapNow)),
      ('settings', find.text(t.addPhoto)),
      ('timeline', find.text(titleCase(t.addTodayPhotos))),
    ]) {
      for (final good in [false, true]) {
        path = '${folder.path}/${good ? 'good' : 'gone'}.jpg';
        fit.moments.clear();
        fit.resetRoute('home');
        fit.pushRoute(route);
        await settle();
        final before = fit.moments.length + fit.shotCount;
        if (route == 'settings') {
          await tester.scrollUntilVisible(open, 200, scrollable: find.byType(Scrollable).first);
          await tester.ensureVisible(open);
          await tester.pump();
        }
        await tester.tap(open.first);
        await settle();
        if (route == 'timeline') {
          await tester.tap(find.text(t.posePhoto(t.poseName('front').toLowerCase())));
          await settle();
        }
        await tester.tap(find.text(t.takePhoto));
        await settle();
        expect(find.text(t.saveTrouble), good ? findsNothing : findsOneWidget, reason: '$route $good');
        expect(fit.moments.length + fit.shotCount - before, good ? 1 : 0, reason: '$route $good');
        await tester.pump(const Duration(seconds: 8));
        await settle();
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    fit.moments.clear();
    fit.shots.clear();
    MediaStore.directory = null;
    await fit.persistNow();
  });
}
