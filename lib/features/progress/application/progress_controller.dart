import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/srs/srs_engine.dart';
import '../../../core/srs/srs_providers.dart';
import '../../subjects/domain/subject.dart';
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
  /// No-op if it already has progress. The subject is needed so its
  /// `level`/`type` can be denormalised onto the progress document.
  Future<void> completeLesson(Subject subject) async {
    final next = _current;
    if (next.containsKey(subject.id)) return;

    final now = _now();
    final transition = _srs.startLesson(now: now);
    final created = ReviewState(
      subjectId: subject.id,
      stage: transition.newStage,
      startedAt: now,
      level: subject.level,
      type: subject.type,
      availableAt: transition.availableAt,
    );
    await _repo.persist(created);
    next[subject.id] = created;
    state = AsyncData(next);
  }

  /// Marks a batch of subjects' lessons complete in a single atomic write,
  /// entering each into the SRS at Apprentice I. Subjects that already have
  /// progress are skipped. Either every new subject is persisted or none is, so
  /// a failed write never leaves the batch half-committed; the in-memory state
  /// is only updated once the write succeeds.
  Future<void> completeLessons(Iterable<Subject> subjects) async {
    final next = _current;
    final now = _now();

    final created = <ReviewState>[];
    for (final subject in subjects) {
      if (next.containsKey(subject.id)) continue;
      final transition = _srs.startLesson(now: now);
      created.add(ReviewState(
        subjectId: subject.id,
        stage: transition.newStage,
        startedAt: now,
        level: subject.level,
        type: subject.type,
        availableAt: transition.availableAt,
      ));
    }
    if (created.isEmpty) return;

    await _repo.persistAll(created);
    for (final c in created) {
      next[c.subjectId] = c;
    }
    state = AsyncData(next);
  }

  /// Applies a graded review. [meaningIncorrect] is the number of wrong meaning
  /// attempts; [readingIncorrect] is the same for the reading, or null when the
  /// subject isn't quizzed on a reading (kanji).
  Future<SrsTransition> applyReview({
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
      level: existing.level,
      type: existing.type,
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

    await _repo.persist(updated);
    next[subjectId] = updated;
    state = AsyncData(next);

    return transition;
  }
}

final progressControllerProvider =
    AsyncNotifierProvider<ProgressController, Map<int, ReviewState>>(
  ProgressController.new,
);
