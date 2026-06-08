import '../domain/subject.dart';

/// Source of the kanji/vocabulary catalogue.
///
/// The catalogue can be large (60+ levels × ~35 subjects), so it is never
/// fetched whole: callers ask for the slice they need — a level (for lessons and
/// the levels grid) or a set of ids (for a review/lesson session batch) — and
/// rely on aggregate [countSubjectsInLevel]/[countKanjiInLevel] for headline
/// numbers without reading documents.
///
/// Fulfilled in production by [FirestoreSubjectDataSource]. Tests swap in a mock
/// of this interface via a one-line provider override.
abstract interface class SubjectDataSource {
  /// All subjects in the given [levels], in no particular order.
  Future<List<Subject>> fetchByLevels(Iterable<int> levels);

  /// The subjects with the given [ids], in no particular order. Ids with no
  /// matching document are silently skipped.
  Future<List<Subject>> fetchByIds(Iterable<int> ids);

  /// How many subjects are in [level] (server-side aggregate; no doc reads).
  Future<int> countSubjectsInLevel(int level);

  /// How many *kanji* are in [level] (server-side aggregate; no doc reads). The
  /// unlock condition compares this against the learner's gurued kanji.
  Future<int> countKanjiInLevel(int level);

  /// The highest level present in the catalogue.
  Future<int> maxLevel();
}
