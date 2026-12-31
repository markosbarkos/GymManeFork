import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/catalog/hardness.dart';
import 'package:gymmane/catalog/items.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/live_session.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/breaks.dart';
import 'package:gymmane/state/fit_state.dart';

const _press = 'SpYC0Kp';

DateTime _at = DateTime(2026, 6, 15, 18);

void _begin({String spot = 'home', Set<String>? items, int age = 30, int step = 1, int minutes = 1200, bool knows = true}) {
  fit.resetAllData();
  fit.profile
    ..age = age
    ..heightCm = 175
    ..weightKg = 72;
  fit.setFreeWeek(FreeWeek([for (var d = 0; d < 7; d++) [(from: 0, to: minutes)]]));
  fit.toggleSpot(spot);
  fit.gear[spot] = {...?(items ?? kSpotStart[spot]?.toSet())};
  fit.finishSetup();
  fit.course!
    ..step = step
    ..names.clear()
    ..nameStep()
    ..learned.addAll([if (knows) for (final e in fit.allExercises) e.id]);
  fit.notifyListeners();
}

typedef _Wait = ({String from, String to, int rest, int ready, int set});

List<_Wait> _live({bool cuts = false, bool Function(String from)? cutsAfter, int notYet = 0, int pause = 0, int? felt = 0}) {
  fit
    ..courseYes(CourseSay.normal)
    ..startCourse();
  final out = <_Wait>[];
  var late = notYet, last = 0;
  for (var i = 0; i < 3000 && !fit.session!.complete; i++) {
    final g = fit.guide!, all = fit.session!.exercises;
    if (g.phase == Phase.work) last = g.side > 0 ? last + g.seconds : g.seconds;
    if (g.phase == Phase.rest && g.own >= 0) {
      out.add((from: all[g.own].id, to: fit.currentExercise!.id, rest: g.seconds, ready: 0, set: last));
      if (cutsAfter?.call(all[g.own].id) ?? cuts) {
        fit.guideSkip();
        fit.guideSkip();
        continue;
      }
      if (pause > 0) {
        fit.toggleSessionPause();
        _at = _at.add(Duration(seconds: pause));
        fit.toggleSessionPause();
      }
    }
    if (g.phase == Phase.again && out.isNotEmpty) {
      final w = out.removeLast();
      out.add((from: w.from, to: w.to, rest: w.rest, ready: g.seconds, set: w.set));
      if (late-- > 0) {
        fit.guideWait(30);
        continue;
      }
    }
    _at = _at.add(Duration(milliseconds: g.counted ? g.seconds * 1000 : g.leftMs + 1));
    g.counted ? fit.guideSkip() : fit.guideTick();
    if (g.counted && fit.guide?.side == 1) _at = _at.add(const Duration(seconds: kReadySeconds));
  }
  fit.courseAnswer(felt);
  fit.course!
    ..due = todayDate()
    ..good = 0
    ..cut = 0;
  fit.sessions.clear();
  fit.notifyListeners();
  return out;
}

int _restOf(String id) => fit.courseToday().firstWhere((m) => m.ex.id == id).rest;

void _reload(void Function(Map<String, dynamic> saved) change) {
  final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
  change(saved);
  fit
    ..resetAllData()
    ..loadFromStore(saved);
}

void _until(bool Function() there) {
  for (var i = 0; i < 400 && !there(); i++) {
    final g = fit.guide!;
    _at = _at.add(Duration(milliseconds: g.leftMs + 1));
    g.counted ? fit.guideSkip() : fit.guideTick();
  }
  expect(there(), isTrue);
}

bool _big(String id) => isBigLift(fit.exerciseById(id)!);

