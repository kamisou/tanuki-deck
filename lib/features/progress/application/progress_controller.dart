import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/srs/srs_engine.dart';
import '../../../core/srs/srs_providers.dart';
import '../../../core/srs/srs_stage.dart';
import '../domain/progress_repository.dart';
import '../domain/review_state.dart';
import 'progress_providers.dart';

/// Holds the learner's progress (subjectId → [ReviewState]) and applies lesson
/// completions and graded reviews through the [SrsEngine]. This is the single
/// writer of progress; UI controllers call into it.
class ProgressController extends AsyncNotifier<Map<int, ReviewState>> {
  @override
  Future<Map<int, ReviewState>> build() async {
    final states = await ref.watch(progressRepositoryProvider).load();
    return {for (final s in states) s.subjectId: s};
  }

  ProgressRepository get _repo => ref.read(progressRepositoryProvider);
  SrsEngine get _srs => ref.read(srsEngineProvider);
  DateTime _now() => ref.read(clockProvider)();

  Map<int, ReviewState> get _current =>
      Map<int, ReviewState>.from(state.value ?? const {});

  /// Marks a subject's lesson complete, entering it into the SRS at Apprentice I.
  /// No-op if it already has progress.
  Future<void> completeLesson(int subjectId) async {
    final next = _current;
    if (next.containsKey(subjectId)) return;

    final now = _now();
    final transition = _srs.startLesson(now: now);
    final created = ReviewState(
      subjectId: subjectId,
      stage: transition.newStage,
      startedAt: now,
      availableAt: transition.availableAt,
    );
    next[subjectId] = created;
    state = AsyncData(next);
    await _repo.persist(created, next.values.toList());
  }

  /// Applies a graded review. [meaningIncorrect] is the number of wrong meaning
  /// attempts; [readingIncorrect] is the same for the reading, or null when the
  /// subject isn't quizzed on a reading (kanji).
  Future<SrsStageChange> applyReview({
    required int subjectId,
    required int meaningIncorrect,
    int? readingIncorrect,
  }) async {
    final next = _current;
    final existing = next[subjectId];
    if (existing == null) {
      throw StateError('No review state for subject $subjectId');
    }

    final now = _now();
    final totalIncorrect = meaningIncorrect + (readingIncorrect ?? 0);
    final transition = _srs.review(
      current: existing.stage,
      incorrectAnswers: totalIncorrect,
      now: now,
    );

    final updated = ReviewState(
      subjectId: subjectId,
      stage: transition.newStage,
      startedAt: existing.startedAt,
      availableAt: transition.availableAt,
      passedAt: existing.passedAt ??
          (transition.newStage.isPassed ? now : null),
      burnedAt:
          existing.burnedAt ?? (transition.newStage.isBurned ? now : null),
      meaningCorrect: existing.meaningCorrect + 1,
      meaningIncorrect: existing.meaningIncorrect + meaningIncorrect,
      readingCorrect:
          existing.readingCorrect + (readingIncorrect != null ? 1 : 0),
      readingIncorrect:
          existing.readingIncorrect + (readingIncorrect ?? 0),
    );

    next[subjectId] = updated;
    state = AsyncData(next);
    await _repo.persist(updated, next.values.toList());

    return SrsStageChange(
      previousStage: transition.previousStage,
      newStage: transition.newStage,
    );
  }
}

/// Lightweight record of how a review moved an item between SRS stages — used
/// to show "Increased to Guru I" style feedback.
class SrsStageChange {
  const SrsStageChange({required this.previousStage, required this.newStage});
  final SrsStage previousStage;
  final SrsStage newStage;
  bool get advanced => newStage.position > previousStage.position;
  bool get demoted => newStage.position < previousStage.position;
}

final progressControllerProvider =
    AsyncNotifierProvider<ProgressController, Map<int, ReviewState>>(
  ProgressController.new,
);
