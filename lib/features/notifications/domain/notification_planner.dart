import 'package:equatable/equatable.dart';

import '../../progress/domain/review_state.dart';
import 'notification_settings.dart';

/// Which reminder a [ReminderPlan] represents. Each kind maps to a stable
/// notification id so re-planning *replaces* the previous reminder of that kind
/// rather than stacking duplicates.
enum ReminderKind { reviews, lessons }

/// A single reminder the app intends to schedule: when it should fire and how
/// many items it concerns (used to phrase the notification body).
class ReminderPlan extends Equatable {
  const ReminderPlan({
    required this.kind,
    required this.scheduledFor,
    required this.count,
  });

  final ReminderKind kind;
  final DateTime scheduledFor;
  final int count;

  @override
  List<Object?> get props => [kind, scheduledFor, count];
}

/// Pure logic that turns the learner's progress and settings into the set of
/// reminders to (re)schedule. No I/O, no platform calls — fully unit-testable;
/// the [NotificationScheduler] feeds the result to the OS.
class NotificationPlanner {
  const NotificationPlanner({
    this.lessonsReminderDelay = const Duration(hours: 24),
  });

  /// How long after the app is last seen with lessons waiting to nudge the
  /// learner. Lessons are available immediately (no natural future trigger like
  /// a review's due time), so we schedule a delayed reminder instead.
  final Duration lessonsReminderDelay;

  /// The reminders to schedule given the current [settings], [progress] and the
  /// number of [availableLessons], evaluated at [now].
  ///
  ///  - **Reviews:** fire at the next moment a batch of reviews becomes due,
  ///    carrying the count that will be waiting at that point. Items already due
  ///    are not re-notified here (the learner has seen them in-app); the next
  ///    *future* wave is what we can meaningfully schedule against.
  ///  - **Lessons:** fire [lessonsReminderDelay] from now while lessons are
  ///    waiting, re-armed every time the app re-plans.
  List<ReminderPlan> plan({
    required NotificationSettings settings,
    required Iterable<ReviewState> progress,
    required int availableLessons,
    required DateTime now,
  }) {
    if (!settings.enabled) return const [];

    final plans = <ReminderPlan>[];

    if (settings.reviewsEnabled) {
      final wave = _nextReviewWave(progress, now);
      if (wave != null) plans.add(wave);
    }

    if (settings.lessonsEnabled && availableLessons > 0) {
      plans.add(ReminderPlan(
        kind: ReminderKind.lessons,
        scheduledFor: now.add(lessonsReminderDelay),
        count: availableLessons,
      ));
    }

    return plans;
  }

  /// The soonest future due time and how many items will be due by then.
  ReminderPlan? _nextReviewWave(Iterable<ReviewState> progress, DateTime now) {
    DateTime? soonest;
    for (final s in progress) {
      final at = s.availableAt;
      if (s.isBurned || at == null) continue;
      if (at.isAfter(now) && (soonest == null || at.isBefore(soonest))) {
        soonest = at;
      }
    }
    if (soonest == null) return null;

    final count = progress
        .where((s) =>
            !s.isBurned &&
            s.availableAt != null &&
            !s.availableAt!.isAfter(soonest!))
        .length;
    return ReminderPlan(
      kind: ReminderKind.reviews,
      scheduledFor: soonest,
      count: count,
    );
  }
}
