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
      RestNight night(num after, int minutes) => (woke: plus(after), minutes: minutes, awake: 0, oxygen: null);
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
      RestNight short(num after) => (woke: plus(after), minutes: 200, awake: 0, oxygen: null);
      expect(MuscleRest(start: end, effort: 0, nights: [short(-10)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(0)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(48)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(60)]).hours, 48);
      expect(MuscleRest(start: end, effort: 0, nights: [short(36), short(59)]).hours, 72);
      expect(MuscleRest(start: end, effort: 0, nights: [short(59), short(36)]).hours, 72, reason: 'any order');
    });

    test('too little protein adds 12 hours, only when the weight is known', () {
      RestDay day(num after, double protein) => (over: plus(after), protein: protein, stress: null);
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
        nights: [(woke: plus(12), minutes: 300, awake: 0, oxygen: null)],
        days: [(over: plus(6), protein: 50, stress: null)],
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
        nights: [for (var i = 0; i < 4; i++) (woke: plus(12 + 24 * i), minutes: 200, awake: 0, oxygen: null)],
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

    test('eight sets for one muscle take 12 hours more, when it was the main one', () {
      expect(MuscleRest(start: end, effort: 0, sets: 7).hours, 48);
      final many = MuscleRest(start: end, effort: 0, sets: 8);
      expect(many.hours, 60);
      expect(many.parts, {RestWhy.base: 48, RestWhy.long: 12});
      expect(MuscleRest(start: end, sets: 12).hours, 48);
    });

    test('a heart rate in the hard zone for your age takes 12 hours more', () {
      expect(vigorousHeart(35), 143, reason: 'CDC: 77 % of 185');
      expect(moderateHeart(50), 109, reason: 'CDC: 64 % of 170');
      expect(MuscleRest(start: end, effort: 1, age: 35, heart: 142).hours, 60);
      expect(MuscleRest(start: end, effort: 1, age: 35, heart: 143).hours, 72);
      expect(MuscleRest(start: end, age: 35, heart: 170).hours, 48, reason: 'a helper does not count it');
      expect(MuscleRest(start: end, effort: 1, age: 35, heart: 120).heart, 120);
    });

    test('age and BMI', () {
      expect(MuscleRest(start: end, effort: 0, age: 39).hours, 48);
      expect(MuscleRest(start: end, effort: 0, age: 40).parts[RestWhy.age], 12);
      expect(MuscleRest(start: end, effort: 0, age: 65).parts[RestWhy.age], 24);
      expect(MuscleRest(start: end, effort: 0, bmi: 24.9).hours, 48);
      expect(MuscleRest(start: end, effort: 0, bmi: 25).parts[RestWhy.bmi], 12);
    });

    test('a broken night, low oxygen and a stressful day each take 12 hours more', () {
      RestNight night(int minutes, int awake, double? oxygen) =>
          (woke: plus(12), minutes: minutes, awake: awake, oxygen: oxygen);
      MuscleRest rest({RestNight? n, RestDay? d, int age = 30}) =>
          MuscleRest(start: end, effort: 0, age: age, nights: [?n], days: [?d]);
      expect(rest(n: night(450, 40, null)).hours, 48);
      expect(rest(n: night(450, 41, null)).parts[RestWhy.sleep], 12);
      expect(rest(n: night(300, 60, null)).parts[RestWhy.sleep], 12, reason: 'short and broken is still one night');
      expect(rest(n: night(450, 50, null), age: 65).parts.containsKey(RestWhy.sleep), isFalse);
      expect(rest(n: night(450, 0, 95)).hours, 48);
      expect(rest(n: night(450, 0, 94.9)).parts[RestWhy.oxygen], 12);
      expect(rest(d: (over: plus(6), protein: null, stress: 50)).hours, 48);
      final tense = rest(d: (over: plus(6), protein: null, stress: 51));
      expect(tense.parts[RestWhy.stress], 12);
      expect(tense.stress, 51);
      expect(tense.protein, isNull);
    });

    test('cardio and sport need a day, two when it was hard', () {
      expect(MuscleRest(start: end, effort: 0, cardio: true, legs: true, minutes: 30).hours, 24);
      expect(MuscleRest(start: end, effort: 2, cardio: true, minutes: 30).parts, {RestWhy.base: 24, RestWhy.work: 24});
      final fast = MuscleRest(start: end, effort: 2, cardio: true, minutes: 75, age: 30, heart: 160);
      expect(fast.parts, {RestWhy.base: 24, RestWhy.long: 12, RestWhy.heart: 24});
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
          nights: [
            for (var k = next(6); k > 0; k--)
              (
                woke: plus(next(140) - 20),
                minutes: next(600),
                awake: next(90),
                oxygen: next(3) == 0 ? null : 88.0 + next(12),
              ),
          ],
          days: [
            for (var k = next(6); k > 0; k--)
              (over: plus(next(140) - 20), protein: next(200).toDouble(), stress: next(3) == 0 ? null : next(100).toDouble()),
          ],
          sets: next(20),
          heart: next(2) == 0 ? null : 80 + next(110),
          age: 14 + next(70),
          bmi: 18.0 + next(16),
        );
        expect(rest.hours, inInclusiveRange(48, 96));
        expect(rest.hours % 12, 0);
        expect(rest.parts[RestWhy.base], 48);
        expect(rest.parts.values.every((h) => h > 0), isTrue);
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
      fit.profile.heightCm = 190;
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

    test('your own body counts: age, weight for your height', () {
      fit.profile
        ..age = 45
        ..heightCm = 175;
      fit.sessions.add(session(end, [(bench, sets(3))], level: 0));
      expect(fit.muscleRests(now: plus(1))['chest']!.parts, {RestWhy.base: 48, RestWhy.age: 12});
      fit.addBodyweight(80);
      expect(fit.bodyMass, closeTo(26.1, 0.05));
      final rest = fit.muscleRests(now: plus(1))['chest']!;
      expect(rest.parts, {RestWhy.base: 48, RestWhy.age: 12, RestWhy.bmi: 12});
      expect(fit.muscleRests(now: plus(1))[bench.secondary.first]!.hours, 72, reason: 'helpers too');
      fit.profile.age = 16;
      expect(fit.bodyMass, 0, reason: 'adult limits are not for a teenager');
    });

    test('what the band says about the workout, the nights and the days', () {
      fit.sessions.add(session(end, [(bench, sets(3)), (named('Dumbbell Bench Press'), sets(5))], level: 0)..hrAvg = 160);
      var rest = fit.muscleRests(now: plus(1))['chest']!;
      expect(rest.parts, {RestWhy.base: 48, RestWhy.long: 12, RestWhy.heart: 12});
      expect((rest.sets, rest.heart), (8, 160));
      expect(fit.restUnknown(rest, now: plus(1)), [RestWhy.sleep, RestWhy.oxygen, RestWhy.stress, RestWhy.food]);
      night(plus(12), 460);
      fit.healthByDay[HealthMetric.spo2] = {HealthMetrics.dayKey(plus(12)): [93.5, 90, 98]};
      fit.healthByDay[HealthMetric.stress] = {HealthMetrics.dayKey(end): [62, 20, 90]};
      rest = fit.muscleRests(now: plus(14))['chest']!;
      expect(rest.parts[RestWhy.oxygen], 12);
      expect(rest.parts[RestWhy.stress], 12);
      expect(rest.parts.containsKey(RestWhy.sleep), isFalse);
      expect((rest.night, rest.oxygen, rest.stress), (460, 93.5, 62));
      expect(rest.hours, 96);
      expect(fit.restUnknown(rest, now: plus(14)), [RestWhy.food]);
    });

    test('a run tires the legs for a day, a walk does not', () {
      final run = kExercises.firstWhere((e) => e.id == 'outdoor-run');
      final walk = kExercises.firstWhere((e) => e.id == 'outdoor-walk');
      LoggedSession moved(Exercise e, int seconds, {int? beats}) =>
          session(end, [(e, [LoggedSet(0, 0, sec: seconds)])], seconds: seconds)..hrAvg = beats;
      fit.sessions.add(moved(run, 1800));
      final rest = fit.muscleRests(now: plus(1))[run.primary]!;
      expect((rest.hours, rest.cardio, rest.minutes), (24, true, 30));
      expect(fit.muscleRests(now: plus(25)), isEmpty);
      fit.sessions
        ..clear()
        ..add(moved(walk, 3600));
      expect(fit.muscleRests(now: plus(1)), isEmpty);
      fit.sessions
        ..clear()
        ..add(moved(run, 300));
      expect(fit.muscleRests(now: plus(1)), isEmpty, reason: 'a five minute warm-up');
      fit.sessions
        ..clear()
        ..add(moved(run, 1800, beats: 90));
      expect(fit.muscleRests(now: plus(1)), isEmpty, reason: 'the heart says it was light');
      fit.sessions
        ..clear()
        ..add(moved(run, 1800, beats: 170));
      expect(fit.muscleRests(now: plus(1))[run.primary]!.hours, 48);
      final football = kExercises.firstWhere((e) => e.id == 'football');
      fit.sessions
        ..clear()
        ..add(moved(football, 5400));
      expect(fit.muscleRests(now: plus(1))['quads']!.parts, {RestWhy.base: 24, RestWhy.long: 12});
    });

    test('protein counts for finished days with real food in them', () {
      fit.profile.heightCm = 190;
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

    test('QA-089i with an own start of the day the food of the evening still counts after midnight', () {
      dayCutoffHour = 4;
      addTearDown(() => dayCutoffHour = 0);
      fit.profile.heightCm = 190;
      fit.addBodyweight(80);
      fit.setNutritionGoals(const NutritionGoals(kcal: 2000, protein: 140));
      fit.sessions.add(session(DateTime(2026, 9, 14, 18), [(bench, sets(3))], level: 0));
      void eat(DateTime at, double kcal, double protein) {
        fit.foodLog.add(FoodEntry(
            id: '$at', at: at, meal: Meal.dinner, name: 'x', per: Macros(kcal: kcal, protein: protein)));
        fit.notifyListeners();
      }

      int hours(DateTime now) => fit.muscleRests(now: now)['chest']!.hours;
      eat(DateTime(2026, 9, 14, 13), 1900, 60);
      expect(hours(DateTime(2026, 9, 15, 1)), 48, reason: 'the day ends at four');
      eat(DateTime(2026, 9, 15, 1, 30), 300, 50);
      expect(hours(DateTime(2026, 9, 15, 5)), 48, reason: '110 g is over 96 g');
      fit.foodLog.removeLast();
      fit.notifyListeners();
      expect(hours(DateTime(2026, 9, 15, 5)), 60);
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

    test('stretching never tires a muscle, ten minutes of cardio do', () {
      final stretch = fit.allExercises.firstWhere((e) => fit.kindOf(e) == 'stretch');
      final stairs = fit.exerciseById(
          fit.addCustomExercise(name: 'Stairs', primary: 'quads', equipment: 'Machine', mode: 'cardio'))!;
      LoggedSession both(int seconds) =>
          session(end, [(stretch, sets(3)), (stairs, [LoggedSet(1, 0, sec: seconds)])], level: 0);
      fit.sessions.add(both(599));
      expect(fit.muscleRests(now: plus(1)), isEmpty);
      fit.sessions
        ..clear()
        ..add(both(600));
      expect(fit.muscleRests(now: plus(1)).keys, ['quads']);
      expect(fit.muscleRests(now: plus(1))['quads']!.hours, 24);
      fit.sessions.single.hrAvg = 95;
      expect(fit.muscleRests(now: plus(1)).keys, ['quads'], reason: 'the average is of the stretching too');
      fit.sessions.single.exercises.last.heart = 95;
      expect(fit.muscleRests(now: plus(1)), isEmpty);
      fit.sessions.single.exercises.last.heart = 172;
      expect(fit.muscleRests(now: plus(1))['quads']!.heart, 172);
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

    test('QA-089j the day is right with an own start of the day too', () {
      dayCutoffHour = 6;
      addTearDown(() => dayCutoffHour = 0);
      final now = DateTime(2026, 12, 23, 9);
      String at(int day, int hour, [int minute = 30]) => restWhen(DateTime(2026, 12, day, hour, minute), now);
      expect(at(24, 2), 'Tonight');
      expect(at(24, 5), 'Tomorrow morning');
      expect(at(25, 1), 'Tomorrow night');
      expect(at(26, 5), 'Saturday morning');
      expect(at(26, 14), 'Saturday afternoon');
      expect(restWhen(DateTime(2026, 12, 23, 20), DateTime(2026, 12, 23, 1)), 'Tomorrow evening');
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
