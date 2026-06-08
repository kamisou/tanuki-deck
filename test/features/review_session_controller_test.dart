import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/firebase/firebase_providers.dart';
import 'package:japanese_learning_app/core/srs/srs_providers.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/grading/application/grading_providers.dart';
import 'package:japanese_learning_app/features/grading/domain/meaning_grader.dart';
import 'package:japanese_learning_app/features/progress/application/progress_controller.dart';
import 'package:japanese_learning_app/features/progress/application/progress_providers.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/reviews/application/review_providers.dart';
import 'package:japanese_learning_app/features/reviews/application/review_session_controller.dart';
import 'package:japanese_learning_app/features/reviews/domain/review_session.dart';
import 'package:japanese_learning_app/features/subjects/application/subject_providers.dart';
import 'package:japanese_learning_app/features/subjects/data/subject_data_source.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

/// Accepts every meaning, so tests can drive past the meaning task onto the
/// reading task without a live model.
class _AcceptAllMeaningGrader implements MeaningGrader {
  @override
  Future<MeaningGrade> grade({
    required Subject subject,
    required String answer,
    required String languageCode,
  }) async =>
      const MeaningGrade(accepted: true);
}

/// Sync source that reads back a seeded copy but fails every write.
class _FailingWriteSync implements ProgressSyncDataSource {
  _FailingWriteSync(this.remote);
  final List<ReviewState> remote;

  @override
  Future<List<ReviewState>?> pull() async => remote;

  @override
  Future<void> push(ReviewState state) async =>
      throw Exception('write failed');

  @override
  Future<void> pushAll(List<ReviewState> states) async =>
      throw Exception('write failed');
}

/// Minimal catalogue that serves the test's single subject by id, so the review
/// session can fetch its content window.
class _FakeCatalogue implements SubjectDataSource {
  _FakeCatalogue(this.subjects);
  final List<Subject> subjects;

  @override
  Future<List<Subject>> fetchByIds(Iterable<int> ids) async =>
      subjects.where((s) => ids.contains(s.id)).toList();

  @override
  Future<List<Subject>> fetchByLevels(Iterable<int> levels) async =>
      subjects.where((s) => levels.contains(s.level)).toList();

  @override
  Future<int> countSubjectsInLevel(int level) async =>
      subjects.where((s) => s.level == level).length;

  @override
  Future<int> countKanjiInLevel(int level) async => subjects
      .where((s) => s.level == level && s.type == SubjectType.kanji)
      .length;

  @override
  Future<int> maxLevel() async => 1;
}

/// No-op crash reporter so the save-failure path can record without Firebase.
class _FakeCrashlytics implements FirebaseCrashlytics {
  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  const vocab = Subject(
    id: 101,
    type: SubjectType.vocabulary,
    level: 1,
    characters: '水',
    meanings: {'en': ['water']},
    readings: ['みず'],
  );

  ProviderContainer makeContainer({List<Override> overrides = const []}) {
    final container = ProviderContainer(
      overrides: [
        dueReviewIdsProvider.overrideWithValue([vocab.id]),
        subjectDataSourceProvider.overrideWithValue(_FakeCatalogue(const [vocab])),
        meaningGraderProvider.overrideWithValue(_AcceptAllMeaningGrader()),
        ...overrides,
      ],
    );
    // Keep the autoDispose session alive for the duration of the test.
    container.listen(reviewSessionControllerProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  test('a wrong reading clears grading so the learner is not stuck', () async {
    final container = makeContainer();
    final notifier = container.read(reviewSessionControllerProvider.notifier);
    await notifier.ready; // first content window loaded

    // Pass the meaning task to reach the reading task.
    await notifier.submit('water');
    notifier.next();
    expect(
      container.read(reviewSessionControllerProvider).currentTask,
      ReviewTaskType.reading,
    );

    // A wrong reading must not leave the session spinning.
    await notifier.submit('definitely-wrong');

    final state = container.read(reviewSessionControllerProvider);
    expect(state.grading, isFalse,
        reason: 'grading must reset so Continue stays usable');
    expect(state.feedback, isNotNull);
    expect(state.feedback!.correct, isFalse);
    expect(state.readingIncorrect, 1);
  });

  test('next() re-asks the same reading task after a wrong reading', () async {
    final container = makeContainer();
    final notifier = container.read(reviewSessionControllerProvider.notifier);
    await notifier.ready;

    await notifier.submit('water');
    notifier.next();
    await notifier.submit('definitely-wrong');
    notifier.next();

    final state = container.read(reviewSessionControllerProvider);
    expect(state.feedback, isNull);
    expect(state.currentTask, ReviewTaskType.reading);
    expect(state.grading, isFalse);
  });

  test('a failed progress save surfaces a retry prompt without advancing',
      () async {
    final seeded = ReviewState(
      subjectId: vocab.id,
      stage: SrsStage.apprentice1,
      startedAt: DateTime(2026),
      level: 1,
      type: SubjectType.vocabulary,
      availableAt: DateTime(2026),
    );
    final container = makeContainer(overrides: [
      progressSyncDataSourceProvider
          .overrideWithValue(_FailingWriteSync([seeded])),
      clockProvider.overrideWithValue(() => DateTime(2026, 6)),
      firebaseCrashlyticsProvider.overrideWithValue(_FakeCrashlytics()),
    ]);
    // Ensure progress is loaded so applyReview finds the seeded state.
    await container.read(progressControllerProvider.future);

    final notifier = container.read(reviewSessionControllerProvider.notifier);
    await notifier.ready;
    await notifier.submit('water');
    notifier.next();
    await notifier.submit('みず'); // correct reading, but the save will fail

    final state = container.read(reviewSessionControllerProvider);
    expect(state.grading, isFalse);
    expect(state.feedback, isNotNull);
    expect(state.feedback!.correct, isFalse);
    expect(state.feedback!.retry, isTrue,
        reason: 'a failed save is a retry, not a wrong answer');
    expect(state.completedItems, 0, reason: 'must not advance on a failed save');
  });
}
