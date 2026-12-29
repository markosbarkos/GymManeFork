import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/free_week.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/wheels.dart';

void main() {
  Future<T?> Function() opener<T>(WidgetTester tester, Future<T?> Function(BuildContext) ask) {
    T? got;
    return () async {
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = const Size(824, 1800);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) =>
              Center(child: TextButton(onPressed: () async => got = await ask(context), child: const Text('open'))),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return got;
    };
  }

  testWidgets('the end can never come before the start, and follows it', (tester) async {
    FreeTime? got;
    await opener(tester, (c) async => got = await askFreeTime(c, 'Monday', (from: 18 * 60, to: 19 * 60)))();
    final wheels = find.byType(ListWheelScrollView);
    FixedExtentScrollController at(int i) =>
        tester.widget<ListWheelScrollView>(wheels.at(i)).controller! as FixedExtentScrollController;

    await tester.drag(wheels.at(1), const Offset(0, 46.0 * 12));
    await tester.pumpAndSettle();
    expect((at(0).selectedItem, at(1).selectedItem), (72, 72), reason: '6:00 PM to 6:15 PM');

    at(0).jumpToItem(80);
    await tester.pumpAndSettle();
    expect((at(0).selectedItem, at(1).selectedItem), (80, 80), reason: 'it keeps the same length');

    at(0).jumpToItem(4);
    await tester.pumpAndSettle();
    expect(at(1).selectedItem, 80);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(got, (from: 60, to: 81 * 15));
  });

  testWidgets('a birthday stays a real day', (tester) async {
    DateTime? got;
    await opener(tester, (c) async => got = await askBirthday(c, DateTime(2000, 3, 31)))();
    final wheels = find.byType(ListWheelScrollView);
    (tester.widget<ListWheelScrollView>(wheels.at(0)).controller! as FixedExtentScrollController).jumpToItem(1);
    await tester.pumpAndSettle();
    expect(find.text('30'), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(got, DateTime(2000, 2, 29));
  });
}
