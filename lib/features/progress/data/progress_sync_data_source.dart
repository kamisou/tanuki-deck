import '../domain/review_state.dart';

/// Remote sync of the learner's progress to the backend. This app is online
/// only — there is no local persistence, so this is the single source of truth
/// for progress.
///
/// Fulfilled by [FirestoreProgressSyncDataSource] (Firestore, scoped per
/// signed-in user). [NoopProgressSyncDataSource] is the fallback used while
/// unauthenticated. The repository calls [push] after every change and [pull]s
/// when (re)loading.
abstract interface class ProgressSyncDataSource {
  /// Fetch the server's copy of progress, or null if none/unauthenticated.
  Future<List<ReviewState>?> pull();

  /// Persist a single changed state to the server. Reviews change one subject
  /// at a time, so pushing per-document keeps writes proportional to actual
  /// changes rather than rewriting the whole set on every answer.
  Future<void> push(ReviewState state);
}

/// Does nothing and reports no remote data — used while unauthenticated, before
/// a user signs in.
class NoopProgressSyncDataSource implements ProgressSyncDataSource {
  @override
  Future<List<ReviewState>?> pull() async => null;

  @override
  Future<void> push(ReviewState state) async {
    // Intentionally empty: nowhere to sync until a user is signed in.
  }
}
