import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/measure.dart';
import 'package:gymmane/models/report_doc.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/report_content.dart';
import 'package:gymmane/services/workout_import.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.setUnits('kg');
  });

  void log(int daysAgo, double kg, {int reps = 5}) {
    fit.sessions.add(LoggedSession(
      today.subtract(Duration(days: daysAgo)).add(const Duration(hours: 19)),
      3600,
      [LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(reps, kg), LoggedSet(reps, kg)])],
    ));
    fit.sessions.sort((a, b) => a.date.compareTo(b.date));
  }

  test('solo cuenta lo que cae dentro de las fechas', () {
    log(40, 100);
    log(10, 100);
    log(3, 105);
    final r = fit.rangeReport(today.subtract(const Duration(days: 13)), today);
    expect(r.days, 14);
    expect(r.sessions, 2);
    expect(r.sets, 4);
    expect(r.volume, closeTo(2 * 500 + 2 * 525, 0.01));
    expect(r.minutes, 120);
    expect(r.lifts.single.sessions, 2);
    expect(r.lifts.single.change, greaterThan(0));
    expect(r.prev, isNull, reason: 'los 14 días de antes están vacíos');
  });

  test('un récord es superar lo que ya tenías antes del informe', () {
    log(40, 100);
    log(3, 105);
    final r = fit.rangeReport(today.subtract(const Duration(days: 6)), today);
    expect(r.records.single.kg, 105);
    final first = fit.rangeReport(today.subtract(const Duration(days: 60)), today);
    expect(first.records, isEmpty, reason: 'sin historia previa no hay récord que batir');
  });

  test('QA-069g records in the report know own units, helping machines and the own start of the day', () {
    const dips = 'kiJ4Z2K';
    expect(fit.isAssisted(dips), isTrue);
    LoggedSession at(int daysAgo, int hour, String id, List<LoggedSet> sets) => LoggedSession(
        atClock(shiftDays(todayDate(), -daysAgo), hour, 30), 1200, [LoggedExercise(id, id, 'chest', sets)]);
    fit.setExerciseUnits('EIeI8Vf', 'lb');
    fit.sessions.addAll([
      at(20, 18, 'EIeI8Vf', [LoggedSet(5, 90)]),
      at(19, 18, dips, [LoggedSet(8, 30)]),
      at(9, 18, 'EIeI8Vf', [LoggedSet(5, 100)]),
      at(8, 18, dips, [LoggedSet(8, 40)]),
      at(7, 18, dips, [LoggedSet(8, 20), LoggedSet(8, 25)]),
    ]);
    final r = fit.rangeReport(shiftDays(todayDate(), -13), todayDate());
    expect([for (final x in r.records) (x.id, x.kg)], [('EIeI8Vf', 100.0), (dips, 20.0)]);
    final table = reportBlocks(r, ReportKind.training).whereType<RepTable>().first;
    expect([for (final row in table.rows) row[1]], ['220.5 lb', '20 kg']);
    expect([for (final l in r.lifts) if (l.id == dips) (l.best, l.change)], [(0.0, null)]);

    dayCutoffHour = 4;
    addTearDown(() => dayCutoffHour = 0);
    fit.sessions
      ..clear()
      ..add(at(5, 2, dips, [LoggedSet(8, 20)]));
    RangeReport on(int daysAgo) => fit.rangeReport(shiftDays(todayDate(), -daysAgo), shiftDays(todayDate(), -daysAgo));
    expect([on(5).sessions, on(4).sessions], [1, 0], reason: '2:30 at night still belongs to the evening');
    expect(reportBlocks(on(5), ReportKind.training).whereType<RepDay>(), hasLength(1));
  });

  test('el CSV del informe solo lleva sus días', () {
    log(40, 100);
    log(3, 105);
    final r = fit.rangeReport(today.subtract(const Duration(days: 6)), today);
    final csv = fit.reportWorkoutsCsv(r).trim().split('\n');
    expect(csv, hasLength(3), reason: 'cabecera y las dos series del día 3');
    expect(csv.skip(1).every((l) => l.contains(',105,')), true);
  });

  test('peso al principio y al final', () {
    log(3, 100);
    fit.bodyweight.addAll([
      BodyweightEntry(today.subtract(const Duration(days: 5)), 82),
      BodyweightEntry(today.subtract(const Duration(days: 1)), 81),
    ]);
    final r = fit.rangeReport(today.subtract(const Duration(days: 6)), today);
    expect(r.weightFrom, 82);
    expect(r.weightTo, 81);
    expect(fit.rangeReport(today.subtract(const Duration(days: 100)), today.subtract(const Duration(days: 90))).empty,
        true);
  });

  test('QA-161b a record of a late workout stands on the day the workout belongs to', () {
    fit.sessions.addAll([
      LoggedSession(DateTime(2026, 6, 10, 18), 3000, [LoggedExercise('EIeI8Vf', 'Bench', 'chest', [LoggedSet(5, 60)])]),
      LoggedSession(DateTime(2026, 8, 1, 0, 20), 3000, [LoggedExercise('EIeI8Vf', 'Bench', 'chest', [LoggedSet(5, 70)])]),
    ]);
    final r = fit.rangeReport(DateTime(2026, 7), DateTime(2026, 7, 31));
    expect([for (final x in r.records) (x.kg, x.date)], [(70.0, DateTime(2026, 7, 31))]);
  });

  test('QA-109e a workout after midnight counts on its own day everywhere', () {
    dayCutoffHour = 4;
    addTearDown(() => dayCutoffHour = 0);
    final eve = DateTime(2026, 5, 9), next = DateTime(2026, 5, 10);
    fit.sessions.addAll([
      LoggedSession(DateTime(2026, 5, 10, 0, 20), 3600, [LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(5, 60)])]),
      LoggedSession(DateTime(2026, 5, 10, 2), 1800, [LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(6, 65)])]),
    ]);
    fit.bodyweight.add(BodyweightEntry(DateTime(2026, 5, 10, 1), 80));
    fit.measures.add(BodyMeasure(DateTime(2026, 5, 10, 1), 'bodyfat', 17.5));
    final r = fit.rangeReport(eve, eve), later = fit.rangeReport(next, next);
    expect((r.sessions, r.sets, r.minutes, r.weightFrom), (2, 2, 90, 80));
    expect((later.sessions, later.weightFrom), (0, null));
    expect(reportMarkdown(reportBlocks(r, ReportKind.full)), contains('17.5'));
    expect(reportMarkdown(reportBlocks(later, ReportKind.full)), isNot(contains('17.5')));
    for (final section in [ReportSection.workouts, ReportSection.sessions, ReportSection.weighIns]) {
      final rows = fit.reportSectionCsv(r, section).trim().split('\n').skip(1);
      expect(rows, isNotEmpty);
      expect(rows, everyElement(startsWith('2026-05-09')), reason: section.name);
    }
    final own = parseImport(fit.exportCsv());
    expect(fit.importParsedSessions(own.sessions), 0, reason: 'the own file brings nothing twice');
  });
}
