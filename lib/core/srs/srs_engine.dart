import 'srs_config.dart';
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
/// Faithful to WaniKani's algorithm, with the schedule and lapse penalty driven
/// by an injectable [SrsConfig] (defaulting to the stock behaviour):
///  - All correct → advance one stage.
///  - Any incorrect → drop by `ceil(incorrect / 2) * penalty` stages, where
///    `penalty` is [SrsConfig.lapsePenalty] at Guru+ and 1 below, floored at
///    Apprentice I.
///  - Intervals come from [SrsConfig.intervalFor] (each stage's default scaled
///    by [SrsConfig.intervalSpeed]).
class SrsEngine {
  const SrsEngine([this.config = SrsConfig.defaults]);

  /// The schedule + penalty parameters this engine applies. Always clamped via
  /// the provider, but the engine also tolerates the raw defaults directly.
  final SrsConfig config;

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
      final penalty = current.isPassed ? config.lapsePenalty : 1;
      next = SrsStage.fromPosition(current.position - adjustment * penalty);
    }

    final interval = config.intervalFor(next);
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
      availableAt: clock.add(config.intervalFor(SrsStage.apprentice1)!),
    );
  }
}
