import '../data/note_data_source.dart';
import 'subject_note.dart';

/// Owns reading/writing the learner's private notes. Online only: the remote
/// store (Firestore, scoped per signed-in user) is the single source of truth,
/// and a fresh repository is built whenever the signed-in user changes so notes
/// never leak across accounts.
class NoteRepository {
  NoteRepository(this._source);

  final NoteDataSource _source;

  /// Loads every note for the signed-in user. Empty when there are none yet (or
  /// while unauthenticated).
  Future<List<SubjectNote>> load() async {
    return await _source.pull() ?? const [];
  }

  /// Persists a single edited note.
  Future<void> save(SubjectNote note) async {
    await _source.push(note);
  }

  /// Removes a subject's note (the learner cleared it).
  Future<void> remove(int subjectId) async {
    await _source.delete(subjectId);
  }
}
