import 'package:equatable/equatable.dart';

/// Levels 1 through this number are free; beyond requires a subscription.
const int kFreeMaxLevel = 3;

/// Sentinel "no ceiling" level for an active subscription — effectively
/// unlimited, while staying a plain [int] for gating comparisons.
const int kUnlimitedLevel = 1 << 30;

enum SubscriptionPlan { none, monthly, yearly, lifetime }

class SubscriptionStatus extends Equatable {
  const SubscriptionStatus({
    required this.plan,
    this.expiresAt,
  });

  const SubscriptionStatus.free() : plan = SubscriptionPlan.none, expiresAt = null;

  final SubscriptionPlan plan;

  /// Null for lifetime or free.
  final DateTime? expiresAt;

  /// Whether the plan is active as of [now]. A subscription with an [expiresAt]
  /// in the past is treated as lapsed; lifetime/free plans have no expiry.
  bool isActiveAt(DateTime now) =>
      plan != SubscriptionPlan.none &&
      (expiresAt == null || expiresAt!.isAfter(now));

  bool get isActive => isActiveAt(DateTime.now());

  /// Highest level the learner may access lessons/reviews for.
  int get maxAccessibleLevel => isActive ? kUnlimitedLevel : kFreeMaxLevel;

  @override
  List<Object?> get props => [plan, expiresAt];
}
