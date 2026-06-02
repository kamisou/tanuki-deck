import 'srs_stage.dart';

/// Outcome of applying a graded review to an item's current SRS state.
class SrsTransition {
  const SrsTransition({
    required this.previousStage,
    required this.newStage,
    required this.availableAt,
  });

  final SrsStage previousStage;
  final SrsStage newStage;

  /// When the item next becomes available for review. Null once [newStage] is
  /// [SrsStage.burned].
  final DateTime? availableAt;

  bool get advanced => newStage.position > previousStage.position;
  bool get demoted => newStage.position < previousStage.position;
}

/// Pure SRS scheduler. Given the current stage and how many times the learner
/// answered incorrectly during a review (meaning + reading combined), it
/// computes the next stage and review time.
///
/// Faithful to WaniKani's algorithm:
///  - All correct → advance one stage.
///  - Any incorrect → drop by `ceil(incorrect / 2) * penalty` stages, where
///    `penalty` is 2 at Guru+ and 1 below, floored at Apprentice I.
class SrsEngine {
  const SrsEngine();

  SrsTransition review({
    required SrsStage current,
    required int incorrectAnswers,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    assert(incorrectAnswers >= 0);

    final SrsStage next;
    if (incorrectAnswers == 0) {
      next = SrsStage.fromPosition(current.position + 1);
    } else {
      final adjustment = (incorrectAnswers / 2).ceil();
      final penalty = current.isPassed ? 2 : 1;
      next = SrsStage.fromPosition(current.position - adjustment * penalty);
    }

    final interval = next.interval;
    return SrsTransition(
      previousStage: current,
      newStage: next,
      availableAt: interval == null ? null : clock.add(interval),
    );
  }

  /// The stage a freshly-learned item enters after completing its lesson, and
  /// when it first becomes due.
  SrsTransition startLesson({DateTime? now}) {
    final clock = now ?? DateTime.now();
    return SrsTransition(
      previousStage: SrsStage.apprentice1,
      newStage: SrsStage.apprentice1,
      availableAt: clock.add(SrsStage.apprentice1.interval!),
    );
  }
}
