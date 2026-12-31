import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/body_map.dart';
import 'package:gymmane/widgets/scroll_away.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('rutinas en inicio', () {
    late List<String> ids;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
      ids = fit.allExercises.take(6).map((e) => e.id).toList();
    });

    tearDown(() {
      if (fit.session != null) fit.saveAndExit();
    });

    String routineWith(String name, List<String> exs) {
      final r = fit.createRoutine(name);
      for (final id in exs) {
        fit.toggleRoutineExercise(r, id);
      }
      return r;
    }

    LoggedSession done(String routineId, int ago) => LoggedSession(
          DateTime.now().copyWith(hour: 12).subtract(Duration(days: ago)),
          1800,
          [LoggedExercise(ids[0], 'x', 'chest', [LoggedSet(8, 60)])],
          routineId: routineId,
        );

    group('#174 rutina de hoy hecha', () {
      test('tras hacerla no queda nada pendiente hoy', () {
        final r = routineWith('Básica', ids.take(2).toList());
        fit.weeklyPlan[DateTime.now().weekday] = r;
        expect(fit.pendingRoutinesOn(DateTime.now()).map((e) => e.id), [r]);

        fit.sessions.add(done(r, 0));
        expect(fit.pendingRoutinesOn(DateTime.now()), isEmpty);
        expect(fit.todayRoutine?.id, r);
      });

      testWidgets('#593 tocar la tarjeta de la rutina hecha abre su registro', (tester) async {
        final r = routineWith('Pecho', ids.take(2).toList());
        fit.weeklyPlan[DateTime.now().weekday] = r;
        final other = LoggedSession(DateTime.now().copyWith(hour: 12, minute: 30), 600,
            [LoggedExercise(ids[3], 'y', 'back', [LoggedSet(5, 40)])]);
        final mine = done(r, 0);
        fit.sessions.addAll([mine, other]);
        fit.resetRoute('home');
        await tester.pumpWidget(const GymManeApp());
        await tester.pump();

        expect(find.text(t.doneToday), findsOneWidget);
        await tester.tap(find.byType(BodyTintMap), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 400));
        expect(fit.route, 'workout');
        expect(fit.viewedSession, same(mine), reason: 'la de su rutina, no la última suelta');

        fit.popRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.bySemanticsLabel(t.trainAgain));
        await tester.pumpAndSettle(const Duration(milliseconds: 100));
        await tester.tap(find.text('Pecho').last);
        await tester.pump(const Duration(milliseconds: 600));
        expect(fit.session, isNotNull, reason: 'el botón sigue empezando otra vez');
        expect(fit.route, isNot('workout'));
        fit.saveAndExit();
        await tester.pump(const Duration(seconds: 2));
      });
    });

    group('#176 rutinas en inicio', () {
      test('la última hecha va primero y las nunca hechas al final en su orden', () {
        final a = routineWith('A', [ids[0]]);
        final b = routineWith('B', [ids[1]]);
        final c = routineWith('C', [ids[2]]);
        final d = routineWith('D', [ids[3]]);
        fit.sessions.addAll([done(a, 5), done(c, 1), done(a, 9)]);

        expect(fit.routinesByLastDone.map((r) => r.id), [c, a, b, d]);
        expect(fit.lastDoneOf(b), isNull);
      });
    });

    group('#175 ajustes de inicio', () {
      test('every extra card can be put on Home and is remembered', () async {
        expect(fit.homeCards, isEmpty);
        fit.toggleHomeCard('week');
        fit.toggleHomeCard('activity');
        fit.toggleHomeCard('steps');
        fit.toggleHomeCard('steps');
        fit.persistNow();
        fit.loadFromStore();
        expect(fit.homeCards, {'week', 'activity'});
      });

      test('a save from before the new Home opens with one card, and keeps no unknown one', () {
        final old = fit.toJson()
          ..['homeV'] = 2
          ..['showWeek'] = true
          ..['showRecs'] = true
          ..['homeOrder'] = ['folders', 'activity', 'weekdays'];
        fit.applyBackup(old);
        expect(fit.homeCards, isEmpty);
        expect(fit.homeOrderShown.toSet(), kHomeBlocks.toSet());
        expect(fit.homeOrderShown.indexOf('activity') < fit.homeOrderShown.indexOf('weekdays'), isTrue);
        fit.toggleHomeCard('week');
        fit.applyBackup(fit.toJson());
        expect(fit.homeCards, {'week'});
      });

      test('las series de la tarjeta semanal son las de la semana', () {
        fit.sessions.add(LoggedSession(DateTime.now(), 600, [
          LoggedExercise(ids[0], 'x', 'chest', [LoggedSet(8, 60), LoggedSet(8, 60)]),
        ]));
        expect(fit.weekSetCount, 2);
      });
    });
  });

  group('#234 tira de la semana', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
    });

    test('con una rutina pendiente el día sale a medias, no hecho', () {
      fit.toggleMultiPlan();
      final a = fit.createRoutine('A');
      final b = fit.createRoutine('B');
      final today = DateTime.now().weekday;
      fit.togglePlanDay(today, a);
      fit.togglePlanDay(today, b);
      expect(fit.isDayPartial(fit.todayIndex), isFalse);

      fit.sessions.add(LoggedSession(DateTime.now().copyWith(hour: 12), 600, [
        LoggedExercise('x', 'X', 'chest', [LoggedSet(5, 60)]),
      ], routineId: a));
      expect(fit.isDayDone(fit.todayIndex), isTrue);
      expect(fit.isDayPartial(fit.todayIndex), isTrue);

      fit.sessions.add(LoggedSession(DateTime.now().copyWith(hour: 12), 600, [
        LoggedExercise('x', 'X', 'chest', [LoggedSet(5, 60)]),
      ], routineId: b));
      expect(fit.isDayPartial(fit.todayIndex), isFalse);
    });

    test('QA-056 a past training day counts even with a second plan left', () {
      fit.toggleMultiPlan();
      if (fit.todayIndex == 0) fit.weekStartDay = DateTime.sunday;
      final i = fit.todayIndex - 1;
      final day = fit.dateForWeekday(i);
      final a = fit.createRoutine('A');
      final b = fit.createRoutine('B');
      fit.togglePlanDay(day.weekday, a);
      fit.togglePlanDay(day.weekday, b);
      fit.sessions.add(LoggedSession(day.copyWith(hour: 12), 600, [
        LoggedExercise('x', 'X', 'chest', [LoggedSet(5, 60)]),
      ], routineId: a));
      expect(fit.pendingRoutinesOn(day), hasLength(1));
      expect(fit.daysDoneThisWeek, 1);
      expect(fit.isDayDone(i), isTrue);
      expect(fit.isDayPartial(i), isFalse);
    });

    test('un día con una sola rutina sigue igual que antes', () {
      final a = fit.createRoutine('A');
      fit.togglePlanDay(DateTime.now().weekday, a);
      fit.sessions.add(LoggedSession(DateTime.now().copyWith(hour: 12), 600, [
        LoggedExercise('x', 'X', 'chest', [LoggedSet(5, 60)]),
      ], routineId: a));
      expect(fit.isDayPartial(fit.todayIndex), isFalse);
    });
  });

  group('objetivo semanal y racha', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.setUnits('kg');
    });

    tearDown(() {
      if (fit.session != null) fit.saveAndExit();
    });

    String idOf(String name) => fit.matchExerciseByName(name)!.id;

    Routine routineOf(List<String> names) {
      final id = fit.createRoutine('Push');
      for (final name in names) {
        fit.toggleRoutineExercise(id, idOf(name));
      }
      return fit.routines.firstWhere((r) => r.id == id);
    }

    LoggedSession logged(DateTime at, List<LoggedSet> sets, {String id = 'push', String primary = 'chest'}) =>
        LoggedSession(at, 600, [LoggedExercise(id, id, primary, sets)]);

    group('#117 objetivo semanal por días', () {
      test('dos sesiones el mismo día son un día', () {
        fit.sessions.add(logged(DateTime.now(), [LoggedSet(5, 60)]));
        fit.sessions.add(logged(DateTime.now(), [LoggedSet(5, 60)]));
        expect(fit.daysDoneThisWeek, 1);
      });

      test('marcar y desmarcar un día lo deja como estaba', () {
        final before = fit.daysDoneThisWeek;
        fit.toggleCheckin(fit.todayIndex);
        expect(fit.daysDoneThisWeek, before + 1);
        fit.toggleCheckin(fit.todayIndex);
        expect(fit.daysDoneThisWeek, before);
        expect(fit.currentStreak, 0);
      });
    });

    group('#85 racha con calendario', () {
      test('un día sin rutina no rompe la racha', () {
        final today = DateTime.now();
        final yesterday = DateTime(today.year, today.month, today.day - 1);
        final before = DateTime(today.year, today.month, today.day - 2, 18);
        fit.sessions.add(logged(DateTime(today.year, today.month, today.day, 18), [LoggedSet(5, 60)]));
        fit.sessions.add(logged(before, [LoggedSet(5, 60)]));
        expect(fit.currentStreak, 1);

        final r = routineOf(['Barbell Bench Press']);
        for (var d = 1; d <= 7; d++) {
          if (d != yesterday.weekday) fit.assignRoutineToDay(d, r.id);
        }
        expect(fit.currentStreak, 2);
      });

      test('un día marcado como enfermo no rompe la racha ni cuenta', () {
        final today = DateTime.now();
        final yesterday = DateTime(today.year, today.month, today.day - 1);
        fit.sessions.add(logged(DateTime(today.year, today.month, today.day, 18), [LoggedSet(5, 60)]));
        fit.sessions.add(logged(DateTime(today.year, today.month, today.day - 2, 18), [LoggedSet(5, 60)]));
        expect(fit.currentStreak, 1);
        fit.setDayOff(yesterday, 'sick');
        expect(fit.dayOffOn(yesterday), 'sick');
        expect(fit.currentStreak, 2);
        fit.setDayOff(yesterday, null);
        expect(fit.currentStreak, 1);
      });

      test('marcar un día como entrenado quita el motivo y al revés', () {
        final today = DateTime.now();
        final day = DateTime(today.year, today.month, today.day - 1);
        fit.setDayOff(day, 'travel');
        fit.setCheckedIn(day, true);
        expect(fit.dayOffOn(day), isNull);
        expect(fit.isCheckedIn(day), isTrue);
        fit.setDayOff(day, 'rest');
        expect(fit.isCheckedIn(day), isFalse);
        expect(fit.dayOffOn(day), 'rest');
      });

      test('los días libres sobreviven a guardar y cargar', () {
        final today = DateTime.now();
        final day = DateTime(today.year, today.month, today.day - 3);
        fit.setDayOff(day, 'injury');
        fit.persistNow();
        fit.loadFromStore();
        expect(fit.dayOffOn(day), 'injury');
      });

      test('con rotación, dos días de descanso seguidos no rompen la racha y tres sí', () {
        final today = DateTime.now();
        DateTime ago(int d) => DateTime(today.year, today.month, today.day - d, 18);
        fit.setRotation(true);
        fit.toggleRotationRoutine(routineOf(['Barbell Bench Press']).id);
        fit.sessions.add(logged(ago(0), [LoggedSet(5, 60)]));
        fit.sessions.add(logged(ago(3), [LoggedSet(5, 60)]));
        expect(fit.currentStreak, 2);
        fit.sessions.add(logged(ago(7), [LoggedSet(5, 60)]));
        expect(fit.currentStreak, 2);
      });
    });

    group('#488 racha por objetivo semanal', () {
      DateTime on(int week, int day) {
        final w = fit.weekStartDate;
        return DateTime(w.year, w.month, w.day + 7 * week + day, 18);
      }

      void train(int week, List<int> days) {
        for (final d in days) {
          fit.sessions.add(logged(on(week, d), [LoggedSet(5, 60)]));
        }
      }

      void goal(int n) => fit.updateProfile(weeklyGoalDelta: n - fit.profile.weeklyGoal);

      setUp(() => goal(3));

      test('entrenar otros días que los del plan no rompe la racha si se llega al objetivo', () {
        final r = routineOf(['Barbell Bench Press']);
        for (final i in [4, 5, 6]) {
          fit.assignRoutineToDay(fit.weekdayAt(i), r.id);
        }
        train(-1, [0, 1, 2]);
        train(-2, [0, 1, 2]);
        expect(fit.currentStreak, 0);
        fit.toggleStreakByGoal();
        expect(fit.currentStreak, 6);
      });

      test('una semana acabada por debajo del objetivo rompe la racha', () {
        fit.toggleStreakByGoal();
        train(-1, [1, 3, 5]);
        train(-2, [0, 6]);
        train(-3, [0, 1, 2]);
        expect(fit.currentStreak, 3);
      });

      test('la semana en curso no rompe la racha y suma lo que lleva', () {
        fit.toggleStreakByGoal();
        train(-1, [0, 2, 4]);
        train(-2, [1, 3, 5]);
        expect(fit.currentStreak, 6);
        fit.sessions.add(logged(DateTime.now(), [LoggedSet(5, 60)]));
        expect(fit.currentStreak, 7);
      });

      test('cada día libre baja el objetivo de esa semana', () {
        fit.toggleStreakByGoal();
        train(-1, [0, 2]);
        train(-2, [0, 1, 2]);
        expect(fit.currentStreak, 0);
        fit.setDayOff(on(-1, 4), 'sick');
        expect(fit.currentStreak, 5);
      });

      test('la primera semana, aunque sea corta, no rompe la racha', () {
        fit.toggleStreakByGoal();
        train(-1, [0, 1, 2]);
        train(-2, [6]);
        expect(fit.currentStreak, 4);
      });

      test('un objetivo de más de siete días pide la semana entera', () {
        fit.toggleStreakByGoal();
        goal(10);
        train(-1, [0, 1, 2, 3, 4, 5, 6]);
        train(-2, [0, 1, 2, 3, 4, 5]);
        train(-3, [0]);
        expect(fit.currentStreak, 7);
      });

      test('con rotación cuenta solo el objetivo semanal', () {
        fit.setRotation(true);
        fit.toggleRotationRoutine(routineOf(['Barbell Bench Press']).id);
        fit.toggleStreakByGoal();
        train(-1, [0, 1, 2]);
        train(-2, [0, 1, 2]);
        expect(fit.currentStreak, 6);
      });

      test('las semanas empiezan el día elegido en ajustes', () {
        fit.toggleStreakByGoal();
        goal(2);
        fit.setWeekStart(DateTime.monday);
        train(-1, [5, 6]);
        train(-2, [0, 1]);
        train(-3, [0]);
        expect(fit.currentStreak, 5);
        fit.setWeekStart(DateTime.sunday);
        expect(fit.currentStreak, lessThan(5));
      });
    });
  });

  group('hábitos y ajustes de inicio', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.setUnits('kg');
    });

    String bench() => fit.matchExerciseByName('Barbell Bench Press')!.id;

    group('hábitos (recordatorio inteligente)', () {
      void logAt(DateTime when, int minutes) {
        fit.sessions.add(LoggedSession(when, minutes * 60,
            [LoggedExercise(bench(), 'Bench', 'chest', [LoggedSet(5, 60)])]));
      }

      test('sin historial no hay hábito', () {
        expect(fit.usualWeekdays, isEmpty);
        expect(fit.usualStartMinute, isNull);
        expect(fit.hasTrainingHabit, isFalse);
      });

      test('saca los días que más entrenas y la hora de siempre', () {
        final today = todayDate(), monday = shiftDays(today, 1 - today.weekday - 21);
        for (var week = 0; week < 3; week++) {
          logAt(shiftDays(monday, 7 * week).copyWith(hour: 20), 60);
          logAt(shiftDays(monday, 7 * week + 2).copyWith(hour: 20), 60);
        }
        expect(fit.usualWeekdays, [1, 3]);
        expect(fit.usualStartMinute, 19 * 60);
        expect(fit.hasTrainingHabit, isTrue);
      });

      test('el foco de hoy sigue siendo uno de los tres días', () {
        final today = DateTime.now();
        for (var week = 1; week <= 3; week++) {
          fit.sessions.add(LoggedSession(today.copyWith(hour: 12).subtract(Duration(days: 7 * week)), 3600,
              [LoggedExercise(bench(), 'Bench', 'chest', [LoggedSet(5, 60)])]));
        }
        expect(fit.familyOnWeekday(today.weekday), 'push');
        expect(fit.suggestedFocus.muscles, contains('chest'));
      });
    });

    group('ajustes nuevos', () {
      test('el objetivo semanal es el que se enseña en el anillo', () {
        fit.updateProfile(weeklyGoalDelta: 10 - fit.profile.weeklyGoal);
        expect(fit.weeklyTarget, 10);
        expect(fit.goalPct, 0);
      });

      test('el foco de hoy se puede apagar y se guarda', () {
        expect(fit.showFocus, isTrue);
        fit.toggleFocusCard();
        final saved = fit.toJson();
        fit.resetAllData();
        fit.applyBackup(saved);
        expect(fit.showFocus, isFalse);
      });

      test('la hora del aviso se guarda y se puede quitar', () {
        fit.setTrainReminder(19 * 60 + 30);
        final saved = fit.toJson();
        fit.resetAllData();
        fit.applyBackup(saved);
        expect(fit.trainReminderMin, 19 * 60 + 30);
        fit.setTrainReminder(null);
        expect(fit.trainReminderMin, isNull);
      });
    });
  });

  group('tarjeta que se aleja', () {
    Future<ScrollController> pump(WidgetTester tester) async {
      final ctrl = ScrollController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: ctrl,
            child: Column(children: [
              const SizedBox(height: 80),
              const ScrollAway(child: SizedBox(key: Key('card'), height: 200)),
              const SizedBox(height: 2000),
            ]),
          ),
        ),
      ));
      await tester.pump();
      return ctrl;
    }

    double progress(WidgetTester tester) =>
        tester.state<ScrollAwayState>(find.byType(ScrollAway)).progress.value;

    double opacity(WidgetTester tester) => tester
        .widget<Opacity>(find.descendant(of: find.byType(ScrollAway), matching: find.byType(Opacity)))
        .opacity;

    testWidgets('quieta arriba, a medias al bajar y del todo cuando sale', (tester) async {
      final ctrl = await pump(tester);
      expect(progress(tester), 0);
      expect(opacity(tester), 1);

      ctrl.jumpTo(10);
      await tester.pump();
      expect(progress(tester), 0);

      ctrl.jumpTo(148);
      await tester.pump();
      expect(progress(tester), closeTo(0.5, 0.001));
      expect(opacity(tester), inExclusiveRange(0, 1));

      ctrl.jumpTo(600);
      await tester.pump();
      expect(progress(tester), 1);
      expect(opacity(tester), 0);

      ctrl.jumpTo(0);
      await tester.pump();
      expect(progress(tester), 0);
      expect(opacity(tester), 1);
    });

    testWidgets('en cascada: cada tarjeta espera a llegar arriba para irse', (tester) async {
      final ctrl = ScrollController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: ctrl,
            child: const Column(children: [
              ScrollAway(key: Key('a'), child: SizedBox(height: 200)),
              ScrollAway(key: Key('b'), child: SizedBox(height: 200)),
              SizedBox(height: 2000),
            ]),
          ),
        ),
      ));
      await tester.pump();
      double of(String k) => tester.state<ScrollAwayState>(find.byKey(Key(k))).progress.value;

      ctrl.jumpTo(100);
      await tester.pump();
      expect(of('a'), closeTo(0.5, 0.001));
      expect(of('b'), 0);

      ctrl.jumpTo(130);
      await tester.pump();
      expect(of('b'), 0);

      ctrl.jumpTo(300);
      await tester.pump();
      expect(of('a'), 1);
      expect(of('b'), inExclusiveRange(0, 1));
    });

    testWidgets('sin animaciones del sistema no se mueve', (tester) async {
      await tester.pumpWidget(const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(child: ScrollAway(child: SizedBox(height: 200))),
        ),
      ));
      expect(find.byType(Transform), findsNothing);
    });
  });
}
