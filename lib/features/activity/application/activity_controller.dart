import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/srs/srs_providers.dart';
import '../domain/daily_activity.dart';
import 'activity_providers.dart';

/// Holds the learner's per-day review activity (dateKey → [DailyActivity]) and
/// records completed reviews. Streak and weekly counts are derived from this in
/// [activity_providers.dart].
class ActivityController extends AsyncNotifier<Map<String, DailyActivity>> {
  @override
  Future<Map<String, DailyActivity>> build() async {
    final days = await ref.watch(activityRepositoryProvider).load();
    return {for (final d in days) d.dateKey: d};
  }

  /// Records [count] completed reviews for today. Best-effort: activity is a
  /// motivational stat, never on the critical path, so a failed write is
  /// swallowed rather than surfaced to the learner mid-review.
  Future<void> recordReviews({int count = 1}) async {
    if (count <= 0) return;
    final now = ref.read(clockProvider)();
    final key = DailyActivity.keyFor(now);

    // Optimistically reflect it locally so the streak/chart update at once.
    final current = Map<String, DailyActivity>.from(state.value ?? const {});
    final existing = current[key]?.reviews ?? 0;
    current[key] = DailyActivity(dateKey: key, reviews: existing + count);
    state = AsyncData(current);

    try {
      await ref.read(activityRepositoryProvider).recordReviews(
            dateKey: key,
            by: count,
          );
    } catch (_) {
      // Leave the optimistic local value in place; it will reconcile on the
      // next load. Reviews must never fail because a stat write did.
    }
  }
}

final activityControllerProvider =
    AsyncNotifierProvider<ActivityController, Map<String, DailyActivity>>(
  ActivityController.new,
);
