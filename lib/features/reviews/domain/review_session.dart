import '../../../core/srs/srs_engine.dart';
import '../../subjects/domain/subject.dart';

enum ReviewTaskType { meaning, reading }

/// Feedback shown after grading a single answer.
class ReviewFeedback {
  const ReviewFeedback({
    required this.correct,
    required this.task,
    required this.subject,
    this.itemCompleted = false,
    this.stageChange,
    this.retry = false,
  });

  final bool correct;
  final ReviewTaskType task;
  final Subject subject;

  /// True when this answer finished the subject (both required tasks passed).
  final bool itemCompleted;

  /// The SRS movement, present only when [itemCompleted].
  final SrsTransition? stageChange;

  /// True when the answer wasn't graded as wrong but the *system* failed (grader
  /// unreachable, save failed): the same task should simply be re-asked, with no
  /// requeue and no penalty. Distinguishes a retry from a genuine wrong answer.
  final bool retry;
}

/// One subject's progress within a session: which tasks remain and how many
/// wrong attempts it has accrued (so the SRS outcome is correct even if the
/// item is requeued and answered later).
class ReviewItem {
  const ReviewItem({
    required this.subject,
    this.meaningPassed = false,
    this.readingPassed = false,
    this.meaningIncorrect = 0,
    this.readingIncorrect = 0,
  });

  final Subject subject;
  final bool meaningPassed;
  final bool readingPassed;
  final int meaningIncorrect;
  final int readingIncorrect;

  bool get needsMeaning => !meaningPassed;
  bool get needsReading => subject.quizzesReading && !readingPassed;
  bool get isComplete => !needsMeaning && !needsReading;

  /// Meaning is always asked first, then reading (vocabulary only).
  ReviewTaskType get currentTask =>
      needsMeaning ? ReviewTaskType.meaning : ReviewTaskType.reading;

  bool get flawless => meaningIncorrect == 0 && readingIncorrect == 0;

  ReviewItem copyWith({
    bool? meaningPassed,
    bool? readingPassed,
    int? meaningIncorrect,
    int? readingIncorrect,
  }) {
    return ReviewItem(
      subject: subject,
      meaningPassed: meaningPassed ?? this.meaningPassed,
      readingPassed: readingPassed ?? this.readingPassed,
      meaningIncorrect: meaningIncorrect ?? this.meaningIncorrect,
      readingIncorrect: readingIncorrect ?? this.readingIncorrect,
    );
  }
}

/// Immutable state of an in-progress review session. The session walks a queue
/// of [ReviewItem]s from the front; a wrong answer sends the current item back
/// into the queue to return later, so the learner re-sees missed items without
/// getting stuck on them.
///
/// To keep loads flat as the due pile grows, only a window of due subjects is
/// fetched at a time: [pendingIds] holds the still-unfetched due ids (in order),
/// and the controller pulls the next window of content as the learner nears the
/// end of the loaded [queue]. Requeued (wrongly-answered) items already hold
/// their loaded subject, so they are never re-fetched.
class ReviewSessionState {
  const ReviewSessionState({
    required this.queue,
    required this.pendingIds,
    required this.totalItems,
    required this.completedItems,
    required this.correctItems,
    required this.grading,
    this.feedback,
  });

  factory ReviewSessionState.initial(List<int> dueIds) {
    return ReviewSessionState(
      queue: const [],
      pendingIds: dueIds,
      totalItems: dueIds.length,
      completedItems: 0,
      correctItems: 0,
      grading: false,
    );
  }

  /// Remaining items with loaded content, front-first. The front is the one
  /// being asked.
  final List<ReviewItem> queue;

  /// Due subject ids whose content has not been fetched yet, in queue order.
  final List<int> pendingIds;

  /// Distinct subjects in the session (fixed for the duration).
  final int totalItems;

  /// Subjects fully finished (their SRS outcome committed).
  final int completedItems;

  /// Subjects finished with no wrong answers (drives accuracy).
  final int correctItems;

  final bool grading;
  final ReviewFeedback? feedback;

  ReviewItem? get currentItem => queue.isEmpty ? null : queue.first;
  Subject? get currentSubject => currentItem?.subject;
  ReviewTaskType get currentTask =>
      currentItem?.currentTask ?? ReviewTaskType.meaning;

  int get meaningIncorrect => currentItem?.meaningIncorrect ?? 0;
  int get readingIncorrect => currentItem?.readingIncorrect ?? 0;

  /// The session is over only once the loaded queue *and* the unfetched tail are
  /// both empty.
  bool get isFinished => queue.isEmpty && pendingIds.isEmpty;

  /// No loaded item to show, but more are on the way — the screen shows a spinner
  /// while the next window is fetched.
  bool get isLoadingMore => queue.isEmpty && pendingIds.isNotEmpty;

  /// Subjects still to finish — what the "N left" counter shows.
  int get remaining => queue.length + pendingIds.length;

  /// Accuracy across completed items, 0..1.
  double get accuracy =>
      completedItems == 0 ? 1 : correctItems / completedItems;

  ReviewSessionState copyWith({
    List<ReviewItem>? queue,
    List<int>? pendingIds,
    int? completedItems,
    int? correctItems,
    bool? grading,
    ReviewFeedback? feedback,
    bool clearFeedback = false,
  }) {
    return ReviewSessionState(
      queue: queue ?? this.queue,
      pendingIds: pendingIds ?? this.pendingIds,
      totalItems: totalItems,
      completedItems: completedItems ?? this.completedItems,
      correctItems: correctItems ?? this.correctItems,
      grading: grading ?? this.grading,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
    );
  }
}
