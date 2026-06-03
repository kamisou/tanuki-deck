import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/srs/srs_engine.dart';
import '../../activity/application/activity_controller.dart';
import '../../grading/application/grading_providers.dart';
import '../../grading/domain/meaning_grader.dart';
import '../../progress/application/progress_controller.dart';
import '../../subjects/domain/subject.dart';
import '../domain/review_session.dart';
import 'review_providers.dart';

/// Drives a review session: presents each due subject's tasks (meaning, then
/// reading for vocabulary), grades answers, re-asks on mistakes, and commits the
/// SRS outcome once a subject's tasks are all passed.
///
/// Built `autoDispose` so a fresh session snapshots the due queue each time the
/// review screen opens.
class ReviewSessionController extends AutoDisposeNotifier<ReviewSessionState> {
  @override
  ReviewSessionState build() {
    // Snapshot the queue once; shuffle for varied ordering within a session.
    final due = [...ref.read(dueReviewsProvider)]..shuffle();
    return ReviewSessionState.initial(due);
  }

  /// Grades the current answer and produces feedback. Does not advance; call
  /// [next] after the learner acknowledges the feedback.
  Future<void> submit(String answer) async {
    final subject = state.currentSubject;
    if (subject == null || state.grading || state.feedback != null) return;

    state = state.copyWith(grading: true);

    final task = state.currentTask;
    if (task == ReviewTaskType.meaning) {
      await _gradeMeaning(subject, answer);
    } else {
      await _gradeReading(subject, answer);
    }
  }

  Future<void> _gradeMeaning(Subject subject, String answer) async {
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
          task: ReviewTaskType.meaning,
          subject: subject,
          message: "Couldn't reach the grader — tap to try again.",
        ),
      );
      return;
    }

    if (!grade.accepted) {
      state = state.copyWith(
        grading: false,
        meaningIncorrect: state.meaningIncorrect + 1,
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
    if (subject.quizzesReading) {
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: true,
          task: ReviewTaskType.meaning,
          subject: subject,
        ),
      );
    } else {
      await _completeItem(subject);
    }
  }

  Future<void> _gradeReading(Subject subject, String answer) async {
    final grade = ref
        .read(readingGraderProvider)
        .grade(subject: subject, answer: answer);

    if (!grade.accepted) {
      state = state.copyWith(
        grading: false,
        readingIncorrect: state.readingIncorrect + 1,
        feedback: ReviewFeedback(
          correct: false,
          task: ReviewTaskType.reading,
          subject: subject,
          message: 'Not the expected reading.',
        ),
      );
      return;
    }
    await _completeItem(subject);
  }

  /// Commits the SRS outcome for a fully-passed subject and attaches the stage
  /// change to the feedback.
  Future<void> _completeItem(Subject subject) async {
    final SrsTransition change;
    try {
      change = await ref.read(progressControllerProvider.notifier).applyReview(
            subjectId: subject.id,
            meaningIncorrect: state.meaningIncorrect,
            readingIncorrect:
                subject.quizzesReading ? state.readingIncorrect : null,
          );
    } catch (error, stack) {
      // The answer was correct, but saving progress to the backend failed.
      // Don't advance: surface a retry-able prompt (re-asking the same task)
      // so the outcome isn't silently lost. Mirrors the grader-unreachable path.
      ref.read(firebaseCrashlyticsProvider).recordError(
            error,
            stack,
            reason: 'Failed to save review progress for subject ${subject.id}',
          );
      state = state.copyWith(
        grading: false,
        feedback: ReviewFeedback(
          correct: false,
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

    final flawless = state.meaningIncorrect == 0 && state.readingIncorrect == 0;
    ref.read(firebaseAnalyticsProvider).logEvent(
      name: 'review_item_completed',
      parameters: {
        'subject_type': subject.type.name,
        'flawless': flawless ? 1 : 0,
      },
    );
    state = state.copyWith(
      grading: false,
      completedItems: state.completedItems + 1,
      correctItems: state.correctItems + (flawless ? 1 : 0),
      feedback: ReviewFeedback(
        correct: true,
        task: state.currentTask,
        subject: subject,
        itemCompleted: true,
        stageChange: change,
      ),
    );
  }

  /// Acknowledges the current feedback and moves to the next prompt:
  ///  - wrong answer → re-ask the same task;
  ///  - correct meaning on vocab → switch to the reading task;
  ///  - item completed → advance to the next subject.
  void next() {
    final feedback = state.feedback;
    if (feedback == null) return;

    // Wrong answer: clear feedback and re-ask the same task.
    if (!feedback.correct) {
      state = state.copyWith(clearFeedback: true);
      return;
    }

    // Correct meaning for a vocabulary word: advance to the reading task.
    if (feedback.task == ReviewTaskType.meaning &&
        feedback.subject.quizzesReading &&
        !feedback.itemCompleted) {
      state = state.copyWith(
        currentTask: ReviewTaskType.reading,
        clearFeedback: true,
      );
      return;
    }

    // Item finished: move to the next subject and reset scratch counters.
    state = state.copyWith(
      currentIndex: state.currentIndex + 1,
      currentTask: ReviewTaskType.meaning,
      meaningIncorrect: 0,
      readingIncorrect: 0,
      clearFeedback: true,
    );
  }
}

final reviewSessionControllerProvider = AutoDisposeNotifierProvider<
    ReviewSessionController, ReviewSessionState>(ReviewSessionController.new);
