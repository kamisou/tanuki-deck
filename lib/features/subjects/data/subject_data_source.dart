import '../domain/subject.dart';

/// Source of the kanji/vocabulary catalogue.
///
/// Fulfilled in production by [FirestoreSubjectDataSource]. Tests swap in a mock
/// of this interface via a one-line provider override.
abstract interface class SubjectDataSource {
  /// All subjects, in no particular order.
  Future<List<Subject>> fetchAll();

  /// The highest level present in the catalogue.
  Future<int> maxLevel();
}
