import 'dart:async';
import 'dart:convert';

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/figure_view.dart';

DateTime now = DateTime.now();

int written = 0;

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
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  setUpAll(() async {
    messenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/shared_preferences'), (call) async {
      if (call.method.startsWith('getAll')) return <String, Object>{};
      if ((call.arguments as Map)['key'] == 'flutter.gymmane_v1') written++;
      return true;
    });
    await Store.instance.init();
  });

  setUp(() {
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

  group('what a workout writes', () {
    Future<void> open(WidgetTester tester) async {
      person(bySets: false);
      fit.course!.learned.addAll([for (final m in fit.courseToday()) m.ex.id]);
      await Store.instance.save(fit.toJson());
      await tester.pumpWidget(const GymManeApp());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pass(tester, 1000);
      written = 0;
    }

    Map<String, dynamic> saved() => Store.decodeState(Store.instance.saved);

    testWidgets('QA-347 a phase that finishes nothing is not written while the app is in front', (tester) async {
      await open(tester);
      fit.startCourse();
      await until(tester, (g) => g.phase == Phase.rest);
      await pass(tester, 1000);
      final before = written;
      expect(((saved()['live'] as Map)['gd'] as Map)['p'], Phase.rest.index);
      await until(tester, (g) => g.phase == Phase.work);
      await pass(tester, 1000);
      expect(written, before);
      fit.guideSkip();
      await pass(tester, 1000);
      expect(written, before + 1);
      await leave(tester);
    });

    testWidgets('QA-347 leaving the app in a set writes that set, once', (tester) async {
      await open(tester);
      fit.startCourse();
      await until(tester, (g) => g.phase == Phase.rest);
      await until(tester, (g) => g.phase == Phase.work);
      await pass(tester, 1000);
      await pass(tester, 5000);
      written = 0;
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
        tester.binding.handleAppLifecycleStateChanged(s);
        await tester.pump();
      }
      expect(written, 1);
      final clock = (saved()['live'] as Map)['gd'] as Map;
      expect((clock['p'], clock['l'] as int < (clock['s'] as int) * 1000 - 4000), (Phase.work.index, true));
      for (var i = 0; i < 200 && fit.guide!.phase == Phase.work; i++) {
        await pass(tester, 500);
      }
      await pass(tester, 1000);
      expect(((saved()['live'] as Map)['gd'] as Map)['p'], fit.guide!.phase.index);
      for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await leave(tester);
    });

    testWidgets('QA-347 the app killed in front in a set comes back before that set, with every finished set', (tester) async {
      await open(tester);
      fit.startCourse();
      await until(tester, (g) => g.phase == Phase.rest);
      await pass(tester, 1000);
      await until(tester, (g) => g.phase == Phase.work);
      await pass(tester, 3000);
      final at = (fit.session!.currentIndex, fit.guide!.set), kept = saved();
      int done() => fit.session!.exercises.fold(0, (n, e) => n + e.sets.where((st) => !st.open).length);
      final had = done();
      fit
        ..resetAllData()
        ..loadFromStore(kept);
      expect((fit.session!.currentIndex, fit.guide!.set, done(), fit.sessionPaused, fit.route), (at.$1, at.$2, had, true, 'session'));
      fit.toggleSessionPause();
      expect(fit.guide!.running, isTrue);
      await leave(tester);
    });

    test('QA-347 the same data is written only once, and again when an older save is still on its way', () async {
      person();
      await fit.persistNow();
      written = 0;
      await fit.saveChanges();
      expect(written, 0);
      fit.units = 'lb';
      expect(await fit.saveChanges(), isTrue);
      expect(written, 1);
      fit.units = 'kg';
      final first = fit.saveChanges();
      fit.units = 'lb';
      expect(await Future.wait([first, fit.saveChanges()]), [true, true]);
      expect(written, 3);
      expect(Store.decodeState(Store.instance.saved)['units'], 'lb');
    });
  });

  group('what a workout draws', () {
    Future<({int frames, int words, int drawings})> look(WidgetTester tester, {int frames = 240}) async {
      var drawn = 0, words = 0, drawings = 0;
      debugProfilePaintsEnabled = true;
      debugOnProfilePaint = (r) {
        if (r is RenderParagraph) words++;
        if (r is RenderCustomPaint && r.painter.runtimeType.toString() == '_GuidePainter') drawings++;
      };
      for (var i = 0; i < frames; i++) {
        now = now.add(const Duration(microseconds: 8333));
        await tester.binding.delayed(const Duration(microseconds: 8333));
        if (!SchedulerBinding.instance.hasScheduledFrame) continue;
        drawn++;
        await tester.pump();
      }
      debugOnProfilePaint = null;
      debugProfilePaintsEnabled = false;
      return (frames: drawn, words: words, drawings: drawings);
    }

    Future<void> open(WidgetTester tester, {required bool bySets, bool calm = false}) async {
      await tester.runAsync(Figures.load);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(412, 892);
      addTearDown(tester.view.reset);
      person(bySets: bySets);
      if (calm) fit.setCalmMotion(true);
      await tester.pumpWidget(const GymManeApp());
      fit.startCourse();
      await until(tester, (g) => g.phase == Phase.work);
      await pass(tester, 1500);
    }

    testWidgets('QA-348 the bars of a workout by time do not paint the whole page again', (tester) async {
      await open(tester, bySets: false);
      final seen = await look(tester);
      expect(seen.drawings, greaterThan(50));
      expect(seen.words, lessThan(80));
      await leave(tester);
    });

    testWidgets('QA-348 by sets with calm motion nothing is drawn between two taps', (tester) async {
      await open(tester, bySets: true, calm: true);
      expect((await look(tester)).frames, lessThan(8));
      final still = tester.widget<CustomPaint>(
          find.byWidgetPredicate((w) => w is CustomPaint && w.painter.runtimeType.toString() == '_GuidePainter'));
      expect(still.painter, isNotNull);
      fit.setCalmMotion(false);
      await pass(tester, 100);
      expect((await look(tester)).drawings, greaterThan(50));
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pass(tester, 100);
      expect((await look(tester)).frames, lessThan(8), reason: 'the phone can switch motion off in a set');
      await leave(tester);
    });

    testWidgets('QA-349 a hold is drawn 30 times a second once it stands, a moving one as often as the screen can', (tester) async {
      await tester.runAsync(Figures.load);
      final view = FigureView(Figures.ready!);
      int drawn(double rate, {required bool slow}) =>
          [for (var i = 0; i < rate * 2; i++) if (view.turn(rate, slow: slow)) i].length;
      for (final rate in [60.0, 90.0, 120.0]) {
        expect(drawn(rate, slow: true), inInclusiveRange(58, 62));
        expect(drawn(rate, slow: false), rate * 2);
      }
      expect(drawn(24, slow: true), 48);
    });
  });

  group('what is worked out again', () {
    test('QA-350 the days of the food log follow every change, also without a new length', () {
      fit.resetAllData();
      final noon = DateTime.now().copyWith(hour: 12, minute: 0), night = noon.copyWith(hour: 2);
      FoodEntry food(String id, DateTime at, {int kcal = 100}) =>
          FoodEntry(id: id, at: at, meal: Meal.lunch, name: id, per: Macros(kcal: kcal.toDouble()));
      final today = dayOf(noon);
      fit.foodLog.addAll([food('a', noon), food('b', noon)]);
      fit.notifyListeners();
      expect(fit.totalOn(today).kcal, 200);
      fit.foodLog[1] = food('c', night, kcal: 500);
      fit.notifyListeners();
      expect([for (final e in fit.entriesOn(today)) e.id], ['c', 'a']);
      expect(fit.totalOn(today).kcal, 600);
      dayCutoffHour = 4;
      addTearDown(() => dayCutoffHour = 0);
      fit.notifyListeners();
      expect((fit.totalOn(today).kcal, fit.totalOn(shiftDays(today, -1)).kcal), (100, 500));
      fit.foodLog.removeAt(0);
      fit.notifyListeners();
      expect(fit.totalOn(today).kcal, 0);
      fit.foodLog.clear();
    });

    test('QA-354 the newest weight is found again after every change', () {
      fit.resetAllData();
      expect(fit.knownWeightKg, isNull);
      fit.addBodyweight(80);
      expect(fit.latestBodyweight!.kg, 80);
      fit.bodyweight.insert(0, BodyweightEntry(DateTime.now().add(const Duration(hours: 1)), 75));
      expect(fit.latestBodyweight!.kg, 75);
      fit.bodyweight.removeAt(0);
      fit.addBodyweight(82);
      expect(fit.latestBodyweight!.kg, 82);
      fit.deleteBodyweight(fit.bodyweight.last);
      expect((fit.latestBodyweight!.kg, fit.knownWeightKg), (80, 80));
    });

    test('QA-352 one plan of the coach asks for the readiness of the day once', () {
      final own = _Asked();
      own
        ..guided = true
        ..completeOnboarding()
        ..toggleSpot('home')
        ..makeCourse();
      own.course!.step = 30;
      expect(own.courseMoves().length, greaterThan(5));
      expect(own.asked, 1);
      expect(own.courseLight, isFalse);
      expect(own.asked, 1, reason: 'kept until something changes');
      own.persistNow();
      expect(own.courseLight, isFalse);
      expect(own.asked, 2);
    });
  });
}

class _Asked extends FitState {
  int asked = 0;

  @override
  ReadyToday? readyAt(DateTime at) {
    asked++;
    return super.readyAt(at);
  }
}
