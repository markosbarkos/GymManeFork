import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/l10n/l10n.dart';
import 'package:gymmane/models/note.dart';
import 'package:gymmane/screens/exercise_detail_screen.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:gymmane/theme/app_theme.dart';
import 'package:gymmane/widgets/ui_kit.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

Widget _host(Widget Function() screen) => MaterialApp(
      theme: AppTheme.dark,
      home: AnimatedBuilder(
        animation: fit,
        builder: (_, _) => Scaffold(body: screen()),
      ),
    );

const _exId = 'barbell-bench-press';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String exId;


  setUp(() {
    exId = fit.allExercises.any((e) => e.id == _exId) ? _exId : fit.allExercises.first.id;
    fit.notes.clear();
    fit.openExercise(exId);
  });

  tearDown(() {
    fit.notes.clear();
    fit.persistNow();
  });

  void addNotes(int n, {NoteKind kind = NoteKind.note, String? on}) {
    for (int i = 1; i <= n; i++) {
      fit.saveNote(
        exerciseId: on ?? exId,
        date: DateTime.now().subtract(Duration(days: n - i)),
        kind: kind,
        text: 'nota $i',
      );
    }
    fit.persistNow();
  }

  Future<void> change(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = const Size(780, 1688);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(ExerciseDetailScreen.new));
    await tester.tap(find.byIcon(PhosphorIconsBold.dotsThree));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('the exercise counts its notes instead of piling them up', (tester) async {
    addNotes(3);
    await change(tester);

    expect(find.text('${titleCase(t.notes)} · 3'), findsOneWidget);
    expect(find.text('nota 3'), findsNothing);
    expect(find.text('nota 1'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('with none written there is no number', (tester) async {
    await change(tester);
    expect(find.text(titleCase(t.notes)), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  test('deleting hits the note you pointed at, not another one', () {
    addNotes(5);
    final newest = fit.notesFor(exId).first;
    expect(newest.text, 'nota 5');

    fit.deleteNote(newest.id);
    expect(fit.notesFor(exId).map((n) => n.text), isNot(contains('nota 5')));
    expect(fit.notesFor(exId).first.text, 'nota 4');
  });

  test('editing a note keeps its place instead of adding a second one', () {
    addNotes(1);
    final note = fit.notes.single;
    fit.saveNote(
      id: note.id,
      exerciseId: exId,
      date: note.date,
      kind: NoteKind.plan,
      text: 'subir a 82.5',
    );

    expect(fit.notes, hasLength(1));
    expect(fit.notes.single.kind, NoteKind.plan);
    expect(fit.notes.single.text, 'subir a 82.5');
  });

  test('an empty note is not worth saving', () {
    fit.saveNote(exerciseId: exId, date: DateTime.now(), kind: NoteKind.note, text: '   ');
    expect(fit.notes, isEmpty);
  });

  test('the title is the first line and the body the rest', () {
    fit.saveNote(
        exerciseId: exId,
        date: DateTime.now(),
        kind: NoteKind.note,
        text: 'Codos dentro\ny bajar despacio');
    final n = fit.notes.single;
    expect(n.title, 'Codos dentro');
    expect(n.body, 'y bajar despacio');
  });



  test('note links survive JSON and reject bad addresses', () {
    final note = GymNote(
      id: 'n1',
      exerciseId: '',
      date: DateTime(2026, 11, 9),
      kind: NoteKind.note,
      text: 'Programa',
      createdAt: DateTime(2026, 11, 9),
      links: const [NoteLink(name: 'Vídeo', url: 'https://example.com/a?b=1')],
    );
    final back = GymNote.fromJson(note.toJson());
    expect(back.links.single.name, 'Vídeo');
    expect(back.links.single.url, 'https://example.com/a?b=1');
    expect(GymNote.fromJson({...note.toJson()}..remove('l')).links, isEmpty);
    expect(NoteLink.parse('example.com/x')?.toString(), 'https://example.com/x');
    expect(NoteLink.parse('javascript:alert(1)'), isNull);
    expect(NoteLink.parse('ftp://example.com'), isNull);
    expect(NoteLink.parse('hola mundo'), isNull);
    expect(NoteLink.parse('  '), isNull);
  });
}
