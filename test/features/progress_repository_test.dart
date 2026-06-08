import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/progress/domain/progress_repository.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

/// Sync source that returns a fixed remote copy and records what was pushed.
class _FakeSyncDataSource implements ProgressSyncDataSource {
  _FakeSyncDataSource(this.remote);
  final List<ReviewState>? remote;
  final List<ReviewState> pushed = [];

  @override
  Future<List<ReviewState>?> pull() async => remote;

  @override
  Future<void> push(ReviewState state) async => pushed.add(state);

  @override
  Future<void> pushAll(List<ReviewState> states) async => pushed.addAll(states);
}

void main() {
  ReviewState state(int id) => ReviewState(
        subjectId: id,
        stage: SrsStage.apprentice1,
        startedAt: DateTime(2026),
        level: 1,
        type: SubjectType.kanji,
      );

  group('ProgressRepository.load', () {
    test('returns the remote copy when available', () async {
      final repo = ProgressRepository(_FakeSyncDataSource([state(7)]));

      final loaded = await repo.load();

      expect(loaded.single.subjectId, 7);
    });

    test('returns empty when there is no remote progress', () async {
      final repo = ProgressRepository(_FakeSyncDataSource(null));

      expect(await repo.load(), isEmpty);
    });
  });

  group('ProgressRepository.persist', () {
    test('pushes only the single changed document', () async {
      final sync = _FakeSyncDataSource(null);
      final repo = ProgressRepository(sync);

      await repo.persist(state(3));

      expect(sync.pushed.map((s) => s.subjectId), [3]);
    });
  });
}
