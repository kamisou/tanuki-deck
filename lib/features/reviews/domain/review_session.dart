import '../../progress/application/progress_controller.dart';
import '../../subjects/domain/subject.dart';

enum ReviewTaskType { meaning, reading }

/// Feedback shown after grading a single answer.
class ReviewFeedback {
  const ReviewFeedback({
    required this.correct,
    required this.task,
    required this.subject,
    this.message,
    this.itemCompleted = false,
    this.stageChange,
  });

  final bool correct;
  final ReviewTaskType task;
  final Subject subject;
  final String? message;

  /// True when this answer finished the subject (both required tasks passed).
  final bool itemCompleted;

  /// The SRS movement, present only when [itemCompleted].
  final SrsStageChange? stageChange;
}

/// Immutable state of an in-progress review session. The session is seeded from
/// the due queue and walks each subject through its required tasks (meaning;
/// plus reading for vocabulary), re-asking on wrong answers.
class ReviewSessionState {
  const ReviewSessionState({
    required this.queue,
    required this.currentIndex,
    required this.currentTask,
    required this.meaningIncorrect,
    required this.readingIncorrect,
    required this.meaningPassed,
    required this.completedItems,
    required this.correctItems,
    required this.grading,
    this.feedback,
  });

  factory ReviewSessionState.initial(List<Subject> queue) {
    return ReviewSessionState(
      queue: queue,
      currentIndex: 0,
      currentTask: ReviewTaskType.meaning,
      meaningIncorrect: 0,
      readingIncorrect: 0,
      meaningPassed: false,
      completedItems: 0,
      correctItems: 0,
      grading: false,
    );
  }

  final List<Subject> queue;
  final int currentIndex;
  final ReviewTaskType currentTask;

  // Scratch counters for the current subject.
  final int meaningIncorrect;
  final int readingIncorrect;
  final bool meaningPassed;

  // Session totals.
  final int completedItems;
  final int correctItems;

  final bool grading;
  final ReviewFeedback? feedback;

  int get totalItems => queue.length;
  bool get isFinished => currentIndex >= queue.length;
  Subject? get currentSubject => isFinished ? null : queue[currentIndex];

  /// Accuracy across completed items, 0..1.
  double get accuracy =>
      completedItems == 0 ? 1 : correctItems / completedItems;

  ReviewSessionState copyWith({
    int? currentIndex,
    ReviewTaskType? currentTask,
    int? meaningIncorrect,
    int? readingIncorrect,
    bool? meaningPassed,
    int? completedItems,
    int? correctItems,
    bool? grading,
    ReviewFeedback? feedback,
    bool clearFeedback = false,
  }) {
    return ReviewSessionState(
      queue: queue,
      currentIndex: currentIndex ?? this.currentIndex,
      currentTask: currentTask ?? this.currentTask,
      meaningIncorrect: meaningIncorrect ?? this.meaningIncorrect,
      readingIncorrect: readingIncorrect ?? this.readingIncorrect,
      meaningPassed: meaningPassed ?? this.meaningPassed,
      completedItems: completedItems ?? this.completedItems,
      correctItems: correctItems ?? this.correctItems,
      grading: grading ?? this.grading,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
    );
  }
}
