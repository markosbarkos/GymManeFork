import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
    fit.setUnits('kg');
    fit.weekStartDay = DateTime.monday;
  });

  final bench = kExercises.firstWhere((e) => e.name == 'Barbell Bench Press');
  final squat = kExercises.firstWhere((e) => e.name == 'Barbell Full Squat');

  LoggedSession at(DateTime day, int minutes, List<(Exercise, List<LoggedSet>)> moves) => LoggedSession(
      day, minutes * 60, [for (final (e, sets) in moves) LoggedExercise(e.id, e.name, e.primary, sets)]);

  List<LoggedSet> timed(int n, int seconds) => [for (var i = 0; i < n; i++) LoggedSet(10, 40, sec: seconds)];

  test('each exercise gets its share of the workout, helpers half of it', () {
    final day = todayDate().add(const Duration(hours: 9));
    fit.sessions.add(at(day, 30, [(bench, timed(2, 40)), (squat, timed(1, 40))]));
    final times = fit.muscleSecondsFrom(day, day);
    expect(times['chest'], closeTo(1200, 0.01));
    expect(times['quads'], closeTo(600, 0.01));
    for (final id in bench.secondary.where((x) => !squat.secondary.contains(x))) {
      expect(times[id], closeTo(600, 0.01), reason: id);
    }
    expect(times['chest']! + times['quads']!, closeTo(fit.secondsFrom(day, day), 0.01));
    expect(times.keys.length, kMuscles.length);
  });

  test('a workout without a length uses the time of its sets', () {
    final day = todayDate().add(const Duration(hours: 9));
    fit.sessions.add(at(day, 0, [(bench, timed(3, 45))]));
    expect(fit.secondsFrom(day, day), 135);
    expect(fit.muscleSecondsFrom(day, day)['chest'], closeTo(135, 0.01));
    fit.sessions
      ..clear()
      ..add(at(day, 0, [(bench, [LoggedSet(10, 40)])]));
    expect(fit.secondsFrom(day, day), 0, reason: 'nothing is made up');
    expect(fit.muscleSecondsFrom(day, day)['chest'], 0);
  });

  test('QA-069i a set that was cut short counts the time that was done, not the planned one', () {
    final plank = fit.exerciseById('plank-hold')!, day = todayDate().add(const Duration(hours: 9));
    fit.sessions.add(LoggedSession(day, 600, [
      LoggedExercise(plank.id, plank.name, plank.primary, [for (var i = 0; i < 3; i++) LoggedSet(0, 0, sec: 10, work: 30)]),
      LoggedExercise(bench.id, bench.name, bench.primary, [for (var i = 0; i < 3; i++) LoggedSet(5, 40, work: 40)]),
    ]));
    final times = fit.muscleSecondsFrom(day, day);
    expect(times[plank.primary], closeTo(600 * 30 / 90, 0.01), reason: '3 x 10 s next to 3 x 5 reps of 4 s');
    expect(times['chest'], closeTo(600 * 60 / 90, 0.01));
    final short = LoggedSession(day, 0, [LoggedExercise(plank.id, plank.name, plank.primary, [LoggedSet(0, 0, sec: 10, work: 30)])]);
    expect(fit.trainedSeconds(short), 10, reason: 'also when the workout has no length of its own');
  });

  test('week, month and year cover every day once', () {
    for (final start in [DateTime.monday, DateTime.sunday, DateTime.saturday]) {
      fit.weekStartDay = start;
      final today = todayDate();
      for (final (span, from, to) in [
        (TrainSpan.week, fit.weekStartDate, shiftDays(fit.weekStartDate, 6)),
        (TrainSpan.month, DateTime(today.year, today.month), DateTime(today.year, today.month + 1, 0)),
        (TrainSpan.year, DateTime(today.year), DateTime(today.year, 12, 31)),
      ]) {
        final slots = fit.trainSlots(span);
        expect(slots.first.from, from, reason: '$span');
        expect(slots.last.to, to, reason: '$span');
        for (var i = 1; i < slots.length; i++) {
          expect(slots[i].from, shiftDays(slots[i - 1].to, 1), reason: '$span $i');
        }
        if (span == TrainSpan.month) {
          expect(slots.length, inInclusiveRange(4, 6));
          expect(slots.skip(1).every((s) => s.from.weekday == start), isTrue);
        }
      }
      expect(fit.trainSlots(TrainSpan.week).length, 7);
      expect(fit.trainSlots(TrainSpan.year).length, 12);
    }
    fit.weekStartDay = DateTime.monday;
  });

  test('the bars add up to the big number', () {
    final today = todayDate();
    for (var i = 0; i < 40; i++) {
      fit.sessions.add(at(shiftDays(today, -i).add(const Duration(hours: 12)), 10 + i, [(bench, timed(2, 30))]));
    }
    for (final span in TrainSpan.values) {
      final slots = fit.trainSlots(span);
      final bars = slots.fold(0, (sum, s) => sum + fit.secondsFrom(s.from, s.to));
      final days = [
        for (final s in fit.sessions)
          if (!s.dayKey.isBefore(slots.first.from) && !s.dayKey.isAfter(slots.last.to)) s,
      ];
      expect(bars, days.fold(0, (sum, s) => sum + s.durationSec), reason: '$span');
      expect(fit.sessionsFrom(slots.first.from, slots.last.to).length, days.length);
    }
  });

  test('the grid is brighter on longer days', () {
    final today = todayDate();
    for (final (back, minutes) in [(4, 5), (3, 20), (2, 40), (1, 60)]) {
      fit.sessions.add(at(shiftDays(today, -back).add(const Duration(hours: 12)), minutes, [(bench, timed(1, 30))]));
    }
    final l = fit.heatmapLevels, n = l.length;
    expect([l[n - 5], l[n - 4], l[n - 3], l[n - 2], l[n - 1]], [1, 2, 3, 4, 0]);
  });

  test('the weight lifted this month leaves other months out', () {
    final first = DateTime(todayDate().year, todayDate().month);
    fit.sessions
      ..add(at(first.add(const Duration(hours: 1)), 20, [(bench, [LoggedSet(10, 50)])]))
      ..add(at(shiftDays(first, -1).add(const Duration(hours: 12)), 20, [(bench, [LoggedSet(10, 90)])]));
    expect(fit.volumeFrom(first, todayDate()), 500);
  });

  test('days since a muscle worked count helpers too', () {
    final day = shiftDays(todayDate(), -3).add(const Duration(hours: 12));
    fit.sessions.add(at(day, 20, [(bench, timed(1, 30))]));
    final days = fit.daysSinceTrained();
    expect(days['chest'], 3);
    for (final id in bench.secondary) {
      expect(days[id], 3, reason: id);
    }
    expect(days['quads'], isNull);
  });
}
