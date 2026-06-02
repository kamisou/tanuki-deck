import '../domain/subject.dart';

/// Source of the kanji/vocabulary catalogue.
///
/// STUB SEAM: today this is fulfilled by an in-memory seed
/// ([StubSubjectDataSource]). A future implementation will fetch from Firebase
/// (Firestore / a bundled+synced dataset). Keep this interface stable so the
/// swap is a one-line provider override.
abstract interface class SubjectDataSource {
  /// All subjects, in no particular order.
  Future<List<Subject>> fetchAll();

  /// Subjects belonging to a specific level.
  Future<List<Subject>> fetchByLevel(int level);

  /// The highest level present in the catalogue.
  Future<int> maxLevel();
}
