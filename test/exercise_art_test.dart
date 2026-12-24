import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/exercise_art.dart';
import 'package:gymmane/widgets/figure_view.dart';

final _board = GlobalKey();

Future<void> show(
  WidgetTester tester,
  String slug, {
  bool live = false,
  int? loops,
  Size size = const Size(300, 220),
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.dark,
    home: Center(
      child: RepaintBoundary(
        key: _board,
        child: SizedBox.fromSize(
          size: size,
          child: ExerciseArt(slug: slug, height: size.height, live: live, loops: loops, bordered: false),
        ),
      ),
    ),
  ),
);

Future<({Rect ink, int dots, int hash})> look(WidgetTester tester) async {
  final seen = await tester.runAsync(() async {
    final image = await (_board.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
    final data = (await image.toByteData())!.buffer.asUint8List();
    var left = 1e9, top = 1e9, right = -1e9, bottom = -1e9, dots = 0, hash = 0;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final light = data[(y * image.width + x) * 4];
        hash = (hash * 31 + light) & 0xFFFFFFF;
        if (light < 150) continue;
        dots++;
        if (x < left) left = x.toDouble();
        if (x > right) right = x.toDouble();
        if (y < top) top = y.toDouble();
        if (y > bottom) bottom = y.toDouble();
      }
    }
    image.dispose();
    return (ink: Rect.fromLTRB(left, top, right, bottom), dots: dots, hash: hash);
  });
  return seen!;
}

Future<void> open(WidgetTester tester, [Size size = const Size(300, 220)]) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.runAsync(Figures.load);
}

void main() {
  setUp(() => fit.resetAllData());

  testWidgets('every small picture is drawn in the middle and fills its tile', (tester) async {
    const tile = Size.square(104);
    await open(tester, tile);
    for (final slug in {for (final e in kExercises) e.art}.where((a) => a.isNotEmpty)) {
      await show(tester, slug, size: tile);
      final seen = await look(tester);
      expect(seen.dots, greaterThan(150), reason: slug);
      expect(
        (seen.ink.center.dx - tile.width / 2).abs(),
        lessThan(3.5),
        reason: '$slug is off the middle: ${seen.ink}',
      );
      expect(
        (seen.ink.center.dy - tile.height / 2).abs(),
        lessThan(3.5),
        reason: '$slug is off the middle: ${seen.ink}',
      );
      expect(seen.ink.left, greaterThan(2), reason: slug);
      expect(seen.ink.top, greaterThan(2), reason: slug);
      expect(seen.ink.longestSide, greaterThan(tile.width * 0.44), reason: '$slug is too small: ${seen.ink}');
    }
  });

  testWidgets('a live drawing moves, changes with the exercise and goes away cleanly', (tester) async {
    await open(tester);
    await show(tester, 'push-up', live: true);
    await tester.pump(const Duration(milliseconds: 16));
    final first = await look(tester);
    await tester.pump(const Duration(milliseconds: 700));
    final second = await look(tester);
    expect(second.hash, isNot(first.hash));
    await show(tester, 'tuck-jump', live: true);
    await tester.pump(const Duration(milliseconds: 500));
    expect((await look(tester)).hash, isNot(second.hash));
    await show(tester, 'tuck-jump');
    await tester.pump(const Duration(milliseconds: 100));
    final still = await look(tester);
    await tester.pump(const Duration(milliseconds: 500));
    expect((await look(tester)).hash, still.hash);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('a drawing with a set number of turns stops after them', (tester) async {
    await open(tester);
    await show(tester, 'jumping-jack', live: true, loops: 1);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.transientCallbackCount, 1);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an exercise without a drawing shows its icon', (tester) async {
    await open(tester);
    await show(tester, '');
    expect(find.byType(Icon), findsOneWidget);
    await show(tester, 'not-a-drawing', live: true);
    expect(find.byType(Icon), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
