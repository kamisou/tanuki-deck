import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_providers.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/progress/application/progress_controller.dart';
import 'package:japanese_learning_app/features/progress/application/progress_providers.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

/// Sync source that loads a fixed remote copy but fails every write — models a
/// backend that is reachable for reads but rejects/loses writes.
class _FailingWriteSync implements ProgressSyncDataSource {
  _FailingWriteSync({this.remote});
  final List<ReviewState>? remote;

  @override
  Future<List<ReviewState>?> pull() async => remote;

  @override
  Future<void> push(ReviewState state) async =>
      throw Exception('write failed');

  @override
  Future<void> pushAll(List<ReviewState> states) async =>
      throw Exception('write failed');
}

void main() {
  final clock = DateTime(2026, 1, 1, 12);

  Subject subject(int id) => Subject(
        id: id,
        type: SubjectType.kanji,
        level: 1,
        characters: '一',
        meanings: const {'en': ['one']},
      );

  ProviderContainer makeContainer(ProgressSyncDataSource sync) {
    final container = ProviderContainer(
      overrides: [
        progressSyncDataSourceProvider.overrideWithValue(sync),
        clockProvider.overrideWithValue(() => clock),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('completeLesson rethrows and leaves state unchanged when the write fails',
      () async {
    final container = makeContainer(_FailingWriteSync());
    // Load initial (empty) progress.
    expect(await container.read(progressControllerProvider.future), isEmpty);

    final notifier = container.read(progressControllerProvider.notifier);

    await expectLater(
        notifier.completeLesson(subject(1)), throwsA(isA<Exception>()));

    // The failed write must not be reflected locally — online only means the
    // server is the source of truth.
    expect(container.read(progressControllerProvider).value, isEmpty);
  });

  test(
      'completeLessons rethrows and commits nothing when the batch write fails',
      () async {
    final container = makeContainer(_FailingWriteSync());
    expect(await container.read(progressControllerProvider.future), isEmpty);

    final notifier = container.read(progressControllerProvider.notifier);

    await expectLater(
      notifier.completeLessons([subject(1), subject(2), subject(3)]),
      throwsA(isA<Exception>()),
    );

    // A failed batch must leave the SRS empty — never half-committed.
    expect(container.read(progressControllerProvider).value, isEmpty);
  });

  test('applyReview rethrows and keeps the prior state when the write fails',
      () async {
    final existing = ReviewState(
      subjectId: 1,
      stage: SrsStage.apprentice1,
      startedAt: clock,
      level: 1,
      type: SubjectType.kanji,
      availableAt: clock,
    );
    final container = makeContainer(_FailingWriteSync(remote: [existing]));
    await container.read(progressControllerProvider.future);

    final notifier = container.read(progressControllerProvider.notifier);

    await expectLater(
      notifier.applyReview(subjectId: 1, meaningIncorrect: 0),
      throwsA(isA<Exception>()),
    );

    // Stage is untouched because the write never succeeded.
    expect(container.read(progressControllerProvider).value![1]!.stage,
        SrsStage.apprentice1);
  });
}
