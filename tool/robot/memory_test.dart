// ignore_for_file: avoid_print, invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'filled.dart';

const seconds = int.fromEnvironment('SECONDS', defaultValue: 60);
const firstSeed = int.fromEnvironment('SEED', defaultValue: 1);

const _workedOut = {'.liveStart', '.live.ex[].s[].am', '.live.ex[].s[].wk', '.live.gd', '.livePaused', '.health.days.restingHr', '.liveSpent', '.profile.since', '.feats.protein', '.feats.steps', '.feats.water'};

bool _skipped(String at) => _workedOut.contains(at.replaceAll(RegExp(r'\[\d+\]'), '[]'));

String? difference(Object? a, Object? b, [String at = '']) {
  if (_skipped(at)) return null;
  if (a is Map && b is Map) {
    for (final k in {...a.keys, ...b.keys}) {
      if (_skipped('$at.$k')) continue;
      if (!a.containsKey(k)) return '$at.$k came back as ${short(b[k])}, was not there';
      if (!b.containsKey(k)) return '$at.$k is gone, was ${short(a[k])}';
      if (difference(a[k], b[k], '$at.$k') case final d?) return d;
    }
    return null;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return '$at had ${a.length}, now ${b.length}: ${short(a)} / ${short(b)}';
    for (var i = 0; i < a.length; i++) {
      if (difference(a[i], b[i], '$at[$i]') case final d?) return d;
    }
    return null;
  }
  return a == b ? null : '$at was ${short(a)}, now ${short(b)}';
}

String short(Object? v) {
  final s = jsonEncode(v);
  return s.length > 90 ? '${s.substring(0, 90)}…' : s;
}

const _takesAway = {
  'workouts': {'pastDelete', 'pastRemove', 'keepTraining'},
  'food': {'foodGone'},
  'weights': {'weightGone'},
  'routines': {'deleteRoutine', 'groupGone'},
  'own exercises': {'ownExerciseGone', 'mergeExercise'},
  'own food': {'ownFoodGone'},
  'recipes': {'recipeGone'},
  'meal prep': {'batchGone'},
  'meal plans': {'mealPlanGone'},
  'measures': {'pressureGone'},
  'places': {'placeGone'},
  'saved plans': <String>{},
};

