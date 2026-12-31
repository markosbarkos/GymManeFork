import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/models/profile.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/profile_screen.dart';
import 'package:gymmane/screens/recap_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/profile_avatar.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.sessions.clear();
    fit.profile.badge = '';
    fit.profile.handle = '';
    fit.profile.since = null;
  });

  test('the handle falls back to the name until you set your own', () {
    fit.profile.name = 'Inlitx Lifts';
    expect(fit.profileHandle, 'inlitxlifts');

    fit.setProfileHandle(' my.handle! ');
    expect(fit.profileHandle, 'my.handle');
  });

  test('the badge is a toggle, not a one-way door', () {
    fit.setProfileBadge('blue');
    expect(fit.profile.badge, 'blue');

    fit.setProfileBadge('green');
    expect(fit.profile.badge, 'green');

    fit.setProfileBadge('green');
    expect(fit.profile.badge, '', reason: 'tocar la que tienes la quita');
  });

  test('the join date comes from the first workout, not from today', () {
    final old = DateTime.now().subtract(const Duration(days: 400));
    fit.sessions.add(LoggedSession(old, 1800, const []));
    fit.persistNow();
    fit.profile.since = null;
    fit.loadFromStore();

    expect(fit.memberSince.year, old.year);
    expect(fit.memberSince.month, old.month);
  });

  LoggedSession lift(DateTime at, List<(String, double)> work) => LoggedSession(at, 1800, [
        for (final (id, kg) in work) LoggedExercise(id, id, 'chest', [LoggedSet(8, kg), LoggedSet(8, kg)]),
      ]);

  test('the month recap finds new exercises, the longest streak and the toughest session', () {
    fit.sessions.addAll([
      lift(DateTime(2026, 8, 10, 19), [('EIeI8Vf', 60)]),
      lift(DateTime(2026, 9, 3, 19), [('EIeI8Vf', 60), ('qXTaZnJ', 80)]),
      lift(DateTime(2026, 9, 4, 19), [('EIeI8Vf', 60)]),
      lift(DateTime(2026, 9, 5, 19), [('EIeI8Vf', 60)]),
      lift(DateTime(2026, 9, 20, 19), [('EIeI8Vf', 100), ('qXTaZnJ', 140)]),
    ]);
    final extras = recapExtras(fit.recapFor(DateTime(2026, 9)));

    expect(extras.fresh, ['qXTaZnJ'], reason: 'la sentadilla es nueva; el press ya se hizo en agosto');
    expect(extras.streak, 3);
    expect(extras.peak?.date, DateTime(2026, 9, 20, 19));
    expect(extras.yearAgo, 0);
  });

  for (final width in [320.0, 360.0, 412.0, 600.0, 1000.0]) {
    testWidgets('#618 the recap month has seven days a week at $width', (tester) async {
      final nunito = FontLoader('Nunito');
      for (final w in ['Medium', 'Bold', 'ExtraBold']) {
        nunito.addFont(rootBundle.load('assets/fonts/Nunito-$w.ttf'));
      }
      await nunito.load();
      tester.view.physicalSize = Size(width, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      fit.sessions.add(lift(DateTime.now(), [('EIeI8Vf', 60)]));
      await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const RecapScreen()));
      await tester.pump(const Duration(seconds: 2));
      await tester.drag(find.byType(PageView).first, const Offset(0, -700));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      Offset at(int day) => tester.getCenter(find.descendant(
            of: find.byType(AnimatedContainer),
            matching: find.text('$day'),
          ));
      final month = fit.recapMonth;
      final lead = (month.weekday - fit.weekStartDay + 7) % 7;
      for (var d = 1; d <= 21; d++) {
        expect(at(d + 7).dx, moreOrLessEquals(at(d).dx, epsilon: 0.5), reason: '$d and ${d + 7} fall on the same weekday');
        expect(at(d + 7).dy, greaterThan(at(d).dy));
      }
      expect(at(8 - lead).dy, greaterThan(at(1).dy), reason: 'the second week starts on its own row');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }

  test('the year recap covers the whole year and compares with the one before', () {
    fit.sessions.addAll([
      lift(DateTime(2025, 6, 10, 19), [('EIeI8Vf', 50)]),
      lift(DateTime(2026, 1, 5, 19), [('EIeI8Vf', 60)]),
      lift(DateTime(2026, 3, 31, 19), [('EIeI8Vf', 70)]),
      lift(DateTime(2026, 4, 1, 19), [('EIeI8Vf', 70), ('qXTaZnJ', 80)]),
      lift(DateTime(2026, 11, 2, 19), [('EIeI8Vf', 90)]),
      lift(DateTime(2026, 11, 20, 19), [('EIeI8Vf', 100)]),
      lift(DateTime(2027, 1, 2, 19), [('EIeI8Vf', 120)]),
    ]);
    final year = fit.recapForYear(2026);
    final extras = recapExtras(year);

    expect(year.year, isTrue);
    expect(year.end, DateTime(2027));
    expect(year.workouts, 5, reason: 'ni junio de 2025 ni enero de 2027');
    expect(year.months, [1, 0, 1, 1, 0, 0, 0, 0, 0, 0, 2, 0]);
    expect(year.sessionMinutes.length, 12, reason: 'las barras del tiempo van por meses');
    expect(year.records.map((r) => r.id), ['EIeI8Vf'], reason: 'récord frente a lo de antes de enero');
    expect(extras.streak, 2, reason: '31 de marzo y 1 de abril van seguidos aunque cambie el mes');
    expect(extras.fresh, ['qXTaZnJ']);
    expect(extras.yearAgo, 0);
    expect(fit.recapForYear(2025).workouts, 1);
    expect(recapTitle(year), '2026');
  });

  test('one logged food day is enough for the food page of the recap', () {
    final now = DateTime.now();
    fit.sessions.add(lift(DateTime(now.year, now.month, 1, 19), [('EIeI8Vf', 60)]));
    fit.nutritionBeta = true;
    fit.foodLog.clear();
    fit.nutritionDay = DateTime(now.year, now.month, 1);
    fit.logQuick('Pollo', const Macros(kcal: 600, protein: 400, carbs: 50, fat: 10));
    fit.logQuick('Pollo', const Macros(kcal: 100, protein: 10, carbs: 5, fat: 1));
    final food = recapExtras(fit.recapFor(DateTime(now.year, now.month))).food;

    expect(food?.days, 1);
    expect(food?.hit, 1);
    expect(food?.starTimes, 1, reason: 'dos veces el mismo día cuenta como un día');
    expect(food?.star, isNull, reason: 'una comida estrella pide repetirla otro día');
    fit.foodLog.clear();
    fit.nutritionDay = DateTime(now.year, now.month, now.day);
  });

  test('the exercise wall never repeats a drawing, even with a single exercise', () {
    fit.sessions.add(lift(DateTime(2026, 9, 3, 19), [('EIeI8Vf', 60)]));
    final alone = recapWallIds(fit.recapFor(DateTime(2026, 9)));
    expect(alone.first, 'EIeI8Vf');
    expect(alone.length, 10, reason: 'con uno solo se completa con otros del mismo músculo');
    expect(alone.toSet().length, alone.length, reason: 'sin repetir dibujos');

    fit.sessions.insert(0, lift(DateTime(2026, 8, 3, 19), [('qXTaZnJ', 80), ('eZyBC3j', 50), ('kTbSH9h', 40)]));
    expect(recapWallIds(fit.recapFor(DateTime(2026, 9))).take(4), ['EIeI8Vf', 'qXTaZnJ', 'eZyBC3j', 'kTbSH9h']);
  });

  test('the age is kept as a birth year, so it goes up by itself every year', () {
    final year = DateTime.now().year;
    final old = Profile.fromJson({'age': 30});
    expect(old.age, 30);
    expect(old.toJson()['born'], year - 30);
    final saved = Profile.fromJson({'age': 30, 'born': year - 31});
    expect(saved.age, 31);
    saved.age = 25;
    expect(Profile.fromJson(saved.toJson()).age, 25);
  });

  test('a full birth date gives the exact age and survives a save', () {
    final now = DateTime.now();
    final p = Profile()..setBirthday(DateTime(now.year - 30, 12, 31));
    final birthdayDone = now.month == 12 && now.day == 31;
    expect(p.age, birthdayDone ? 30 : 29);
    expect(p.born, now.year - 30);
    final back = Profile.fromJson(p.toJson());
    expect(back.birthday, DateTime(now.year - 30, 12, 31));
    expect(back.age, p.age);
    final jan = Profile()..setBirthday(DateTime(now.year - 30, 1, 1));
    expect(jan.age, 30);
    jan.age = 40;
    expect(jan.birthday, DateTime(now.year - 40, 1, 1));
    final leap = Profile()..setBirthday(DateTime(2000, 2, 29));
    leap.age = leap.age + 1;
    expect(leap.birthday, DateTime(1999, 2, 28));
    expect(Profile.fromJson({'born': 1990}).birthday, isNull);
  });

  testWidgets('QA-128 "See all" stands at the right side of its row', (tester) async {
    tester.view.physicalSize = const Size(384, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    fit.nutritionBeta = false;
    fit.sessions.add(lift(DateTime.now(), [('EIeI8Vf', 60)]));
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: ProfileScreen())));
    await tester.pump(const Duration(seconds: 2));
    final all = find.text(t.healthSeeAll);
    expect(all, findsWidgets);
    for (final e in all.evaluate()) {
      expect(tester.getRect(find.byElementPredicate((x) => x == e)).right, greaterThan(384 - 48));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  group('QA-120 pulling the profile page down', () {
    Future<Offset Function()> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(384, 832);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      fit.nutritionBeta = false;
      await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: ProfileScreen())));
      await tester.pump(const Duration(seconds: 2));
      final camera = find.byIcon(PhosphorIconsRegular.camera).first;
      return () => tester.getCenter(find.byType(ProfileAvatar)) - tester.getCenter(camera);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }

    testWidgets('the picture stays by its camera button in every frame', (tester) async {
      final place = await open(tester);
      final home = tester.getCenter(find.byType(ProfileAvatar));
      final rest = place();
      final g = await tester.startGesture(const Offset(192, 500));
      final steps = [
        for (var i = 0; i < 60; i++) const Offset(0, 4),
        for (var i = 0; i < 12; i++) Offset(i.isEven ? 1 : -1, i.isEven ? 1 : -1),
        for (var i = 0; i < 4; i++) Offset.zero,
        for (var i = 0; i < 20; i++) const Offset(0, -4),
        for (var i = 0; i < 10; i++) const Offset(3, 2),
      ];
      var last = home;
      for (final step in steps) {
        await g.moveBy(step);
        await tester.pump(const Duration(milliseconds: 8));
        expect(find.byType(ProfileAvatar), findsOneWidget);
        final at = tester.getCenter(find.byType(ProfileAvatar));
        expect((place() - rest).distance, lessThan(0.01));
        expect(at.dx, moreOrLessEquals(home.dx, epsilon: 0.01));
        expect((at - last).distance, lessThanOrEqualTo(step.dy.abs() + 0.01), reason: 'never faster than the finger');
        last = at;
      }
      expect(last.dy, greaterThan(home.dy + 10), reason: 'the page follows the finger');
      for (var i = 0; i < 40; i++) {
        await g.moveBy(Offset(0, i.isEven ? 6 : -6));
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(tester.getCenter(find.byType(ProfileAvatar)).dy, moreOrLessEquals(last.dy, epsilon: 0.01),
          reason: 'a trembling finger does not make it creep');
      await g.up();
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((place() - rest).distance, lessThan(0.01));
      }
      expect(tester.getCenter(find.byType(ProfileAvatar)), home);
      expect(find.byType(RecapScreen), findsNothing);
      await close(tester);
    });

    testWidgets('pulling far and letting go still opens the month, and the page is back afterwards', (tester) async {
      await open(tester);
      final home = tester.getCenter(find.byType(ProfileAvatar));
      final g = await tester.startGesture(const Offset(192, 100));
      for (var i = 0; i < 70; i++) {
        await g.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 8));
      }
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(RecapScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(RecapScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(RecapScreen), findsNothing);
      expect(tester.getCenter(find.byType(ProfileAvatar)), home);
      await close(tester);
    });

    testWidgets('QA-199d a finger that is still down when the page goes does no harm', (tester) async {
      await open(tester);
      for (final far in [6, 80]) {
        final g = await tester.startGesture(const Offset(192, 100));
        for (var i = 0; i < far; i++) {
          await g.moveBy(const Offset(0, 10));
          await tester.pump(const Duration(milliseconds: 8));
        }
        await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Text('next')));
        await g.moveBy(const Offset(0, 10));
        await g.up();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(find.byType(RecapScreen), findsNothing);
        await open(tester);
      }
      await close(tester);
    });

    testWidgets('a second finger, a sideways swipe or a taken away touch opens nothing', (tester) async {
      await open(tester);
      final home = tester.getCenter(find.byType(ProfileAvatar));
      final side = await tester.startGesture(const Offset(60, 400));
      for (var i = 0; i < 30; i++) {
        await side.moveBy(const Offset(8, 3));
        await tester.pump(const Duration(milliseconds: 8));
        expect(tester.getCenter(find.byType(ProfileAvatar)), home);
      }
      await side.up();
      await tester.pump(const Duration(seconds: 1));

      final one = await tester.startGesture(const Offset(150, 100), pointer: 21);
      final two = await tester.startGesture(const Offset(250, 100), pointer: 22);
      for (var i = 0; i < 25; i++) {
        await one.moveBy(const Offset(0, 4));
        await two.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 8));
      }
      final held = tester.getCenter(find.byType(ProfileAvatar));
      expect(held.dy - home.dy, lessThan(40), reason: 'only the first finger pulls');
      await two.up();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getCenter(find.byType(ProfileAvatar)), held);
      for (var i = 0; i < 70; i++) {
        await one.moveBy(const Offset(0, 9));
        await tester.pump(const Duration(milliseconds: 8));
      }
      await one.cancel();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(RecapScreen), findsNothing);
      expect(tester.getCenter(find.byType(ProfileAvatar)), home);
      await close(tester);
    });
  });
}
