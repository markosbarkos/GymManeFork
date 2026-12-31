import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/circuit.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];

  setUp(() {
    tzdata.initializeTimeZones();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'canScheduleExactNotifications' ? true : null;
    });
    TrainReminder.instance.enabled = true;
  });

  tearDown(() {
    TrainReminder.instance.enabled = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  int planned() => calls.where((c) => c.method == 'zonedSchedule').length;

  Future<void> plan({int minute = 23 * 60 + 59, bool Function(DateTime day)? rest, int again = 0}) => TrainReminder.instance
      .schedule(minuteOfDay: minute, restOn: rest ?? (_) => false, skipToday: true, againMinutes: again);

  test('QA-039 the same plan is not written twice, a new one is', () async {
    await TrainReminder.instance.cancel();
    await plan();
    expect(planned(), 14);
    calls.clear();
    await plan();
    expect(planned(), 0);
    expect(calls.where((c) => c.method == 'cancel'), isEmpty, reason: 'the old ones stay');
    await plan(minute: 18 * 60);
    expect(planned(), 14);
    calls.clear();
    await plan(minute: 18 * 60, rest: (day) => day.weekday > 5);
    expect(planned(), 14);
    calls.clear();
    await plan(minute: 18 * 60, rest: (day) => day.weekday > 5, again: 60);
    expect(planned(), 28);
    calls.clear();
    await TrainReminder.instance.cancel();
    await plan(minute: 18 * 60, rest: (day) => day.weekday > 5, again: 60);
    expect(planned(), 28, reason: 'after turning it off and on it is planned again');
    await TrainReminder.instance.cancel();
  });

  test('QA-351 a reminder that is off is cancelled once, and again only when that failed', () async {
    var broken = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (broken && call.method == 'cancel') throw PlatformException(code: 'busy');
      return call.method == 'canScheduleExactNotifications' ? true : null;
    });
    await plan();
    calls.clear();
    await TrainReminder.instance.cancel();
    final all = calls.where((c) => c.method == 'cancel').length;
    broken = false;
    calls.clear();
    await TrainReminder.instance.cancel();
    expect((all, calls.length), (14, 28), reason: 'what failed is tried again');
    calls.clear();
    await TrainReminder.instance.cancel();
    expect(calls, isEmpty);
    await plan();
    expect(planned(), 14);
    await TrainReminder.instance.cancel();
  });

  group('the app', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      ProgressReminder.instance.enabled = false;
      fit.resetAllData();
      fit.completeOnboarding();
    });

    testWidgets('QA-039 plans the reminders again when it comes back', (tester) async {
      await tester.pumpWidget(const GymManeApp());
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() async {
        fit.setTrainReminder(23 * 60 + 58);
        await TrainReminder.instance.cancel();
        calls.clear();
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(planned(), greaterThan(0));
        fit.setTrainReminder(null);
        await TrainReminder.instance.cancel();
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    test('QA-069d a circuit counts as trained today, a deleted workout does not', () async {
      Future<int> first() async {
        await TrainReminder.instance.cancel();
        final at = calls.where((c) => c.method == 'zonedSchedule').map((c) => (c.arguments as Map)['scheduledDateTime'] as String);
        final days = at.isEmpty ? -1 : daysBetween(todayDate(), DateTime.parse('${at.first}Z').toLocal());
        calls.clear();
        return days;
      }

      final now = DateTime.now();
      if (now.hour == 23 && now.minute > 56) return;
      fit.setTrainReminder(23 * 60 + 59);
      expect(await first(), 0);
      final done = fit.logCircuit(Circuit('k', 'Mix', steps: [CircuitStep('plank-hold')]),
          [(step: 0, seconds: 40, to: now)], now.subtract(const Duration(minutes: 1)), now)!;
      expect(await first(), 1);
      fit.deleteSession(done);
      expect(await first(), 0);
      fit.setTrainReminder(null);
      await TrainReminder.instance.cancel();
    });

    group('QA-295 the phone follows the course', () {
      final plan = <int, DateTime>{};

      Future<List<DateTime>> planned() async {
        for (var i = 0; i < 100; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        for (final c in calls) {
          final id = (c.arguments as Map?)?['id'];
          if (c.method == 'cancel') plan.remove(id);
          if (c.method == 'zonedSchedule') {
            plan[id as int] = DateTime.parse('${(c.arguments as Map)['scheduledDateTime']}Z').toLocal();
          }
        }
        calls.clear();
        return plan.values.toList()..sort();
      }

      Future<void> matches(String why) async {
        final first = (await planned()).firstOrNull, day = fit.courseNext, minute = fit.courseMinute(day)!;
        expect(first, atClock(day, minute ~/ 60, minute % 60), reason: why);
      }

      FreeWeek free(Iterable<int> days) => FreeWeek([
            for (var d = 0; d < 7; d++) days.contains(d) ? const [(from: 23 * 60 + 50, to: 24 * 60)] : const [],
          ]);

      setUp(() async {
        plan.clear();
        await TrainReminder.instance.cancel();
        fit
          ..toggleSpot('home')
          ..setFreeWeek(free([0, 1, 2, 3, 4, 5, 6]))
          ..finishSetup()
          ..setTrainReminder(19 * 60);
        fit.course!.count = 3;
      });

      tearDown(() async {
        if (fit.session != null) fit.saveAndExit();
        fit.setTrainReminder(null);
        await TrainReminder.instance.cancel();
      });

      Future<void> train(EndWhy? why) async {
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse();
        for (final e in fit.session!.exercises) {
          for (final st in e.sets) {
            st.done = true;
          }
        }
        fit.finishSession();
        await planned();
        if (why == EndWhy.sick) fit.session!.ended = why;
        fit.courseAnswer(0);
      }

      test('after an answer, a wait, new free times and a sick day', () async {
        final now = DateTime.now();
        if (now.hour == 23 && now.minute > 45) return;
        await matches('made');
        fit.courseWait(CourseWait.busy);
        await matches('tomorrow');
        await train(null);
        await matches('answered');
        fit.setFreeWeek(free([(todayDate().weekday + 4) % 7]));
        await matches('other free times');
        fit.courseSick();
        expect(await planned(), isEmpty, reason: 'sick');
        fit.courseBetter();
        await planned();
        fit.setFreeWeek(free([0, 1, 2, 3, 4, 5, 6]));
        await matches('better');
      });

      test('a pause and an end because of sickness are quiet', () async {
        final now = DateTime.now();
        if (now.hour == 23 && now.minute > 45) return;
        fit.setCourseOff(true);
        expect({for (final d in await planned()) (d.hour, d.minute)}, {(19, 0)},
            reason: 'only the reminder for own workouts, at its own time');
        expect(plan.length, 14);
        fit.setCourseOff(false);
        await matches('goes on');
        expect(await planned(), isNotEmpty);
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse()
          ..endGuide(EndWhy.sick);
        expect(await planned(), isEmpty, reason: 'before the first set');
        fit.courseBetter();
        await train(EndWhy.sick);
        expect(await planned(), isEmpty, reason: 'at the end');
      });

      test('QA-405 with the course paused the usual days of own workouts count', () async {
        for (final ago in [7, 14, 21, 9, 16, 23]) {
          fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: ago)), 1800,
              [LoggedExercise('I4hDWkc', 'x', 'chest', [LoggedSet(10, 0)])]));
        }
        fit
          ..smartReminder = true
          ..setCourseOff(true);
        final days = {for (final d in await planned()) d.weekday};
        expect(days, {for (final ago in [7, 9]) shiftDays(todayDate(), -ago).weekday});
        fit.smartReminder = false;
      });

      test('QA-406 rings on the day of the course also after an own workout, not while one runs', () async {
        final now = DateTime.now();
        if (now.hour == 23 && now.minute > 45) return;
        fit.sessions.add(LoggedSession(now, 60, [LoggedExercise('I4hDWkc', 'x', 'chest', [LoggedSet(10, 0)])]));
        fit.persistNow();
        fit.syncTrainReminder();
        expect(dayOf((await planned()).first), todayDate(), reason: 'the course is not done yet');
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse();
        expect(dayOf((await planned()).first), isNot(todayDate()), reason: 'it runs');
        fit.parkSession();
        fit.syncTrainReminder();
        expect(dayOf((await planned()).first), isNot(todayDate()), reason: 'it waits');
        fit.discardSession();
        expect(dayOf((await planned()).first), todayDate(), reason: 'it was thrown away');
        await train(null);
        expect(dayOf((await planned()).first), isNot(todayDate()), reason: 'done');
      });

      WorkoutSession own({DateTime? last, int sets = 1}) => WorkoutSession()
        ..exercises = [
          for (final id in ['I4hDWkc', 'A9qxk2F', 'towel-row', '6YUfHPL', '9E25EOx', 'single-leg-glute-bridge'])
            SessionExercise(id, id, fit.exerciseById(id)!.primary,
                [for (var i = 0; i < sets; i++) SessionSet(20, 0, last != null)]),
        ]
        ..lastDoneAt = last;

      test('QA-449 a forgotten own workout does not silence the day, one of today does', () async {
        final now = DateTime.now();
        if (now.hour == 23 && now.minute > 45) return;
        for (final (days, paused, rings) in [(3, true, true), (1, true, true), (null, true, true), (0, true, false), (3, false, false)]) {
          fit
            ..session = own(last: days == null ? null : now.subtract(Duration(days: days, minutes: days == 0 ? 0 : 1)))
            ..sessionPaused = paused;
          fit.syncTrainReminder();
          final first = dayOf((await planned()).first);
          expect(first == todayDate(), rings, reason: 'last set $days days ago, paused $paused');
          fit.discardSession();
          expect(dayOf((await planned()).first), todayDate());
        }
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse();
        fit.session!.lastDoneAt = now.subtract(const Duration(days: 3));
        fit
          ..sessionPaused = true
          ..syncTrainReminder();
        expect(dayOf((await planned()).first), isNot(todayDate()), reason: 'a workout of the course waits');
      });

      test('QA-450 after "Yes" or "A few more hours" a hard own workout moves the phone and Home together', () async {
        if (DateTime.now().hour >= 20) return;
        for (final wait in [false, true]) {
          fit
            ..sessions.clear()
            ..courseYes(CourseSay.normal);
          if (wait) fit.courseWait(CourseWait.later);
          await matches('before');
          expect(fit.courseNext, todayDate());
          fit.session = own(last: DateTime.now(), sets: 5);
          fit
            ..finishSession()
            ..saveAndExit();
          expect((fit.courseDay, fit.courseNext.isAfter(todayDate())), (CourseDay.rest, true), reason: 'wait $wait');
          await matches('after, wait $wait');
        }
      });

      test('QA-452 "A few more hours" rings at that time on a day off too, any other day off stays quiet', () async {
        if (DateTime.now().hour >= 20) return;
        fit.setDayOff(todayDate(), 'travel');
        fit.setDayOff(shiftDays(todayDate(), 3), 'travel');
        expect(dayOf((await planned()).first), isNot(todayDate()));
        fit
          ..courseYes(CourseSay.normal)
          ..courseWait(CourseWait.later);
        final all = await planned();
        expect(all.first, fit.course!.askAt);
        expect(all.map(dayOf), isNot(contains(shiftDays(todayDate(), 3))));
        await matches('later today');
        fit.courseWait(CourseWait.busy);
        expect(dayOf((await planned()).first), isNot(todayDate()), reason: 'moved to another day');
      });

      test('"A few more hours" rings at that time', () async {
        if (DateTime.now().hour >= 20) return;
        fit
          ..courseYes(CourseSay.normal)
          ..courseWait(CourseWait.later);
        expect((await planned()).first, fit.course!.askAt);
        await matches('later today');
      });
    });

    testWidgets('QA-299c Home changes by itself when the time to ask has come', (tester) async {
      fit
        ..toggleSpot('home')
        ..finishSetup();
      fit.course!
        ..count = 3
        ..askAt = DateTime.now().add(const Duration(seconds: 30));
      if (dayOf(fit.course!.askAt!) != todayDate()) return;
      await tester.pumpWidget(const GymManeApp());
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.laterToday), findsOneWidget);
      fit.course!.askAt = DateTime.now().subtract(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 40));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(t.laterToday), findsNothing);
      expect(find.text(t.trainToday), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('QA-040 a save that fails is said, once until it works again', (tester) async {
      await tester.pumpWidget(const GymManeApp());
      await tester.pump(const Duration(seconds: 1));
      Store.instance.troubled.value = true;
      var said = false;
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 200));
        said |= find.textContaining(t.saveTrouble, findRichText: true).evaluate().isNotEmpty;
      }
      expect(said, isTrue);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      fit.toggleMiniBody();
      await tester.pump(const Duration(seconds: 1));
      expect(Store.instance.troubled.value, isFalse, reason: 'the next save worked');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
