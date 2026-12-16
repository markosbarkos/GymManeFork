import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/health_steps.dart';
import 'package:gymmane/state/fit_state.dart';

void main() {
  test('Android includes the entire calendar day for daily step records', () {
    final day = DateTime(2026, 10, 31, 11, 30);

    expect(HealthSteps.stepQueryRange(day), [
      DateTime(2026, 10, 31).millisecondsSinceEpoch,
      DateTime(2026, 11, 1).millisecondsSinceEpoch,
    ]);
  });

  test('iOS caps the current day and keeps past days intact', () {
    final now = DateTime(2026, 11, 1, 11, 30);
    final previousDay = DateTime(2026, 10, 31);
    final today = DateTime(2026, 11, 1);

    expect(HealthSteps.stepQueryRange(today, cutoff: now), [
      today.millisecondsSinceEpoch,
      now.millisecondsSinceEpoch,
    ]);
    expect(HealthSteps.stepQueryRange(previousDay, cutoff: now), [
      previousDay.millisecondsSinceEpoch,
      today.millisecondsSinceEpoch,
    ]);
  });

  group('steps come from the band', () {
    final today = DateTime(2026, 12, 16), yesterday = DateTime(2026, 12, 15), before = DateTime(2026, 12, 14);

    test('the band wins over the total that mixes in the phone', () {
      final r = StepsState.pickSteps(today, {yesterday: 6000, today: 3000}, {yesterday: 9000, today: 4200});
      expect(r.days, {yesterday: (6000, true), today: (3000, true)});
      expect(r.waiting, isFalse);
    });

    test('a past day without the band falls back to the phone', () {
      final r = StepsState.pickSteps(today, {before: 0, yesterday: 6000, today: 100}, {before: 2500, yesterday: 9000, today: 100});
      expect(r.days[before], (2500, false));
    });

    test('until the band syncs today shows the phone and says so', () {
      final r = StepsState.pickSteps(today, {yesterday: 6000, today: 0}, {yesterday: 6000, today: 800});
      expect(r.days[today], (800, false));
      expect(r.waiting, isTrue);
    });

    test('with no band at all the phone is used', () {
      final r = StepsState.pickSteps(today, {yesterday: 0, today: 0}, {yesterday: 5000, today: 800});
      expect(r.days, {yesterday: (5000, false), today: (800, false)});
      expect(r.waiting, isFalse);
    });
  });
}
