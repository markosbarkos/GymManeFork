import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/ready_score.dart';

void main() {
  group('sleep need by age', () {
    test('Canadian 24-hour guidelines', () {
      expect(ReadyScore.need(10), (low: 540, mid: 600));
      expect(ReadyScore.need(16), (low: 480, mid: 540));
      expect(ReadyScore.need(30), (low: 420, mid: 480));
      expect(ReadyScore.need(70), (low: 420, mid: 450));
    });

    test('meeting the minimum is good, two hours under is fair, more is poor', () {
      final adult = ReadyScore.need(30);
      expect(ReadyScore.sleepPart(480, adult), 100);
      expect(ReadyScore.sleepPart(420, adult), 80);
      expect(ReadyScore.sleepPart(419, adult).round(), lessThan(ReadyScore.good));
      expect(ReadyScore.sleepPart(300, adult), 34);
      expect(ReadyScore.sleepPart(299, adult).round(), lessThan(ReadyScore.fair));
      expect(ReadyScore.sleepPart(180, adult), 0);
      expect(ReadyScore.sleepPart(60, adult), 0);
    });
  });

  group('normal range', () {
    test('needs 14 days and is half a standard deviation each way', () {
      expect(ReadyRange.from(List.filled(13, 4.0)), isNull);
      expect(ReadyRange.from(List.filled(20, 4.0)), isNull);
      final base = [for (var i = 0; i < 14; i++) i.isEven ? 3.0 : 5.0];
      final range = ReadyRange.from(base)!;
      expect(range.mean, 4);
      final sd = math.sqrt(14 / 13);
      expect(range.swc, closeTo(sd / 2, 1e-9));
      expect(range.shift([4, 4]), isNull);
      expect(range.shift([4, 4, 4]), 0);
      expect(range.shift([4 + sd, 4 + sd, 4 + sd]), closeTo(2, 1e-9));
    });

    test('inside the range is good, past it drops a band per half deviation', () {
      expect(ReadyScore.steadyPart(1), 100);
      expect(ReadyScore.steadyPart(0), 90);
      expect(ReadyScore.steadyPart(-1), 80);
      expect(ReadyScore.steadyPart(-1.01).round(), lessThan(ReadyScore.good));
      expect(ReadyScore.steadyPart(-2), 34);
      expect(ReadyScore.steadyPart(-2.01).round(), lessThan(ReadyScore.fair));
      expect(ReadyScore.steadyPart(-4), 0);
      expect(ReadyScore.steadyPart(-9), 0);
    });
  });

  group('score', () {
    test('needs last night and HRV or resting heart rate', () {
      expect(ReadyScore.of(age: 30, hrv: 0), isNull);
      expect(ReadyScore.of(age: 30, sleep: 450), isNull);
      expect(ReadyScore.of(age: 30, sleep: 0, hrv: 0), isNull);
      expect(ReadyScore.of(age: 30, sleep: 450, resting: 0), isNotNull);
    });

    test('a good night with HRV up says train hard', () {
      final r = ReadyScore.of(age: 30, sleep: 470, hrv: 1.4, resting: 0, muscles: 96)!;
      expect(r.call, ReadyCall.hard);
      expect(r.score, 90);
      expect(r.notes, [ReadyNote.sleptWell, ReadyNote.hrvUp]);
      expect(r.mixed, isFalse);
    });

    test('the weakest part sets the score', () {
      final r = ReadyScore.of(age: 30, sleep: 480, hrv: 0.2, resting: -0.5, muscles: 71)!;
      expect(r.score, 71);
      expect(r.call, ReadyCall.hard);
    });

    test('short sleep alone means go easy, with what is still fine first', () {
      final r = ReadyScore.of(age: 30, sleep: 380, hrv: 0, resting: 0, muscles: 100)!;
      expect(r.call, ReadyCall.easy);
      expect(r.notes, [ReadyNote.hrvNormal, ReadyNote.sleptShort]);
      expect(r.mixed, isTrue);
    });

    test('HRV under the normal range means go easy', () {
      final r = ReadyScore.of(age: 30, sleep: 470, hrv: -1.5, resting: 0.2)!;
      expect(r.call, ReadyCall.easy);
      expect(r.score, 50);
      expect(r.notes, [ReadyNote.sleptWell, ReadyNote.hrvLow]);
    });

    test('two weak parts name the two weakest', () {
      final r = ReadyScore.of(age: 30, sleep: 400, hrv: -1.8, resting: 1.5, muscles: 90)!;
      expect(r.call, ReadyCall.easy);
      expect(r.notes, [ReadyNote.hrvLow, ReadyNote.restingUp]);
      expect(r.mixed, isFalse);
    });

    test('very short sleep or a big drop means rest', () {
      expect(ReadyScore.of(age: 30, sleep: 250, hrv: 0)!.call, ReadyCall.rest);
      expect(ReadyScore.of(age: 30, sleep: 470, hrv: -2.5)!.call, ReadyCall.rest);
      expect(ReadyScore.of(age: 30, sleep: 470, resting: 2.6)!.call, ReadyCall.rest);
    });

    test('sore muscles from training count', () {
      final r = ReadyScore.of(age: 30, sleep: 470, hrv: 0, muscles: 55)!;
      expect(r.call, ReadyCall.easy);
      expect(r.score, 55);
      expect(r.notes, [ReadyNote.sleptWell, ReadyNote.tired]);
    });

    test('stress counts next to sleep, HRV and the muscles', () {
      expect(ReadyScore.stressPart(0), 100);
      expect(ReadyScore.stressPart(50).round(), ReadyScore.good);
      expect(ReadyScore.stressPart(50.5).round(), lessThan(ReadyScore.good));
      expect(ReadyScore.stressPart(80).round(), ReadyScore.fair);
      expect(ReadyScore.stressPart(80.5).round(), lessThan(ReadyScore.fair));
      expect(ReadyScore.stressPart(100), 0);
      expect(ReadyScore.stressPart(130), 0);
      final calm = ReadyScore.of(age: 30, sleep: 470, hrv: 0, stress: 24, muscles: 96)!;
      expect((calm.call, calm.score), (ReadyCall.hard, 84));
      expect(calm.notes, [ReadyNote.sleptWell, ReadyNote.hrvNormal]);
      final tense = ReadyScore.of(age: 30, sleep: 470, hrv: 0, stress: 65, muscles: 96)!;
      expect((tense.call, tense.score), (ReadyCall.easy, 50));
      expect(tense.notes, [ReadyNote.sleptWell, ReadyNote.tense]);
      expect(ReadyScore.of(age: 30, sleep: 470, hrv: 0, stress: 90)!.call, ReadyCall.rest);
      expect(ReadyScore.of(age: 30, sleep: 470, stress: 20), isNull, reason: 'stress alone is no body signal for this');
    });

    test('a lower resting heart rate reads as down', () {
      final r = ReadyScore.of(age: 30, sleep: 470, resting: -1.5)!;
      expect(r.notes, [ReadyNote.sleptWell, ReadyNote.restingDown]);
    });

    test('teens need eight hours', () {
      expect(ReadyScore.of(age: 16, sleep: 450, hrv: 0)!.call, ReadyCall.easy);
      expect(ReadyScore.of(age: 30, sleep: 450, hrv: 0)!.call, ReadyCall.hard);
    });

    test('today uses last night, a week of readings and the 60 days before', () {
      final hrv = <int, double>{for (var d = -59; d <= 0; d++) d: d.isEven ? 40 : 50};
      final rest = <int, double>{for (var d = -59; d <= 0; d++) d: d.isEven ? 56 : 60};
      final day = ReadyScore.today(
        age: 30,
        sleep: (d) => d == 0 ? 455 : 430,
        hrv: (d) => hrv[d],
        resting: (d) => rest[d],
        stress: 31,
        muscles: 92,
      )!;
      expect(day.stress, 31);
      expect(day.score!.parts[ReadyPart.stress], closeTo(79.5, 0.1));
      expect(day.sleep, 455);
      expect(day.hrv, 40);
      expect(day.resting, 56);
      expect(day.base, 59);
      expect(day.week, 7);
      expect(day.score!.call, ReadyCall.hard);
    });

    test('today waits for enough days before it scores', () {
      final day = ReadyScore.today(
        age: 30,
        sleep: (d) => d == 0 ? 455 : null,
        hrv: (d) => d > -9 ? 45.0 + d % 3 : null,
        resting: (d) => null,
      )!;
      expect(day.score, isNull);
      expect(day.base, 8);
      expect(day.resting, isNull);
    });

    test('today hides with no band data this week and keeps old readings out', () {
      expect(ReadyScore.today(age: 30, sleep: (d) => null, hrv: (d) => d < -10 ? 50 : null, resting: (d) => null),
          isNull);
      final day = ReadyScore.today(
        age: 30,
        sleep: (d) => null,
        hrv: (d) => d == -3 ? 50 : null,
        resting: (d) => d == -2 ? 58 : null,
      )!;
      expect((day.sleep, day.hrv, day.resting, day.score), (null, null, null, null));
    });

    test('a resting heart rate from yesterday still shows', () {
      final day = ReadyScore.today(age: 30, sleep: (d) => 400, hrv: (d) => null, resting: (d) => d == -1 ? 61 : null)!;
      expect(day.resting, 61);
    });

    test('the number and the call always agree', () {
      for (var s = 120; s <= 600; s += 7) {
        for (var h = -5.0; h <= 3; h += 0.37) {
          for (final m in [20, 40, 66, 67, 90, null]) {
            final r = ReadyScore.of(age: 40, sleep: s, hrv: h, resting: -h / 2, muscles: m)!;
            expect(r.call, ReadyScore.callOf(r.score));
            expect(r.score, inInclusiveRange(0, 100));
            expect(r.notes, isNotEmpty);
          }
        }
      }
    });
  });
}
