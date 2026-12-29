import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_colors.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/sleep_graph.dart';

final _from = DateTime(2026, 12, 9, 23);

SleepNight _night(List<(SleepStage, int)> stages) {
  final parts = <SleepPart>[];
  var at = _from;
  for (final (stage, minutes) in stages) {
    final end = at.add(Duration(minutes: minutes));
    parts.add((start: at, end: end, stage: stage));
    at = end;
  }
  return SleepNight(start: _from, end: at, parts: parts);
}

List<(SleepStage, int)> _any(int seed) {
  final r = math.Random(seed);
  final out = <(SleepStage, int)>[];
  var left = 440;
  while (left > 0) {
    final stage = kSleepOrder[r.nextInt(4)];
    if (out.isNotEmpty && out.last.$1 == stage) continue;
    final long = switch (stage) { SleepStage.awake => 1 + r.nextInt(6), SleepStage.light => 2 + r.nextInt(50), _ => 2 + r.nextInt(30) };
    out.add((stage, math.min(long, left)));
    left -= long;
  }
  return out;
}

Future<Set<int>> _colours(WidgetTester tester, SleepNight night, {bool full = false}) async {
  late GymColors gc;
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    home: Builder(builder: (context) {
      gc = context.gc;
      return Center(
        child: SizedBox(
          width: 360,
          height: full ? 420 : null,
          child: ColoredBox(color: gc.bgRaised, child: SleepGraph(night: night, back: gc.bgRaised, full: full)),
        ),
      );
    }),
  ));
  await tester.pump(const Duration(seconds: 1));
  final board = find.descendant(of: find.byType(SleepGraph), matching: find.byType(RepaintBoundary)).first;
  final (dots, wide, tall) = (await tester.runAsync(() async {
    final image = await tester.renderObject<RenderRepaintBoundary>(board).toImage(pixelRatio: 2);
    final data = await image.toByteData();
    final size = (image.width, image.height);
    image.dispose();
    return (data!.buffer.asUint32List(), size.$1, size.$2);
  }))!;
  final own = [for (final s in kSleepOrder) sleepStageColor(gc, s)];
  int part(int dot, int by) => (dot >> by) & 0xFF;
  bool near(int a, int b, int by) => [0, 8, 16].every((s) => (part(a, s) - part(b, s)).abs() <= by);
  int dotOf(Color c) => (c.r * 255).round() | (c.g * 255).round() << 8 | (c.b * 255).round() << 16;
  final seen = <int>{};
  for (var y = 82; y < tall - 54; y++) {
    for (var x = 1; x < wide - 1; x++) {
      final dot = dots[y * wide + x];
      if (part(dot, 24) < 250) continue;
      if (![dots[y * wide + x - 1], dots[y * wide + x + 1], dots[(y - 1) * wide + x], dots[(y + 1) * wide + x]]
          .every((d) => part(d, 24) > 250 && near(d, dot, 6))) {
        continue;
      }
      final stage = own.indexWhere((c) => near(dotOf(c), dot, 6));
      seen.add(stage);
    }
  }
  return seen;
}

void main() {
  setUp(() {
    fit.nightStages.clear();
  });

  testWidgets('a short time awake is orange down to light sleep, with no REM colour on its way', (tester) async {
    final night = _night([(SleepStage.light, 90), (SleepStage.awake, 3), (SleepStage.light, 120), (SleepStage.awake, 20), (SleepStage.light, 60)]);
    for (final full in [false, true]) {
      expect(await _colours(tester, night, full: full), {kSleepOrder.indexOf(SleepStage.light), kSleepOrder.indexOf(SleepStage.awake)});
    }
  });

  testWidgets('no two sleep colours ever mix', (tester) async {
    for (var seed = 0; seed < 24; seed++) {
      final stages = _any(seed);
      final seen = await _colours(tester, _night(stages), full: seed.isOdd);
      expect(seen, {for (final (s, _) in stages) kSleepOrder.indexOf(s)}, reason: 'night $seed: $stages');
    }
  });
}
