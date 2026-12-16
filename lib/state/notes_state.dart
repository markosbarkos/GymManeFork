part of 'fit_state.dart';

mixin NotesState on FitCore, LibraryState {
  int _noteSeq = 0;

  int _noteRank(GymNote n) => n.date.millisecondsSinceEpoch;

  List<GymNote> get notesSorted {
    final list = [...notes];
    list.sort((a, b) {
      final byDay = _noteRank(b).compareTo(_noteRank(a));
      return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  List<GymNote> notesFor(String exerciseId) =>
      notesSorted.where((n) => n.exerciseId == exerciseId).toList();

  void saveNote({
    String? id,
    required String exerciseId,
    required DateTime date,
    required NoteKind kind,
    required String text,
    List<String> media = const [],
    bool? pinned,
    String? folder,
    List<NoteLink> links = const [],
  }) {
    final body = text.trim();
    if (body.isEmpty) return;
    final day = _dayKey(date);
    final index = id == null ? -1 : notes.indexWhere((n) => n.id == id);

    if (index < 0) {
      notes.add(GymNote(
        id: 'n${DateTime.now().microsecondsSinceEpoch}-${_noteSeq++}',
        exerciseId: exerciseId,
        date: day,
        kind: kind,
        text: body,
        media: [...media],
        createdAt: DateTime.now(),
        pinned: (pinned ?? false) && exerciseId.isNotEmpty,
        folder: folder ?? '',
        links: [...links],
      ));
    } else {
      final old = notes[index];
      for (final m in old.media) {
        if (!media.contains(m)) MediaStore.delete(m);
      }
      notes[index] = old.copyWith(
        exerciseId: exerciseId,
        date: day,
        kind: kind,
        text: body,
        media: [...media],
        pinned: exerciseId.isEmpty ? false : pinned,
        folder: folder,
        links: [...links],
      );
    }
    _persist();
    notifyListeners();
  }

  List<GymNote> workoutNotesFor(String exerciseId) {
    if (exerciseId.isEmpty) return const [];
    final today = todayDate();
    final mine = notesFor(exerciseId);
    DateTime? lastDone;
    for (final s in sessions) {
      final day = _dayKey(s.day);
      if (!day.isBefore(today) || !s.exercises.any((e) => e.id == exerciseId)) continue;
      if (lastDone == null || day.isAfter(lastDone)) lastDone = day;
    }
    final since = lastDone ?? today.subtract(const Duration(days: 30));
    final next = mine.where((n) =>
        !n.pinned && n.kind == NoteKind.plan && !n.date.isBefore(since));
    return [...mine.where((n) => n.pinned), ...next.take(1)];
  }

  void deleteNote(String id) {
    final index = notes.indexWhere((n) => n.id == id);
    if (index < 0) return;
    for (final m in notes[index].media) {
      MediaStore.delete(m);
    }
    notes.removeAt(index);
    _persist();
    notifyListeners();
  }
}
