import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/srs/srs_providers.dart';
import '../../progress/application/progress_providers.dart';
import '../data/firestore_note_data_source.dart';
import '../data/note_data_source.dart';
import '../domain/note_repository.dart';
import '../domain/subject_note.dart';

/// Remote store of the learner's private notes — Firestore (scoped to the
/// signed-in user) when authenticated, otherwise a no-op while signed out.
final noteDataSourceProvider = Provider<NoteDataSource>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return NoopNoteDataSource();
  return FirestoreNoteDataSource(ref.watch(firestoreProvider), userId);
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository(ref.watch(noteDataSourceProvider));
});

/// Holds the learner's notes as `subjectId → text` and writes edits through the
/// [NoteRepository]. This is the single writer of notes; UI reads the current
/// text with [noteTextProvider] and calls [save] to persist an edit.
class NoteController extends AsyncNotifier<Map<int, String>> {
  @override
  Future<Map<int, String>> build() async {
    final notes = await ref.watch(noteRepositoryProvider).load();
    return {for (final n in notes) n.subjectId: n.text};
  }

  NoteRepository get _repo => ref.read(noteRepositoryProvider);
  DateTime _now() => ref.read(clockProvider)();

  Map<int, String> get _current =>
      Map<int, String>.from(state.value ?? const {});

  /// Saves the note for [subjectId]. A blank note clears it (the document is
  /// removed) so "no note" is always the absence of an entry rather than an
  /// empty string lingering in storage.
  Future<void> save(int subjectId, String text) async {
    final trimmed = text.trim();
    final next = _current;

    if (trimmed.isEmpty) {
      if (!next.containsKey(subjectId)) return;
      await _repo.remove(subjectId);
      next.remove(subjectId);
    } else {
      if (next[subjectId] == trimmed) return;
      await _repo.save(
        SubjectNote(subjectId: subjectId, text: trimmed, updatedAt: _now()),
      );
      next[subjectId] = trimmed;
    }
    state = AsyncData(next);
  }
}

final noteControllerProvider =
    AsyncNotifierProvider<NoteController, Map<int, String>>(NoteController.new);

/// The current note text for [subjectId], or empty string when there is none.
/// Convenience read for widgets that show a single subject.
final noteTextProvider = Provider.family<String, int>((ref, subjectId) {
  return ref.watch(noteControllerProvider).valueOrNull?[subjectId] ?? '';
});
