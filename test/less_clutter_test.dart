import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/workout.dart';
import 'package:gymmane/screens/settings_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/body_rulers.dart';
import 'package:gymmane/widgets/home_cards_panel.dart';
import 'package:gymmane/widgets/import_card.dart';
import 'package:gymmane/widgets/ui_kit.dart' show Pressable, RoundAction, SheetTitle, measured, titleCase;
import 'package:gymmane/widgets/when_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/robot/filled.dart' show loadFonts;

class _Picker extends FilePicker {
  _Picker(this.paths);

  final List<String> paths;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async =>
      FilePickerResult([
        for (final path in paths)
          PlatformFile(
              name: path.split('/').last, path: path, size: 1, bytes: withData ? File(path).readAsBytesSync() : null),
      ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
  });

  Future<void> open(WidgetTester tester, String route, {bool still = true}) async {
    tester.view.physicalSize = const Size(1170, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    fit.route = route;
    await tester.pumpWidget(const GymManeApp());
    if (still) await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('settings are six pages, without a beta or a support page', (tester) async {
    await open(tester, 'preferences');
    for (final id in ['general', 'training', 'alerts', 'home', 'data', 'about']) {
      expect(find.text(SettingsScreen.sectionTitleOf(id)), findsOneWidget, reason: id);
    }
    expect(find.text('Beta'), findsNothing);
  });

  testWidgets('the rarely used rows wait behind "More options"', (tester) async {
    await open(tester, 'preferences/training');
    expect(find.text(t.restTimer), findsOneWidget);
    expect(find.text(t.miniRest), findsNothing);
    await tester.tap(find.text(t.moreOptions).first);
    await tester.pumpAndSettle();
    expect(find.text(t.miniRest), findsOneWidget);
    await tester.tap(find.text(t.fewerOptions));
    await tester.pumpAndSettle();
    expect(find.text(t.miniRest), findsNothing);
  });

  testWidgets('searching for a hidden row opens it', (tester) async {
    await open(tester, 'preferences');
    await tester.tap(find.bySemanticsLabel(t.settingsSearch));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), t.dayStartSetting);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(Pressable), matching: find.text(t.dayStartSetting)).first);
    await tester.pumpAndSettle();
    expect(fit.route, 'preferences/general');
    expect(find.text(t.dayStartSetting), findsOneWidget);
  });

  testWidgets('QA-133 the search in Settings knows every row of the Home page, by its name there', (tester) async {
    for (final id in kHomeBlocks) {
      if (!fit.homeCards.contains(id)) fit.toggleHomeCard(id);
    }
    await open(tester, 'preferences/home');
    final panel = find.byType(HomeCardsPanel);
    final rows = [for (final (page, label) in const SettingsScreen().searchRows) if (page == 'home') label];
    for (final (label, _, _) in homeCardRows()) {
      expect(rows, contains(label));
      expect(find.descendant(of: panel, matching: find.text(label)), findsOneWidget);
    }
    expect(rows, contains(t.homeOrderRow));
    for (final label in rows) {
      if (label == health(t.stepsSetting) || label == t.healthSetting) continue;
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('recovery is a switch under Home', (tester) async {
    await open(tester, 'preferences/home');
    final was = fit.recoveryOn;
    await tester.tap(find.text(t.recoveryTitle));
    await tester.pumpAndSettle();
    expect(fit.recoveryOn, !was);
    fit.setRecoveryOn(was);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('about credits the original app', (tester) async {
    await open(tester, 'about');
    expect(find.text(t.basedOnGymmane), findsOneWidget);
    expect(find.text('markosbarkos/GymManeFork'), findsOneWidget);
  });

  testWidgets('nutrition does not invent a body weight', (tester) async {
    await open(tester, 'nutrition', still: false);
    await tester.tap(find.text(t.weekAverage));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Weight'), findsOneWidget);
    expect(find.textContaining(' kg'), findsNothing);
    fit.addBodyweight(82);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('82 kg'), findsOneWidget);
  });

  test('changing the weight in the profile is a weigh-in everywhere', () {
    fit.addBodyweight(80);
    fit.bodyweight[0] = BodyweightEntry(DateTime.now().subtract(const Duration(days: 3)), 80);
    fit.updateProfile(weightDelta: 0.5);
    fit.updateProfile(weightDelta: 0.5);
    expect(fit.bodyweight.length, 2, reason: 'two taps in a row are one weigh-in');
    expect(fit.latestBodyweight!.kg, 81);
    expect(fit.nutritionWeightKg, 81);
    expect(fit.calWeight, 81);
  });

  testWidgets('QA-125 a backup is made and shared once, and a failed one says so', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const paths = MethodChannel('plugins.flutter.io/path_provider'), share = MethodChannel('dev.fluttercommunity.plus/share');
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(paths, null)
        ..setMockMethodCallHandler(share, null);
    });
    final folder = Directory.systemTemp.createTempSync('export');
    addTearDown(() => folder.deleteSync(recursive: true));
    final shared = <String>[];
    var full = false;
    messenger.setMockMethodCallHandler(paths, (call) async => full ? '/nowhere/at/all' : folder.path);
    messenger.setMockMethodCallHandler(share, (call) async {
      shared.add('${(call.arguments as Map)['paths']}');
      return 'done';
    });
    fit.sessions.add(LoggedSession(DateTime.now(), 1200, [
      LoggedExercise('EIeI8Vf', 'Barbell Bench Press', 'chest', [LoggedSet(10, 60)]),
    ]));
    await open(tester, 'preferences/data', still: false);
    Future<void> work() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final (row, file) in [(t.exportBackup, '.zip'), (t.exportCsv, '.csv')]) {
      shared.clear();
      final at = tester.getCenter(find.text(row));
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(at);
      await work();
      expect(shared, [contains(file)]);
      await tester.tapAt(at);
      await work();
      expect(shared, hasLength(2), reason: 'it can be shared again afterwards');
    }

    full = true;
    shared.clear();
    await tester.tap(find.text(t.exportBackup));
    await work();
    expect(shared, isEmpty);
    expect(find.text(t.saveTrouble), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  });

  testWidgets('QA-197 a background photo that cannot be saved says so', (tester) async {
    final folder = Directory.systemTemp.createTempSync('background');
    addTearDown(() => folder.deleteSync(recursive: true));
    addTearDown(() => MediaStore.directory = null);
    MediaStore.directory = folder.path;
    File('${folder.path}/good.jpg').writeAsBytesSync(const [1, 2, 3]);
    await open(tester, 'preferences/general');
    for (final good in [false, true]) {
      FilePicker.platform = _Picker(['${folder.path}/${good ? 'good' : 'gone'}.jpg']);
      await tester.tap(find.text(t.background));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.bgPhotoPick));
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(t.saveTrouble), good ? findsNothing : findsOneWidget);
      expect(fit.bgPattern, good ? 'photo' : 'dots');
      await tester.pump(const Duration(seconds: 8));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    fit.clearBgPhoto();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await tester.runAsync(fit.persistNow);
  });

  testWidgets('QA-197b all chosen files are read, not only the first', (tester) async {
    final folder = Directory.systemTemp.createTempSync('import');
    addTearDown(() => folder.deleteSync(recursive: true));
    final files = [
      for (final (i, text) in [
        'Date,Exercise,Reps,Weight(kg)\n2024-03-04 18:00,Squat,5,100\n2024-03-06 18:00,Squat,5,105\n',
        'nothing to read here',
        'Date,Exercise,Reps,Weight(kg)\n2024-05-01 18:00,Bench Press,5,80\n',
      ].indexed)
        (File('${folder.path}/$i.csv')..writeAsStringSync(text)).path,
    ];
    FilePicker.platform = _Picker(files);
    await open(tester, 'preferences/data', still: false);
    await tester.tap(find.byType(ImportCard));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(titleCase(t.chooseFile)));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect([for (final s in fit.sessions) s.date.month], [3, 3, 5]);
    expect(find.text(t.importDone(3)), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await tester.runAsync(fit.persistNow);
  });

  testWidgets('QA-126 tapping Dark on Settings keeps the black theme', (tester) async {
    await open(tester, 'preferences');
    fit.setThemePref('amoled');
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(t.darkTheme));
    await tester.pump(const Duration(seconds: 1));
    expect(fit.themePref, 'amoled');
    await tester.tap(find.text(t.lightTheme));
    await tester.pump(const Duration(seconds: 1));
    expect(fit.themePref, 'light');
    await tester.tap(find.text(t.darkTheme));
    await tester.pump(const Duration(seconds: 1));
    expect(fit.themePref, 'dark');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-126 opening the weight and pressing Set changes nothing', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    for (final (units, kg) in [('kg', 75.3), ('kg', 80.0), ('lb', 57.788), ('lb', 60.1)]) {
      fit.setUnits(units);
      fit.updateProfile(weightDelta: kg - fit.profile.weightKg);
      final shown = fit.weightLabel(fit.profile.weightKg);
      unawaited(editBodyWeight(ctx));
      await tester.pumpAndSettle();
      await tester.tap(find.text(t.set));
      await tester.pumpAndSettle();
      expect(fit.weightLabel(fit.profile.weightKg), shown);
      expect(fit.profile.weightKg, moreOrLessEquals(kg, epsilon: 0.03));
    }
  });

  testWidgets('QA-198 opening weight or height and pressing Set keeps the number exactly', (tester) async {
    await open(tester, 'home');
    final page = tester.element(find.byType(Scaffold).first);
    for (final (units, length, kg, cm) in [('kg', 'cm', 80.25, 175.26), ('lb', 'in', 75.0, 175.0), ('lb', 'in', 61.3, 180.0)]) {
      fit
        ..setUnits(units)
        ..setLengthUnits(length)
        ..updateProfile(weightDelta: kg - fit.profile.weightKg, heightDelta: cm - fit.profile.heightCm);
      for (final edit in [editBodyWeight, editHeight]) {
        final done = edit(page);
        await tester.pumpAndSettle();
        await tester.tap(find.text(t.set));
        await tester.pumpAndSettle();
        await done;
        expect((fit.profile.weightKg, fit.profile.heightCm), (kg, cm), reason: '$units $length');
      }
    }
  });

  testWidgets('QA-127 the day and time of an entry fit on the row, also yesterday', (tester) async {
    await tester.runAsync(loadFonts);
    for (final width in [320.0, 360.0, 384.0]) {
      for (final scale in [1.0, 1.3, 1.6]) {
        for (final days in [0, 1, 40]) {
          await tester.pumpWidget(MaterialApp(
            theme: AppTheme.dark,
            home: MediaQuery(
              data: MediaQueryData(size: Size(width, 700), textScaler: TextScaler.linear(scale)),
              child: Material(
                child: Center(
                  child: SizedBox(
                    width: width - 56,
                    child: WhenRow(
                      label: t.recoveryWhen,
                      at: atClock(shiftDays(todayDate(), -days), 22, 50),
                      help: '',
                      onChanged: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ));
          expect(tester.takeException(), isNull, reason: '$width $scale $days');
        }
      }
    }
  });

  testWidgets('QA-128 the pencil of the training reminder stands next to its title', (tester) async {
    await tester.runAsync(loadFonts);
    await open(tester, 'preferences/alerts');
    tester.view.physicalSize = const Size(384 * 3, 832 * 3);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(t.trainReminder));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.reminderFixed));
    await tester.pump(const Duration(seconds: 1));
    final pencil = tester.getRect(find.byWidgetPredicate((w) => w is RoundAction && w.label == t.reminderExactTime));
    final title = find.descendant(of: find.byType(SheetTitle), matching: find.text(t.trainReminder));
    final words = measured(t.trainReminder, tester.widget<Text>(title).style!);
    expect(tester.getTopLeft(title).dx + words.width, lessThan(pencil.left));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('QA-128 no second sheet looks out behind the ruler', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    unawaited(editHeight(ctx));
    await tester.pumpAndSettle();
    final sheet = tester.widget<Material>(
        find.descendant(of: find.byType(BottomSheet), matching: find.byType(Material)).first);
    expect(sheet.color, Colors.transparent);
    Navigator.of(ctx).pop();
    await tester.pumpAndSettle();
  });
}
