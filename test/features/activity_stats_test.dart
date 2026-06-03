import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/activity/domain/activity_stats.dart';
import 'package:japanese_learning_app/features/activity/domain/daily_activity.dart';

/// Builds an activity map from `(DateTime, reviews)` pairs.
Map<String, DailyActivity> _log(List<(DateTime, int)> entries) => {
      for (final (date, reviews) in entries)
        DailyActivity.keyFor(date):
            DailyActivity(dateKey: DailyActivity.keyFor(date), reviews: reviews),
    };

void main() {
  group('ActivityStats.currentStreak', () {
    test('counts consecutive days ending today', () {
      final now = DateTime(2026, 6, 2, 9, 41);
      final log = _log([
        (DateTime(2026, 5, 31), 4),
        (DateTime(2026, 6, 1), 10),
        (DateTime(2026, 6, 2), 3),
      ]);
      expect(ActivityStats.currentStreak(log, now), 3);
    });

    test('today with no reviews yet does not break a running streak', () {
      final now = DateTime(2026, 6, 2, 8);
      final log = _log([
        (DateTime(2026, 5, 31), 4),
        (DateTime(2026, 6, 1), 10),
        // nothing yet today
      ]);
      expect(ActivityStats.currentStreak(log, now), 2);
    });

    test('a missed day breaks the streak', () {
      final now = DateTime(2026, 6, 2);
      final log = _log([
        (DateTime(2026, 5, 30), 5),
        // 5/31 missed
        (DateTime(2026, 6, 1), 5),
        (DateTime(2026, 6, 2), 5),
      ]);
      expect(ActivityStats.currentStreak(log, now), 2);
    });

    test('an empty log is a zero streak', () {
      expect(ActivityStats.currentStreak(const {}, DateTime(2026, 6, 2)), 0);
    });
  });

  group('ActivityStats.currentWeek', () {
    test('spans Monday→Sunday with today flagged and the total summed', () {
      // 2026-06-02 is a Tuesday; its week runs Mon 6/1 .. Sun 6/7.
      final now = DateTime(2026, 6, 2, 9, 41);
      final log = _log([
        (DateTime(2026, 6, 1), 10), // Monday
        (DateTime(2026, 6, 2), 3), // Tuesday (today)
        (DateTime(2026, 5, 25), 99), // previous week, excluded
      ]);

      final week = ActivityStats.currentWeek(log, now);

      expect(week.days, hasLength(7));
      expect(week.days.first.initial, 'M');
      expect(week.days.last.initial, 'S');
      expect(week.total, 13);
      expect(week.peak, 10);

      final today = week.days.firstWhere((d) => d.isToday);
      expect(today.date, DateTime(2026, 6, 2));
      expect(today.reviews, 3);
    });
  });
}
