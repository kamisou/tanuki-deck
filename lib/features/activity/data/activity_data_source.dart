import '../domain/daily_activity.dart';

/// Reads and increments the learner's per-day review activity. Mirrors the
/// progress sync pattern: a single remote source of truth, scoped per user.
abstract interface class ActivityDataSource {
  /// All recorded days, or `null` when there is no server copy yet.
  Future<List<DailyActivity>?> pull();

  /// Adds [by] reviews to [dateKey]'s running total, creating the day if needed.
  Future<void> increment({required String dateKey, required int by});
}

/// Used while unauthenticated: keeps the app working without persisting.
class NoopActivityDataSource implements ActivityDataSource {
  @override
  Future<List<DailyActivity>?> pull() async => null;

  @override
  Future<void> increment({required String dateKey, required int by}) async {}
}
