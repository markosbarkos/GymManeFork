import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/widgets/glass.dart';
import 'package:gymmane/widgets/keyboard_guard.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = false;
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const GymManeApp());
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  final next = find.byIcon(PhosphorIconsBold.caretRight);

  Future<void> close(WidgetTester tester) async {
    fit.onboarded = true;
    fit.persistNow();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  testWidgets('the seven steps, once, and nothing can be left out', (tester) async {
    await open(tester);
    expect(find.text('0 of 7'), findsOneWidget);
    expect(find.text('7 quick steps'), findsOneWidget);
    await tap(tester, find.text('Start'));

    expect((find.text('1 of 7').evaluate().length, fit.units, fit.isInches), (1, 'lb', true));
    expect(fit.sexKnown, isFalse);
    await tap(tester, next);
    expect(find.text('Save'), findsOneWidget, reason: 'the missing date of birth opens');
    await tap(tester, find.text('Save'));
    expect(fit.profile.birthday, isNotNull);
    await tap(tester, next);
    expect(find.text('1 of 7'), findsOneWidget, reason: 'female or male is still missing');
    await tap(tester, find.text('Female'));
    await tap(tester, find.bySemanticsLabel(t.increase).last);
    await tap(tester, next);

    expect(find.text('2 of 7'), findsOneWidget);
    expect(find.text('Not free'), findsOneWidget);
    await tap(tester, next);
    await tap(tester, find.text('Save'));
    expect(fit.freeWeek[0], [(from: 18 * 60, to: 19 * 60)]);
    expect(find.text('You start with'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel(RegExp('Thursday')));
    await tap(tester, find.text('Same times as Monday'));
    expect(find.text('Mon\u00a06\u00a0PM and Thu\u00a06\u00a0PM'), findsOneWidget);
    await tap(tester, next);

    await tap(tester, next);
    expect(find.text('3 of 7'), findsOneWidget, reason: 'a place is needed');
    await tap(tester, find.text('Home'));
    await tap(tester, next);
    expect(find.text('4 of 7'), findsOneWidget);
    await tap(tester, find.text('Pull-up bar'));
    await tester.enterText(find.byType(TextField), 'ring');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Rings'));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(fit.gear, {'home': {'mat', 'chair', 'bar', 'rings'}});
    await tap(tester, next);

    expect(find.text('5 of 7'), findsOneWidget);
    await tap(tester, find.text('Hard'));
    await tap(tester, next);
    expect(find.text('6 of 7'), findsOneWidget);
    expect(fit.bySets, isTrue, reason: 'sets are already picked');
    await tap(tester, next);
    expect(find.text('7 of 7'), findsOneWidget);
    await tap(tester, next);
    expect(find.text('All done'), findsOneWidget);
    expect(fit.onboarded, isFalse);
    await tester.tap(find.text('Let\u2019s go'));
    await tester.pump(const Duration(seconds: 2));
    expect((fit.onboarded, fit.route, fit.level, fit.profile.sex), (true, 'home', 2, 'female'));
    expect(fit.places.single.name, 'Home');
    await close(tester);
  });

  testWidgets('back goes one step back and keeps what you picked', (tester) async {
    await open(tester);
    expect(find.byIcon(PhosphorIconsRegular.caretLeft), findsNothing);
    fit.updateProfile(birthday: DateTime(2001, 6, 14));
    fit.pickSex('male');
    await tap(tester, find.text('Start'));
    expect(find.text('Jun 14, 2001'), findsOneWidget);
    await tap(tester, next);
    await tap(tester, find.byIcon(PhosphorIconsRegular.caretLeft));
    expect(find.text('1 of 7'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('0 of 7'), findsOneWidget);
    expect(fit.onboarded, isFalse);
    await close(tester);
  });

  testWidgets('Ask AI copies a text and reads the answer, or changes nothing', (tester) async {
    var board = '';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') board = (call.arguments as Map)['text'] as String;
      return call.method == 'Clipboard.getData' ? {'text': board} : null;
    });
    addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(tester);
    fit.updateProfile(birthday: DateTime(2001, 6, 14));
    fit.pickSex('male');
    await tap(tester, find.text('Start'));
    await tap(tester, next);
    await tap(tester, find.text('Ask AI'));
    await tap(tester, find.text('1. Copy this to your AI'));
    expect(board, freeTimesPrompt);

    board = 'Sorry, I cannot do that.';
    await tap(tester, find.text('2. Paste its answer here'));
    expect(find.text('Nothing changed. Copy your AI\u2019s last answer, all of it, then paste again.'), findsOneWidget);
    expect(fit.freeWeek.isEmpty, isTrue);

    board = '{"gymmane":"free-times","version":1,"days":{"Mon":[{"from":"03:00","to":"04:00"},'
        '{"from":"20:00","to":"21:00"}],"Tue":[],"Wed":[],"Thu":[{"from":"20:00","to":"21:30"}],"Fri":[],"Sat":[],"Sun":[]}}';
    await tester.tap(find.text('2. Paste its answer here'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Mon\u00a08\u00a0PM and Thu\u00a08\u00a0PM'), findsOneWidget);
    expect(find.textContaining('3:00 AM', findRichText: true), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await close(tester);
  });

  testWidgets('no step spills over, on any screen', (tester) async {
    for (final (size, text) in const [
      (Size(320, 568), 1.0),
      (Size(360, 640), 1.3),
      (Size(844, 390), 1.0),
      (Size(1280, 800), 1.0),
    ]) {
      fit.resetAllData();
      fit.updateProfile(birthday: DateTime(2001, 9, 24));
      fit.pickSex('male');
      fit.setFreeWeek([for (var d = 0; d < 7; d++) d]
          .fold(const FreeWeek(), (w, d) => w.put(d, (from: 480, to: 600)).put(d, (from: 1200, to: 1290))));
      fit.toggleSpot('home');
      fit.toggleSpot('gym');
      tester.platformDispatcher.textScaleFactorTestValue = text;
      await open(tester, size: size);
      await tap(tester, find.text('Start'));
      for (var step = 1; step <= 7; step++) {
        expect(find.text('$step of 7'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$size step $step');
        await tap(tester, next);
      }
      expect(find.text('All done'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$size done');
      await tester.pumpWidget(const SizedBox());
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await close(tester);
  });

  testWidgets('QA-135 the search for items stays above the keyboard, also sideways', (tester) async {
    fit.resetAllData();
    fit.completeOnboarding();
    fit.toggleSpot('home');
    for (final size in const [Size(832, 384), Size(384, 832)]) {
      fit.resetRoute('home');
      fit.pushRoute('setup/items');
      await open(tester, size: size);
      await tap(tester, find.byType(TextField));
      tester.view.viewInsets = FakeViewPadding(bottom: size.height);
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byType(TextField));
      expect(tester.takeException(), isNull, reason: '$size');
      expect(field.bottom, lessThan(size.height / 2), reason: '$size');
      await tester.enterText(find.byType(TextField), 'dumb');
      await tester.pumpAndSettle();
      expect(find.text('dumb'), findsOneWidget);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.text(t.itemsTitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
    await close(tester);
  });

  testWidgets('QA-220 a double tap on the bin of a free time takes away one time', (tester) async {
    fit.resetAllData();
    fit.completeOnboarding();
    const times = [(from: 420, to: 480), (from: 700, to: 760), (from: 1000, to: 1100)];
    for (final gap in const [40, 120, 250]) {
      fit.setFreeWeek(times.fold(const FreeWeek(), (week, time) => week.put(0, time)));
      fit.resetRoute('home');
      fit.pushRoute('setup/free');
      await open(tester, size: const Size(384, 832));
      final bin = tester.getCenter(find.byIcon(PhosphorIconsRegular.trash).first);
      await tester.tapAt(bin);
      await tester.pump(Duration(milliseconds: gap));
      await tester.tapAt(bin);
      await tester.pumpAndSettle(const Duration(milliseconds: 500));
      expect(fit.freeWeek[0], times.sublist(1), reason: '$gap ms');
      await tap(tester, find.byIcon(PhosphorIconsRegular.trash).first);
      expect(fit.freeWeek[0], times.sublist(2), reason: 'a later tap still works');
      await tester.pumpWidget(const SizedBox());
    }
    await close(tester);
  });

  testWidgets('QA-221 the items stay in reach sideways while a workout waits', (tester) async {
    fit.resetAllData();
    fit.completeOnboarding();
    fit.toggleSpot('home');
    fit.setFreeWeek(const FreeWeek().put(0, (from: 420, to: 480)));
    fit
      ..updateProfile(birthday: DateTime(1995, 5, 5))
      ..pickSex('male')
      ..finishSetup()
      ..startCourse()
      ..parkSession();
    expect(fit.sessionParked, isTrue);
    for (final route in const ['setup/items', 'make-course']) {
      for (final (size, text) in const [
        (Size(740, 360), 1.0),
        (Size(832, 384), 1.0),
        (Size(832, 384), 2.0),
        (Size(892, 412), 1.3),
        (Size(384, 832), 1.0),
      ]) {
        if (route == 'make-course' && size.height < 380) continue;
        fit.resetRoute('home');
        fit.pushRoute(route);
        tester.view.padding = tester.view.viewPadding = const FakeViewPadding(top: 48, bottom: 48);
        tester.platformDispatcher.textScaleFactorTestValue = text;
        await open(tester, size: size);
        for (var i = 0; route == 'make-course' && find.byType(TextField).evaluate().isEmpty; i++) {
          expect(i, lessThan(4));
          await tap(tester, next);
        }
        expect(tester.takeException(), isNull, reason: '$route $size $text');
        expect(tester.getSize(find.byType(ListView)).height, greaterThan(40), reason: '$route $size $text');
        if (size.height > 800) expect(find.text(t.itemsTitle), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    fit.discardSession();
    await close(tester);
  });

  group('hueco del teclado que se queda puesto', () {
    Widget host(ValueNotifier<double> seen) => MaterialApp(
          builder: (context, child) => KeyboardGuard(child: child!),
          home: Builder(builder: (context) {
            seen.value = MediaQuery.viewInsetsOf(context).bottom;
            return const Material(child: Align(alignment: Alignment.topCenter, child: SizedBox(width: 200, child: TextField())));
          }),
        );

    testWidgets('sin nada que escribir se ignora pasado un momento', (tester) async {
      final seen = ValueNotifier<double>(-1);
      tester.view.physicalSize = const Size(1080, 1800);
      tester.view.devicePixelRatio = 3;
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(seen));
      expect(seen.value, 300);
      await tester.pump(const Duration(milliseconds: 300));
      expect(seen.value, 300, reason: 'el teclado puede estar cerrándose');
      await tester.pump(const Duration(milliseconds: 500));
      expect(seen.value, 0);
    });

    testWidgets('con un campo enfocado el hueco se respeta', (tester) async {
      final seen = ValueNotifier<double>(-1);
      tester.view.physicalSize = const Size(1080, 1800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(seen));
      await tester.tap(find.byType(TextField));
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(seen.value, 300);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(seen.value, 0, reason: 'sin foco y con el hueco aún puesto, está atascado');

      await tester.tap(find.byType(TextField));
      await tester.pump();
      await tester.pump();
      expect(seen.value, 300, reason: 'al volver a escribir manda el teclado de verdad');
    });

    testWidgets('lo escrito no se pierde cuando el hueco se ignora', (tester) async {
      final seen = ValueNotifier<double>(-1);
      tester.view.physicalSize = const Size(1080, 1800);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(seen));
      await tester.enterText(find.byType(TextField), 'Press banca');
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(seen.value, 0);
      expect(find.text('Press banca'), findsOneWidget, reason: 'cambiar el hueco no puede rehacer la pantalla');
    });
  });

  group('#372 las hojas se apartan del teclado', () {
    testWidgets('un campo al fondo de una hoja queda por encima del teclado y no pierde lo escrito', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showAppSheet<void>(
                  context: context,
                  builder: (_) => const Padding(
                    padding: EdgeInsets.fromLTRB(20, 200, 20, 20),
                    child: Material(child: TextField(key: Key('campo'))),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('campo')), 'Lesiones');
      tester.view.viewInsets = const FakeViewPadding(bottom: 1200);
      await tester.pumpAndSettle();
      final field = tester.getRect(find.byKey(const Key('campo')));
      expect(field.bottom, lessThanOrEqualTo(800 - 400));
      expect(find.text('Lesiones'), findsOneWidget);
    });
  });

  testWidgets('QA-124 a double tap on the arrow never leaves a question out, and Back at once is fine', (tester) async {
    await open(tester);
    await tap(tester, find.text('Start'));
    fit
      ..updateProfile(birthday: DateTime(1990))
      ..pickSex('female')
      ..setFreeWeek(fit.freeWeek.put(0, (from: 600, to: 660)))
      ..toggleSpot('home');
    await tester.pumpAndSettle();
    for (var step = 1; step < 6; step++) {
      expect(find.text('$step of 7'), findsOneWidget);
      final arrow = tester.getCenter(next.last);
      await tester.tapAt(arrow);
      await tester.pump(const Duration(milliseconds: 30));
      await tester.pump(const Duration(milliseconds: 70));
      await tester.tapAt(arrow);
      await tester.pumpAndSettle();
      expect(find.text('${step + 1} of 7'), findsOneWidget);
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(next.last);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.text('5 of 7'), findsOneWidget);
    await close(tester);
  });
}
