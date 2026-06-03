import 'daily_activity.dart';

/// One day in the weekly review chart.
class DayActivity {
  const DayActivity({
    required this.date,
    required this.reviews,
    required this.isToday,
  });

  final DateTime date;
  final int reviews;
  final bool isToday;

  /// Single-letter weekday label (M T W T F S S).
  String get initial => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
}

/// The current Monday→Sunday week of review activity.
class WeekActivity {
  const WeekActivity(this.days);
  final List<DayActivity> days;

  int get total => days.fold(0, (sum, d) => sum + d.reviews);
  int get peak => days.fold(0, (max, d) => d.reviews > max ? d.reviews : max);
}

/// Pure derivations over the activity log — no I/O, fully unit-testable.
class ActivityStats {
  const ActivityStats._();

  /// Consecutive calendar days, ending today (or yesterday if today has no
  /// reviews yet), on which at least one review was completed. A day with no
  /// reviews yet doesn't break a streak until it passes.
  static int currentStreak(Map<String, DailyActivity> byDay, DateTime now) {
    int reviewsOn(DateTime d) => byDay[DailyActivity.keyFor(d)]?.reviews ?? 0;

    var cursor = DateTime(now.year, now.month, now.day);
    if (reviewsOn(cursor) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (reviewsOn(cursor) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// The current Monday→Sunday week, with [now]'s day flagged.
  static WeekActivity currentWeek(
    Map<String, DailyActivity> byDay,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final days = List.generate(7, (i) {
      final date = monday.add(Duration(days: i));
      return DayActivity(
        date: date,
        reviews: byDay[DailyActivity.keyFor(date)]?.reviews ?? 0,
        isToday: date == today,
      );
    });
    return WeekActivity(days);
  }
}
