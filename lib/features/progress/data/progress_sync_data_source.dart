import '../domain/review_state.dart';

/// Remote sync of the learner's progress to the backend.
///
/// STUB SEAM: a no-op today ([NoopProgressSyncDataSource]). The real
/// implementation will push/pull against Firebase (Firestore per signed-in
/// user). The repository already calls [push] after every change and can [pull]
/// on launch, so wiring Firebase is a drop-in replacement.
abstract interface class ProgressSyncDataSource {
  /// Fetch the server's copy of progress, or null if none/unauthenticated.
  Future<List<ReviewState>?> pull();

  /// Send the full local state to the server.
  Future<void> push(List<ReviewState> states);
}

/// Does nothing and reports no remote data — keeps the app fully functional
/// offline until Firebase is connected.
class NoopProgressSyncDataSource implements ProgressSyncDataSource {
  @override
  Future<List<ReviewState>?> pull() async => null;

  @override
  Future<void> push(List<ReviewState> states) async {
    // Intentionally empty. Firebase implementation goes here.
  }
}