Map<String, int> _counted() => {
      'workouts': fit.sessions.length + (fit.session?.fromHistory ?? false ? 1 : 0),
      'food': fit.foodLog.length,
      'weights': fit.bodyweight.length,
      'routines': fit.routines.length,
      'own exercises': fit.customExercises.length,
      'own food': fit.foods.length,
      'recipes': fit.recipes.length,
      'meal prep': fit.batches.length,
      'meal plans': fit.mealPlans.length,
      'measures': fit.measures.length,
      'places': fit.places.length,
      'saved plans': fit.savedPlans.length,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('random actions, saved and opened again after each one', () async {
    loadFoods();
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    final found = <String, (int, String)>{};
    final clock = Stopwatch()..start();
    var steps = 0, seed = firstSeed;
    final tried = <String, int>{};
    void say(String what, String about) => found[what] = ((found[what]?.$1 ?? 0) + 1, found[what]?.$2 ?? about);

    while (clock.elapsed.inSeconds < seconds) {
      final r = math.Random(seed++);
      var at = DateTime.now();
      guideNow = () => at;
      fillEverything(seed: seed, course: r.nextBool(), workouts: 12);
      if (r.nextBool()) fit.finishSetup();
      if (r.nextInt(3) == 0) fit.setRotation(true);
      T pick<T>(List<T> all) => all[r.nextInt(all.length)];
      String ex() => r.nextInt(3) == 0 ? pick(kExercises).id : kExercises[r.nextInt(40)].id;
      LoggedSession? past() => fit.sessions.isEmpty ? null : pick(fit.sessions);
      Routine? routine() => fit.routines.isEmpty ? null : pick(fit.routines);
      WorkoutSession? live() => fit.session;
      void inLive(void Function(int e, int s) f) {
        final s = live();
        if (s == null || !s.manual || s.complete || s.exercises.isEmpty) return;
        final e = r.nextInt(s.exercises.length);
        final n = s.exercises[e].sets.length;
        if (n > 0) f(e, r.nextInt(n));
      }

      void inPast(void Function(LoggedSession s, LoggedExercise e, int i) f) {
        final s = past();
        if (s == null || s.exercises.isEmpty) return;
        final e = pick(s.exercises);
        if (e.sets.isNotEmpty) f(s, e, r.nextInt(e.sets.length));
      }

      void inRoutine(void Function(Routine r, String slot) f) {
        final x = routine();
        if (x != null && x.exerciseIds.isNotEmpty) f(x, pick(x.exerciseIds));
      }

      final acts = <String, void Function()>{
        'startRoutine': () { if (live() == null && routine() != null) fit.startRoutine(routine()!); },
        'startPast': () { if (live() == null && routine() != null) fit.startRoutine(routine()!, on: shiftDays(todayDate(), -1 - r.nextInt(9))); },
        'startEmptyPast': () { if (live() != null) return; fit.startWorkout(['chest'], shiftDays(todayDate(), -1 - r.nextInt(9))); fit.trainContinue(); fit.startSession(); },
        'pastStart': () { if (live()?.manual ?? false) fit.setManualStart(r.nextInt(1440)); },
        'pastMinutes': () { if (live()?.manual ?? false) fit.setManualMinutes(r.nextInt(300)); },
        'guideJump': () { if (fit.guide != null) fit.guideJump(r.nextInt(live()!.exercises.length)); },
        'guideSwap': () { if (fit.guide != null) fit.guideSwap(); },
        'guideWeigh': () { if (fit.guide != null) fit.guideWeigh(r.nextBool() ? 1 : -1); },
        'startCourse': () { if (live() == null && fit.courseOn) fit.startCourse(); },
        'courseYes': () { if (fit.courseOn) fit.courseYes(pick(CourseSay.values)); },
        'courseWait': () { if (fit.courseOn) fit.courseWait(pick(CourseWait.values)); },
        'courseSick': () { if (fit.courseOn && r.nextInt(4) == 0) fit.courseSick(); },
        'courseBetter': () { if (fit.courseOn) fit.courseBetter(); },
        'courseAnswer': () { if (live()?.complete ?? false) fit.courseAnswer(r.nextInt(3) - 1); },
        'startWithExercise': () { if (live() == null) fit.startWithExercise(ex()); },
        'toggleSet': () => inLive(fit.toggleSet),
        'toggleSetAgain': () => inLive(fit.toggleSet),
        'setReps': () => inLive((e, s) => fit.setSessionReps(e, s, r.nextInt(30))),
        'setWeight': () => inLive((e, s) => fit.setSessionWeight(e, s, r.nextInt(200) / 2)),
        'setRpe': () => inLive((e, s) => fit.setSessionRpe(e, s, r.nextBool() ? null : 6 + r.nextInt(9) / 2)),
        'setKind': () => inLive((e, s) => fit.setSetKind(e, s, pick(SetKind.values))),
        'setNote': () => inLive((e, s) => fit.setSetNote(e, s, r.nextBool() ? '' : 'Note ${r.nextInt(9)}')),
        'addSet': () => inLive((e, s) => fit.addSet(e)),
        'removeSet': () => inLive(fit.removeSet),
        'duplicateSet': () => inLive(fit.duplicateSet),
        'warmups': () => inLive((e, s) => fit.addWarmupSets(e)),
        'noWarmups': () => inLive((e, s) => fit.removeWarmupSets(e)),
        'addExercise': () { if (live() != null) fit.addExerciseToSession(ex()); },
        'removeExercise': () => inLive((e, s) => fit.removeSessionExercise(e)),
        'swapExercise': () => inLive((e, s) => fit.swapSessionExercise(e, ex())),
        'moveExercise': () => inLive((e, s) => fit.reorderSessionExercise(e, r.nextInt(live()!.exercises.length + 1))),
        'linkExercise': () => inLive((e, s) => fit.toggleSessionLink(e)),
        'pause': () { if (live() != null) fit.toggleSessionPause(); },
        'park': () { if (live() != null) fit.parkSession(); },
        'comeBack': () { if (live() != null) fit.resumeSession(); },
        'rest': () { if (live() != null) fit.startRest(); },
        'skipRest': () { if (live() != null) fit.skipRest(); },
        'guideSkip': () { if (fit.guide != null) fit.guideSkip(); },
        'guidePass': () { if (fit.guide != null) fit.guidePass(); },
        'guideBack': () { if (fit.guide != null) fit.guideBack(); },
        'guideWait': () { if (fit.guide != null) fit.guideWait(15); },
        'guideFewer': () { if (fit.guide != null) fit.guideFewer(r.nextInt(12)); },
        'guideTick': () { at = at.add(Duration(seconds: r.nextInt(50))); if (fit.guide != null) fit.guideTick(); },
        'finish': () { if (live() != null && !live()!.complete) fit.finishSession(); },
        'keepTraining': () { if (live()?.complete ?? false) fit.continueSession(); },
        'leaveSummary': () { if (live()?.complete ?? false) fit.saveAndExit(); },
        'discard': () { if (live() != null && r.nextInt(3) == 0) fit.discardSession(); },
        'openPast': () { if (live() == null && past() != null) fit.resumeLoggedSession(past()!); },
        'pastReps': () => inPast((s, e, i) => fit.setLoggedReps(e, i, r.nextInt(30))),
        'pastWeight': () => inPast((s, e, i) => fit.setLoggedWeight(e, i, r.nextInt(100).toDouble())),
        'pastKind': () => inPast((s, e, i) => fit.setLoggedKind(e, i, pick(SetKind.values))),
        'pastAdd': () => inPast((s, e, i) => fit.addLoggedSet(e)),
        'pastRemove': () => inPast(fit.removeLoggedSet),
        'pastTime': () { if (past() case final s?) fit.setSessionDuration(s, r.nextInt(9000)); },
        'pastName': () { if (past() case final s?) fit.renameSession(s, r.nextBool() ? '' : 'Name ${r.nextInt(9)}'); },
        'pastRate': () { if (past() case final s?) fit.rateSession(s, sleep: r.nextBool(), value: r.nextInt(6)); },
        'pastDelete': () { if (r.nextInt(6) == 0 && past() != null) fit.deleteSession(past()!); },
        'pastToRoutine': () { if (past() case final s?) fit.routineFromLogged(s, 'From past'); },
        'newRoutine': () => fit.createRoutine('R${r.nextInt(99)}'),
        'copyRoutine': () { if (routine() case final x?) fit.duplicateRoutine(x.id); },
        'deleteRoutine': () { if (fit.routines.length > 2 && routine() != null) fit.deleteRoutine(routine()!.id); },
        'archiveRoutine': () { if (routine() case final x?) fit.archiveRoutine(x.id, r.nextBool()); },
        'routineMove': () { if (routine() case final x?) fit.toggleRoutineExercise(x.id, ex()); },
        'routineAlt': () => inRoutine((x, s) => fit.toggleRoutineAlt(x.id, s, ex())),
        'routineSwap': () => inRoutine((x, s) => fit.replaceRoutineExercise(x.id, s, ex())),
        'routineDrop': () => inRoutine((x, s) => fit.removeRoutineExercise(x.id, s)),
        'routineTwice': () => inRoutine((x, s) => fit.addRoutineSlot(x.id, slotExercise(s))),
        'routineLink': () => inRoutine((x, s) => fit.toggleChain(x.id, s)),
        'routineJump': () => inRoutine((x, s) => fit.toggleJump(x.id, s)),
        'routineOrder': () => inRoutine((x, s) => fit.reorderRoutineExercise(x.id, r.nextInt(x.exerciseIds.length), r.nextInt(x.exerciseIds.length))),
        'routineSets': () => inRoutine((x, s) => fit.setRoutineSetCount(x.id, s, 1 + r.nextInt(7))),
        'routinePlan': () => inRoutine((x, s) => fit.setPlannedSets(x.id, s, [for (var i = 0; i < r.nextInt(4); i++) PlannedSet(reps: 5 + i, weightKg: r.nextBool() ? 40 : null, kind: pick(SetKind.values))])),
        'routineRest': () => inRoutine((x, s) => fit.setRoutineRest(x.id, s, r.nextBool() ? null : 90)),
        'routineNote': () => inRoutine((x, s) => fit.setRoutineExerciseNote(x.id, s, r.nextBool() ? '' : 'Slow')),
        'routineSides': () => inRoutine((x, s) => fit.toggleRoutineSides(x.id, s)),
        'routineGroup': () { if (routine() case final x?) fit.setRoutineGroup(x.id, pick(['', 'A', 'B'])); },
        'groupName': () => fit.renameGroup('A', 'C'),
        'groupGone': () => fit.deleteGroup(pick(['A', 'B', 'C'])),
        'planDay': () { if (routine() case final x?) fit.togglePlanDay(1 + r.nextInt(7), x.id); },
        'moveDay': () { if (routine() case final x?) fit.moveRoutineDay(x.id, todayDate(), shiftDays(todayDate(), r.nextInt(4))); },
        'rotation': () => fit.setRotation(r.nextBool()),
        'rotationStep': () { if (routine() case final x?) fit.toggleRotationRoutine(x.id); },
        'rotationRest': fit.addRotationRest,
        'rotationSkip': () { if (fit.rotating) fit.skipRotation(); },
        'savePlan': () => fit.savePlanAs('Plan ${r.nextInt(5)}', empty: r.nextInt(4) == 0),
        'switchPlan': () { if (fit.savedPlans.isNotEmpty) fit.switchPlan(pick(fit.savedPlans).id); },
        'mode': () => fit.setExerciseMode(ex(), pick(['', 'time', 'cardio'])),
        'repsOnly': () => fit.toggleRepsOnly(ex()),
        'assisted': () => fit.toggleAssisted(ex()),
        'sided': () => fit.toggleSidedReps(ex()),
        'eachSide': () => fit.toggleEachSide(ex()),
        'paired': () => fit.togglePaired(ex()),
        'bodyShare': () => fit.setBodyShare(ex(), r.nextBool() ? null : r.nextInt(120)),
        'favorite': () => fit.toggleFavorite(ex()),
        'archiveExercise': () => fit.toggleArchived(ex()),
        'secondary': () => fit.setSecondary(ex(), ['forearm', if (r.nextBool()) 'back']),
        'ownExercise': () => fit.addCustomExercise(name: 'Own ${r.nextInt(99)}', primary: 'chest', equipment: pick(['Bodyweight', 'Barbell'])),
        'ownExerciseGone': () { if (fit.customExercises.isNotEmpty) fit.deleteCustomExercise(pick(fit.customExercises).id); },
        'mergeExercise': () { if (fit.customExercises.isNotEmpty) fit.mergeExerciseInto(pick(fit.customExercises).id, ex()); },
        'nextKg': () => fit.setNextKg(ex(), r.nextInt(100).toDouble()),
        'goal': () => fit.setExerciseGoal(ex(), 50.0 + r.nextInt(100), r.nextBool() ? null : shiftDays(todayDate(), 40)),
        'goalGone': () => fit.clearExerciseGoal(ex()),
        'weight': () => fit.addBodyweight(60 + r.nextInt(300) / 10),
        'weightGone': () { if (fit.bodyweight.length > 1) fit.deleteBodyweight(pick(fit.bodyweight)); },
        'pressure': () => fit.addPressure(110 + r.nextInt(40), 60 + r.nextInt(30), pulse: r.nextBool() ? 60 : null),
        'pressureGone': () { if (fit.measures.isNotEmpty) fit.deleteMeasure(pick(fit.measures)); },
        'dayOff': () => fit.setDayOff(shiftDays(todayDate(), -r.nextInt(20)), pick([null, 'sick', 'travel'])),
        'units': () => fit.setUnits(pick(['kg', 'lb'])),
        'food': () => fit.logFood(fit.foodById('${kLibraryPrefix}egg')!, servings: 1 + r.nextInt(5) / 2, meal: pick([Meal.breakfast, Meal.lunch, Meal.dinner])),
        'quickFood': () => fit.logQuick('Q', Macros(kcal: r.nextInt(900).toDouble(), protein: r.nextInt(50).toDouble())),
        'foodChange': () { if (fit.foodLog.isNotEmpty) fit.updateEntry(pick(fit.foodLog).id, servings: 1 + r.nextInt(8) / 4, meal: pick([null, Meal.lunch])); },
        'foodGone': () { if (fit.foodLog.isNotEmpty) fit.removeEntry(pick(fit.foodLog).id); },
        'foodMove': () { if (fit.foodLog.isNotEmpty) fit.moveEntryToDay(pick(fit.foodLog).id, shiftDays(todayDate(), r.nextInt(5) - 3)); },
        'ownFood': () => fit.saveFood(name: 'F${r.nextInt(99)}', serving: '30 g', macros: const Macros(kcal: 120, protein: 20)),
        'ownFoodGone': () { if (fit.foods.isNotEmpty) fit.deleteFood(pick(fit.foods).id); },
        'recipe': () { if (fit.foodLog.isNotEmpty) fit.saveRecipe('Rec ${r.nextInt(9)}', [pick(fit.foodLog), pick(fit.foodLog)]); },
        'recipeGone': () { if (fit.recipes.isNotEmpty) fit.deleteRecipe(pick(fit.recipes).id); },
        'recipeArchive': () { if (fit.recipes.isNotEmpty) fit.setRecipeArchived(pick(fit.recipes).id, r.nextBool()); },
        'batch': () { if (fit.foodLog.isNotEmpty) fit.saveBatch(name: 'Prep', items: [pick(fit.foodLog)]); },
        'batchEat': () { if (fit.batches.isNotEmpty) fit.logFromBatch(pick(fit.batches), 20.0 + r.nextInt(200)); },
        'batchLeft': () { if (fit.batches.isNotEmpty) fit.setBatchLeft(pick(fit.batches).id, r.nextInt(300).toDouble()); },
        'batchGone': () { if (fit.batches.isNotEmpty) fit.deleteBatch(pick(fit.batches).id); },
        'mealPlan': () => fit.createMealPlan(name: 'MP ${r.nextInt(9)}', fromDay: r.nextBool()),
        'mealPlanDay': () { if (fit.mealPlans.isNotEmpty) fit.setPlanDay(1 + r.nextInt(7), r.nextInt(4) == 0 ? null : pick(fit.mealPlans).id); },
        'mealPlanLog': () { if (fit.mealPlans.isNotEmpty) fit.logPlanDay(pick(fit.mealPlans)); },
        'mealPlanGone': () { if (fit.mealPlans.isNotEmpty) fit.deleteMealPlan(pick(fit.mealPlans).id); },
        'mealSlot': () => fit.addMealSlot('Slot ${r.nextInt(5)}'),
        'water': () => fit.addWater(pick([null, 250, 500])),
        'waterBack': fit.undoWater,
        'fast': () => fit.fasting ? fit.endFast() : fit.startFast(),
        'place': () => fit.addPlace('Gym ${r.nextInt(5)}'),
        'placeGone': () { if (fit.places.isNotEmpty) fit.deletePlace(pick(fit.places).id); },
        'placeActive': () { if (fit.places.isNotEmpty) fit.setActivePlace(pick(fit.places).id); },
        'spot': () => fit.setCourseSpot(pick(['home', 'gym', 'outdoors'])),
        'courseOff': () { if (r.nextInt(5) == 0) fit.setCourseOff(r.nextBool()); },
      };
      final names = acts.keys.toList();
      final trail = <String>[];
      for (var i = 0; i < 160 && clock.elapsed.inSeconds < seconds; i++) {
        final name = pick(names);
        trail.add(name);
        tried[name] = (tried[name] ?? 0) + 1;
        steps++;
        String tail() => 'seed ${seed - 1}, step $i: ${trail.reversed.take(5).toList().reversed.join(' › ')}';
        final had = _counted();
        try {
          acts[name]!();
        } catch (e, st) {
          final where = st.toString().split('\n').where((l) => l.contains('package:gymmane')).take(3).map((l) => l.replaceAll(RegExp(r'^#\d+\s+'), '').trim()).join(' < ');
          say('THROWS $name ${e.runtimeType} ${'$e'.split('\n').first} | $where', tail());
          break;
        }
        final has = _counted();
        for (final what in had.keys) {
          if (has[what]! < had[what]! && !_takesAway[what]!.contains(name)) {
            say('GONE $what after $name', '${had[what]} before, ${has[what]} after | ${tail()}');
          }
        }
        for (var k = 1; k < fit.sessions.length; k++) {
          if (fit.sessions[k].date.isBefore(fit.sessions[k - 1].date)) {
            say('ORDER of past workouts after $name', tail());
            break;
          }
        }
        for (final x in fit.routines) {
          for (final (what, keys) in [('plan', x.plan.keys), ('alts', x.alts.keys), ('jumped', x.jumped)]) {
            if (keys.any((k) => !x.exerciseIds.contains(k))) say('LOOSE $what in a routine after $name', tail());
          }
        }
        for (final b in fit.batches) {
          if (b.leftGrams < -0.01 || b.leftGrams > b.totalGrams + 0.01) say('BATCH left ${b.leftGrams} of ${b.totalGrams} after $name', tail());
        }
        if ([...fit.weeklyPlan.values, ...fit.planExtras.values.expand((v) => v)].any((id) => fit.routineById(id) == null)) {
          say('WEEK names a missing routine after $name', tail());
        }
        if (r.nextInt(4) > 0) continue;
        final before = jsonDecode(jsonEncode(fit.toJson()));
        try {
          fit.loadFromStore(jsonDecode(jsonEncode(before)) as Map<String, dynamic>);
        } catch (e) {
          say('OPENING fails after $name ${e.runtimeType} $e', tail());
          break;
        }
        final opened = _counted();
        for (final what in has.keys) {
          if (opened[what] != has[what]) say('GONE $what after opening', '${has[what]} before, ${opened[what]} after | ${tail()}');
        }
        final after = jsonDecode(jsonEncode(fit.toJson()));
        if (difference(before, after) case final d?) {
          say('LOST ${d.replaceAll(RegExp(r'\[\d+\]'), '[]').split(' ').first}', '$d | ${tail()}');
        }
      }
      if (fit.session != null) {
        fit.session!.complete ? fit.saveAndExit() : fit.discardSession();
      }
      await Future<void>.delayed(Duration.zero);
    }
    guideNow = DateTime.now;
    print('MEMORY $steps actions, ${tried.length} kinds, ${seed - firstSeed} people, ${found.length} kinds of findings');
    for (final e in found.entries.toList()..sort((a, b) => b.value.$1.compareTo(a.value.$1))) {
      print('FOUND ${e.value.$1}x ${e.key} | ${e.value.$2}');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
