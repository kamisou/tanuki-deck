import '../domain/subject_note.dart';

/// Remote store of the learner's private per-subject notes. Like progress, this
/// app is online only, so the remote store (Firestore, scoped per signed-in
/// user) is the single source of truth.
///
/// Fulfilled by [FirestoreNoteDataSource] when authenticated;
/// [NoopNoteDataSource] is the fallback used while signed out.
abstract interface class NoteDataSource {
  /// Fetch every note for the signed-in user, or null if none/unauthenticated.
  Future<List<SubjectNote>?> pull();

  /// Create or replace a single note. The learner edits one subject at a time,
  /// so writes stay proportional to actual changes.
  Future<void> push(SubjectNote note);

  /// Remove a subject's note — used when the learner clears it to empty.
  Future<void> delete(int subjectId);
}

/// Does nothing and reports no notes — used while unauthenticated.
class NoopNoteDataSource implements NoteDataSource {
  @override
  Future<List<SubjectNote>?> pull() async => null;

  @override
  Future<void> push(SubjectNote note) async {}

  @override
  Future<void> delete(int subjectId) async {}
}
