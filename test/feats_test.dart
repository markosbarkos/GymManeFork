import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/sleep_night.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/feats_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const push = 'I4hDWkc', knees = 'knee-push-up', pull = 'lBDjFxJ', bench = 'EIeI8Vf', stretch = 'childs-pose';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
    fit.setUnits('kg');
    fit.profile.weightKg = 70;
  });

  tearDown(() {
    if (fit.session != null) fit.discardSession();
    fit.persistNow();
  });

  LoggedSession log(int ago, List<(String, int, double)> moves, {int seconds = 1800, int? course}) {
    final at = shiftDays(todayDate(), -ago).add(const Duration(hours: 12));
    final s = LoggedSession(
      at,
      seconds,
      [
        for (final (id, reps, kg) in moves)
          LoggedExercise(id, id, fit.exerciseById(id)!.primary, [LoggedSet(reps, kg), LoggedSet(reps, kg)]),
      ],
      course: course,
    );
    fit.sessions
      ..add(s)
      ..sort((a, b) => a.date.compareTo(b.date));
    fit.notifyListeners();
    return s;
  }

  test('every achievement has exercises the app knows, and every one of them has a drawing', () {
    for (final ids in [...kFeatMoves.values, ...kFeatLifts.values]) {
      for (final id in ids) {
        expect(fit.exerciseById(id), isNotNull, reason: id);
      }
      expect(fit.exerciseById(ids.first)!.art, isNotEmpty);
    }
    expect({...kFeatMoves.keys, ...kFeatLifts.keys, Feat.workout}, Feat.values.toSet());
    for (final feat in Feat.values) {
      expect(featName(feat.name), isNotEmpty);
      expect(fit.featExercise(feat).art, isNotEmpty);
    }
  });

  test('the steps of a line never end and never go backwards', () {
    for (final line in FeatLine.values) {
      var before = 0, passed = 0;
      for (var have = 0; have < 3000; have++) {
        final next = nextStage(line, have), last = lastStage(line, have), n = stagesPassed(line, have);
        expect(next, greaterThan(have));
        expect(last, lessThanOrEqualTo(have));
        expect(n - passed, last == before ? 0 : 1, reason: '$line at $have');
        (before, passed) = (last, n);
      }
    }
    expect([9, 10, 24, 25, 999, 1000, 1999, 2000].map((n) => lastStage(FeatLine.workouts, n)),
        [0, 10, 10, 25, 750, 1000, 1000, 2000]);
    expect(nextStage(FeatLine.nights, 365), 730);
  });

  test('the first time counts, with its real day, and an easier version does not', () {
    log(9, [(knees, 10, 0)]);
    expect(fit.feats.earned.keys, [Feat.workout]);
    log(5, [(push, 8, 0)]);
    log(2, [(push, 12, 0), (pull, 1, 0)]);
    expect(fit.feats.earned[Feat.workout]!.day, shiftDays(todayDate(), -9).day);
    expect(fit.feats.earned[Feat.pushUp]!.day, shiftDays(todayDate(), -5).day);
    expect(fit.feats.earned[Feat.pullUp]!.day, shiftDays(todayDate(), -2).day);
    expect(fit.featsAhead, isNot(contains(Feat.pushUp)));
    expect(fit.featExercise(Feat.workout).id, knees);
  });

  test('a stretch on a rest day is no workout', () {
    log(1, [(stretch, 1, 0)]);
    expect((fit.feats.workouts, fit.feats.earned.length, fit.featCount), (0, 0, 0));
  });

  test('a lift counts against the body weight of that day', () {
    fit.bodyweight.add(BodyweightEntry(shiftDays(todayDate(), -30), 80));
    fit.bodyweight.add(BodyweightEntry(shiftDays(todayDate(), -3), 72));
    log(10, [(bench, 5, 75)]);
    expect((fit.feats.earned.containsKey(Feat.bench), fit.feats.lifted[Feat.bench]), (false, 75));
    log(1, [(bench, 5, 72)]);
    expect(fit.feats.earned[Feat.bench]!.day, shiftDays(todayDate(), -1).day);
  });

  test('barbell goals only show with a barbell', () {
    expect(fit.featsAhead.toSet().intersection(kFeatLifts.keys.toSet()), isEmpty);
    log(1, [(bench, 5, 40)]);
    expect(fit.featsAhead, containsAll(kFeatLifts.keys));
  });

  test('weeks in a row: this week can still come, a week off is skipped, a missed one starts over', () {
    final start = fit.weekStartOf(todayDate());
    LoggedSession week(int ago) => log(todayDate().difference(shiftDays(start, -7 * ago)).inDays, [(push, 5, 0)]);
    week(1);
    week(2);
    week(3);
    expect((fit.feats.weekRun, fit.feats.weekBest), (3, 3));
    week(5);
    expect((fit.feats.weekRun, fit.feats.weekBest), (3, 3));
    for (var d = 0; d < 7; d++) {
      fit.setDayOff(shiftDays(start, -28 + d), 'sick');
    }
    expect((fit.feats.weekRun, fit.feats.weekBest), (4, 4));
    week(0);
    expect(fit.feats.weekRun, 5);
    expect((fit.featNow(FeatLine.weeks), fit.featNext(FeatLine.weeks)), (5, 8));
  });

  test('a finished part of the course stays, also after starting over', () {
    log(4, [(push, 5, 0)], course: 21);
    expect((fit.feats.partsDone, featName('course:1')), (1, 'Start finished'));
    log(1, [(push, 5, 0)], course: 2);
    expect(fit.feats.partsDone, 1);
  });

  group('days from the band and the food', () {
    void night(int ago, int minutes) {
      final end = shiftDays(todayDate(), -ago).add(const Duration(hours: 7));
      final from = end.subtract(Duration(minutes: minutes));
      fit.healthNights[HealthMetrics.dayKey(end)] =
          SleepNight(start: from, end: end, parts: [(start: from, end: end, stage: SleepStage.light)]);
    }

    test('nights of 7 hours and days of 8,000 steps stay after the app lets go of old days', () {
      for (var i = 1; i <= 8; i++) {
        night(i, i == 3 ? 400 : 430);
        fit.stepsByDay[HealthMetrics.dayKey(shiftDays(todayDate(), -i))] = i.isEven ? 8200 : 6000;
      }
      fit.countFeatDays();
      expect((fit.featHave(FeatLine.nights), fit.featHave(FeatLine.steps)), (7, 4));
      expect(fit.newFeats, {'nights:7'});
      fit.healthNights.clear();
      fit.stepsByDay.clear();
      fit.countFeatDays();
      expect((fit.featHave(FeatLine.nights), fit.featHave(FeatLine.steps)), (7, 4));
    });

    test('a number that is corrected later counts again', () {
      final day = HealthMetrics.dayKey(shiftDays(todayDate(), -1));
      fit.stepsByDay[day] = 9000;
      fit.countFeatDays();
      expect(fit.featHave(FeatLine.steps), 1);
      fit.stepsByDay[day] = 7000;
      fit.countFeatDays();
      expect(fit.featHave(FeatLine.steps), 0);
    });

    test('enough protein today counts, and stops counting when the food is taken off', () {
      final goal = fit.goalsFor(todayDate()).protein;
      final e = FoodEntry(
          id: 'f', at: DateTime.now(), meal: Meal.lunch, name: 'Chicken', per: Macros(kcal: 900, protein: goal + 1));
      fit.foodLog.add(e);
      fit.notifyListeners();
      fit.countFeatDays();
      expect(fit.featHave(FeatLine.protein), 1);
      fit.foodLog.clear();
      fit.notifyListeners();
      fit.countFeatDays();
      expect(fit.featHave(FeatLine.protein), 0);
    });

    test('QA-204 a day with enough protein counts when the next day begins, without opening Progress', () {
      final yesterday = shiftDays(todayDate(), -1), goal = fit.goalsFor(yesterday).protein;
      fit.foodLog.add(FoodEntry(
          id: 'f', at: atClock(yesterday, 13, 0), meal: Meal.lunch, name: 'Chicken', per: Macros(kcal: 900, protein: goal + 1)));
      fit.notifyListeners();
      expect(fit.featHave(FeatLine.protein), 0);
      fit.rollNutritionDay();
      expect(fit.featHave(FeatLine.protein), 1);
    });
  });

  group('what is new', () {
    test('an update does not call everything new, and the next first time is', () {
      log(1, [(push, 8, 0)]);
      final old = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>..remove('feats');
      expect(fit.tryApplyBackup(old), isTrue);
      expect(fit.newFeats, isEmpty);
      log(1, [(pull, 1, 0)]);
      expect(fit.newFeats, {'pullUp'});
      final kept = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      expect(fit.tryApplyBackup(kept), isTrue);
      expect(fit.newFeats, {'pullUp'}, reason: 'it stays new until it was seen');
      fit.seeFeats();
      expect(fit.newFeats, isEmpty);
    });

    test('a first workout on a new phone is new, and starting over makes it new again', () {
      log(0, [(push, 8, 0)]);
      expect(fit.newFeats, {'workout', 'pushUp'});
      fit.seeFeats();
      fit.clearWorkouts();
      expect(fit.newFeats, isEmpty);
      log(0, [(push, 8, 0)]);
      expect(fit.newFeats, {'workout', 'pushUp'});
    });

    test('a deleted workout takes its achievement with it', () {
      final s = log(3, [(pull, 1, 0)]);
      expect(fit.feats.earned.containsKey(Feat.pullUp), isTrue);
      fit.sessions.remove(s);
      fit.notifyListeners();
      expect(fit.feats.earned, isEmpty);
    });
  });

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await wait(tester);
  }

  for (final (size, text) in [(const Size(390, 844), 'normal'), (const Size(320, 568), 'large')]) {
    testWidgets('the page opens from Progress, and is no longer new after that ($text)', (tester) async {
      fit.textSize = text;
      log(1, [(bench, 5, 52), (push, 8, 0)]);
      await show(tester, size);
      fit.goProgress();
      await wait(tester);
      final tile = find.text(t.featsTitle);
      await tester.scrollUntilVisible(tile, 200, scrollable: find.byType(Scrollable).first);
      await wait(tester);
      expect(find.text(t.featsNew(2)), findsOneWidget);
      await tester.tap(tile);
      await wait(tester);
      expect(find.text(t.recapTickFresh), findsAtLeastNWidgets(2));
      expect(find.text(t.featOfWeight('52', '70 kg'), skipOffstage: false), findsOneWidget);
      await tester.tapAt(const Offset(60, 12));
      await wait(tester);
      expect(fit.newFeats, isEmpty);
    });
  }

  testWidgets('a workout says what was a first, and it opens the page', (tester) async {
    await show(tester, const Size(390, 844));
    fit.startPicking();
    fit.togglePick(push);
    fit.startSession();
    while (fit.session != null && !fit.session!.complete) {
      fit.guideSkip();
    }
    await wait(tester);
    expect(find.text(t.featWorkout), findsOneWidget);
    expect(find.text(t.featPushUp), findsOneWidget);
    await tester.tap(find.text(t.featPushUp));
    await wait(tester);
    expect(find.text(t.featsTitle), findsOneWidget);
  });
}
