import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/progress/data/progress_local_data_source.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/progress/domain/progress_repository.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';

/// Sync source whose [pull] throws, simulating a network/permission failure.
class _ThrowingSyncDataSource implements ProgressSyncDataSource {
  @override
  Future<List<ReviewState>?> pull() async => throw Exception('offline');

  @override
  Future<void> push(List<ReviewState> states) async {}
}

/// Sync source that returns a fixed remote copy.
class _RemoteSyncDataSource implements ProgressSyncDataSource {
  _RemoteSyncDataSource(this.remote);
  final List<ReviewState> remote;

  @override
  Future<List<ReviewState>?> pull() async => remote;

  @override
  Future<void> push(List<ReviewState> states) async {}
}

void main() {
  ReviewState state(int id) =>
      ReviewState(subjectId: id, stage: SrsStage.apprentice1, startedAt: DateTime(2026));

  group('ProgressRepository.load', () {
    test('falls back to local progress when pull() throws', () async {
      final local = InMemoryProgressLocalDataSource();
      await local.saveAll([state(1), state(2)]);
      final repo = ProgressRepository(local, _ThrowingSyncDataSource());

      final loaded = await repo.load();

      expect(loaded.map((s) => s.subjectId), unorderedEquals([1, 2]));
    });

    test('prefers and caches the remote copy when available', () async {
      final local = InMemoryProgressLocalDataSource();
      final repo = ProgressRepository(local, _RemoteSyncDataSource([state(7)]));

      final loaded = await repo.load();

      expect(loaded.single.subjectId, 7);
      // Remote copy was written through to the local store.
      expect((await local.loadAll()).single.subjectId, 7);
    });
  });
}
