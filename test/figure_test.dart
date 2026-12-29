import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/catalog/guide_moves.dart';
import 'package:gymmane/figure/figure_data.dart';
import 'package:gymmane/figure/figure_engine.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:gymmane/widgets/guide_art.dart';

ByteData _file(String name) => ByteData.sublistView(File('assets/figure/$name.bin').readAsBytesSync());

void main() {
  final body = FigureBody.read(_file('body'));
  final moves = FigureMoves.read(_file('moves'), body.joints, FigureGear.read(_file('gear')));
  final drawn = [
    for (final e in kExercises)
      if (e.art.isNotEmpty) e,
  ];

  test('every exercise has its own moving drawing and none is left over', () {
    final used = {for (final e in drawn) e.art};
    expect(used.difference(moves.names.toSet()), isEmpty);
    expect(moves.names.toSet().difference(used), isEmpty);
  });

  test('every movement is whole and joins up', () {
    for (final slug in moves.names) {
      final m = moves.read(slug)!;
      expect(m.keys, greaterThanOrEqualTo(m.mode == FigureMode.hold ? 5 : 24), reason: slug);
      for (final frame in [m.frame, m.stillFrame]) {
        expect(frame.wide, inInclusiveRange(0.2, 6), reason: slug);
        expect(frame.high, inInclusiveRange(0.2, 6), reason: slug);
      }
      expect(m.seconds, inInclusiveRange(0.3, 16), reason: slug);
      expect(m.still, inInclusiveRange(0, 1), reason: slug);
      for (final turns in m.turns) {
        for (var i = 0; i + 7 < turns.length; i += 4) {
          var same = 0.0;
          for (var k = 0; k < 4; k++) {
            same += turns[i + k] * turns[i + 4 + k];
          }
          expect(same.abs(), greaterThan(0.86), reason: '$slug turns too far in one step');
        }
      }
    }
  });

  test('every movement draws clean lines inside its own frame', () {
    final engine = FigureEngine(body);
    for (final slug in moves.names) {
      final m = moves.read(slug)!;
      const side = 220.0, line = 1.0;
      for (final phase in [0.0, 0.33, 0.71, 1.0, m.still, -1.0]) {
        final frame = phase < 0 ? m.stillFrame : m.frame;
        final scale = math.min(side / math.max(frame.wide, frame.high), side * 0.56);
        final w = frame.wide * scale + 16, h = frame.high * scale + 16;
        engine.draw(
          m,
          phase < 0 ? m.still : (m.mode == FigureMode.loop ? phase % 1 : phase),
          width: w,
          height: h,
          scale: scale,
          centerX: frame.middleX,
          centerY: frame.middleY,
          line: line,
          feather: 1,
          detail: side,
        );
        final out = engine.out;
        expect(out.corners, greaterThan(600), reason: '$slug $phase');
        expect(out.points, lessThan(1 << 16), reason: '$slug $phase');
        for (var i = 0; i < out.points; i++) {
          final x = out.xy[i * 2], y = out.xy[i * 2 + 1];
          if (x <= -4 || x >= w + 4 || y <= -4 || y >= h + 4) {
            fail('$slug $phase leaves its frame at $x, $y of $w, $h');
          }
        }
      }
    }
  });

  test('holds, flows and cardio have the kind of movement they need', () {
    for (final e in drawn) {
      final mode = moves.read(e.art)!.mode, kind = kExerciseModes[e.id];
      if (kSlowFlows.contains(e.id) || kFastMoves.contains(e.id) || kind == 'cardio') {
        expect(mode, isNot(FigureMode.hold), reason: e.name);
      } else if (kind != 'time') {
        expect(mode, isNot(FigureMode.hold), reason: e.name);
      }
    }
  });

  test('the counter goes at the tempo of the drawing', () {
    final off = <String>[];
    for (final e in drawn) {
      if (fit.moveKind(e.id) != MoveKind.reps) continue;
      final m = moves.read(e.art)!, pace = fit.paceOf(e.id), loop = m.mode == FigureMode.loop;
      final least = [for (final reps in loop ? const [1, 2] : const [1]) (m.seconds / reps / pace - 1).abs()].reduce(math.min);
      if (least > (loop ? 0.02 : 0.35)) off.add('${e.id} drawing ${m.seconds} counter $pace');
    }
    expect(off, isEmpty);
  });

  group('the workout drawing', () {
    double walk(
      FigureMode mode,
      double seconds,
      double own,
      double fps,
      void Function(double phase, double left) see,
    ) {
      final beat = FigureBeat();
      for (var i = 0; i < (seconds * fps).round(); i++) {
        final left = seconds - i / fps;
        beat.move(1 / fps, left: left, own: own, holds: false);
        see(beat.phase(mode, holds: false), left);
      }
      return beat.turns;
    }

    test('always ends a set on a whole repetition', () {
      for (final seconds in const [15.0, 20.0, 25.0, 30.0, 35.0, 40.0, 45.0, 50.0]) {
        for (final own in const [3.0, 4.0, 5.0, 6.0]) {
          final turns = walk(FigureMode.rep, seconds, own, 60, (_, _) {});
          expect((turns - turns.round()).abs(), lessThan(0.02), reason: '$seconds s at $own s');
          expect(turns, closeTo(seconds / own, 1), reason: '$seconds s at $own s');
        }
      }
    });

    test('moves in small even steps at any screen speed', () {
      for (final fps in const [60.0, 90.0, 120.0, 144.0, 240.0]) {
        double? was;
        walk(FigureMode.rep, 30, 3, fps, (phase, _) {
          expect(phase, inInclusiveRange(0, 1));
          if (was != null) expect((phase - was!).abs(), lessThan(1.15 / fps * math.pi / 3 * 1.45));
          was = phase;
        });
      }
    });

    test('goes on without a jump when time is added', () {
      final beat = FigureBeat();
      var left = 8.0, was = 0.0;
      for (var i = 0; i < 1500; i++) {
        if (i == 700) left += 15;
        beat.move(1 / 120, left: left, own: 3, holds: false);
        left = math.max(0, left - 1 / 120);
        final now = beat.phase(FigureMode.rep, holds: false);
        expect((now - was).abs(), lessThan(0.02));
        was = now;
      }
    });

    test('a hold settles into place and then only breathes', () {
      final beat = FigureBeat();
      var top = 0.0;
      for (var i = 0; i < 120 * 12; i++) {
        beat.move(1 / 120, left: 20, own: 3, holds: true);
        final now = beat.phase(FigureMode.rep, holds: true);
        expect((now - top).abs(), lessThan(0.02));
        if (i > 120 * 3) expect(now, inInclusiveRange(0.96, 1));
        top = now;
      }
    });

    test('a loop closes without a jump', () {
      expect(cyclePhase(FigureMode.loop, 3.25), closeTo(0.25, 1e-9));
      expect(cyclePhase(FigureMode.rep, 0), 0);
      expect(cyclePhase(FigureMode.rep, 0.5), closeTo(1, 1e-9));
      expect(cyclePhase(FigureMode.rep, 1), closeTo(0, 1e-9));
    });

    test('the lifting half is quicker, without a stop or a step back', () {
      for (final lift in const [0.25, -0.25, 0.5, -0.5]) {
        var top = 0, was = 0.0;
        for (var i = 1; i <= 1000; i++) {
          final now = cyclePhase(FigureMode.rep, i / 1000, lift);
          expect((now - was).abs(), lessThan(0.006));
          if (now > cyclePhase(FigureMode.rep, top / 1000, lift)) top = i;
          was = now;
        }
        expect(top, lift > 0 ? lessThan(440) : greaterThan(560));
        expect(cyclePhase(FigureMode.rep, 1, lift), closeTo(0, 1e-9));
        expect(cyclePhase(FigureMode.rep, top / 1000, lift), closeTo(1, 1e-4));
      }
    });
  });
}
