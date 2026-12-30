import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/measure.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/help_topics.dart';
import 'package:gymmane/screens/pressure_screen.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
  });

  DateTime ago(int days) => shiftDays(todayDate(), -days);

  void trained(Iterable<int> daysAgo, {int? step = 1}) {
    for (final d in daysAgo.toList()..sort((a, b) => b.compareTo(a))) {
      final at = d == 0 ? DateTime.now() : ago(d).add(const Duration(hours: 18));
      fit.sessions.add(LoggedSession(at, 60, [
        LoggedExercise('push-up', 'Push-up', 'chest', [LoggedSet(10, 0)]),
      ], course: step));
    }
    fit.notifyListeners();
  }

  void courseSince(int days, {Iterable<int> free = const [0, 1, 2, 3, 4, 5, 6]}) {
    fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [if (free.contains(d)) (from: 17 * 60, to: 19 * 60)]]));
    fit.toggleSpot('home');
    fit.course = Course(made: ago(days))..due = todayDate();
    fit.notifyListeners();
  }

  group('QA-020 the streak knows the rest days of the course', () {
    test('every second day is a streak', () {
      courseSince(20);
      trained([0, 2, 4, 6]);
      expect(fit.currentStreak, 4);
    });

    test('the longest break the course plans never breaks it, a missed workout does', () {
      courseSince(40);
      trained([0, 4, 8]);
      expect(fit.currentStreak, 3);
      fit.sessions.clear();
      trained([0, 9, 11]);
      expect(fit.currentStreak, 1);
    });

    test('it is still there on a rest day, and gone after a long time', () {
      courseSince(40);
      trained([3, 6]);
      expect(fit.currentStreak, 2);
      fit.sessions.clear();
      trained([8, 10]);
      expect(fit.currentStreak, 0);
    });

    test('with one free day a week, once a week is enough', () {
      courseSince(40, free: [todayDate().weekday - 1]);
      trained([0, 7, 14, 21]);
      expect(fit.currentStreak, 4);
    });

    test('a step with more days a week does not judge the weeks before', () {
      courseSince(60);
      trained([14, 10, 7], step: 2);
      trained([3, 0], step: 95);
      expect(fit.currentStreak, 5);
    });

    test('without a course, or before it began, nothing changed', () {
      trained([0, 2, 4], step: null);
      expect(fit.currentStreak, 1);
      courseSince(0);
      expect(fit.currentStreak, 1);
      courseSince(20);
      expect(fit.currentStreak, 3);
      fit.setCourseOff(true);
      expect(fit.currentStreak, 1);
    });

    test('being sick does not break it, and leaves its days marked', () {
      courseSince(30);
      trained([9, 11]);
      fit.course!.sick = ago(8);
      fit.notifyListeners();
      expect(fit.currentStreak, 2);
      fit.courseBetter();
      expect(fit.currentStreak, 2);
      expect([for (var d = 9; d >= 0; d--) fit.dayOffOn(ago(d))],
          [null, 'sick', 'sick', 'sick', 'sick', 'sick', 'sick', 'sick', 'sick', null]);
    });
  });

  Future<void> show(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what.last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(what.last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('QA-021 a day off can be marked from the past workouts, and taken back', (tester) async {
    for (final size in const [Size(320, 568), Size(390, 844)]) {
      fit.daysOff.clear();
      fit.resetRoute('home');
      final day = todayDate();
      fit.goHistory();
      await show(tester, size: size);
      await tap(tester, find.bySemanticsLabel(RegExp('^${RegExp.escape(t.fullDate(day))}')));
      expect(find.text(t.restDay), findsOneWidget);
      await tap(tester, find.text(t.dayOffMark));
      await tap(tester, find.text(t.dayOffTravel));
      expect(fit.dayOffOn(day), 'travel');
      expect(find.text(t.dayOffTravel), findsOneWidget, reason: 'the day says why it is off');
      expect(find.text(t.restDay), findsNothing);
      await tap(tester, find.text(t.dayOffMark));
      await tap(tester, find.text(t.dayOffTravel));
      expect(fit.dayOffOn(day), isNull);
      await leave(tester);
    }
  });

  testWidgets('QA-021 a day with a workout has no such button', (tester) async {
    trained([0], step: null);
    fit.goHistory();
    await show(tester);
    await tap(tester, find.bySemanticsLabel(RegExp('^${RegExp.escape(t.fullDate(todayDate()))}')));
    expect(find.text(t.dayOffMark), findsNothing);
    await leave(tester);
  });

  test('QA-021 the help answer leads to where days are marked', () {
    helpTopics().firstWhere((h) => h.id == 'dayOff').go!();
    expect(fit.route, 'history');
  });

  testWidgets('QA-022 saved blood pressure can be opened again, and nobody else sees a row for it', (tester) async {
    fit.healthShown.add(HealthMetric.heartRate);
    fit.route = 'health';
    await show(tester);
    expect(find.text(t.healthBloodPressure), findsNothing);
    fit.measures.add(BodyMeasure(DateTime.now(), 'bp', 121, low: 79));
    fit.notifyListeners();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(t.healthBloodPressure), findsOneWidget);
    await tap(tester, find.text(t.healthBloodPressure));
    expect(find.byType(PressureScreen), findsOneWidget);
    await leave(tester);
  });
}
