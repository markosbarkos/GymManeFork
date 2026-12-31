import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/screens/nutrition_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/glass.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts, loadFoods;

const _screen = 800.0;
const _keyboard = 300.0;
const _gap = 8.0;
const _body = Key('body');

Future<BuildContext> _host(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  late BuildContext ctx;
  await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
    ctx = c;
    return const SizedBox();
  })));
  return ctx;
}

Future<void> _openKeyboard(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: _keyboard * 3);
  await tester.pumpAndSettle();
}

Future<void> _closeKeyboard(WidgetTester tester) async {
  tester.view.viewInsets = FakeViewPadding.zero;
  await tester.pumpAndSettle();
}

double _bottom(WidgetTester tester) => tester.getBottomLeft(find.byKey(_body)).dy;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a sheet reads no keyboard inset, in its builder or below it', (tester) async {
    final ctx = await _host(tester);
    double? inBuilder;
    double? below;
    showAppSheet<void>(
      context: ctx,
      isScrollControlled: true,
      builder: (sheet) {
        inBuilder = MediaQuery.viewInsetsOf(sheet).bottom;
        return Builder(builder: (c) {
          below = MediaQuery.viewInsetsOf(c).bottom;
          return const SizedBox(key: _body, height: 100);
        });
      },
    );
    await tester.pumpAndSettle();
    await _openKeyboard(tester);
    expect(inBuilder, 0);
    expect(below, 0);
  });

  testWidgets('a sheet that pads itself in its builder sits right above the keyboard', (tester) async {
    final ctx = await _host(tester);
    showAppSheet<void>(
      context: ctx,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: const SizedBox(key: _body, height: 100),
      ),
    );
    await tester.pumpAndSettle();
    expect(_bottom(tester), _screen - _gap);
    await _openKeyboard(tester);
    expect(_bottom(tester), _screen - _keyboard - _gap);
    await _closeKeyboard(tester);
    expect(_bottom(tester), _screen - _gap);
  });

  testWidgets('a sheet that pads itself in its own widget sits right above the keyboard', (tester) async {
    final ctx = await _host(tester);
    showAppSheet<void>(
      context: ctx,
      isScrollControlled: true,
      builder: (_) => Builder(
        builder: (c) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
          child: const SizedBox(key: _body, height: 100),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openKeyboard(tester);
    expect(_bottom(tester), _screen - _keyboard - _gap);
  });

  testWidgets('a sheet without its own padding is lifted above the keyboard', (tester) async {
    final ctx = await _host(tester);
    showAppSheet<void>(
      context: ctx,
      builder: (_) => const SizedBox(key: _body, height: 100),
    );
    await tester.pumpAndSettle();
    await _openKeyboard(tester);
    expect(_bottom(tester), _screen - _keyboard - _gap);
  });

  testWidgets('a sheet that is not scroll-controlled keeps its height when the keyboard opens', (tester) async {
    final ctx = await _host(tester);
    showAppSheet<void>(
      context: ctx,
      builder: (_) => const SingleChildScrollView(
        key: _body,
        child: SizedBox(height: 2000),
      ),
    );
    await tester.pumpAndSettle();
    final height = tester.getSize(find.byKey(_body)).height;
    expect(height, _screen * 9 / 16);
    await _openKeyboard(tester);
    expect(tester.getSize(find.byKey(_body)).height, height);
    expect(_bottom(tester), _screen - _keyboard - _gap);
  });

  testWidgets('a tall sheet never climbs under the status bar, with or without keyboard', (tester) async {
    final ctx = await _host(tester);
    tester.view.padding = const FakeViewPadding(top: 40 * 3);
    for (final scroll in [true, false]) {
      showAppSheet<void>(
        context: ctx,
        isScrollControlled: scroll,
        builder: (_) => const SingleChildScrollView(child: SizedBox(key: _body, height: 2000)),
      );
      await tester.pumpAndSettle();
      final scrollable = find.byType(SingleChildScrollView);
      expect(tester.getTopLeft(scrollable).dy, greaterThanOrEqualTo(48));
      await _openKeyboard(tester);
      expect(tester.getTopLeft(scrollable).dy, greaterThanOrEqualTo(48));
      expect(tester.getBottomLeft(scrollable).dy, _screen - _keyboard - _gap);
      await _closeKeyboard(tester);
      Navigator.of(ctx).pop();
      await tester.pumpAndSettle();
    }
  });

  group('QA-121 the main button of a sheet never turns grey', () {
    final page = GlobalKey();

    Future<int Function(Offset)> colours(WidgetTester tester) async {
      final box = page.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      late ByteData bytes;
      late int width;
      await tester.runAsync(() async {
        final image = await box.toImage();
        width = image.width;
        bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        image.dispose();
      });
      return (at) => bytes.getUint32((at.dy.floor() * width + at.dx.floor()) * 4) >>> 8;
    }

    testWidgets('wherever the page stands', (tester) async {
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      const main = Color(0xFFFFFFFF);
      await tester.pumpWidget(RepaintBoundary(
        key: page,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Material(
            color: Colors.black,
            child: SheetScroll(
              controller: scroll,
              child: Column(children: [
                const SizedBox(height: 700),
                PrimaryButton(label: '', bg: main, onTap: () {}),
                const SizedBox(height: 20),
                PlaceTheme(Place.food, child: BigChoice('', main: true, onTap: () {})),
                const SizedBox(height: 20),
                Container(height: 900, color: main),
              ]),
            ),
          ),
        ),
      ));
      await tester.pump();
      final view = tester.getRect(find.byType(SheetScroll));
      var dimmed = 0;
      for (var y = 0.0; y <= scroll.position.maxScrollExtent; y += 3) {
        scroll.jumpTo(y);
        await tester.pump();
        await tester.pump();
        final colour = await colours(tester);
        for (final button in [find.byType(PrimaryButton), find.byType(BigChoice)]) {
          final r = tester.getRect(button);
          if (r.bottom > view.bottom || r.top < view.top) continue;
          expect(colour(r.bottomCenter - const Offset(0, 1.5)), greaterThan(0xEEEEEE), reason: 'moved by $y');
          expect(colour(r.topCenter + const Offset(0, 1.5)), greaterThan(0xEEEEEE), reason: 'moved by $y');
        }
        if (colour(Offset(view.center.dx, view.bottom - 2)) < 0x404040) dimmed++;
      }
      expect(dimmed, greaterThan(20), reason: 'the fade is still there while there is more below');
      final end = await colours(tester);
      expect(end(Offset(view.center.dx, view.bottom - 2)), greaterThan(0xEEEEEE), reason: 'nothing fades at the end');
    });

    for (final size in const [Size(384, 832), Size(412, 892), Size(360, 780)]) {
      testWidgets('Copy request on Meals with AI at $size', (tester) async {
        await tester.runAsync(loadFonts);
        loadFoods();
        SharedPreferences.setMockInitialValues({});
        await Store.instance.init();
        fit.resetAllData();
        fit.setThemePref('dark');
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 33);
        addTearDown(tester.view.reset);
        late BuildContext ctx;
        await tester.pumpWidget(RepaintBoundary(
          key: page,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(body: Builder(builder: (c) {
              ctx = c;
              return const SizedBox();
            })),
          ),
        ));
        showMealAiSheet(ctx, Meal.breakfast).ignore();
        await tester.pump();
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final button = find.widgetWithText(PrimaryButton, t.mealAiCopy);
        final r = tester.getRect(button), view = tester.getRect(find.byType(SheetScroll));
        if (r.bottom <= view.bottom) {
          final colour = await colours(tester);
          for (var y = r.top + 2; y < r.bottom - 1; y += 2) {
            expect(colour(Offset(r.left + r.width / 5, y)), greaterThan(0xEEEEEE), reason: 'at $y of $r');
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 3));
      });
    }
  });
}
