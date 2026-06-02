import '../data/progress_local_data_source.dart';
import '../data/progress_sync_data_source.dart';
import 'review_state.dart';

/// Owns reading/writing the learner's progress, coordinating the local store
/// with remote sync. Both collaborators are stubs today (in-memory + no-op);
/// this class is the stable surface the rest of the app talks to.
class ProgressRepository {
  ProgressRepository(this._local, this._sync);

  final ProgressLocalDataSource _local;
  final ProgressSyncDataSource _sync;

  /// Loads progress, preferring the server copy when available and caching it
  /// locally. Falls back to local-only when offline/unauthenticated.
  Future<List<ReviewState>> load() async {
    try {
      final remote = await _sync.pull();
      if (remote != null) {
        await _local.saveAll(remote);
        return remote;
      }
    } catch (_) {
      // Network failure or permission error — fall through to the local copy
      // rather than surfacing an error and rendering progress as empty.
    }
    return _local.loadAll();
  }

  /// Persists a single changed state locally, then pushes the full set to the
  /// backend (fire-and-forget against the stub today).
  Future<void> persist(ReviewState changed, List<ReviewState> all) async {
    await _local.upsert(changed);
    await _sync.push(all);
  }
}
