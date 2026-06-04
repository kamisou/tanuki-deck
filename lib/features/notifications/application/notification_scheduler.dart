import '../../progress/domain/review_state.dart';
import '../data/notification_service.dart';
import '../domain/notification_planner.dart';
import '../domain/notification_settings.dart';

/// The localized text to display for a planned reminder. Built by the caller
/// (which has a [BuildContext]) so the scheduler stays free of localization.
class ReminderText {
  const ReminderText({required this.title, required this.body});

  final String title;
  final String body;
}

/// Bridges the pure [NotificationPlanner] to the OS via [NotificationService]:
/// computes which reminders should exist for the current state and reconciles
/// the scheduled alarms to match (scheduling new/changed ones, cancelling those
/// no longer wanted).
class NotificationScheduler {
  NotificationScheduler(
    this._service, {
    this.planner = const NotificationPlanner(),
  });

  final NotificationService _service;
  final NotificationPlanner planner;

  /// Stable ids so re-syncing replaces a kind's reminder instead of stacking.
  static const reviewsId = 1001;
  static const lessonsId = 1002;
  static const _allIds = [reviewsId, lessonsId];

  static int idFor(ReminderKind kind) =>
      kind == ReminderKind.reviews ? reviewsId : lessonsId;

  /// Reconciles scheduled reminders with the desired plan for [now]. [text]
  /// supplies the localized title/body for each planned reminder.
  Future<void> sync({
    required NotificationSettings settings,
    required Iterable<ReviewState> progress,
    required int availableLessons,
    required DateTime now,
    required ReminderText Function(ReminderPlan plan) text,
  }) async {
    final plans = planner.plan(
      settings: settings,
      progress: progress,
      availableLessons: availableLessons,
      now: now,
    );

    final scheduled = <int>{};
    for (final plan in plans) {
      final id = idFor(plan.kind);
      final t = text(plan);
      await _service.schedule(
        id: id,
        when: plan.scheduledFor,
        title: t.title,
        body: t.body,
      );
      scheduled.add(id);
    }

    // Cancel any kind that isn't part of the current plan (disabled, or nothing
    // left to remind about).
    for (final id in _allIds) {
      if (!scheduled.contains(id)) await _service.cancel(id);
    }
  }
}
