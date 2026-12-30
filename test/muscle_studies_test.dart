import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/catalog/exercise_catalog.dart';
import 'package:gymmane/catalog/hardness.dart';
import 'package:gymmane/catalog/muscle_studies.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/exercise.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final byId = {for (final e in kExercises) e.id: e};
  final muscles = {for (final m in kMuscles) m.id};

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    fit.resetAllData();
    fit.completeOnboarding();
  });

  tearDown(() => fit.persistNow());

  test('every study names real exercises and real muscles, and adds something to each', () {
    for (final study in kMuscleStudies) {
      final ids = study.ids.split(' ');
      expect(ids.toSet().length, ids.length, reason: study.from);
      expect(muscles.containsAll(study.muscles), isTrue, reason: study.from);
      for (final id in ids) {
        final e = byId[id];
        expect(e, isNotNull, reason: '$id in ${study.from}');
        expect(littleWork(e!).toSet().intersection(study.muscles.toSet()), isNotEmpty, reason: '${e.name}, ${study.from}');
      }
    }
  });

  test('every study is written down with its link', () {
    final page = File('docs/muscle-studies.md').readAsStringSync();
    for (final study in kMuscleStudies) {
      expect(page, contains('[${study.from}](https://'), reason: study.from);
    }
  });

  test('a main or helper muscle is never also a little, and the coach counts the rest as a little', () {
    var many = 0;
    for (final e in kExercises) {
      final little = littleWork(e);
      if (little.isNotEmpty) many++;
      expect(little.toSet().length, little.length, reason: e.name);
      expect(little, isNot(contains(e.primary)), reason: e.name);
      expect(little.toSet().intersection(e.secondary.toSet()), isEmpty, reason: e.name);
    }
    expect(many, greaterThan(150));
    expect(littleWork(byId['I4hDWkc']!), ['abdomen', 'shoulders']);
    expect(littleWork(byId['25GPyDY']!), isEmpty);
    expect(muscleShares(byId['lBDjFxJ']!)['chest'], kLittle);
    expect(muscleShares(byId['lBDjFxJ']!)['biceps'], kSome);
  });

  Future<void> openMuscles(WidgetTester tester, String id, {String text = 'normal'}) async {
    tester.view.physicalSize = (text == 'large' ? const Size(320, 568) : const Size(390, 844)) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    fit.textSize = text;
    Future<void> wait() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.pumpWidget(const GymManeApp());
    await wait();
    fit.openExercise(id);
    await wait();
    await tester.tap(find.bySemanticsLabel(t.detailAnatomy));
    await wait();
  }

  for (final text in ['normal', 'large']) {
    testWidgets('the muscle map has Most, Some and A little, and a tap says how much ($text)', (tester) async {
      await openMuscles(tester, 'lBDjFxJ', text: text);
      for (final word in ['Most', 'Some', 'A little', 'Chest', 'Obliques', 'Lower back', 'Trapezius']) {
        expect(find.text(word), findsWidgets, reason: word);
      }
      await tester.ensureVisible(find.text('Obliques'));
      await tester.tap(find.text('Obliques'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('A little of the work'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('nothing is said where no study measured it', (tester) async {
    await openMuscles(tester, '25GPyDY');
    expect(find.text('Most'), findsOneWidget);
    expect(find.text('A little'), findsNothing);
  });
}
