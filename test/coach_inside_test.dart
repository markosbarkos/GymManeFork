import 'dart:async';
import 'dart:convert';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';
import 'package:gymmane/widgets/guide_art.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

DateTime now = DateTime.now();

class Written extends InMemorySharedPreferencesStore {
  Written() : super.empty();
  int times = 0;

  @override
  Future<bool> setValue(String type, String key, Object value) {
    if (key.endsWith('gymmane_v1')) times++;
    return super.setValue(type, key, value);
  }
}

void person({bool bySets = true}) {
  fit.resetAllData();
  fit
    ..guided = true
    ..completeOnboarding()
    ..setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 0, to: 1440)]]))
    ..toggleSpot('home')
    ..setBySets(bySets)
    ..makeCourse();
  fit.course!.due = todayDate();
}

Future<void> pass(WidgetTester tester, int ms) {
  now = now.add(Duration(milliseconds: ms));
  return tester.pump(Duration(milliseconds: ms));
}

Future<void> until(WidgetTester tester, bool Function(GuideClock g) there) async {
  for (var i = 0; i < 60 && fit.guide != null && !there(fit.guide!); i++) {
    fit.guideSkip();
    await pass(tester, 100);
  }
  expect(fit.guide != null && there(fit.guide!), isTrue);
}

Future<void> leave(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  fit.resetAllData();
  await tester.pump(const Duration(seconds: 5));
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    now = DateTime.now();
    guideNow = () => now;
  });

  tearDown(() => guideNow = DateTime.now);

  group('the clock of a workout', () {
    Future<int> beats(WidgetTester tester, int seconds) async {
      var n = 0;
      void count() => n++;
      fit.clock.addListener(count);
      for (var i = 0; i < seconds * 20; i++) {
        await pass(tester, 50);
      }
      fit.clock.removeListener(count);
      return n;
    }

    testWidgets('QA-341 moves the page once a second, by time and by sets, and never when paused', (tester) async {
      for (final bySets in [false, true]) {
        person(bySets: bySets);
        fit.startCourse();
        await until(tester, (g) => g.phase == Phase.work && g.counted == bySets);
        await pass(tester, 300);
        final set = fit.guide;
        expect(await beats(tester, 8), inInclusiveRange(7, 9));
        expect(identical(fit.guide, set), isTrue);
        fit.toggleSessionPause();
        expect(await beats(tester, 5), 0);
        fit.toggleSessionPause();
        expect(await beats(tester, 5), inInclusiveRange(4, 6));
        fit.discardSession();
      }
      await leave(tester);
    });

    testWidgets('QA-341 goes on after a beat that failed', (tester) async {
      person(bySets: false);
      fit.startCourse();
      await until(tester, (g) => g.phase == Phase.work);
      final s = fit.session!, at = s.currentIndex, failed = <Object>[];
      runZonedGuarded(() {
        fit
          ..toggleSessionPause()
          ..toggleSessionPause();
      }, (e, _) => failed.add(e));
      s.currentIndex = 99;
      now = now.add(Duration(milliseconds: fit.guide!.leftMs));
      await tester.pump(const Duration(seconds: 1));
      expect(failed.single, isRangeError);
      s.currentIndex = at;
      final set = fit.guide;
      await pass(tester, 1100);
      expect(identical(fit.guide, set), isFalse);
      await leave(tester);
    });

    testWidgets('QA-341 a phone clock that is set back does not make a set longer', (tester) async {
      person(bySets: false);
      fit.startCourse();
      await until(tester, (g) => g.phase == Phase.work);
      final set = fit.guide!, left = set.left;
      now = now.subtract(const Duration(minutes: 5));
      expect(await beats(tester, 4), inInclusiveRange(3, 5));
      expect(identical(fit.guide, set), isTrue);
      expect(set.left, inInclusiveRange(left - 5, left - 3));
      await leave(tester);
    });
  });

  group('what is kept over a restart', () {
    void again([void Function(Map<String, dynamic> data)? change]) {
      final data = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      change?.call(data);
      fit
        ..resetAllData()
        ..loadFromStore(data);
    }

    void finishedOver(Duration ago) {
      person();
      fit.startCourse();
      for (var i = 0; i < 200 && fit.session?.complete == false; i++) {
        fit.guideSkip();
      }
      expect(fit.session!.complete, isTrue);
      again((data) {
        final was = shiftDays(todayDate(), -1), open = (data['course'] as Map)['open'] as Map;
        (open['cr'] as Map)['d'] = was.toIso8601String();
        open['ld'] = DateTime.now().subtract(ago).toIso8601String();
      });
    }

    test('QA-342 a workout that ended after midnight still asks how it was when the app was closed', () {
      finishedOver(const Duration(minutes: 10));
      expect((fit.session?.complete, fit.route, fit.course!.count), (true, 'session', 0));
      fit.courseAnswer(-1);
      expect((fit.session, fit.course!.count, fit.sessions.single.felt), (null, 1, -1));
    });

    test('QA-342 a question of the evening before is closed without an answer', () {
      finishedOver(const Duration(hours: 8));
      expect((fit.session, fit.course!.count, fit.sessions.single.felt), (null, 1, null));
    });

    test('QA-343 a set that was left halfway over night never lasts a day', () {
      person();
      fit.setBySets(false);
      for (final ended in [true, false]) {
        fit.startWithExercise('side-plank-hold');
        for (var i = 0; i < 9 && fit.guide!.phase != Phase.turn; i++) {
          now = now.add(const Duration(seconds: 20));
          fit.guideSkip();
        }
        fit.guideSkip();
        fit.guideSkip();
        expect((fit.guide!.phase, fit.guide!.side), (Phase.work, 1));
        now = now.add(const Duration(seconds: 7));
        fit.toggleSessionPause();
        final stopped = now;
        now = now.add(const Duration(hours: 30));
        if (ended) {
          fit.finishSession();
        } else {
          fit.toggleSessionPause();
          now = now.add(const Duration(seconds: 9));
          fit.guideSkip();
        }
        final set = fit.session!.exercises.first.sets.first, span = set.span!;
        expect(set.done, isTrue);
        expect(span.to.difference(span.from).inSeconds, inInclusiveRange(5, 90));
        if (ended) expect(span.to.isAfter(stopped), isFalse, reason: 'the time when it was done, not when it was closed');
        fit.session!.complete ? fit.saveAndExit() : fit.discardSession();
        now = DateTime.now();
      }
    });

    test('QA-344 a place that was switched off gets its own things back', () {
      person();
      fit
        ..toggleItem('home', 'mat')
        ..toggleItem('home', 'dumb');
      final own = {...fit.gear['home']!};
      fit.toggleSpot('home');
      expect(fit.spots, isEmpty);
      again();
      again();
      fit.toggleSpot('home');
      expect(fit.gear['home'], own);
      expect(fit.coachJson()!.containsKey('had'), isFalse);
    });
  });
}
