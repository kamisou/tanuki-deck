import '../data/activity_data_source.dart';
import 'daily_activity.dart';

/// Owns reading/incrementing the learner's review activity. Like progress, the
/// remote store is the single source of truth and a fresh repository is built
/// whenever the signed-in user changes.
class ActivityRepository {
  ActivityRepository(this._source);

  final ActivityDataSource _source;

  /// Loads all recorded days; empty when there is none yet (or unauthenticated).
  Future<List<DailyActivity>> load() async {
    return await _source.pull() ?? const [];
  }

  /// Adds [by] reviews to [dateKey]'s total.
  Future<void> recordReviews({required String dateKey, int by = 1}) async {
    await _source.increment(dateKey: dateKey, by: by);
  }
}
