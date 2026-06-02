import 'package:equatable/equatable.dart';

/// Levels 1 through this number are free; beyond requires a subscription.
const int kFreeMaxLevel = 3;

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

  bool get isActive => plan != SubscriptionPlan.none;

  /// Highest level the learner may access lessons/reviews for.
  int get maxAccessibleLevel => isActive ? 1 << 30 : kFreeMaxLevel;

  bool allowsLevel(int level) => level <= maxAccessibleLevel;

  @override
  List<Object?> get props => [plan, expiresAt];
}
