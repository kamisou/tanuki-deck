import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/l10n/active_language.dart';
import '../../../core/srs/srs_engine.dart';
import '../../activity/application/activity_controller.dart';
import '../../grading/application/grading_providers.dart';
import '../../grading/domain/meaning_grader.dart';
import '../../progress/application/progress_controller.dart';
import '../../subjects/application/subject_providers.dart';
import '../domain/review_session.dart';
import 'review_providers.dart';

/// Drives a review session: presents each due subject's tasks (meaning, then
/// reading for vocabulary), grades answers, and commits the SRS outcome once a
/// subject's tasks are all passed. A wrong answer requeues the item to be seen
/// again later in the same session rather than re-asking it immediately.
///
/// Built `autoDispose` so a fresh session snapshots the due queue each time the
/// review screen opens.
class ReviewSessionController extends AutoDisposeNotifier<ReviewSessionState> {
  final _random = Random();

  /// How many due subjects' content to fetch per window.
  static const _windowSize = 10;

  /// Prefetch the next window once the loaded queue is down to this many items
  /// (the learner is on the "penultimate fetched" card).
  static const _prefetchThreshold = 2;

  bool _fetching = false;
  Future<void>? _pendingFetch;

  @override
  ReviewSessionState build() {
    // Snapshot the due ids once (read, not watch): completing reviews mutates
    // progress, but the session keeps the queue it started with.
    final dueIds = [...ref.read(dueReviewIdsProvider)];
    // Defer the first fetch until after build returns so `state` is available.
    _pendingFetch = Future.microtask(_fetchNextWindow);
    return ReviewSessionState.initial(dueIds);
  }

  /// Completes once the in-flight window of content has loaded — used by the
  /// screen's loading state (and tests) to know when the next cards are ready.
  Future<void> get ready => _pendingFetch ?? Future.value();

  /// Fetches the next window of due-subject content and appends it to the queue.
  /// Requeued items already carry their subject, so only never-fetched ids are
  /// pulled — content is loaded at most once per subject.
  Future<void> _fetchNextWindow() async {
    if (_fetching || state.pendingIds.isEmpty) return;
    _fetching = true;
    try {
      final window = state.pendingIds.take(_windowSize).toList();
      final subjects =
          await ref.read(subjectRepositoryProvider).subjectsByIds(window);
      final items = [for (final s in subjects) ReviewItem(subject: s)]
        ..shuffle(_random);
      state = state.copyWith(
        queue: [...state.queue, ...items],
        pendingIds: state.pendingIds.skip(window.length).toList(),
      );
    } finally {
      _fetching = false;
    }
  }

  /// Pulls the next window in once the loaded queue runs low, so content is
  /// always ready a step ahead of the learner.
  void _maybePrefetch() {
    if (_fetching || state.pendingIds.isEmpty) return;
    if (state.queue.length > _prefetchThreshold) return;
    _pendingFetch = _fetchNextWindow();
  }

  /// Replaces the front (current) item — used to record task passes/mistakes.
  void _setFront(ReviewItem item) {
    state = state.copyWith(queue: [item, ...state.queue.skip(1)]);
  }

  /// Grades the current answer and produces feedback. Does not advance; call
  /// [next] after the learner acknowledges the feedback.
  Future<void> submit(String answer) async {
    final item = state.currentItem;
    if (item == null || state.grading || state.feedback != null) return;

    state = state.copyWith(grading: true);

    if (item.currentTask == ReviewTaskType.meaning) {
      await _gradeMeaning(item, answer);
    } else {
      await _gradeReading(item, answer);
    }
  }