double _own(String id) => ownHardness(id) ?? 99;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => guideNow = () => _at);
  tearDown(() {
    if (fit.session != null) fit.discardSession();
    guideNow = DateTime.now;
  });

  test('QA-550 six wall push-ups are followed by some seconds, not by a minute', () {
    _begin();
    final waits = _live();
    expect(waits, hasLength(4));
    expect(waits.first.from, 'wall-push-up');
    for (final w in waits) {
      expect(w.rest + w.ready, lessThanOrEqualTo(w.set + 7), reason: '$w');
      expect(w.rest + w.ready, inInclusiveRange(15, 25), reason: '$w');
    }
    _begin(step: 3);
    for (final w in _live()) {
      expect(w.rest + w.ready, inInclusiveRange(15, 25), reason: '$w');
    }
  });

  test('QA-551 the break depends on how hard the move is', () {
    for (final (spot, items) in [('home', <String>{}), ('home', {'mat', 'chair', 'band', 'bar'}), ('gym', null)]) {
      _begin(spot: spot, items: items);
      for (var n = 1; n <= 300; n++) {
        if (fit.course!.stepAt(n).kind == CourseKind.shorter) continue;
        for (final m in fit.courseStepMoves(n)) {
          final own = _own(m.ex.id), why = '$spot $n ${m.ex.name} ${m.seconds} s: ${m.rest}';
          expect(m.rest % 5, 0, reason: why);
          if (own <= 3 && m.seconds <= 30) expect(m.rest, inInclusiveRange(15, 20), reason: why);
          if (own <= 4) expect(m.rest, lessThanOrEqualTo(40), reason: why);
          if (own > 4 && own < 6) expect(m.rest, inInclusiveRange(25, 55), reason: why);
          if (own >= 8 && own < 99) expect(m.rest, inInclusiveRange(50, 75), reason: why);
          if (own == 99) expect(m.rest, m.ex.name.contains('Curl') ? 45 : inInclusiveRange(60, 90), reason: why);
        }
      }
    }
  });

  test('QA-552 a big lift gets longer breaks as it gets heavy, a small one stays at 45 s', () {
    int rest(double times) {
      _begin(spot: 'gym', step: 29);
      final e = fit.exerciseById(_press)!, kg = fit.firstWeight(_press) * times;
      fit.sessions.add(LoggedSession(DateTime.now().subtract(const Duration(days: 3)), 900,
          [LoggedExercise(e.id, e.name, e.primary, [LoggedSet(8, kg), LoggedSet(8, kg)])], course: 29));
      fit.swapCourse(fit.courseToday().first, _press);
      return _restOf(_press);
    }

    expect([rest(1), rest(2), rest(3), rest(4)], [60, 75, 90, 90]);
    _begin(spot: 'gym', step: 31);
    final small = [
      for (var i = 0; i < 12; i++)
        ...(fit.course!..count = i, fit.courseMoves(tired: const {})).$2.where((m) => fit.moveKind(m.ex.id) == MoveKind.reps && _own(m.ex.id) == 99 && m.ex.primary == 'biceps'),
    ];
    expect(small, isNotEmpty);
    expect(small.map((m) => m.rest), everyElement(45));
  });

  test('QA-553 the break before other muscles is shorter, and the minutes are the lived ones', () {
    for (final (spot, step) in [('home', 3), ('home', 45), ('gym', 45), ('gym', 90)]) {
      _begin(spot: spot, step: step);
      final plan = fit.coursePlan(), said = fit.courseSecondsOf(plan), started = _at;
      final rests = {for (final m in fit.courseToday()) m.ex.id: m.rest}, named = fit.courseRests(step);
      final lived = _live();
      expect(_at.difference(started).inSeconds, closeTo(said, 12), reason: '$spot $step');
      for (final w in lived.where((w) => rests.containsKey(w.from))) {
        final a = fit.exerciseById(w.from)!, b = fit.exerciseById(w.to)!, usual = rests[w.from]!;
        final same = (muscleShares(b)[a.primary] ?? 0) >= kSome || (muscleShares(a)[b.primary] ?? 0) >= kSome;
        final most = same ? usual : (_own(w.from) == 99 ? 60 : 30);
        expect(w.rest, lessThanOrEqualTo(most), reason: '$spot $step $w');
        if (!same && usual > 10) expect(w.rest, lessThan(usual), reason: '$spot $step $w');
        if (step < 40) expect(named, contains(w.rest), reason: 'the sheet says $named, $w');
      }
    }
  });

  test('QA-554 who skips the breaks gets short ones after a few workouts, only for that kind of move', () {
    _begin();
    for (var i = 0; i < 4; i++) {
      _live(cuts: true);
    }
    expect(fit.courseToday().map((m) => m.rest), everyElement(inInclusiveRange(10, 15)));
    final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
    fit
      ..resetAllData()
      ..loadFromStore(saved);
    expect(fit.courseToday().map((m) => m.rest), everyElement(inInclusiveRange(10, 15)));
    fit.course!.step = 85;
    fit.notifyListeners();
    final hard = fit.courseStepMoves(85).where((m) => _own(m.ex.id) >= 8 && _own(m.ex.id) < 99);
    expect(hard, isNotEmpty);
    expect(hard.map((m) => m.rest), everyElement(greaterThanOrEqualTo(50)));
  });

  test('QA-555 "Not yet", "Too hard" and 65 years make the break longer again', () {
    _begin();
    final usual = _restOf('wall-push-up');
    _live(notYet: 2);
    _live(notYet: 2);
    expect(_restOf('wall-push-up'), greaterThan(usual));
    _begin();
    _live(felt: -1);
    expect(_restOf('wall-push-up'), greaterThan(usual));
    _begin(age: 70);
    expect(_restOf('wall-push-up'), inInclusiveRange(usual + 10, usual + 15));
  });

  test('QA-556 "Shorter breaks" is shorter for this person, and never longer for a move', () {
    for (final (spot, items) in [('home', <String>{}), ('gym', null)]) {
      for (final (answer, cuts) in [(0, false), (1, false), (-1, false), (0, true)]) {
        _begin(spot: spot, items: items);
        for (var i = 0; i < 5; i++) {
          _live(cuts: cuts, felt: answer);
        }
        final c = fit.course!;
        for (var n = c.step + 1; n < 130; n++) {
          if (c.stepAt(n).kind != CourseKind.shorter) continue;
          final now = fit.courseStepMoves(n), was = fit.courseStepMoves(n - 1), why = '$spot $answer $cuts $n';
          int sum(List<CourseMove> all) => all.fold(0, (a, m) => a + m.rest);
          expect(sum(now), lessThanOrEqualTo(sum(was) - 5), reason: why);
          for (final (i, m) in now.indexed) {
            if (m.ex.id == was[i].ex.id) expect(m.rest, lessThanOrEqualTo(was[i].rest), reason: '$why ${m.ex.name}');
          }
        }
      }
    }
  });

  test('QA-557 shorter breaks change no reps and no tired muscles', () {
    List<(String, int, int)> doses({required bool cuts}) {
      _begin(step: 26);
      for (var i = 0; i < 4; i++) {
        _live(cuts: cuts);
      }
      return [for (final m in fit.courseStepMoves(26)) (m.ex.id, m.sets, m.seconds)];
    }

    expect(doses(cuts: true), doses(cuts: false));
    _begin(step: 2);
    final e = fit.exerciseById('wall-push-up')!;
    final log = LoggedExercise(e.id, e.name, e.primary, [LoggedSet(7, 0), LoggedSet(7, 0)]);
    final felt = fit.hardnessFelt(LoggedSession(DateTime.now(), 300, [log], course: 2), log);
    _begin();
    expect(fit.hardnessFelt(LoggedSession(DateTime.now(), 300, [log], course: 1), log), closeTo(felt * math.pow(75 / 60, 0.2), 0.001),
        reason: 'measured against the usual break of a step, as before');
  });

  test('QA-558 a running course and a workout that was open during the update go on', () {
    for (final (rest, least, most) in [(-15, 15, 20), (0, 20, 20), (45, 25, 35)]) {
      _begin();
      fit
        ..courseYes(CourseSay.normal)
        ..startCourse();
      final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      final course = (saved['course'] as Map)..['rest'] = rest;
      final run = saved['live'] as Map;
      for (final e in run['ex'] as List) {
        for (final st in (e as Map)['s'] as List) {
          (st as Map)['rs'] = 75;
        }
      }
      run['cr'] = {...run['cr'] as Map, 'r': 3, 'c': 3};
      fit
        ..resetAllData()
        ..loadFromStore(saved);
      expect((fit.course!.restBy, course['at']), (rest, 1));
      fit.resumeSession();
      for (var i = 0; i < 200 && !fit.session!.complete; i++) {
        final g = fit.guide!;
        if (g.phase == Phase.rest) expect(g.seconds, lessThanOrEqualTo(75));
        _at = _at.add(Duration(milliseconds: g.leftMs + 1));
        g.counted ? fit.guideSkip() : fit.guideTick();
      }
      expect(fit.session!.complete, isTrue);
      fit.courseAnswer(0);
      expect(fit.courseStepMoves(1).first.rest, inInclusiveRange(least, most), reason: 'rest $rest');
    }
  });

  test('QA-559 own workouts wait no longer after an easy move than the course', () {
    fit.resetAllData();
    expect([for (final id in ['wall-push-up', 'glute-bridge', 'knee-plank', 'I4hDWkc', 'yz9nUhF', _press]) fit.restFor(id)],
        [20, 20, 20, 45, 45, 60]);
    fit.setExerciseRest('wall-push-up', 90);
    expect(fit.restFor('wall-push-up'), 90);
    fit
      ..setExerciseRest('wall-push-up', null)
      ..setRestSeconds(75);
    expect(fit.restFor('wall-push-up'), 75);
  });

  test('QA-561 a running course on short days grows by two sets at a time after the update, not at once', () {
    for (final minutes in [10, 15, 20]) {
      _begin(step: 35, minutes: minutes);
      final e = fit.exerciseById('I4hDWkc')!;
      final saved = jsonDecode(jsonEncode(fit.toJson())) as Map<String, dynamic>;
      (saved['course'] as Map)
        ..remove('fits')
        ..['n'] = 100;
      fit
        ..resetAllData()
        ..loadFromStore(saved)
        ..sessions.add(LoggedSession(DateTime.now().subtract(const Duration(days: 5)), 900, [
          LoggedExercise(e.id, e.name, e.primary, [for (var i = 0; i < 8; i++) LoggedSet(8, 0)]),
        ], course: 35))
        ..notifyListeners();
      int sets() => fit.courseMoves(tired: const {}).fold(0, (n, m) => n + m.sets);
      final whole = sets();
      var had = 8;
      for (var i = 0; i < 8; i++) {
        final plan = fit.coursePlan(), day = DateTime.now().subtract(Duration(days: 4, hours: -i));
        final now = plan.exercises.expand((e) => e.sets).where((st) => st.counts).length;
        expect(now, lessThanOrEqualTo(had + 2), reason: '$minutes min, workout $i');
        had = math.max(had, now);
        fit
          ..sessions.add(LoggedSession(day, 900, [
            LoggedExercise(e.id, e.name, e.primary, [for (var i = 0; i < now; i++) LoggedSet(8, 0)]),
          ], course: 35))
          ..notifyListeners();
      }
      expect(had, inInclusiveRange(8, whole));
    }
    _begin(step: 35, minutes: 20);
    expect(fit.course!.fits, isTrue, reason: 'a new course needs no slow start');
  });

  test('QA-560 a move swapped in during a workout of under ten minutes keeps the short break', () {
    _begin(spot: 'gym', step: 90, minutes: 8);
    fit
      ..courseYes(CourseSay.normal)
      ..startCourse();
    final at = fit.session!.exercises.indexWhere((e) => e.sets.any((st) => st.counts));
    fit.guideJump(at);
    fit.guideSwap();
    expect(fit.currentExercise!.sets.map((st) => st.rest), everyElement(lessThanOrEqualTo(45)));
  });

  test('QA-562 in the very first workout the steps of the next move are the break, nothing comes on top', () {
    for (final (age, most) in [(30, 25), (68, 35)]) {
      for (final bySets in [true, false]) {
        _begin(age: age, knows: false);
        fit.setBySets(bySets);
        final plan = fit.coursePlan(), said = fit.courseSecondsOf(plan), started = _at;
        final named = fit.courseBreaks(fit.courseToday());
        fit
          ..courseYes(CourseSay.normal)
          ..startCourse();
        final waits = <int>[];
        var last = fit.guide!.phase;
        for (var i = 0; i < 400 && !fit.session!.complete; i++) {
          final g = fit.guide!, waited = g.phase != Phase.work && g.phase != Phase.turn;
          if (waited && g.own >= 0) last == Phase.work ? waits.add(g.seconds) : waits.last += g.seconds;
          if (g.phase == Phase.learn && g.own >= 0) expect(named, contains(g.seconds), reason: 'the list says $named');
          last = g.phase;
          expect(fit.guideProgress.left, closeTo(said - _at.difference(started).inSeconds, 8));
          _at = _at.add(Duration(milliseconds: g.leftMs + 1));
          g.counted ? fit.guideSkip() : fit.guideTick();
        }
        expect(waits, hasLength(plan.exercises.length - 1));
        expect(waits, everyElement(inInclusiveRange(20, most)), reason: '$age by sets $bySets');
        expect(_at.difference(started).inSeconds, closeTo(said, 8), reason: 'the minutes are the lived ones');
      }
    }
  });

  test('QA-563 skipping the breaks after small lifts leaves the big ones alone, and big ones keep a floor', () {
    final list = [_press, 'I4hDWkc', 'yz9nUhF'];
    expect(list.map((id) => breakKind(fit.exerciseById(id)!, _own(id) == 99 ? null : _own(id))),
        [BreakKind.bigLift, BreakKind.hard, BreakKind.lift]);
    _begin(spot: 'gym', step: 75);
    var small = 0;
    for (var i = 0; i < 10; i++) {
      final waits = _live(cutsAfter: (id) => _own(id) == 99 && !_big(id));
      small += waits.where((w) => _own(w.from) == 99 && !_big(w.from)).length;
      for (final w in waits.where((w) => _own(w.from) == 99 && _big(w.from))) {
        expect(w.rest, greaterThanOrEqualTo(w.from == w.to ? 60 : 45), reason: 'workout $i $w');
      }
    }
    expect(small, greaterThan(10));
    expect(fit.course!.cutBy[BreakKind.lift] ?? 0, lessThan(0));
    expect(fit.course!.cutBy[BreakKind.bigLift] ?? 0, 0);

    final press = fit.exerciseById(_press)!, c = fit.course!;
    c.restBy = -15;
    expect(fit.breakAfter(press, c.now, c.step, 30), 60, reason: 'what the old app learned from any break');
    c
      ..restBy = 0
      ..cutBy[BreakKind.bigLift] = -45;
    expect(fit.breakAfter(press, c.now, c.step, 30), 45);
    final kg = fit.firstWeight(_press) * 2.1;
    fit
      ..sessions.add(LoggedSession(DateTime.now().subtract(const Duration(days: 3)), 900,
          [LoggedExercise(_press, press.name, press.primary, [LoggedSet(8, kg), LoggedSet(8, kg)])], course: c.step))
      ..notifyListeners();
    expect(fit.breakAfter(press, c.now, c.step, 30), 60);
  });

  test('QA-563b who skips every break after lifts also gets shorter ones after the few small lifts of a workout', () {
    _begin(spot: 'gym', step: 60);
    for (var i = 0; i < 10; i++) {
      _live(cuts: true);
    }
    final c = fit.course!;
    expect([for (final kind in [BreakKind.lift, BreakKind.bigLift]) c.cutBy[kind] ?? 0], everyElement(lessThan(-10)));
    for (final m in fit.courseToday().where((m) => _own(m.ex.id) == 99 && _big(m.ex.id))) {
      expect(m.rest, inInclusiveRange(45, 60), reason: m.ex.name);
    }
  });

  test('QA-564 short days: an open, an easy or a light workout does not end the slow growth of an old course', () {
    final e = fit.exerciseById('I4hDWkc')!;
    LoggedSession had(int days, int sets) => LoggedSession(DateTime.now().subtract(Duration(days: days)), 900,
        [LoggedExercise(e.id, e.name, e.primary, [for (var i = 0; i < sets; i++) LoggedSet(8, 0)])], course: 35);
    void old() {
      _begin(step: 35, minutes: 20);
      _reload((saved) => (saved['course'] as Map)
        ..remove('fits')
        ..['n'] = 100);
      fit
        ..sessions.addAll([had(9, 8), had(7, 8), had(5, 8)])
        ..notifyListeners();
    }

    int next() => fit.coursePlan(say: CourseSay.normal).exercises.expand((e) => e.sets).where((st) => st.counts).length;
    void play(CourseSay say) {
      fit
        ..courseYes(say)
        ..startCourse();
      final sets = fit.session!.exercises.expand((e) => e.sets).where((st) => st.counts).length;
      _until(() => fit.session!.complete);
      fit.courseAnswer(0);
      fit.sessions.removeLast();
      fit
        ..sessions.add(had(3, sets))
        ..course!.due = todayDate()
        ..notifyListeners();
    }

    old();
    expect(fit.courseMoves(tired: const {}).fold(0, (n, m) => n + m.sets), greaterThan(10));
    expect(next(), 10);
    play(CourseSay.easy);
    expect((next(), fit.course!.fits), (10, false), reason: 'after "Easy"');

    old();
    fit
      ..courseYes(CourseSay.normal)
      ..startCourse();
    var kept = 0;
    for (final x in fit.session!.exercises) {
      x.sets.removeWhere((st) => st.counts && kept++ >= 8);
    }
    fit.session!.exercises.removeWhere((x) => x.sets.isEmpty);
    _reload((saved) => ((saved['live'] as Map)['cr'] as Map)['n'] = 8);
    fit.resumeSession();
    _until(() => fit.session!.complete);
    fit.courseAnswer(0);
    fit.sessions
      ..removeLast()
      ..add(had(3, 8));
    fit
      ..course!.due = todayDate()
      ..notifyListeners();
    expect((next(), fit.course!.fits), (10, false), reason: 'a workout that was open during the update');

    old();
    fit.course!.lightUntil = DateTime.now().add(const Duration(days: 3));
    final light = next();
    play(CourseSay.normal);
    fit
      ..course!.lightUntil = null
      ..notifyListeners();
    expect((next(), fit.course!.fits), (math.max(8, light) + 2, false), reason: 'after a light week');

    old();
    for (var i = 0; i < 8 && !fit.course!.fits; i++) {
      play(CourseSay.normal);
    }
    expect(fit.course!.fits, isTrue, reason: 'it ends when the whole list is reached');
  });

  test('QA-565 breaks that were cut come back with full breaks, a pause, "Too hard" and "Not yet"', () {
    int cut() {
      _begin();
      for (var i = 0; i < 4; i++) {
        _live(cuts: true);
      }
      return _restOf('wall-push-up');
    }

    expect(cut(), 10);
    final seen = [for (var i = 0; i < 5; i++) (_live(), _restOf('wall-push-up')).$2];
    expect(seen, [10, 15, 15, 20, 20]);
    cut();
    _live(felt: -1);
    expect(_restOf('wall-push-up'), greaterThanOrEqualTo(15));
    cut();
    _live(notYet: 2);
    expect(_restOf('wall-push-up'), greaterThanOrEqualTo(15));
    cut();
    final before = fit.course!.cutBy[BreakKind.easy]!;
    _live(pause: 20, cutsAfter: (id) => id == 'wall-push-up');
    expect(fit.course!.cutBy[BreakKind.easy], before + 10, reason: 'paused in the breaks');

    _begin();
    fit.course!.restBy = -15;
    _live();
    _live();
    expect((fit.course!.restBy, _restOf('wall-push-up')), (0, 20), reason: 'cut in the old app');
  });

  test('QA-566 a set that was not finished gets a longer break and the next one asks for what was done', () {
    _begin(step: 3);
    fit
      ..courseYes(CourseSay.normal)
      ..startCourse();
    _until(() => fit.guide!.phase == Phase.work);
    final e = fit.currentExercise!, asked = e.sets.first.aim!, usual = e.sets.first.rest!;
    expect((e.id, asked, e.sets.length, usual), ('wall-push-up', 7, 2, 20));
    fit.guideFewer(3);
    expect((fit.guide!.phase, fit.guide!.seconds), (Phase.rest, 45));
    expect([for (final st in e.sets) st.aim], [asked, 3]);
    _reload((_) {});
    fit.resumeSession();
    _until(() => fit.guide!.phase == Phase.work);
    expect(fit.guide!.reps, 3);
    fit.guideBack();
    expect(fit.guide!.reps, asked);
    fit.guideSkip();
    expect((fit.guide!.seconds, fit.currentExercise!.sets[1].aim), (usual, asked), reason: 'done again, all reps');
    fit.guideBack();
    fit.guideFewer(3);
    fit.guideSkip();
    fit.guideSkip();
    _until(() => fit.session!.complete);
    expect(fit.session!.course!.breaks[BreakKind.easy]!.$2, 0, reason: 'nothing is learned from this break');
    fit.courseAnswer(0);
    expect(fit.course!.short, contains('wall-push-up'), reason: 'three of $asked stay three of $asked');
    expect(fit.course!.cutBy, isEmpty);
    expect(fit.course!.restBy, 0);

    _begin(spot: 'gym', step: 60);
    fit
      ..courseYes(CourseSay.normal)
      ..startCourse();
    _until(() {
      final e = fit.currentExercise!, g = fit.guide!;
      return g.phase == Phase.work && g.counted && _own(e.id) == 99 && _big(e.id) && e.sets.where((st) => st.open).length > 1;
    });
    final lift = fit.currentExercise!, set = fit.guideSet!, kg = set.weight;
    fit.guideFewer(set.aim! ~/ 2);
    if (fit.guide!.side > 0) fit.guideFewer(set.aim! ~/ 2);
    expect(fit.guide!.seconds, inInclusiveRange(75, 90));
    final after = lift.sets.firstWhere((st) => st.open);
    expect((after.aim, after.weight), (set.weakReps, kg));
  });

  test('QA-567 from 65 on own workouts wait longer after easy moves too, never longer than before', () {
    fit.resetAllData();
    List<int> rests() =>
        [for (final id in ['wall-push-up', 'glute-bridge', 'knee-plank', 'I4hDWkc', 'yz9nUhF', _press]) fit.restFor(id)];
    fit.profile.age = 64;
    expect(rests(), [20, 20, 20, 45, 45, 60]);
    fit.profile.age = 68;
    expect(rests(), [30, 30, 30, 45, 60, 60]);
  });
}
