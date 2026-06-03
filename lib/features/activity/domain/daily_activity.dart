import 'package:equatable/equatable.dart';

/// A single day's review activity. Stored one document per day so streaks and
/// the weekly review chart can be derived without scanning every review.
///
/// The [dateKey] is the local calendar day in `yyyy-MM-dd` form and doubles as
/// the document id, so recording reviews for a day is an idempotent upsert.
class DailyActivity extends Equatable {
  const DailyActivity({required this.dateKey, required this.reviews});

  /// Local calendar day, `yyyy-MM-dd`.
  final String dateKey;

  /// Number of review items completed that day.
  final int reviews;

  /// The `yyyy-MM-dd` key for a [date]'s local calendar day.
  static String keyFor(DateTime date) {
    final local = DateTime(date.year, date.month, date.day);
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '${local.year}-$m-$d';
  }

  Map<String, dynamic> toJson() => {'dateKey': dateKey, 'reviews': reviews};

  factory DailyActivity.fromJson(Map<String, dynamic> json) => DailyActivity(
        dateKey: json['dateKey'] as String,
        reviews: (json['reviews'] as num?)?.toInt() ?? 0,
      );

  @override
  List<Object?> get props => [dateKey, reviews];
}
