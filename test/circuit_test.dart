import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/circuit.dart';
import 'package:gymmane/models/guide.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/circuit_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/ui_kit.dart' show titleCase;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
  });

  Circuit navySeal() {
    final c = fit.newCircuit()
      ..name = 'Navy Seal'
      ..rounds = 3
      ..roundRest = 80;
    c.steps.addAll([
      CircuitStep('plank-hold', work: 60, rest: 15),
      CircuitStep('kettlebell-russian-twist', work: 45, rest: 15),
      CircuitStep('side-plank-hold', work: 40, rest: 5),
      CircuitStep('side-plank-hold', work: 40, rest: 30),
    ]);
    return c;
  }

  test('el tiempo total cuenta trabajo, pausas y descansos entre rondas', () {
    final c = navySeal();
    expect(c.totalSeconds, (60 + 15 + 45 + 15 + 40 + 5 + 40) * 3 + 80 * 2,
        reason: 'la pausa del último paso no cuenta: tras él va el descanso de ronda');
  });

  test('un circuito se guarda, vuelve igual al reabrir y se borra', () {
    final c = navySeal();
    fit.saveCircuit(c);
    fit.persistNow();
    fit.loadFromStore();
    final back = fit.circuitById(c.id)!;
    expect(back.name, 'Navy Seal');
    expect(back.steps.map((s) => s.exerciseId), ['plank-hold', 'kettlebell-russian-twist', 'side-plank-hold', 'side-plank-hold']);
    expect((back.rounds, back.roundRest), (3, 80));
    fit.deleteCircuit(c.id);
    expect(fit.circuits, isEmpty);
  });

  test('QA-069s an exercise of your own that is deleted leaves its circuits too', () {
    final own = fit.addCustomExercise(name: 'Rope climb', primary: 'back', equipment: 'Other');
    final c = navySeal()..steps.insert(1, CircuitStep(own));
    fit.saveCircuit(c);
    fit.saveCircuit(fit.newCircuit()..steps.add(CircuitStep(own)));
    fit.deleteCustomExercise(own);
    fit.persistNow();
    fit.loadFromStore();
    expect(fit.circuits.first.steps.map((s) => s.exerciseId),
        ['plank-hold', 'kettlebell-russian-twist', 'side-plank-hold', 'side-plank-hold']);
    expect([for (final c in fit.circuits) ...c.steps].where((s) => fit.exerciseById(s.exerciseId) == null), isEmpty);
  });

  test('sin nombre se llama Circuito y los valores raros se recortan', () {
    final c = fit.newCircuit()
      ..rounds = 900
      ..roundRest = -4;
    c.steps.add(CircuitStep('plank-hold'));
    fit.saveCircuit(c);
    expect(c.name, t.circuitDefaultName);
    expect((c.rounds, c.roundRest), (50, 0));
    final bad = Circuit.fromJson({'id': 'k1', 's': [{'e': 'plank-hold', 'w': 1, 'r': -3}, {'e': ''}]})!;
    expect(bad.steps, hasLength(1));
    expect((bad.steps.single.work, bad.steps.single.rest), (5, 0));
  });

  test('al acabar se guarda como entreno, juntando el mismo ejercicio', () {
    final c = navySeal();
    fit.saveCircuit(c);
    final start = DateTime.now().subtract(const Duration(minutes: 14));
    final entry = fit.logCircuit(
      c,
      [
        (step: 0, seconds: 60, to: start.add(const Duration(minutes: 1))),
        (step: 1, seconds: 45, to: start.add(const Duration(minutes: 1))),
        (step: 2, seconds: 40, to: start.add(const Duration(minutes: 1))),
        (step: 3, seconds: 38, to: start.add(const Duration(minutes: 1))),
        (step: 0, seconds: 60, to: start.add(const Duration(minutes: 1))),
      ],
      start,
      DateTime.now(),
    )!;
    expect(fit.sessions.single, same(entry));
    expect(entry.name, 'Navy Seal');
    expect(entry.durationSec, closeTo(14 * 60, 2));
    final byId = {for (final e in entry.exercises) e.id: e.sets.map((s) => s.sec).toList()};
    expect(byId['plank-hold'], [60, 60]);
    expect(byId['side-plank-hold'], [40, 38], reason: 'izquierda y derecha son el mismo ejercicio');
  });

  test('si no se hizo nada no se guarda ningún entreno', () {
    final c = navySeal();
    expect(fit.logCircuit(c, const [], DateTime.now(), DateTime.now()), isNull);
    expect(fit.sessions, isEmpty);
  });

  test('QA-069b a move done on the timer of a circuit leaves reps, records, goal and weight alone', () {
    const pushUp = 'I4hDWkc';
    final bench = fit.matchExerciseByName('Barbell Bench Press')!, now = DateTime.now();
    LoggedSession on(int day, String id, LoggedSet set) => LoggedSession(
        now.add(Duration(days: day)), 600, [LoggedExercise(id, id, 'chest', [set, LoggedSet(set.reps, set.weight)])]);
    fit.sessions.addAll([on(-3, pushUp, LoggedSet(15, 0)), on(-2, bench.id, LoggedSet(8, 60))]);
    fit.setExerciseGoal(pushUp, 20, null);
    final c = Circuit('k', 'Mix', steps: [CircuitStep(pushUp), CircuitStep(bench.id), CircuitStep('plank-hold')]);
    final done = fit.logCircuit(
        c, [for (var i = 0; i < 3; i++) (step: i, seconds: 40, to: now)], now.subtract(const Duration(minutes: 5)), now)!;
    expect((done.durationSec, done.setCount, fit.recordsIn(done)), (300, 3, 0));
    expect(fit.exerciseRecord(pushUp), (id: pushUp, name: '', kind: PrKind.reps, best: 15.0, oneRm: 0.0));
    expect([fit.goalBest(pushUp), ...fit.bestRepsSeries(pushUp)], [15, 15]);
    expect(fit.exerciseRecord('plank-hold')!.kind, PrKind.time);
    fit.startWithExercise(bench.id);
    expect([for (final st in fit.session!.exercises.single.sets) st.weight], everyElement(60));
    fit.discardSession();
    final more = on(0, pushUp, LoggedSet(18, 0));
    fit.sessions.add(more);
    expect(fit.recordsIn(more), 1);
  });

  test('QA-161 a circuit is no record, no best and no point on the line for a move with reps', () {
    const pull = 'kiJ4Z2K';
    final bench = fit.matchExerciseByName('Barbell Bench Press')!;
    fit.setUnits('kg');
    expect(fit.isAssisted(pull), isTrue);
    DateTime on(int day) => DateTime(2026, 9, day, 18);
    void log(int day, String id, LoggedSet set) =>
        fit.sessions.add(LoggedSession(on(day), 600, [LoggedExercise(id, id, 'back', [set])]));
    void circuit(int day) => fit.logCircuit(Circuit('k', 'Mix', steps: [CircuitStep(pull), CircuitStep(bench.id)]),
        [for (var i = 0; i < 2; i++) (step: i, seconds: 40, to: on(day))], on(day).subtract(const Duration(minutes: 5)), on(day));
    log(1, pull, LoggedSet(8, 30));
    circuit(2);
    log(20, pull, LoggedSet(8, 25));
    log(21, bench.id, LoggedSet(5, 60));
    log(22, bench.id, LoggedSet(5, 66));
    circuit(23);
    final r = fit.rangeReport(DateTime(2026, 9, 15), DateTime(2026, 9, 30));
    expect([for (final x in r.records) (x.id, x.kg)], [(pull, 25.0)], reason: 'the first bench press is no record');
    expect([for (final l in r.lifts) if (l.id == bench.id) (l.sessions, l.change!.round())], [(3, 10)]);
    expect([for (final p in fit.exerciseSeries(pull, TrendKind.top)) p.value], [30, 25]);
    log(24, pull, LoggedSet(6, 27.5));
    final lift = fit.recapFor(DateTime(2026, 9)).lift!;
    expect((lift.id, lift.bestKg, lift.sets), (pull, 25.0, 5));
  });

  testWidgets('QA-069c a break in a circuit is not training time, two quick taps start it once', (tester) async {
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final c = fit.newCircuit()
      ..name = 'Short'
      ..rounds = 1;
    c.steps.add(CircuitStep('plank-hold', work: 30));
    fit.saveCircuit(c);
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait([int ms = 0]) async {
      if (ms > 0) await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    fit.goRoutines();
    await wait();
    final play = find.bySemanticsLabel(t.circuitStart);
    await tester.scrollUntilVisible(play, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(play);
    await tester.tap(play, warnIfMissed: false);
    await wait();
    expect(find.text('Short', skipOffstage: false), findsNWidgets(2), reason: 'the card and one running circuit');
    await tester.tap(find.bySemanticsLabel(t.skipShort));
    await wait(1100);
    await tester.tap(find.bySemanticsLabel(t.livePause));
    await wait(2500);
    await tester.tap(find.bySemanticsLabel(t.liveResume));
    await wait();
    await tester.tap(find.bySemanticsLabel(t.circuitStop));
    await wait();
    await tester.tap(find.text(t.circuitStop).last);
    await wait();
    final s = fit.sessions.single;
    expect(s.name, 'Short');
    expect(s.durationSec, inInclusiveRange(1, 3));
    expect(s.exercises.single.sets.single.sec, inInclusiveRange(1, 2));
    await tester.tap(find.text(titleCase(t.done)).last);
    await wait();
    expect(find.byType(CircuitSection), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('QA-169d the time while Android let the app sleep is not training time', (tester) async {
    fit.completeOnboarding();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    var slept = Duration.zero;
    guideNow = () => tester.binding.clock.now().add(slept);
    addTearDown(() => guideNow = DateTime.now);
    final c = fit.newCircuit()
      ..name = 'Short'
      ..rounds = 1;
    c.steps.addAll([CircuitStep('plank-hold', work: 30, rest: 10), CircuitStep('side-plank-hold', work: 20)]);
    await tester.pumpWidget(const GymManeApp());
    Future<void> wait(double seconds) async {
      for (var i = 0; i < seconds * 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await wait(1);
    startCircuit(tester.element(find.byType(Scaffold).first), c);
    await wait(5 + 10);
    slept = const Duration(minutes: 10);
    for (var i = 0; i < 60 && fit.sessions.isEmpty; i++) {
      await wait(1);
    }
    final s = fit.sessions.single;
    expect([for (final e in s.exercises) e.sets.single.sec], [30, 20]);
    expect(s.durationSec, inInclusiveRange(60, 70));
    expect(s.exercises.last.sets.single.span!.to.difference(s.exercises.first.sets.single.span!.to).inSeconds, greaterThan(600));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
