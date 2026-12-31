import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/screens/exercises_screen.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/ui_kit.dart' show titleCase;
import 'package:shared_preferences/shared_preferences.dart';

class _Picker extends FilePicker {
  _Picker(this.path);

  final String path;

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
      FilePickerResult([PlatformFile(name: 'clip.mp4', path: path, size: 1)]);
}

void main() {
  testWidgets('QA-143b going back while the video of an exercise is copied closes only that sheet', (tester) async {
    final dir = Directory.systemTemp.createTempSync('gymmane_back');
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    MediaStore.directory = (Directory('${dir.path}/media')..createSync()).path;
    final clip = File('${dir.path}/clip.mp4')..writeAsBytesSync(List.filled(4000, 1));
    FilePicker.platform = _Picker(clip.path);
    final left = Map<Object, String>.identity();
    void note(ObjectEvent e) {
      final o = e.object;
      if (o is! TextEditingController && o is! ScrollController && o is! FocusNode) return;
      if (e is ObjectDisposed) left.remove(o);
      if (e is! ObjectCreated) return;
      final by = StackTrace.current.toString().split('\n').where((l) => l.contains('package:gymmane/')).firstOrNull;
      if (by != null) left[o] = '${o.runtimeType} $by';
    }

    FlutterMemoryAllocations.instance.addListener(note);
    addTearDown(() {
      FlutterMemoryAllocations.instance.removeListener(note);
      MediaStore.directory = null;
      fit.resetAllData();
      dir.deleteSync(recursive: true);
    });
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: Text('below'))));
    final below = tester.element(find.text('below'));
    Future<void> wait({bool real = false}) async {
      for (var i = 0; i < (real ? 40 : 12); i++) {
        if (real) await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(real ? const Duration(milliseconds: 2) : const Duration(milliseconds: 100));
      }
    }

    fit.addCustomExercise(name: 'Own', primary: 'chest', equipment: 'Cable');
    showCreateExerciseSheet(below, editing: fit.customExercises.single);
    await wait();
    await tester.ensureVisible(find.text(titleCase(t.advanced)));
    await tester.tap(find.text(titleCase(t.advanced)));
    await wait();
    await tester.ensureVisible(find.text(t.addMedia));
    await tester.tap(find.text(t.addMedia));
    await wait();
    expect(find.text(t.addMedia), findsNothing);
    await tester.ensureVisible(find.text(t.saveChanges));
    await tester.tap(find.text(t.saveChanges));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 16));
    await wait(real: true);
    await wait();
    expect(fit.hasCustomMedia(fit.customExercises.single.id), isTrue);
    expect(find.text('below'), findsOneWidget);
    expect(left.values.toSet(), isEmpty);
  });

  testWidgets('QA-154 the sheet of an own exercise opens its photo at the size it shows', (tester) async {
    final dir = Directory.systemTemp.createTempSync('gymmane_photo');
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    MediaStore.directory = dir.path;
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.red, BlendMode.src);
      final image = await recorder.endRecording().toImage(2400, 1800);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      File('${dir.path}/own.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
    fit.addCustomExercise(name: 'Own', primary: 'chest', equipment: 'Cable');
    final ex = fit.customExercises.single;
    fit.exerciseMedia[ex.id] = 'own.png';
    final made = <int>[];
    void note(ObjectEvent e) {
      if (e case ObjectCreated(object: final ui.Image image)) made.add(image.width);
    }

    FlutterMemoryAllocations.instance.addListener(note);
    addTearDown(() {
      FlutterMemoryAllocations.instance.removeListener(note);
      MediaStore.directory = null;
      fit.resetAllData();
      dir.deleteSync(recursive: true);
    });
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(412, 2400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: Text('below'))));
    showCreateExerciseSheet(tester.element(find.text('below')), editing: ex);
    await tester.pumpAndSettle();
    if (find.text(titleCase(t.advanced)).evaluate().isNotEmpty) {
      await tester.tap(find.text(titleCase(t.advanced)));
    }
    for (var i = 0; i < 100 && made.isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(made, isNotEmpty);
    expect(made.every((w) => w < 800), isTrue, reason: '$made');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
