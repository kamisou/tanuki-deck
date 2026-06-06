import '../data/progress_sync_data_source.dart';
import 'review_state.dart';

/// Owns reading/writing the learner's progress. This app is online only: the
/// remote store (Firestore, scoped per signed-in user) is the single source of
/// truth, so there is no local cache to fall back to or to leak across
/// accounts. A fresh repository is built whenever the signed-in user changes,
/// so progress is always loaded for the current account.
class ProgressRepository {
  ProgressRepository(this._sync);

  final ProgressSyncDataSource _sync;

  /// Loads the signed-in user's progress from the server. Returns an empty list
  /// when there is none yet (or while unauthenticated).
  Future<List<ReviewState>> load() async {
    return await _sync.pull() ?? const [];
  }

  /// Persists a single changed state to the server.
  Future<void> persist(ReviewState changed) async {
    await _sync.push(changed);
  }

  /// Persists several changed states atomically — either all are written or
  /// none. Used when a lesson commits a whole batch of new subjects at once.
  Future<void> persistAll(List<ReviewState> changed) async {
    await _sync.pushAll(changed);
  }
}
