import '../domain/review_state.dart';

/// Local persistence of the learner's progress.
///
/// STUB SEAM: backed by an in-memory map today ([InMemoryProgressLocalDataSource]).
/// Swap for a real device store (e.g. `sqflite`, `shared_preferences`, Hive)
/// without touching the repository.
abstract interface class ProgressLocalDataSource {
  Future<List<ReviewState>> loadAll();
  Future<void> saveAll(List<ReviewState> states);
  Future<void> upsert(ReviewState state);
}

/// Volatile in-memory implementation. Progress resets on app restart — fine for
/// a stub; replace with persistent storage when ready.
class InMemoryProgressLocalDataSource implements ProgressLocalDataSource {
  final Map<int, ReviewState> _store = {};

  @override
  Future<List<ReviewState>> loadAll() async => _store.values.toList();

  @override
  Future<void> saveAll(List<ReviewState> states) async {
    _store
      ..clear()
      ..addEntries(states.map((s) => MapEntry(s.subjectId, s)));
  }

  @override
  Future<void> upsert(ReviewState state) async {
    _store[state.subjectId] = state;
  }
}
