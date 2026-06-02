import '../domain/subject.dart';

/// Source of the kanji/vocabulary catalogue.
///
/// Fulfilled in production by [FirestoreSubjectDataSource]. An in-memory seed
/// ([StubSubjectDataSource]) implements the same interface for offline runs and
/// tests, so the two are interchangeable via a one-line provider override.
abstract interface class SubjectDataSource {
  /// All subjects, in no particular order.
  Future<List<Subject>> fetchAll();

  /// Subjects belonging to a specific level.
  Future<List<Subject>> fetchByLevel(int level);

  /// The highest level present in the catalogue.
  Future<int> maxLevel();
}
