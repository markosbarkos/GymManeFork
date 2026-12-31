import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph, RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/course_moves.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/models/report_doc.dart';
import 'package:gymmane/screens/course_screen.dart';
import 'package:gymmane/screens/history_screen.dart';
import 'package:gymmane/screens/start_sheet.dart';
import 'package:gymmane/screens/today_card.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/report_content.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/body_rulers.dart';
import 'package:gymmane/widgets/celebration.dart';
import 'package:gymmane/widgets/course_sheets.dart';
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

  testWidgets('QA-321 "I did fewer" is only there for weights; a tap on the ring tells it for push-ups', (tester) async {
    fit.startCourse();
    work(() => fit.guide!.phase == Phase.work && fit.guide!.counted);
    await show(tester);
    final e = fit.currentExercise!, aim = e.sets.first.aim!;
    expect(fit.takesWeight(e.id), isFalse);
    expect(find.text('I did fewer'), findsNothing);
    await tap(tester, find.text('$aim').first);
    expect(find.text('How many did you do?'), findsOneWidget);
    await tap(tester, find.text('Save'));
    expect(e.sets.first.done, isTrue);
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
    step(31);
    await show(tester);
    final whole = fit.courseExtras(31);
    expect(fit.courseExtras(30), whole - 1, reason: 'the third day of a week is still new');
    expect(fit.courseDaysIn(fit.course!.stepAt(85)), 4);
    expect(fit.courseExtras(85), whole + 2, reason: 'seen from a part that is not split yet');
    await close(tester);
  });

  testWidgets('QA-335 a move that stays is not called new', (tester) async {
    fit.toggleItem('home', 'bar');
    int? twin;
    for (var n = 4; n < 80 && twin == null; n++) {
      if (courseStep(n).fresh != null && fit.courseNewMove(n) == null) twin = n;
    }
    fit.course!
      ..step = twin!
      ..best = twin;
    fit.openCourse();
    await show(tester);
    final name = fit.courseMoveOf(fit.course!.stepAt(twin), courseStep(twin).fresh!)!.name;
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
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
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

  testWidgets('QA-416 the warm-up is no exercise: Home, page, history, workout and report say the same number',
      (tester) async {
    step(45);
    fit.courseYes(CourseSay.normal);
    final said = RegExp(r'^\d+ exercises').stringMatch(fit.today.line!)!;
    fit.startCourse();
    expect(fit.session!.exercises.first.sets.single.counts, isFalse);
    work(() => fit.guide!.phase == Phase.work && fit.guideSet!.counts);
    expect(guideWhere(), 'Exercise 1 of ${said.split(' ').first}');
    var now = DateTime.now();
    guideNow = () => now;
    for (var i = 0; i < 400 && !fit.session!.complete; i++) {
      final g = fit.guide!;
      if (g.counted || g.phase != Phase.work) {
        fit.guideSkip();
      } else {
        now = now.add(Duration(seconds: g.seconds));
        fit.guideTick();
      }
    }
    final s = fit.filedSession!, warm = s.exercises.first;
    expect(warm.workingSets, isEmpty);
    fit.courseAnswer(0);
    expect(fit.daySummary(todayDate())!.exercises, int.parse(said.split(' ').first));
    expect(fit.healthWorkoutNotes(s), isNot(contains(warm.name)));
    fit.pushRoute('history');
    await show(tester);
    expect(find.textContaining(said), findsOneWidget);
    expect(find.descendant(of: find.byType(HistoryScreen), matching: find.text(warm.name)), findsNothing);
    fit.openWorkout(s);
    await settle(tester);
    expect(find.textContaining(said), findsAtLeastNWidgets(1));
    final report = fit.rangeReport(shiftDays(todayDate(), -1), todayDate());
    final text = reportMarkdown(reportBlocks(report, ReportKind.full));
    expect(text, isNot(contains(warm.name)));
    expect(text, contains(s.exercises.last.name));
    await close(tester);
  });

  testWidgets('QA-417 "Train anyway" with everything tired opens the own start sheet', (tester) async {
    step(10);
    fit.course!.due = shiftDays(todayDate(), 2);
    fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(minutes: 5)), 5400, [
      for (final e in fit.allExercises.where((e) => fit.suggests(e.id) && !fit.isCardio(e.id)).take(400))
        LoggedExercise(e.id, e.name, e.primary, [for (var i = 0; i < 4; i++) LoggedSet(12, 0)]),
    ]));
    fit.notifyListeners();
    expect(fit.coursePlan().exercises, isEmpty);
    await show(tester);
    showCourseYes(tester.element(find.byType(TodayCard)));
    await settle(tester);
    expect(find.text('How do you want to go?'), findsNothing);
    expect(find.byType(StartSheet), findsOneWidget);
    await close(tester);
  });

  testWidgets('QA-418 a light week says so on Home and in the sheet, a normal one does not', (tester) async {
    step(45);
    fit.course!.easyWeek = shiftDays(todayDate(), -2);
    fit.notifyListeners();
    expect(fit.today.kind, TodayKind.ask);
    expect(fit.today.line, 'Light week');
    await show(tester);
    await tap(tester, find.text('Yes'));
    expect(find.descendant(of: find.byType(AppSheet), matching: find.text('Light week')), findsOneWidget);
    await tap(tester, find.text('Go normal'));
    expect(fit.today.line, startsWith('Light week · '));
    expect(find.textContaining('Light week'), findsOneWidget);
    fit.courseYes(CourseSay.hard);
    expect(fit.today.line, isNot(contains('Light week')), reason: 'harder takes the light week away');
    fit.courseYes(CourseSay.normal);
    fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) const [(from: 17 * 60, to: 17 * 60 + 12)]]));
    expect({for (final m in fit.courseToday()) m.sets}, {1});
    expect(fit.today.line, isNot(contains('Light week')), reason: 'with little time it is as long as ever');
    fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) evening]));
    expect(fit.today.line, contains('Light week'));
    fit.course!.easyWeek = shiftDays(todayDate(), -7);
    fit.courseYes(CourseSay.normal);
    expect(fit.today.line, isNot(contains('Light week')));
    await close(tester);
  });

  test('QA-419 the first page of the workout says the same minutes as Home, and they only go down', () {
    fit.setBySets(false);
    for (final n in [1, 4, 8, 14, 25, 45, 85]) {
      for (final known in [false, true]) {
        step(n);
        if (!known) fit.course!.learned.clear();
        final home = fit.minutesOf(fit.coursePlan());
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse();
        int page() => int.parse(guideWhere()!.split(' ').first);
        expect(page(), home, reason: 'step $n, known $known');
        var before = fit.guideProgress.left, now = DateTime.now();
        guideNow = () => now;
        fit.startGuide();
        for (var i = 0; i < 4000 && !fit.session!.complete; i++) {
          now = now.add(const Duration(seconds: 1));
          fit.guideTick();
          if (fit.session!.complete) break;
          expect(fit.guideProgress.left, lessThanOrEqualTo(before), reason: 'step $n, ${fit.guide!.phase} after $i s');
          before = fit.guideProgress.left;
        }
        expect(before, lessThan(5), reason: 'nothing is left at the end, step $n');
        guideNow = DateTime.now;
        fit.discardSession();
        fit.sessions.clear();
      }
    }
  });

  testWidgets('QA-420 the breaks in the list are the ones of the workout', (tester) async {
    for (final (n, age) in [(5, 30), (45, 30), (25, 70)]) {
      fit.updateProfile(birthday: DateTime(todayDate().year - age, 1, 1));
      step(n);
      fit
        ..goHome()
        ..courseYes(CourseSay.normal);
      final rests = {for (final m in fit.courseToday()) m.rest}.toList()..sort();
      await show(tester);
      await tap(tester, find.bySemanticsLabel(t.whatsInIt));
      expect(find.text(rests.length == 1 ? '${rests.first} s break after each set' : '${rests.first} to ${rests.last} s break after each set'),
          findsOneWidget, reason: 'step $n, $age years: $rests');
      Navigator.of(tester.element(find.byType(AppSheet))).pop();
      fit.openCourse();
      await settle(tester);
      showCourseStep(tester.element(find.byType(CourseScreen)), n);
      await settle(tester);
      expect(find.textContaining(rests.length == 1 ? '${rests.first} s break' : '${rests.first} to ${rests.last} s break'), findsOneWidget,
          reason: 'step $n, $age years: $rests');
      await close(tester);
    }
  });

  testWidgets('QA-421 the part that is running says the days that are lived now', (tester) async {
    fit
      ..setLevel(2)
      ..setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) evening]));
    fit.updateProfile(birthday: DateTime(todayDate().year - 25, 1, 1));
    int? at;
    for (var n = 2; n <= 20 && at == null; n++) {
      step(n);
      if (fit.courseDaysAWeek != fit.courseDaysIn(fit.course!.stepAt(1))) at = n;
    }
    expect(at, isNotNull);
    fit.openCourse();
    await show(tester);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await settle(tester);
    final part = find.ancestor(of: find.text('From step 1'), matching: find.byType(Column)).first;
    expect(find.descendant(of: part, matching: find.text(t.daysAWeek(fit.courseDaysAWeek))), findsOneWidget);
    await close(tester);
  });

  test('QA-422 workouts of the course are no habit of a "Pull day"', () {
    final row = fit.exerciseById('BReCuOn') ?? fit.allExercises.firstWhere((e) => e.primary == 'back');
    for (var week = 1; week < 5; week++) {
      fit.sessions.add(LoggedSession(DateTime.now().subtract(Duration(days: 7 * week)), 1800,
          [LoggedExercise(row.id, row.name, row.primary, [LoggedSet(10, 30)])], course: week));
    }
    fit.setCourseOff(true);
    expect(fit.familyOnWeekday(todayDate().weekday), isNull);
    expect(fit.today.line, isNot(contains('usually')));
  });

  test('QA-423 the achievement of a part comes with the part of the course page', () {
    int stage(int best, List<int> shifts) {
      fit.course = Course(made: DateTime.now())
        ..step = best
        ..best = best;
      for (final by in shifts) {
        fit.course!.shifts.add(CourseShift(3, by));
      }
      fit.notifyListeners();
      expect(fit.feats.partsDone, fit.course!.stepAt(best).part, reason: '$best $shifts');
      return fit.feats.partsDone;
    }

    expect([stage(19, []), stage(20, []), stage(21, [])], [0, 0, 1]);
    expect([stage(19, [-1]), stage(20, [-1])], [0, 1]);
    expect([stage(21, [1]), stage(22, [1])], [0, 1]);
    expect(stage(60, [-1, 1]), 2);
  });

  test('QA-423 a part that was finished stays after starting over', () {
    fit.course!
      ..step = 20
      ..best = 20
      ..shifts.add(const CourseShift(3, -1));
    expect(fit.feats.partsDone, 1);
    fit.restartCourse();
    expect((fit.course!.step, fit.feats.partsDone), (1, 1));
    fit.restartCourse();
    expect(fit.feats.partsDone, 1);
    fit.loadCourse(fit.course!.toJson());
    expect(fit.feats.partsDone, 1, reason: 'after closing the app');
  });

  test('QA-424 a damaged line of the log never costs the course', () {
    final now = DateTime.now(), sec = now.millisecondsSinceEpoch ~/ 1000;
    for (final bad in <Object>[
      [double.infinity, 'good', 1],
      [double.nan, 'step', 4],
      [-double.infinity],
      [sec, 'missed', double.infinity],
      [sec, 'missed', 3, double.infinity, 1, 1, 1],
      ['x', null],
      [],
    ]) {
      final raw = (Course(made: now)..step = 12).toJson()..['log'] = [[sec - 90, 'good', 1], bad];
      fit.loadCourse(raw);
      expect(fit.course?.step, 12, reason: '$bad');
      fit
        ..courseTidy()
        ..today;
      expect(fit.course!.missesMore(40, now), isTrue);
      fit.course!.setRight(now.subtract(const Duration(days: 9)));
      expect(fit.course!.log.first, [sec - 90, 'good', 1]);
    }
  });

  test('QA-425 swaps and the moves of a step are worked out once, and again after every change', () {
    step(50);
    final e = fit.courseMoves().first.ex;
    expect(identical(fit.courseStepMoves(51), fit.courseStepMoves(51)), isTrue);
    expect(identical(fit.courseStepSets(51), fit.courseStepSets(51)), isTrue);
    expect(identical(fit.courseSwaps(e), fit.courseSwaps(e)), isTrue);
    final before = [for (final m in fit.courseStepMoves(51)) m.ex.id];
    final swap = fit.courseSwaps(e).first, m = fit.courseMoves().first;
    fit.swapCourse(m, swap.id);
    expect(fit.courseSwaps(e).map((x) => x.id), isNot(contains(fit.courseMoves().first.ex.id)));
    fit.toggleSpot('home');
    expect([for (final m in fit.courseStepMoves(51)) m.ex.id], isNot(before));
    final moves = fit.courseStepMoves(51);
    fit.course!.step = 52;
    expect(identical(fit.courseStepMoves(51), moves), isFalse);
  });

  group('QA-461 the main moves of a step', () {
    String answers() {
      final c = fit.course!;
      return [
        for (var n = 1; n < 200; n += 7)
          '$n ${[for (final slot in CourseSlot.values) fit.courseMoveOf(c.stepAt(n), slot)?.id].join(' ')}',
        [for (final m in fit.courseStepMoves(c.step)) '${m.ex.id} ${m.sets} ${m.seconds}'].join(' '),
        [for (final m in fit.courseMoves(tired: const {})) '${m.ex.id} ${m.sets} ${m.seconds}'].join(' '),
      ].join('\n');
    }

    String afresh() {
      fit.persistNow();
      return answers();
    }

    void gym() {
      fit
        ..toggleSpot('gym')
        ..setCourseSpot('gym')
        ..updateProfile(birthday: DateTime(todayDate().year - 30, 1, 1), heightDelta: 180 - fit.profile.heightCm);
      step(90);
    }

    LoggedSession lift(String id, double kg, {int ago = 3}) =>
        LoggedSession(DateTime.now().subtract(Duration(days: ago)), 900,
            [LoggedExercise(id, id, fit.exerciseById(id)!.primary, [LoggedSet(5, kg)])]);

    void sameAfter(String what, void Function() change, {bool moves = true}) {
      final before = answers(), heard = <String>[];
      void listen() => heard.add(answers());
      fit.addListener(listen);
      change();
      fit.removeListener(listen);
      final now = answers();
      expect(now, afresh(), reason: '$what: the same with and without memory');
      if (heard.isNotEmpty) expect(heard.last, now, reason: '$what: what the page was told');
      if (moves) expect(now, isNot(before), reason: '$what: it does change something');
    }

    test('are the same with and without memory after every change', () {
      gym();
      final main = fit.courseMoveOf(fit.course!.now, CourseSlot.push)!.id;
      sameAfter('age', () => fit.updateProfile(birthday: DateTime(todayDate().year - 70, 1, 1)));
      sameAfter('age back', () => fit.updateProfile(birthday: DateTime(todayDate().year - 30, 1, 1)));
      sameAfter('weight', () => fit.addBodyweight(150));
      sameAfter('weight taken back', () => fit.deleteBodyweight(fit.bodyweight.last), moves: false);
      sameAfter('normal weight', () => fit.addBodyweight(75));
      sameAfter('height', () => fit.updateProfile(heightDelta: -60));
      sameAfter('height back', () => fit.updateProfile(heightDelta: 60));
      sameAfter('archived', () => fit.toggleArchived(main));
      sameAfter('not archived', () => fit.toggleArchived(main));
      sameAfter('place', () => fit.setCourseSpot('home'));
      for (final item in ['bar', 'dumb', 'kettle', 'bigtable']) {
        sameAfter(item, () => fit.toggleItem('home', item));
      }
      sameAfter('place back', () => fit.setCourseSpot('gym'));
      sameAfter('place gone', () => fit.toggleSpot('gym'));
      sameAfter('place there again', () => fit.toggleSpot('gym'));
      sameAfter('start over', () => fit.restartCourse());
    });

    test('follow the bar, the pounds and the best lift', () {
      gym();
      final bars = [
        for (final ids in kCourseWeights.values)
          for (final id in ids) if (fit.exerciseById(id)!.equipment == 'Barbell') id,
      ];
      expect(bars, isNotEmpty);
      bool lifts() => bars.any(answers().contains);
      sameAfter('heavy bars', () {
        for (final id in bars) {
          fit.setExerciseBar(id, 30);
        }
      });
      expect(lifts(), isFalse);
      sameAfter('strong enough', () {
        for (final id in bars) {
          fit.sessions.insert(0, lift(id, 40));
        }
        fit.persistNow();
      });
      expect(lifts(), isTrue);
      sameAfter('a set corrected', () {
        for (final s in fit.sessions) {
          fit.setLoggedWeight(s.exercises.single, 0, 10);
        }
      });
      expect(lifts(), isFalse);
      sameAfter('lifted again', () => fit
        ..sessions.addAll([for (final id in bars) lift(id, 40, ago: 1)])
        ..notifyListeners());
      expect(lifts(), isTrue);
      sameAfter('deleted', () {
        for (final s in [...fit.sessions]) {
          fit.deleteSession(s);
        }
      });
      sameAfter('own bars gone', () {
        for (final id in bars) {
          fit.setExerciseBar(id, null);
        }
      });
      sameAfter('pounds', () => fit.setUnits('lb'), moves: false);
      sameAfter('kilos', () => fit.setUnits('kg'), moves: false);
    });

    test('follow a birthday, a weight and a place that nothing was saved for', () {
      gym();
      final body = fit.profile;
      sameAfter('birthday at midnight', () => body.setBirthday(DateTime(todayDate().year - 65, 1, 1)));
      sameAfter('young again', () => body.setBirthday(DateTime(todayDate().year - 30, 1, 1)));
      sameAfter('weight', () => body.weightKg = 150);
      sameAfter('height', () => body.heightCm = 230);
      sameAfter('place', () => fit.course!.spot = 'home');
      sameAfter('things', () => fit.gear['home'] = {'mat', 'chair', 'dumb'});
    });

    test('are the same after a restart, a restore and on another course', () {
      gym();
      final here = answers(), saved = fit.toJson();
      fit
        ..setCourseSpot('home')
        ..updateProfile(birthday: DateTime(todayDate().year - 70, 1, 1));
      sameAfter('restored', () => fit.loadFromStore(saved));
      expect(answers(), here);
      fit
        ..setCourseSpot('home')
        ..toggleItem('home', 'bar')
        ..toggleItem('home', 'dumb');
      final c = fit.course!, home = answers();
      sameAfter('another course', () => fit.course = Course(made: DateTime.now())
        ..step = 90
        ..spot = 'home'
        ..rowsFrom = 150);
      sameAfter('the first one', () => fit.course = c);
      expect(answers(), home);
    });

    test('are looked for once', () {
      final all = _Counted()..step = 90..best = 90;
      fit.course = all;
      fit.persistNow();
      answers();
      final once = all.asked;
      expect(once, greaterThan(0));
      for (var i = 0; i < 5; i++) {
        answers();
      }
      expect(all.asked, once);
      afresh();
      expect(all.asked, once * 2);
    });
  });
}

class _Counted extends Course {
  _Counted() : super(made: DateTime.now());

  int asked = 0;

  @override
  int get rowsFrom {
    asked++;
    return super.rowsFrom;
  }
}