  Future<void> _gradeMeaning(ReviewItem item, String answer) async {
    final subject = item.subject;
    final MeaningGrade grade;
    try {
      grade = await ref.read(meaningGraderProvider).grade(
            subject: subject,
            answer: answer,
            languageCode: ref.read(activeLanguageProvider),
          );
    } catch (error, stack) {
      ref.read(firebaseCrashlyticsProvider).recordError(
            error,
            stack,
            reason: 'Meaning grading failed for subject ${subject.id}',
          );
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: false,
          retry: true,
          task: ReviewTaskType.meaning,
          subject: subject,
        ),
      );
      return;
    }

    if (!grade.accepted) {
      _setFront(item.copyWith(meaningIncorrect: item.meaningIncorrect + 1));
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: false,
          task: ReviewTaskType.meaning,
          subject: subject,
        ),
      );
      return;
    }

    final passed = item.copyWith(meaningPassed: true);
    if (passed.subject.quizzesReading) {
      _setFront(passed);
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: true,
          task: ReviewTaskType.meaning,
          subject: subject,
        ),
      );
    } else {
      await _completeItem(passed);
    }
  }

  Future<void> _gradeReading(ReviewItem item, String answer) async {
    final subject = item.subject;
    final grade =
        ref.read(readingGraderProvider).grade(subject: subject, answer: answer);

    if (!grade.accepted) {
      _setFront(item.copyWith(readingIncorrect: item.readingIncorrect + 1));
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: false,
          task: ReviewTaskType.reading,
          subject: subject,
        ),
      );
      return;
    }
    await _completeItem(item.copyWith(readingPassed: true));
  }

  /// Commits the SRS outcome for a fully-passed subject and attaches the stage
  /// change to the feedback. The item stays at the front until [next] pops it.
  Future<void> _completeItem(ReviewItem item) async {
    final subject = item.subject;
    final SrsTransition change;
    try {
      change = await ref.read(progressControllerProvider.notifier).applyReview(
            subjectId: subject.id,
            meaningIncorrect: item.meaningIncorrect,
            readingIncorrect:
                subject.quizzesReading ? item.readingIncorrect : null,
          );
    } catch (error, stack) {
      ref.read(firebaseCrashlyticsProvider).recordError(
            error,
            stack,
            reason: 'Failed to save review progress for subject ${subject.id}',
          );
      _setFront(item);
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: false,
          retry: true,
          task: state.currentTask,
          subject: subject,
        ),
      );
      return;
    }

    unawaited(ref.read(activityControllerProvider.notifier).recordReviews());

    ref.read(firebaseAnalyticsProvider).logEvent(
      name: 'review_item_completed',
      parameters: {
        'subject_type': subject.type.name,
        'flawless': item.flawless ? 1 : 0,
      },
    );
    _setFront(item);
    state = state.copyWith(
      grading: false,
      feedback: ReviewFeedback(
        correct: true,
        task: state.currentTask,
        subject: subject,
        itemCompleted: true,
        stageChange: change,
      ),
    );
  }

  /// Acknowledges the current feedback and moves on:
  ///  - system retry (grader/save failure) → re-ask the same task in place;
  ///  - wrong answer → send the item back into the queue to return later;
  ///  - correct meaning on vocab → switch to the reading task;
  ///  - item completed → pop it and tally the result.
  void next() {
    final feedback = state.feedback;
    if (feedback == null) return;

    if (!feedback.correct) {
      if (feedback.retry) {
        state = state.copyWith(clearFeedback: true);
      } else {
        _requeueFront();
      }
      return;
    }

    if (!feedback.itemCompleted) {
      state = state.copyWith(clearFeedback: true);
      return;
    }

    final done = state.queue.first;
    state = state.copyWith(
      queue: state.queue.skip(1).toList(),
      completedItems: state.completedItems + 1,
      correctItems: state.correctItems + (done.flawless ? 1 : 0),
      clearFeedback: true,
    );
    // Finishing an item shortens the loaded queue — top it up if running low.
    _maybePrefetch();
  }

  /// Moves the current item to a later position so it returns this session.
  void _requeueFront() {
    final queue = state.queue;
    if (queue.length <= 1) {
      state = state.copyWith(clearFeedback: true);
      return;
    }
    final front = queue.first;
    final rest = queue.skip(1).toList();
    final insertAt = rest.length == 1
        ? 1
        : (rest.length ~/ 2) + _random.nextInt(rest.length - rest.length ~/ 2 + 1);
    rest.insert(insertAt.clamp(0, rest.length), front);
    state = state.copyWith(queue: rest, clearFeedback: true);
  }
}

final reviewSessionControllerProvider = AutoDisposeNotifierProvider<
    ReviewSessionController, ReviewSessionState>(ReviewSessionController.new);
