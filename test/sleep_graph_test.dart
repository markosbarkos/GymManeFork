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

typedef _Seen = ({int strange, int fading, Set<int> stages});

Future<_Seen> _colours(WidgetTester tester, SleepNight night, {bool full = false}) async {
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
  List<double> rgb(Color c) => [c.r * 255, c.g * 255, c.b * 255];
  final own = [for (final s in kSleepOrder) rgb(sleepStageColor(gc, s))];
  final met = <(int, int)>{
    for (var i = 1; i < night.parts.length; i++)
      (kSleepOrder.indexOf(night.parts[i - 1].stage), kSleepOrder.indexOf(night.parts[i].stage)),
  };
  int part(int dot, int by) => (dot >> by) & 0xFF;
  List<double> colour(int dot) => [for (final by in [0, 8, 16]) part(dot, by).toDouble()];
  double far(List<double> a, List<double> b) => [for (var i = 0; i < 3; i++) (a[i] - b[i]).abs()].reduce(math.max);
  (double, double) onWay(List<double> c, List<double> a, List<double> b) {
    var along = 0.0, whole = 0.0;
    for (var i = 0; i < 3; i++) {
      along += (c[i] - a[i]) * (b[i] - a[i]);
      whole += (b[i] - a[i]) * (b[i] - a[i]);
    }
    final t = (along / whole).clamp(0.0, 1.0);
    return (far(c, [for (var i = 0; i < 3; i++) a[i] + (b[i] - a[i]) * t]), t);
  }

  var strange = 0, fading = 0;
  final stages = <int>{};
  for (var y = 82; y < tall - 54; y++) {
    for (var x = 1; x < wide - 1; x++) {
      final dot = dots[y * wide + x], c = colour(dot);
      if (part(dot, 24) < 250) continue;
      if (![dots[y * wide + x - 1], dots[y * wide + x + 1], dots[(y - 1) * wide + x], dots[(y + 1) * wide + x]]
          .every((d) => part(d, 24) > 250 && far(colour(d), c) <= 10)) {
        continue;
      }
      final stage = own.indexWhere((o) => far(o, c) <= 6);
      if (stage >= 0) {
        stages.add(stage);
        continue;
      }
      final (off, t) = met.map((m) => onWay(c, own[m.$1], own[m.$2])).reduce((a, b) => a.$1 <= b.$1 ? a : b);
      if (off > 12) {
        strange++;
      } else if (t > 0.3 && t < 0.7) {
        fading++;
      }
    }
  }
  return (strange: strange, fading: fading, stages: stages);
}

void main() {
  setUp(() {
    fit.nightStages.clear();
  });

  testWidgets('awake fades straight into light sleep, with no REM colour on its way', (tester) async {
    final night = _night([(SleepStage.light, 90), (SleepStage.awake, 3), (SleepStage.light, 120), (SleepStage.awake, 20), (SleepStage.light, 60)]);
    for (final full in [false, true]) {
      final seen = await _colours(tester, night, full: full);
      expect(seen.stages, {kSleepOrder.indexOf(SleepStage.light), kSleepOrder.indexOf(SleepStage.awake)});
      expect(seen.strange, 0);
      expect(seen.fading, greaterThan(200));
    }
  });

  testWidgets('every line only holds the colours of the two stages it joins', (tester) async {
    for (var seed = 0; seed < 24; seed++) {
      final stages = _any(seed);
      final seen = await _colours(tester, _night(stages), full: seed.isOdd);
      expect(seen.stages, {for (final (s, _) in stages) kSleepOrder.indexOf(s)}, reason: 'night $seed: $stages');
      expect(seen.strange, 0, reason: 'night $seed: $stages');
      expect(seen.fading, greaterThan(200), reason: 'night $seed keeps its gradient');
    }
  });
}
