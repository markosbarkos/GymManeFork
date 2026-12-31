import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph, RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/body_rulers.dart';
import 'package:gymmane/widgets/celebration.dart';
import 'package:gymmane/widgets/guide_kit.dart';
import 'package:gymmane/widgets/look_kit.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const evening = [(from: 17 * 60, to: 19 * 60)];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit
      ..resetAllData()
      ..completeOnboarding()
      ..setUnits('kg')
      ..setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) evening]))
      ..toggleSpot('home')
      ..toggleItem('home', 'bar')
      ..finishSetup()
      ..goHome();
  });

  tearDown(() {
    if (fit.session != null) fit.discardSession();
    guideNow = DateTime.now;
    fit
      ..resetRoute('home')
      ..resetAllData()
      ..persistNow();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(tester.takeException(), isNull);
  }

  Future<void> show(WidgetTester tester, [Size size = const Size(412, 892)]) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    if (fit.session != null) fit.discardSession();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    expect(what, findsAtLeastNWidgets(1));
    await Scrollable.maybeOf(tester.element(what.first))
        ?.position
        .ensureVisible(tester.renderObject(what.first), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(what.first);
    await settle(tester);
  }

  void step(int n, {int? best}) {
    fit.course!
      ..step = n
      ..best = best ?? n
      ..count = n
      ..due = todayDate();
    for (final m in fit.courseStepMoves(n)) {
      fit.course!.learned.add(m.ex.id);
    }
    fit.notifyListeners();
  }

  void work(bool Function() there) {
    for (var i = 0; i < 400 && !there(); i++) {
      final g = fit.guide!;
      g.counted || g.phase != Phase.work ? fit.guideSkip() : fit.guidePass();
    }
    expect(there(), isTrue);
  }

  testWidgets('QA-321 "I did fewer" is there for push-ups too, in the course only', (tester) async {
    fit.startCourse();
    work(() => fit.guide!.phase == Phase.work && fit.guide!.counted);
    await show(tester);
    final e = fit.currentExercise!;
    expect(fit.takesWeight(e.id), isFalse);
    await tap(tester, find.text('I did fewer'));
    expect(find.text('How many did you do?'), findsOneWidget);
    final aim = e.sets.first.aim!;
    await tap(tester, find.text('Save'));
    expect((e.sets.first.done, e.sets.first.reps), (true, aim - 1));
    fit
      ..discardSession()
      ..startPicking()
      ..togglePick(e.id)
      ..startSession();
    await settle(tester);
    work(() => fit.guide!.phase == Phase.work);
    await settle(tester);
    expect(find.text('I did fewer'), findsNothing);
    await close(tester);
  });

  testWidgets('QA-322 a hold in a workout by sets has Pause and Skip, the reps keep Continue', (tester) async {
    fit.startCourse();
    work(() => fit.guide!.phase == Phase.work && fit.guide!.counted);
    await show(tester);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsFill.skipForward), findsNothing);
    work(() => fit.guide!.phase == Phase.work && !fit.guide!.counted);
    await settle(tester);
    expect(find.text('Continue'), findsNothing);
    final hold = fit.guideSet!;
    await tap(tester, find.byIcon(PhosphorIconsFill.pause));
    expect((fit.sessionPaused, hold.open), (true, true), reason: 'the big button no longer ends the hold');
    await tap(tester, find.byIcon(PhosphorIconsFill.play));
    expect(find.byIcon(PhosphorIconsFill.skipForward), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-322 one heavy move in a workout by time leaves the timed sets their Pause', (tester) async {
    fit
      ..setBySets(false)
      ..startPicking()
      ..togglePick('I4hDWkc')
      ..togglePick('EIeI8Vf')
      ..startSession();
    expect([for (final e in fit.session!.exercises) fit.goesBySets(e.id)], [false, true]);
    work(() => fit.guide!.phase == Phase.work);
    await show(tester);
    expect(find.text('Continue'), findsNothing);
    expect(find.byIcon(PhosphorIconsFill.skipForward), findsOneWidget);
    work(() => fit.guide!.phase == Phase.work && fit.guide!.counted);
    await settle(tester);
    expect(find.text('Continue'), findsOneWidget);
    await close(tester);
  });

  test('QA-323 the glute bridge of the course is a set, not a warm-up', () {
    fit.startCourse();
    work(() => fit.currentExercise!.name == 'Glute Bridge' && fit.guide!.phase == Phase.work);
    final e = fit.currentExercise!;
    expect(guideLine(fit.guide!, e, fit.session!.currentIndex), 'Set 1 of 1');
    e.sets.first.kind = SetKind.warmup;
    expect(guideLine(fit.guide!, e, fit.session!.currentIndex), 'Warm-up');
  });

  testWidgets('QA-323 a real warm-up in front is called so in the list, and is not counted as a move', (tester) async {
    fit.startCourse();
    fit.session!.exercises.first.sets.first.kind = SetKind.warmup;
    fit.startGuide();
    await show(tester);
    expect(find.text('Warm-up 1 of 1'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('More options'));
    final list = find.byType(SheetScroll);
    expect(find.descendant(of: list, matching: find.text('Warm-up')), findsOneWidget);
    expect(find.descendant(of: list, matching: find.textContaining('0 of 0')), findsNothing);
    Navigator.of(tester.element(list)).pop();
    await settle(tester);
    work(() => fit.currentExercise == fit.session!.exercises[2] && fit.guide!.phase == Phase.work);
    await settle(tester);
    expect(find.text('Exercise 2 of 4'), findsOneWidget, reason: 'as many as the card on Home said');
    fit.endGuide(EndWhy.just);
    await settle(tester);
    expect(find.text('move'), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-324 the confetti of the finish page ends with that page', (tester) async {
    fit.startCourse();
    work(() => fit.session!.complete);
    await show(tester);
    expect(find.text('How was it?'), findsOneWidget);
    expect(find.byType(Confetti).evaluate().length + find.byType(Snowfall).evaluate().length, 1);
    await tap(tester, find.text('Just right'));
    expect(fit.route, 'home');
    expect(find.byType(Confetti).evaluate().length + find.byType(Snowfall).evaluate().length, 0);
    await close(tester);
  });

  testWidgets('QA-325 after a long break the course page shows what was done before', (tester) async {
    step(35);
    fit.course!
      ..missed(40, DateTime.now())
      ..due = todayDate();
    fit.openCourse();
    await show(tester);
    expect((fit.course!.step, fit.course!.best), (15, 35));
    expect(find.text('0 of 1 workout done'), findsOneWidget);
    expect(find.text('Done before'), findsAtLeastNWidgets(3));
    expect(find.textContaining('New move'), findsNothing);
    final moves = [for (final m in fit.courseStepMoves(16)) m.ex.name];
    await tap(tester, find.text(moves[3]));
    expect(find.textContaining('16. '), findsOneWidget);
    expect(find.descendant(of: find.byType(AppSheet), matching: find.text('Done before')), findsOneWidget);
    expect(find.descendant(of: find.byType(AppSheet), matching: find.textContaining('New move')), findsNothing);
    await close(tester);
  });

  testWidgets('QA-326 easy, normal and harder say what they really do', (tester) async {
    List<int> sets(CourseSay how) => [
          for (final e in fit.coursePlan(say: how).exercises)
            if (e.sets.any((st) => st.counts)) e.sets.where((st) => st.counts).length,
        ];
    String all(CourseSay how) => [for (final e in fit.coursePlan(say: how).exercises) doseOf(e)].join(',');
    for (final (n, age) in [(1, 30), (5, 30), (7, 30), (7, 70)]) {
      fit.updateProfile(birthday: DateTime(todayDate().year - age, 1, 1));
      step(n);
      fit.course!.eases.clear();
      final normal = sets(CourseSay.normal), easy = sets(CourseSay.easy), hard = sets(CourseSay.hard);
      await show(tester);
      await tap(tester, find.text('Yes'));
      bool says(String what) => find.text(what).evaluate().isNotEmpty;
      expect(says('Go normal'), isTrue);
      expect(says('Go easy'), all(CourseSay.easy) != all(CourseSay.normal), reason: '$n $age');
      expect(says('A little harder'), all(CourseSay.hard) != all(CourseSay.normal), reason: '$n $age');
      if (says('One set each')) expect((easy.toSet().single, normal.any((x) => x > 1)), (1, true), reason: '$n $age');
      if (says('One more set each')) expect(hard, [for (final x in normal) x + 1], reason: '$n $age');
      await close(tester);
    }
  });

  testWidgets('QA-327 the reminder says when it really rings', (tester) async {
    await tester.runAsync(loadFonts);
    fit.setTrainReminder(19 * 60);
    fit.route = 'preferences/alerts';
    await show(tester);
    expect(find.text('Free times'), findsOneWidget);
    expect(find.text('7:00 PM'), findsNothing);
    await tap(tester, find.text('Training reminder'));
    expect(find.text('When your free time starts'), findsOneWidget);
    expect(find.byType(StepperControl), findsNothing, reason: 'no clock that changes nothing');
    expect(find.text('Fixed time'), findsNothing);
    await tap(tester, find.text('Save'));
    expect(fit.trainReminderMin, 19 * 60);
    final own = fit.createRoutine('Mine');
    fit
      ..toggleRoutineExercise(own, 'I4hDWkc')
      ..togglePlanDay(1, own);
    await settle(tester);
    expect(find.text('7:00 PM'), findsOneWidget);
    await tap(tester, find.text('Training reminder'));
    expect(find.byType(StepperControl), findsNWidgets(2));
    expect(find.text('For your own workouts. Your course uses your free times.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-328 the free times say on which days you train now', (tester) async {
    step(35);
    final days = fit.trainTimes(fit.trainDays);
    expect(days.length, greaterThan(2));
    fit.pushRoute('setup/free');
    await show(tester);
    expect(find.text('You start with'), findsNothing);
    expect(find.text('You train'), findsOneWidget);
    for (final d in days) {
      expect(find.textContaining('${t.weekdayShort(d.day + 1)}\u00a05\u00a0PM'), findsOneWidget);
    }
    fit.setCourseOff(true);
    await settle(tester);
    expect(find.text('You train'), findsNothing);
    await close(tester);
  });

  testWidgets('QA-330 the free days begin with the first day of the week', (tester) async {
    fit
      ..setFreeWeek(const FreeWeek([[], [], [], [], [], [], [(from: 600, to: 660)]]))
      ..setWeekStart(DateTime.sunday)
      ..pushRoute('setup/free');
    await show(tester);
    expect(find.text('Sunday'), findsOneWidget);
    expect(find.text('10:00 AM'), findsNothing);
    expect(find.textContaining('10:00 AM', findRichText: true), findsOneWidget);
    final first = tester.getCenter(find.text('M')).dx;
    final sundays = [for (final e in find.text('S').evaluate()) tester.getCenter(find.byWidget(e.widget)).dx]..sort();
    expect(sundays.first, lessThan(first));
    await close(tester);
  });

  testWidgets('QA-331 an answer that can not be read says what to do', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async =>
        call.method == 'Clipboard.getData' ? {'text': 'You are free on Monday evening.'} : null);
    addTearDown(() =>
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    fit.pushRoute('setup/free');
    await show(tester);
    await tap(tester, find.text('Ask AI'));
    await tap(tester, find.textContaining('Paste'));
    expect(find.textContaining('paste again'), findsOneWidget);
    expect(fit.freeWeek[0], evening);
    await close(tester);
  });

  test('QA-332 a day that is a week or more away has its date', () {
    final day = shiftDays(todayDate(), 7), name = '${t.weekday(day.weekday)}, ${t.shortDate(day)}';
    step(5);
    fit.course!.due = day;
    expect((fit.today.kind, fit.today.line), (TodayKind.rest, 'Next: $name, 5:00 PM'));
    fit.course!.wait = CourseWait.busy;
    expect(fit.today.title, 'Moved to $name');
    fit.course!.due = shiftDays(todayDate(), 6);
    expect(fit.today.title, 'Moved to ${t.weekday(shiftDays(todayDate(), 6).weekday)}');
    fit.course!.wait = CourseWait.tired;
    expect(fit.today.title, 'Rest day');
    fit.course!.due = shiftDays(todayDate(), 1);
    expect((fit.today.title, fit.today.line), ('One more rest day', 'Next: Tomorrow, 5:00 PM'));
  });

  testWidgets('QA-332 with one free day a week "Not yet" names the real day', (tester) async {
    final today = todayDate().weekday - 1;
    fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) d == today ? evening : const []]));
    step(5);
    await show(tester);
    final day = shiftDays(todayDate(), 7), name = '${t.weekday(day.weekday)}, ${t.shortDate(day)}';
    if (fit.courseDay != CourseDay.ask) return;
    await tap(tester, find.text('Not yet'));
    expect(find.text(titleCase('Too busy, do it $name')), findsOneWidget);
    expect(find.text(titleCase('Still tired, rest until $name')), findsOneWidget);
    await close(tester);
  });

  test('QA-333 the card names the muscles when the main moves are not in it', () {
    fit.courseYes(CourseSay.normal);
    expect(fit.today.title, 'Full body');
    step(35);
    final now = DateTime.now();
    fit.sessions.add(LoggedSession(now.subtract(const Duration(hours: 20)), 1800, [
      for (final m in fit.courseStepMoves(35))
        LoggedExercise(m.ex.id, m.ex.name, m.ex.primary, [for (var i = 0; i < 4; i++) LoggedSet(20, 0)]),
    ]));
    fit.courseYes(CourseSay.normal);
    final plan = fit.today.plan!;
    final main = {for (final m in fit.courseStepMoves(35)) m.ex.primary};
    final now2 = {for (final e in plan.exercises) if (e.sets.any((st) => st.counts)) fit.exerciseById(e.id)!.primary};
    expect(main.where(now2.contains).length * 2, lessThan(main.length), reason: '$now2');
    expect(fit.today.title, isNot('Full body'));
    expect(fit.today.title, startsWith(t.muscle(now2.first)));
  });

  testWidgets('QA-334 the sheet of a step counts the sets and moves of one real workout', (tester) async {
    step(85);
    fit.openCourse();
    await show(tester);
    final sets = [for (final m in fit.courseStepMoves(86)) m.sets]..sort();
    expect(sets.first, lessThan(sets.last));
    expect(find.text('${sets.first} to ${sets.last} sets each'), findsAtLeastNWidgets(1));
    await tap(tester, find.text('Longer sets'));
    expect(find.textContaining('Upper and lower body take turns.'), findsOneWidget);
    await close(tester);
    step(30);
    await show(tester);
    final whole = fit.courseExtras(30);
    expect(fit.courseDaysIn(fit.course!.stepAt(85)), 4);
    expect(fit.courseExtras(85), whole + 2, reason: 'seen from a part that is not split yet');
    await close(tester);
  });

  testWidgets('QA-335 a move that stays is not called new', (tester) async {
    fit.toggleItem('home', 'bar');
    int? twin;
    for (var n = 4; n < 80 && twin == null; n++) {
      final s = fit.course!.stepAt(n), slot = s.fresh;
      if (slot == null) continue;
      if (fit.courseMoveOf(s, slot)?.id == fit.courseMoveOf(fit.course!.stepAt(n - 1), slot)?.id) twin = n;
    }
    if (twin == null) return;
    fit.course!
      ..step = twin
      ..best = twin;
    fit.openCourse();
    await show(tester);
    final name = fit.courseMoveOf(fit.course!.stepAt(twin), fit.course!.stepAt(twin).fresh!)!.name;
    expect(find.text(name), findsNothing);
    await tap(tester, find.textContaining('workouts done'));
    expect(find.text('$twin. Longer sets'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppSheet), matching: find.textContaining('New move')), findsNothing);
    await close(tester);
  });

  testWidgets('QA-336 "All exercises done" is only said when it is true', (tester) async {
    fit.startCourse();
    work(() => fit.guide!.phase == Phase.work && fit.guide!.counted);
    fit.guideSkip();
    for (var i = 0; i < 100 && !fit.session!.complete; i++) {
      fit.guidePass();
    }
    await show(tester);
    expect(find.text('How was it?'), findsOneWidget);
    expect(find.text('All exercises done'), findsNothing);
    expect(find.text('What you did counts'), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-337 with large text nothing is cut in the list of the workout, and no name breaks at its hyphen',
      (tester) async {
    await tester.runAsync(loadFonts);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    fit.setTextSize('large');
    step(24);
    fit
      ..courseYes(CourseSay.normal)
      ..startCourse();
    await show(tester, const Size(384, 832));
    await tap(tester, find.bySemanticsLabel('More options'));
    for (final e in find.byType(RichText).evaluate()) {
      final text = e.renderObject;
      if (text is! RenderParagraph || ModalRoute.of(e)?.isCurrent == false) continue;
      expect(text.didExceedMaxLines, isFalse, reason: text.text.toPlainText());
    }
    await close(tester);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Builder(builder: (context) => MediaQuery.withNoTextScaling(
          child: const Align(child: SizedBox(width: 150, child: LookTitle('Wall Push-up'))))),
    ));
    final text = tester.renderObject<RenderParagraph>(find.byType(RichText));
    double line(int at) => text.getOffsetForCaret(TextPosition(offset: at), Rect.zero).dy;
    expect(line(6), line(11));
    await close(tester);
  });

  testWidgets('QA-338 the weight ruler is marked at round pounds', (tester) async {
    fit.setUnits('lb');
    await show(tester);
    editBodyWeight(tester.element(find.byType(LookCard).first));
    await settle(tester);
    expect(find.text('170'), findsOneWidget);
    expect(find.text('166'), findsNothing);
    await close(tester);
  });

  testWidgets('QA-339 the steps above fade out, and sideways "Too hard" can be guessed', (tester) async {
    final board = GlobalKey(), middle = GlobalKey();
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: board,
        child: ScrollFade(
          child: CustomScrollView(center: middle, slivers: [
            for (final key in [null, middle])
              SliverToBoxAdapter(key: key, child: const SizedBox(height: 3000, child: ColoredBox(color: Colors.white))),
          ]),
        ),
      ),
    ));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await tester.pumpAndSettle();
    final first = await tester.runAsync(() async {
      final image = await (board.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final dots = await image.toByteData();
      image.dispose();
      return dots!.getUint8(3);
    });
    expect(first, lessThan(80));
    fit
      ..courseYes(CourseSay.normal)
      ..startCourse();
    work(() => fit.session!.complete);
    await show(tester, const Size(832, 384));
    expect(find.ancestor(of: find.text('How was it?'), matching: find.byType(ScrollFade)), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-340 days, times and places are big enough to tap', (tester) async {
    final handle = tester.ensureSemantics();
    fit
      ..toggleSpot('gym')
      ..pushRoute('setup/free');
    await show(tester, const Size(384, 832));
    for (var d = 1; d <= 7; d++) {
      final key = tester.getSemantics(find.bySemanticsLabel(t.weekday(d)).first).rect;
      expect(key.width, greaterThanOrEqualTo(44), reason: t.weekday(d));
    }
    expect(tester.getSemantics(find.bySemanticsLabel(RegExp('^5:00 PM'))).rect.height, greaterThanOrEqualTo(44));
    fit.goHome();
    await settle(tester);
    await tap(tester, find.bySemanticsLabel(t.whatsInIt));
    final seg = find.byType(LookSeg<String>);
    final place = tester.getSemantics(find.descendant(of: seg, matching: find.text('Gym')));
    expect(place.rect.height, greaterThanOrEqualTo(44));
    handle.dispose();
    await close(tester);
  });
}
