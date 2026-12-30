import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/band_workout.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/health_metrics.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Phone extends FitState {
  final asked = <(DateTime, DateTime)>[];
  List<VitalReading>? answer = const [];
  bool training = false;

  @override
  bool get midWorkout => training;

  @override
  Future<List<VitalReading>?> xiaomiReadings(HealthMetric m, DateTime from, DateTime to) async {
    asked.add((from, to));
    return answer;
  }
}

const _heart = HealthMetric.heartRate;

DateTime _at(int ago, int hour, [int minute = 0]) {
  final n = todayDate();
  return DateTime(n.year, n.month, n.day - ago, hour, minute);
}

LoggedSession _lift(DateTime end, int minutes, {int? hrAvg, int? hrMax, bool typed = false}) => LoggedSession(
      typed ? end : end.add(const Duration(microseconds: 123456)),
      minutes * 60,
      [LoggedExercise('barbell-bench-press', 'Bench press', 'chest', [LoggedSet(8, 60)])],
      hrAvg: hrAvg,
      hrMax: hrMax,
    );

List<VitalReading> _every(int minutes, DateTime from, DateTime to, double Function(int i) value) => [
      for (var at = from, i = 0; !at.isAfter(to); at = at.add(Duration(minutes: minutes)), i++) (at: at, value: value(i)),
    ];

BandWorkout _record(DateTime start, int minutes, {String sport = 'strength_training', int? kcal, int? heart, int? peak, double? meters}) =>
    BandWorkout(
      start: start,
      end: start.add(Duration(minutes: minutes)),
      seconds: minutes * 60,
      sport: sport,
      kcal: kcal,
      heart: heart,
      peak: peak,
      meters: meters,
    );

