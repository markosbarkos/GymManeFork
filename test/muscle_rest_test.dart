import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/muscle_rest_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final end = DateTime(2026, 12, 22, 18, 30);
  DateTime plus(num hours) => end.add(Duration(minutes: (hours * 60).round()));

  group('the rule', () {
    test('every workout is 48 hours, medium 60 and hard 72', () {
      expect(MuscleRest(start: end, effort: 0).hours, 48);
      expect(MuscleRest(start: end, effort: 1).hours, 60);
      expect(MuscleRest(start: end, effort: 2).hours, 72);
      expect(MuscleRest(start: end, effort: 2).parts, {RestWhy.base: 48, RestWhy.work: 24});
      expect(MuscleRest(start: end, effort: 0).parts, {RestWhy.base: 48});
    });

    test('legs take 12 hours more, but not when they only helped', () {
      expect(MuscleRest(start: end, effort: 0, legs: true).hours, 60);
      expect(MuscleRest(start: end, effort: 1, legs: true).hours, 72);
      expect(MuscleRest(start: end, effort: 2, legs: true).hours, 84);
      expect(MuscleRest(start: end, legs: true).hours, 48);
    });

    test('a night under the goal adds 12 hours, at the goal it adds nothing', () {
      RestNight night(num after, int minutes) => (woke: plus(after), minutes: minutes);
      expect(MuscleRest(start: end, effort: 0, nights: [night(12, 419)]).hours, 60);
      expect(MuscleRest(start: end, effort: 0, nights: [night(12, 420)]).hours, 48);
      final two = MuscleRest(start: end, effort: 0, nights: [night(12, 352), night(36, 300)]);
      expect(two.hours, 72);
      expect(two.parts[RestWhy.sleep], 24);
      expect(two.night, 300);
      expect(MuscleRest(start: end, effort: 0, nights: [night(12, 500)]).night, 500);
      expect(MuscleRest(start: end, effort: 0, sleepNeed: 480, nights: [night(12, 470)]).hours, 60);
    });

    test('only nights inside the wait count, and the wait can grow to reach the next one', () {
      RestNight short(num after) => (woke: plus(after), minutes: 200);
      expect(MuscleRest(start: end, effort: 0, nights: [short(-10)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(0)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(48)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(60)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(36), short(59)]).hours, 72);
      expect(MuscleRest(start: end, effort: 0, nights: [short(59), short(36)]).hours, 72, reason: 'any order');
    });

    test('too little protein adds 12 hours, only when the weight is known', () {
      RestDay day(num after, double protein) => (over: plus(after), protein: protein);
      expect(MuscleRest(start: end, effort: 0, proteinNeed: 93.6, days: [day(6, 80)]).hours, 60);
      expect(MuscleRest(start: end, effort: 0, proteinNeed: 93.6, days: [day(6, 94)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, days: [day(6, 10)]).hours, 48);
      final rest = MuscleRest(start: end, effort: 0, proteinNeed: 93.6, days: [day(6, 128)]);
      expect(rest.protein, 128);
      expect(rest.parts.containsKey(RestWhy.food), isFalse);
    });

    test('helpers get 48 hours plus sleep and food', () {
      final rest = MuscleRest(
        start: end,
        helped: 'chest',
        proteinNeed: 100,
        nights: [(woke: plus(12), minutes: 300)],
        days: [(over: plus(6), protein: 50)],
      );
      expect(rest.hours, 72);
      expect(rest.effort, isNull);
      expect(rest.parts, {RestWhy.base: 48, RestWhy.food: 12, RestWhy.sleep: 12});
    });

    test('four days is the longest wait', () {
      final rest = MuscleRest(
        start: end,
        effort: 2,
        legs: true,
        nights: [for (var i = 0; i < 4; i++) (woke: plus(12 + 24 * i), minutes: 200)],
      );
      expect(rest.hours, 96);
      expect(rest.parts.values.fold(0, (a, b) => a + b), greaterThan(96));
      expect(rest.ready, end.add(const Duration(days: 4)));
    });

    test('the clock runs from the end of the workout', () {
      final rest = MuscleRest(start: end, effort: 0);
      expect(rest.done(end), 0);
      expect(rest.done(plus(24)), closeTo(0.5, 0.001));
      expect(rest.done(plus(48)), 1);
      expect(rest.done(plus(500)), 1);
      expect(rest.isReady(plus(47.9)), isFalse);
      expect(rest.isReady(plus(48)), isTrue);
    });

    test('random days never break the limits', () {
      var seed = 7;
      int next(int n) => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) % n;
      for (var i = 0; i < 4000; i++) {
        final rest = MuscleRest(
          start: end,
          effort: next(4) == 3 ? null : next(3),
          legs: next(2) == 0,
          proteinNeed: next(2) == 0 ? 0 : 90,
          nights: [for (var k = next(6); k > 0; k--) (woke: plus(next(140) - 20), minutes: next(600))],
          days: [for (var k = next(6); k > 0; k--) (over: plus(next(140) - 20), protein: next(200).toDouble())],
        );
        expect(rest.hours, inInclusiveRange(48, 96));
        expect(rest.hours % 12, 0);
        expect(rest.parts[RestWhy.base], 48);
        final sum = rest.parts.values.fold(0, (a, b) => a + b);
        expect(rest.hours, sum > 96 ? 96 : sum);
      }
    });
  });

  group('in the app', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
      fit.setUnits('kg');
    });

    Exercise named(String name) => fit.matchExerciseByName(name)!;
    final bench = kExercises.firstWhere((e) => e.name == 'Barbell Bench Press');

    LoggedSession session(DateTime at, List<(Exercise, List<LoggedSet>)> moves, {int? level, int seconds = 1500}) =>
        LoggedSession(at, seconds, [for (final (e, sets) in moves) LoggedExercise(e.id, e.name, e.primary, sets)],
            level: level);

    List<LoggedSet> sets(int n, {double? rpe}) => [for (var i = 0; i < n; i++) LoggedSet(10, 40, rpe: rpe)];

    void night(DateTime woke, int minutes) => fit.healthNights[HealthMetrics.dayKey(woke)] = SleepNight(
          start: woke.subtract(Duration(minutes: minutes)),
          end: woke,
          parts: [(stage: SleepStage.light, start: woke.subtract(Duration(minutes: minutes)), end: woke)],
        );

    test('nothing trained, everything ready', () {
      final rows = fit.restRows(now: end);
      expect(rows.single.rest, isNull);
      expect(rows.single.muscles.length, kMuscles.length);
      expect(fit.overallRecovery(now: end), 100);
      expect(muscleNames(rows.single.muscles), 'All muscles');
    });

    test('a hard chest day: chest 72 hours, helpers 48, the rest ready', () {
      fit.sessions.add(session(end, [(bench, sets(3))], level: 2));
      final rests = fit.muscleRests(now: plus(1));
      expect(rests['chest']!.hours, 72);
      for (final id in bench.secondary) {
        expect(rests[id]!.hours, 48, reason: id);
        expect(rests[id]!.helped, 'chest', reason: id);
      }
      expect(rests.keys.toSet(), {'chest', ...bench.secondary});
      final rows = fit.restRows(now: plus(1));
      expect(rows.first.rest, isNull, reason: 'ready muscles come first');
      expect(rows.last.muscles, ['chest']);
      expect(rows[1].helped, 'chest');
      expect(fit.muscleRests(now: plus(49)).keys, ['chest']);
      expect(fit.muscleRests(now: plus(72)), isEmpty);
    });

    test('easy, medium and hard come from the workout itself', () {
      for (final (level, hours) in [(0, 48), (1, 60), (2, 72)]) {
        fit.sessions
          ..clear()
          ..add(session(end, [(bench, sets(5))], level: level));
        expect(fit.muscleRests(now: plus(1))['chest']!.hours, hours);
      }
    });

    test('older workouts without a level use their own sets', () {
      int hours(List<LoggedSet> work) {
        fit.sessions
          ..clear()
          ..add(session(end, [(bench, work)]));
        return fit.muscleRests(now: plus(1))['chest']!.hours;
      }

      expect(hours(sets(2)), 48);
      expect(hours(sets(3)), 60);
      expect(hours(sets(5)), 72);
      expect(hours(sets(2, rpe: 9.5)), 72);
      expect(hours(sets(5, rpe: 5)), 48);
      expect(hours([...sets(1), LoggedSet(6, 40, kind: SetKind.failure)]), 72);
    });

    test('legs, a short night and little protein add up, four days at most', () {
      final squat = named('Barbell Full Squat');
      fit.addBodyweight(80);
      fit.sessions.add(session(end, [(squat, sets(3))], level: 2));
      expect(fit.muscleRests(now: plus(1))['quads']!.hours, 84);
      night(plus(13), 5 * 60);
      final one = fit.muscleRests(now: plus(14))['quads']!;
      expect(one.hours, 96);
      expect(one.night, 300);
      expect(one.parts, {RestWhy.base: 48, RestWhy.work: 24, RestWhy.legs: 12, RestWhy.sleep: 12});
      night(plus(37), 5 * 60);
      expect(fit.muscleRests(now: plus(38))['quads']!.hours, 96);
      expect(fit.muscleRests(now: plus(95.9))['quads'], isNotNull);
      expect(fit.muscleRests(now: plus(96)), isEmpty);
    });

    test('protein counts for finished days with real food in them', () {
      fit.addBodyweight(80);
      fit.setNutritionGoals(const NutritionGoals(kcal: 2000, protein: 140));
      fit.sessions.add(session(end, [(bench, sets(3))], level: 0));
      void eat(DateTime at, double kcal, double protein) {
        fit.foodLog.add(FoodEntry(
            id: '$at', at: at, meal: Meal.lunch, name: 'x', per: Macros(kcal: kcal, protein: protein)));
        fit.notifyListeners();
      }

      int hours(num after) => fit.muscleRests(now: plus(after))['chest']!.hours;
      eat(end.subtract(const Duration(hours: 6)), 1900, 60);
      expect(hours(1), 48, reason: 'the day is not over');
      expect(hours(10), 60, reason: '60 g is under 96 g');
      expect(fit.muscleRests(now: plus(10))['chest']!.protein, 60);
      fit.foodLog.clear();
      eat(end.subtract(const Duration(hours: 6)), 1900, 100);
      expect(hours(10), 48);
      fit.foodLog.clear();
      eat(end.subtract(const Duration(hours: 6)), 300, 10);
      expect(hours(10), 48, reason: 'a day with one snack logged says nothing');
      fit.foodLog.clear();
      expect(hours(10), 48, reason: 'no food logged, no penalty');
      expect(fit.muscleRests(now: plus(10))['chest']!.protein, isNull);
    });

    test('age sets the sleep goal', () {
      fit.sessions.add(session(end, [(bench, sets(3))], level: 0));
      night(plus(13), 7 * 60 + 20);
      fit.profile.birthday = DateTime(DateTime.now().year - 30, 1, 1);
      expect(fit.muscleRests(now: plus(14))['chest']!.hours, 48);
      fit.profile.birthday = DateTime.now().subtract(const Duration(days: 366 * 16));
      expect(fit.muscleRests(now: plus(14))['chest']!.hours, 60, reason: 'teens need 8 hours');
    });

    test('the workout that ends its wait last decides', () {
      final triceps = named('Cable Pushdown');
      fit.sessions
        ..add(session(end, [(triceps, sets(4))], level: 2))
        ..add(session(plus(10), [(bench, sets(3))], level: 0));
      final rest = fit.muscleRests(now: plus(11))['triceps']!;
      expect(rest.effort, 2, reason: 'hard triceps until hour 72, helping until hour 58');
      expect(rest.ready, plus(72));
      fit.sessions.add(session(plus(30), [(bench, sets(3))], level: 0));
      expect(fit.muscleRests(now: plus(31))['triceps']!.ready, plus(78));
    });

    test('stretching and cardio never tire a muscle', () {
      final stretch = fit.allExercises.firstWhere((e) => fit.kindOf(e) == 'stretch');
      final run = fit.addCustomExercise(name: 'Stairs', primary: 'quads', equipment: 'Machine', mode: 'cardio');
      fit.sessions.add(session(end, [(stretch, sets(3)), (fit.exerciseById(run)!, [LoggedSet(1, 0, sec: 1200)])]));
      expect(fit.muscleRests(now: plus(1)), isEmpty);
    });

    test('a workout in the future or older than four days is ignored', () {
      fit.sessions
        ..add(session(end.subtract(const Duration(days: 9)), [(bench, sets(5))], level: 2))
        ..add(session(plus(20), [(bench, sets(5))], level: 2));
      expect(fit.muscleRests(now: end), isEmpty);
      expect(fit.muscleRests(now: plus(21))['chest']!.start, plus(20));
    });

    test('a workout added later for an earlier day still counts', () {
      final pull = named('Cable Pulldown');
      fit.sessions
        ..add(session(plus(5), [(bench, sets(3))], level: 1))
        ..add(session(end, [(pull, sets(3))], level: 1));
      expect(fit.muscleRests(now: plus(6)).keys, containsAll(['chest', 'back']));
      fit.sessions
        ..clear()
        ..add(session(plus(5), [(bench, sets(3))], level: 1))
        ..add(session(end.subtract(const Duration(days: 30)), [(pull, sets(3))], level: 1));
      expect(fit.muscleRests(now: plus(6))['chest'], isNotNull, reason: 'an old one logged last must not hide it');
    });

    test('how hard it was is saved with the workout', () {
      fit.sessions.add(session(DateTime.now(), [(bench, sets(3))], level: 2));
      final saved = jsonEncode(fit.toJson());
      fit.resetAllData();
      expect(fit.importJson(saved), isTrue);
      expect(fit.sessions.single.level, 2);
      final old = jsonDecode(saved) as Map<String, dynamic>;
      expect(LoggedSession.fromJson({...fit.sessions.single.toJson()}..remove('lv')).level, isNull);
      expect(old, isNotEmpty);
    });

    test('a guided workout keeps the level it was done at', () {
      fit.setLevel(2);
      fit.startPicking();
      fit.togglePick(bench.id);
      fit.startSession();
      fit.session!.exercises.first.sets.first.done = true;
      fit.finishSession();
      expect(fit.sessions.single.level, 2);
      fit.setLevel(0);
      expect(fit.sessions.single.level, 2, reason: 'changing the level later changes no past workout');
      if (fit.session != null) fit.saveAndExit();
    });
  });

  group('names and times', () {
    test('whole areas become one word', () {
      expect(muscleNames(['quads', 'hamstrings', 'glutes', 'calves']), 'Legs');
      expect(muscleNames(['chest', 'triceps']), 'Chest, triceps');
      expect(muscleNames(['biceps', 'triceps', 'forearm', 'chest']), 'Chest, arms');
      expect(muscleNames(['chest', 'shoulders', 'biceps', 'quads', 'back']), '5 muscles');
    });

    test('the day reads like a person says it', () {
      final now = DateTime(2026, 12, 23, 9);
      String at(int day, int hour, {bool inside = false}) =>
          restWhen(DateTime(2026, 12, day, hour, 30), now, inside: inside);
      expect(at(23, 10), 'This morning');
      expect(at(23, 14), 'This afternoon');
      expect(at(23, 18), 'This evening');
      expect(at(23, 22), 'Tonight');
      expect(at(24, 2), 'Tonight', reason: 'half past two is still tonight');
      expect(at(24, 6), 'Tomorrow morning');
      expect(at(25, 1), 'Tomorrow night');
      expect(at(26, 6), 'Saturday morning');
      expect(at(24, 6, inside: true), 'tomorrow morning');
      expect(at(26, 6, inside: true), 'Saturday morning');
    });
  });
}
