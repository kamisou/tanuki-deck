import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/srs/srs_engine.dart';
import '../../activity/application/activity_controller.dart';
import '../../grading/application/grading_providers.dart';
import '../../grading/domain/meaning_grader.dart';
import '../../progress/application/progress_controller.dart';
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

  @override
  ReviewSessionState build() {
    final due = [...ref.read(dueReviewsProvider)]..shuffle();
    return ReviewSessionState.initial(due);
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
      grade = await ref
          .read(meaningGraderProvider)
          .grade(subject: subject, answer: answer);
    } catch (error, stack) {
      // Grader unreachable or returned garbage (e.g. offline). Let the learner
      // retry the same prompt without counting it against their SRS progress,
      // but record it as a non-fatal so grader outages are visible.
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
          message: "Couldn't reach the grader — tap to try again.",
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
          message: grade.feedback,
        ),
      );
      return;
    }

    // Meaning passed. Kanji are complete now; vocabulary still needs a reading.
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
          message: 'Not the expected reading.',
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
      // The answer was correct, but saving progress to the backend failed.
      // Surface a retry-able prompt (re-asking the same task) so the outcome
      // isn't silently lost. Mirrors the grader-unreachable path.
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
          message: "Couldn't save your progress — tap to try again.",
        ),
      );
      return;
    }

    // Count this finished item toward today's activity (streak + weekly chart).
    // Best-effort and decoupled from the SRS write, so it never blocks reviews.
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
        // Re-ask the same task without penalty or requeue.
        state = state.copyWith(clearFeedback: true);
      } else {
        _requeueFront();
      }
      return;
    }

    // Correct meaning for a vocabulary word: advance to its reading task.
    if (!feedback.itemCompleted) {
      state = state.copyWith(clearFeedback: true);
      return;
    }

    // Item finished: pop it and tally.
    final done = state.queue.first;
    state = state.copyWith(
      queue: state.queue.skip(1).toList(),
      completedItems: state.completedItems + 1,
      correctItems: state.correctItems + (done.flawless ? 1 : 0),
      clearFeedback: true,
    );
  }

  /// Moves the current item to a later position so it returns this session.
  void _requeueFront() {
    final queue = state.queue;
    if (queue.length <= 1) {
      // Only item left — nothing to interleave with; just clear the feedback.
      state = state.copyWith(clearFeedback: true);
      return;
    }
    final front = queue.first;
    final rest = queue.skip(1).toList();
    // Reinsert somewhere in the back half so it doesn't reappear immediately.
    final insertAt = rest.length == 1
        ? 1
        : (rest.length ~/ 2) + _random.nextInt(rest.length - rest.length ~/ 2 + 1);
    rest.insert(insertAt.clamp(0, rest.length), front);
    state = state.copyWith(queue: rest, clearFeedback: true);
  }
}

final reviewSessionControllerProvider = AutoDisposeNotifierProvider<
    ReviewSessionController, ReviewSessionState>(ReviewSessionController.new);