void main() {
  late _Phone f;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    f = _Phone();
    f.healthShown.add(_heart);
  });

  tearDown(() => setLoad = fit.loadOf);

  void record(BandWorkout w) => f.xiaomi.workouts[w.start.millisecondsSinceEpoch ~/ 1000] = w;

  (int?, int?, int?, BandHeart) of(LoggedSession s) => (s.hrAvg, s.hrMax, s.kcal, s.band);

  group('a workout done in the app', () {
    test('gets its heart rate by itself, and is finished once the band is past its end', () async {
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(5, _at(1, 17), _at(1, 18, 40), (_) => 120);
      await f.fileBand();
      expect(of(s), (120, 120, null, BandHeart.some));
      f.healthReadings[_heart] = [
        ..._every(5, _at(1, 17), _at(1, 18, 40), (_) => 120),
        ..._every(5, _at(1, 18, 45), _at(1, 19, 30), (i) => i < 3 ? 160 : 90),
      ];
      await f.fileBand();
      expect((s.hrMax, s.band), (160, BandHeart.all));
      expect(s.hrAvg, inInclusiveRange(125, 135));
      f.healthReadings[_heart] = _every(5, _at(1, 17), _at(1, 20), (_) => 60);
      await f.fileBand();
      expect(s.hrMax, 160, reason: 'finished workouts are left alone');
    });

    test('the average counts how long each reading lasted', () {
      final got = HealthState.heartOver([
        (at: _at(1, 18), value: 100.0),
        (at: _at(1, 18, 10), value: 160.0),
        (at: _at(1, 18, 11), value: 160.0),
        (at: _at(1, 18, 12), value: 100.0),
        (at: _at(1, 18, 22), value: 100.0),
      ], _at(1, 18), _at(1, 18, 30));
      expect(got, (avg: 104, max: 160));
    });

    test('a couple of readings are not enough to speak for a whole workout', () async {
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      f.healthReadings[_heart] = [(at: _at(1, 18, 5), value: 110), (at: _at(1, 18, 9), value: 112), (at: _at(1, 21), value: 60)];
      await f.fileBand();
      expect(of(s), (null, null, null, BandHeart.none));
      expect(HealthState.heartOver(_every(1, _at(1, 18), _at(1, 18, 20), (_) => 100), _at(1, 18), _at(1, 19)), isNull);
    });

    test('nothing is decided before the band has sent that hour', () async {
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      f.healthReadings[_heart] = [(at: _at(1, 12), value: 70)];
      await f.fileBand();
      expect(of(s), (null, null, null, BandHeart.waiting));
      f.healthReadings.clear();
      await f.fileBand();
      expect(s.band, BandHeart.waiting);
    });

    test('the band’s own record of it comes first, with the calories', () async {
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(5, _at(1, 17), _at(1, 20), (_) => 99);
      record(_record(_at(1, 18, 2), 55, kcal: 310, heart: 128, peak: 165));
      await f.fileBand();
      expect(of(s), (128, 165, 310, BandHeart.all));
      expect(f.sessions.length, 1);
    });

    test('two records inside one workout count together', () async {
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      record(_record(_at(1, 18), 20, sport: 'outdoor_running', kcal: 200, heart: 150, peak: 170));
      record(_record(_at(1, 18, 22), 36, kcal: 150, heart: 110, peak: 140));
      await f.fileBand();
      expect(of(s), (124, 170, 350, BandHeart.all));
    });

    test('a short walk before it is not taken for the workout', () async {
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      record(_record(_at(1, 17, 55), 15, sport: 'outdoor_walking', kcal: 50, heart: 95, peak: 101));
      await f.fileBand();
      expect(of(s), (null, null, null, BandHeart.waiting));
    });

    test('live heart rate is kept, the calories still arrive', () async {
      final s = _lift(_at(1, 19), 60, hrAvg: 133, hrMax: 180);
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(5, _at(1, 17), _at(1, 20), (_) => 99);
      record(_record(_at(1, 18), 60, kcal: 300, heart: 128, peak: 165));
      await f.fileBand();
      expect((s.hrAvg, s.hrMax, s.kcal, s.liveHeart), (133, 180, 300, true));
    });

    test('one typed in by hand is left alone', () async {
      final s = _lift(_at(1, 19), 60, typed: true);
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(5, _at(1, 17), _at(1, 20), (_) => 99);
      record(_record(_at(1, 18), 60, kcal: 300, heart: 128, peak: 165));
      await f.fileBand();
      expect(of(s), (null, null, null, BandHeart.waiting));
    });

    test('an older one asks for its own day, and again later when that fails', () async {
      final s = _lift(_at(6, 19), 60), before = _lift(_at(9, 19), 60);
      f.sessions.addAll([before, s]);
      f.healthReadings[_heart] = [(at: _at(0, 0, 1), value: 60)];
      f.answer = null;
      await f.fileBand();
      expect(s.band, BandHeart.waiting);
      expect(f.asked, [(_at(6, 0), _at(5, 0))], reason: 'one failure is enough for now');
      f.answer = _every(5, _at(6, 17), _at(6, 20), (_) => 126);
      await f.fileBand();
      expect(of(s), (126, 126, null, BandHeart.all));
      expect(before.band, BandHeart.none);
      f.asked.clear();
      await f.fileBand();
      expect(f.asked, isEmpty, reason: 'settled ones are never asked for again');
    });

    test('one from long ago is not looked at', () async {
      final s = _lift(_at(40, 19), 60);
      f.sessions.add(s);
      f.healthReadings[_heart] = [(at: _at(0, 0, 1), value: 60)];
      await f.fileBand();
      expect(f.asked, isEmpty);
      expect(s.band, BandHeart.waiting);
    });

    test('signing in later looks again at the ones that had nothing', () {
      final s = _lift(_at(1, 19), 60)..band = BandHeart.none;
      final typed = _lift(_at(1, 12), 30, typed: true)..band = BandHeart.none;
      f.sessions.addAll([typed, s]);
      f.xiaomiJoined();
      expect((s.band, typed.band), (BandHeart.waiting, BandHeart.none));
    });

    test('what the band gave is saved with it', () {
      final s = _lift(_at(1, 19), 60, hrAvg: 120, hrMax: 150)
        ..kcal = 310
        ..band = BandHeart.all;
      expect(of(LoggedSession.fromJson(s.toJson())), (120, 150, 310, BandHeart.all));
      final plain = LoggedSession.fromJson(_lift(_at(1, 19), 60).toJson());
      expect(of(plain), (null, null, null, BandHeart.waiting));
      expect(_lift(_at(1, 19), 60).toJson().keys, isNot(contains('bd')));
      expect(LoggedSession.fromJson({..._lift(_at(1, 19), 60).toJson(), 'bd': 99}).band, BandHeart.waiting);
    });

    test('its calories are the band’s, not an estimate', () {
      final s = _lift(_at(0, 0, 1), 60);
      f.sessions.add(s);
      final guess = f.burnedOn(s.day);
      s.kcal = 512;
      f.sessions.remove(s);
      f.sessions.add(s);
      expect(f.burnedOn(s.day), 512);
      expect(guess, isNot(512));
    });
  });

  group('the numbers of each exercise', () {
    const air = HealthMetric.spo2;

    LoggedExercise part(String id, List<SetSpan> spans) =>
        LoggedExercise(id, id, 'chest', [for (final x in spans) LoggedSet(8, 60, span: x)]);

    SetSpan set(int minute, int seconds) =>
        (from: _at(1, 18, minute), to: _at(1, 18, minute).add(Duration(seconds: seconds)));

    LoggedSession done(int ago, List<LoggedExercise> parts, {BandHeart band = BandHeart.waiting}) =>
        LoggedSession(_at(ago, 19).add(const Duration(microseconds: 123456)), 3600, parts, band: band);

    LoggedSession two() => done(1, [
          part('bench', [set(5, 40), set(8, 40)]),
          part('squat', [set(30, 60), set(34, 60)]),
        ]);

    (int?, int?, int?) had(LoggedExercise e) => (e.heart, e.peak, e.oxygen);

    test('come from the band’s readings inside its own sets', () async {
      f.healthShown.add(air);
      final s = two();
      f.sessions.add(s);
      f.healthReadings[_heart] = [
        for (var i = 0; i <= 80; i++)
          (
            at: _at(1, 18, i),
            value: switch (i) { 5 || 6 || 8 || 9 => 130.0, 30 || 35 => 150.0, 31 || 34 => 170.0, _ => 95.0 },
          ),
      ];
      f.healthReadings[air] = [
        (at: _at(1, 18, 6), value: 97),
        (at: _at(1, 18, 32), value: 94),
        (at: _at(1, 18, 50), value: 98),
        (at: _at(1, 20), value: 80),
      ];
      await f.fileBand();
      expect(had(s.exercises.first), (130, 130, 97));
      expect(had(s.exercises.last), (160, 170, 94));
      expect((s.oxygen, s.split), (96, true));
      f.healthReadings[_heart] = _every(1, _at(1, 17), _at(1, 20), (_) => 60);
      await f.fileBand();
      expect(had(s.exercises.first), (130, 130, 97), reason: 'done once');
    });

    test('wait until the band has sent the whole workout', () async {
      final s = two();
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(1, _at(1, 17, 50), _at(1, 18, 20), (_) => 120);
      await f.fileBand();
      expect(had(s.exercises.first), (120, 120, null));
      expect(had(s.exercises.last), (null, null, null));
      expect(s.split, isFalse);
      f.healthReadings[_heart] = _every(1, _at(1, 17, 50), _at(1, 19, 20), (_) => 140);
      await f.fileBand();
      expect(had(s.exercises.last), (140, 140, null));
      expect(s.split, isTrue);
    });

    test('one reading is not enough, and none is said to be measured', () async {
      f.healthShown.add(air);
      final s = two();
      f.sessions.add(s);
      f.healthReadings[_heart] = [(at: _at(1, 18, 5), value: 120), (at: _at(1, 21), value: 60)];
      f.healthReadings[air] = [(at: _at(1, 21), value: 97)];
      await f.fileBand();
      expect(had(s.exercises.first), (null, null, null));
      expect((s.oxygen, s.split), (null, true));
    });

    test('a metric that is switched off is not used', () async {
      final s = two();
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(1, _at(1, 17, 50), _at(1, 19, 20), (_) => 140);
      f.healthReadings[air] = _every(5, _at(1, 18), _at(1, 19), (_) => 97);
      await f.fileBand();
      expect(had(s.exercises.first), (140, 140, null));
      expect(s.oxygen, isNull);
    });

    test('sets done one after the other in a superset keep their own numbers', () async {
      final s = done(1, [
        part('bench', [set(5, 50), set(9, 50)]),
        part('row', [set(7, 50), set(11, 50)]),
      ]);
      f.sessions.add(s);
      f.healthReadings[_heart] = [
        for (var i = 0; i <= 80; i++) (at: _at(1, 18, i), value: i == 5 || i == 9 ? 110.0 : (i == 7 || i == 11 ? 150 : 90)),
      ];
      await f.fileBand();
      expect(s.exercises.map((e) => e.heart), [100, 120]);
    });

    test('a workout added by hand has no set times, so only the whole counts', () async {
      f.healthShown.add(air);
      final s = _lift(_at(1, 19), 60);
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(1, _at(1, 17, 50), _at(1, 19, 20), (_) => 140);
      f.healthReadings[air] = _every(20, _at(1, 18), _at(1, 19), (_) => 97);
      await f.fileBand();
      expect(had(s.exercises.first), (null, null, null));
      expect(s.oxygen, 97);
    });

    test('an older one asks for its own day, and again when that fails', () async {
      f.healthShown.add(air);
      final s = done(6, [
        LoggedExercise('bench', 'bench', 'chest', [
          LoggedSet(8, 60, span: (from: _at(6, 18, 5), to: _at(6, 18, 7))),
        ]),
      ], band: BandHeart.all);
      f.sessions.add(s);
      f.healthReadings[_heart] = _every(5, _at(1, 8), _at(0, 1), (_) => 70);
      f.answer = null;
      await f.fileBand();
      expect((s.split, s.exercises.single.heart), (false, null));
      final again = _Phone()..healthShown.addAll([_heart, air]);
      again.sessions.add(s);
      again.healthReadings[_heart] = _every(5, _at(1, 8), _at(0, 1), (_) => 70);
      again.answer = _every(1, _at(6, 18), _at(6, 19, 10), (_) => 133);
      await again.fileBand();
      expect((s.split, s.exercises.single.heart), (true, 133));
    });

    test('are saved with the workout, set times too', () {
      final s = two()
        ..oxygen = 96
        ..split = true;
      s.exercises.first
        ..heart = 130
        ..peak = 151
        ..oxygen = 97;
      final back = LoggedSession.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect((back.oxygen, back.split), (96, true));
      expect(had(back.exercises.first), (130, 151, 97));
      expect(back.exercises.last.spans, s.exercises.last.spans);
      expect(LoggedSet.fromJson({'r': 8, 'w': 60}).span, isNull);
      for (final bad in [<Object>[], [1], ['a', 'b'], 'x', 5]) {
        expect(LoggedSet.fromJson({'r': 8, 'w': 60, 'at': bad}).span, isNull);
      }
    });
  });

  group('a workout done on the band', () {
    setUp(() {
      f.xiaomiOn = true;
      f.xiaomiLanded();
    });

    BandWorkout run(DateTime start, {String sport = 'outdoor_running', int minutes = 31}) =>
        _record(start, minutes, sport: sport, kcal: 290, heart: 149, peak: 172, meters: 5123.4);

    test('joins the others by itself from the day of the sign-in on', () async {
      expect(f.hcWorkouts, isTrue);
      record(run(_at(3, 7)));
      record(run(_at(0, 0)));
      await f.fileBand();
      final s = f.sessions.single;
      expect(s.day, _at(0, 0));
      expect((s.exercises.single.id, s.durationSec), ('outdoor-run', 31 * 60));
      expect((s.exercises.single.sets.single.km, s.exercises.single.sets.single.sec), (5.123, 31 * 60));
      expect(of(s), (149, 172, 290, BandHeart.all));
      expect(f.isWatchImport(s), isTrue);
      await f.fileBand();
      expect(f.sessions.length, 1);
      f.sessions.clear();
      await f.fileBand();
      expect(f.sessions, isEmpty, reason: 'one that was deleted stays deleted');
    });

    test('calories changed by hand are not put back', () async {
      record(run(_at(0, 0)));
      await f.fileBand();
      final s = f.sessions.single;
      f.setLoggedKcal(s.exercises.single, 333);
      await f.fileBand();
      expect((s.kcal, s.exercises.single.kcal), (333, 333));
    });

    test('never lands on top of one that is already there', () async {
      f.sessions.add(_lift(_at(0, 1), 60));
      record(run(_at(0, 0, 10)));
      record(run(_at(0, 0, 50), minutes: 40));
      await f.fileBand();
      expect(f.sessions.length, 2);
      expect(f.sessions.last.day, _at(0, 0, 50));
      f.sessions.removeAt(0);
      await f.fileBand();
      expect(f.sessions.length, 1, reason: 'deleting your own one does not bring the band’s copy of it');
    });

    test('waits while a workout is running, so the same run is never there twice', () async {
      f.training = true;
      record(run(_at(0, 0, 5)));
      await f.fileBand();
      expect(f.sessions, isEmpty);
      f.sessions.add(_lift(_at(0, 1), 60));
      f.training = false;
      await f.fileBand();
      expect(f.sessions.length, 1);
      f.training = true;
      record(run(_at(0, 3)));
      await f.fileBand();
      f.training = false;
      await f.fileBand();
      expect(f.sessions.length, 2);
    });

    test('it never ticks off the routine of the day, the rest day or the reminder', () async {
      f.routines.add(Routine('r', 'Full body', ['barbell-bench-press']));
      f.weeklyPlan[todayDate().weekday] = 'r';
      expect(f.pendingRoutinesOn(todayDate()).length, 1);
      record(run(_at(0, 0)));
      await f.fileBand();
      expect(f.sessions.length, 1);
      expect(f.pendingRoutinesOn(todayDate()).length, 1);
      expect(f.trainedToday, isFalse);
      expect(f.usualWeekdays, isEmpty);
      f.sessions.add(_lift(_at(0, 2), 60));
      expect(f.pendingRoutinesOn(todayDate()), isEmpty);
      expect(f.trainedToday, isTrue);
    });

    test('walks stay in the steps', () async {
      record(run(_at(0, 0), sport: 'outdoor_walking'));
      await f.fileBand();
      double ms(DateTime t) => t.millisecondsSinceEpoch.toDouble();
      expect(f.importWatchWorkouts([
        [ms(_at(0, 5)), ms(_at(0, 6)), HealthState.hcWorkoutKinds.indexOf('outdoor-walk').toDouble()],
        [ms(_at(0, 5)), ms(_at(0, 6)), -1],
      ]), 0);
      expect(f.sessions, isEmpty);
    });

    test('sports the app does not know and very short ones are left out', () async {
      record(run(_at(0, 0), sport: 'strength_training'));
      record(run(_at(0, 1), sport: 'something_new'));
      record(run(_at(0, 2), minutes: 2));
      await f.fileBand();
      expect(f.sessions, isEmpty);
    });

    test('switched off it stays off, switched on by hand it brings the last month', () async {
      await f.setHcWorkouts(false);
      f.xiaomiLanded();
      record(run(_at(0, 0)));
      record(run(_at(20, 7)));
      record(run(_at(45, 7)));
      await f.fileBand();
      expect((f.hcWorkouts, f.sessions.length), (false, 0));
      final j = f.healthJson();
      f.loadHealth(j);
      f.xiaomiLanded();
      expect(f.hcWorkouts, isFalse, reason: 'still off after a restart');
      f.xiaomiOn = true;
      await f.setHcWorkouts(true);
      await f.fileBand();
      expect(f.sessions.length, 2);
      final back = FitState()..loadHealth(f.healthJson());
      expect(back.hcWorkouts, isTrue);
    });

    test('the same run from Health Connect is not added twice', () async {
      record(run(_at(0, 0)));
      await f.fileBand();
      double ms(DateTime t) => t.millisecondsSinceEpoch.toDouble();
      final kind = HealthState.hcWorkoutKinds.indexOf('outdoor-run').toDouble();
      expect(f.importWatchWorkouts([
        [ms(_at(0, 0)), ms(_at(0, 0, 31)), kind],
        [ms(_at(2, 7)), ms(_at(2, 8)), kind],
      ]), 0);
      expect(f.importWatchWorkouts([
        [ms(_at(0, 5)), ms(_at(0, 6)), kind],
      ]), 1);
    });

    test('one from Health Connect picks up its heart rate and calories later', () async {
      double ms(DateTime t) => t.millisecondsSinceEpoch.toDouble();
      f.importWatchWorkouts([
        [ms(_at(0, 5)), ms(_at(0, 5, 31)), HealthState.hcWorkoutKinds.indexOf('outdoor-run').toDouble()],
      ]);
      expect(of(f.sessions.single), (null, null, null, BandHeart.waiting));
      record(run(_at(0, 5)));
      await f.fileBand();
      expect(of(f.sessions.single), (149, 172, 290, BandHeart.all));
      expect(f.sessions.length, 1);
    });

    test('someone who had the switch on before gets a month at most', () async {
      f.loadHealth({'imp': true, 'xiaomi': {'on': true}});
      f.xiaomiLanded();
      record(run(_at(10, 7)));
      record(run(_at(60, 7)));
      await f.fileBand();
      expect(f.sessions.single.day, _at(10, 7));
    });
  });
}
