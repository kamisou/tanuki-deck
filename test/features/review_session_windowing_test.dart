import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/firebase/firebase_providers.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/activity/application/activity_providers.dart';
import 'package:japanese_learning_app/features/activity/data/activity_data_source.dart';
import 'package:japanese_learning_app/features/grading/application/grading_providers.dart';
import 'package:japanese_learning_app/features/grading/domain/meaning_grader.dart';
import 'package:japanese_learning_app/features/progress/application/progress_controller.dart';
import 'package:japanese_learning_app/features/progress/application/progress_providers.dart';
import 'package:japanese_learning_app/features/progress/data/progress_sync_data_source.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/reviews/application/review_providers.dart';
import 'package:japanese_learning_app/features/reviews/application/review_session_controller.dart';
import 'package:japanese_learning_app/features/subjects/application/subject_providers.dart';
import 'package:japanese_learning_app/features/subjects/data/subject_data_source.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

/// Accepts every meaning except the sentinel 'WRONG', so a single mistake can be
/// driven to exercise the requeue path.
class _Grader implements MeaningGrader {
  @override
  Future<MeaningGrade> grade({
    required Subject subject,
    required String answer,
    required String languageCode,
  }) async =>
      MeaningGrade(accepted: answer != 'WRONG');
}

/// Records every id batch the session asks for, so windowing and "never refetch
/// a requeued item" can be asserted.
class _RecordingCatalogue implements SubjectDataSource {
  _RecordingCatalogue(this.all);
  final List<Subject> all;
  final List<List<int>> idFetches = [];

  @override
  Future<List<Subject>> fetchByIds(Iterable<int> ids) async {
    idFetches.add(ids.toList());
    return all.where((s) => ids.contains(s.id)).toList();
  }

  @override
  Future<List<Subject>> fetchByLevels(Iterable<int> levels) async =>
      all.where((s) => levels.contains(s.level)).toList();

  @override
  Future<int> countSubjectsInLevel(int level) async =>
      all.where((s) => s.level == level).length;

  @override
  Future<int> countKanjiInLevel(int level) async =>
      all.where((s) => s.level == level && s.type == SubjectType.kanji).length;

  @override
  Future<int> maxLevel() async => 1;
}

class _SeededSync implements ProgressSyncDataSource {
  _SeededSync(this.remote);
  final List<ReviewState> remote;

  @override
  Future<List<ReviewState>?> pull() async => remote;
  @override
  Future<void> push(ReviewState state) async {}
  @override
  Future<void> pushAll(List<ReviewState> states) async {}
}

class _FakeAnalytics implements FirebaseAnalytics {
  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    List<AnalyticsEventItem>? items,
    AnalyticsCallOptions? callOptions,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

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
  // 12 meaning-only kanji, so the 10-per-window fetch spans two windows.
  final subjects = [
    for (var id = 1; id <= 12; id++)
      Subject(
        id: id,
        type: SubjectType.kanji,
        level: 1,
        characters: '$id',
        meanings: const {'en': ['x']},
      ),
  ];
  final seeded = [
    for (final s in subjects)
      ReviewState(
        subjectId: s.id,
        stage: SrsStage.apprentice1,
        startedAt: DateTime(2026),
        level: 1,
        type: SubjectType.kanji,
        availableAt: DateTime(2026),
      ),
  ];

  late _RecordingCatalogue catalogue;

  ProviderContainer makeContainer() {
    catalogue = _RecordingCatalogue(subjects);
    final container = ProviderContainer(
      overrides: [
        dueReviewIdsProvider
            .overrideWithValue([for (final s in subjects) s.id]),
        subjectDataSourceProvider.overrideWithValue(catalogue),
        progressSyncDataSourceProvider.overrideWithValue(_SeededSync(seeded)),
        meaningGraderProvider.overrideWithValue(_Grader()),
        activityDataSourceProvider.overrideWithValue(NoopActivityDataSource()),
        firebaseAnalyticsProvider.overrideWithValue(_FakeAnalytics()),
        firebaseCrashlyticsProvider.overrideWithValue(_FakeCrashlytics()),
      ],
    );
    container.listen(reviewSessionControllerProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  test('content loads one window at a time, never refetching requeued items',
      () async {
    final container = makeContainer();
    await container.read(progressControllerProvider.future);
    final notifier = container.read(reviewSessionControllerProvider.notifier);

    await notifier.ready;
    // First window: exactly 10 distinct ids, nothing more yet.
    expect(catalogue.idFetches.length, 1);
    expect(catalogue.idFetches.first.length, 10);
    expect(container.read(reviewSessionControllerProvider).remaining, 12);

    var wrongDone = false;
    var guard = 0;
    while (!container.read(reviewSessionControllerProvider).isFinished &&
        guard++ < 500) {
      final state = container.read(reviewSessionControllerProvider);
      if (state.isLoadingMore) {
        await notifier.ready;
        continue;
      }
      if (!wrongDone) {
        // One wrong answer requeues the current (already-loaded) item.
        wrongDone = true;
        await notifier.submit('WRONG');
        notifier.next();
        continue;
      }
      await notifier.submit('ok');
      notifier.next();
    }

    expect(container.read(reviewSessionControllerProvider).isFinished, isTrue);

    final allRequested = catalogue.idFetches.expand((b) => b).toList();
    expect(allRequested.toSet(), {for (final s in subjects) s.id},
        reason: 'every due subject is fetched exactly once');
    expect(allRequested.length, allRequested.toSet().length,
        reason: 'a requeued (wrongly-answered) item is never refetched');
    expect(catalogue.idFetches.length, greaterThanOrEqualTo(2),
        reason: 'content is pulled in windows, not all at once');
  });
}
