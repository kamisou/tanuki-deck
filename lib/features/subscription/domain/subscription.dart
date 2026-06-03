import 'package:equatable/equatable.dart';

/// Levels 1 through this number are free; beyond requires a subscription.
const int kFreeMaxLevel = 3;

/// Sentinel "no ceiling" level for an active subscription — effectively
/// unlimited, while staying a plain [int] for gating comparisons.
const int kUnlimitedLevel = 1 << 30;

enum SubscriptionPlan { none, monthly, yearly }

/// A purchasable plan as the store presents it, carrying the store's own
/// localized, currency-formatted price. The display [price] (e.g. `"R$ 44,90"`,
/// `"$8.99"`) comes straight from the store so it always matches what the user
/// is actually charged in their region — never hardcode it in the UI.
class SubscriptionOffer extends Equatable {
  const SubscriptionOffer({
    required this.plan,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
  });

  final SubscriptionPlan plan;

  /// Localized, currency-formatted price string from the store, ready to show.
  final String price;

  /// The numeric price in [currencyCode]'s major units (e.g. 8.99), for any
  /// math/sorting; prefer [price] for display.
  final double rawPrice;

  final String currencyCode;

  @override
  List<Object?> get props => [plan, price, rawPrice, currencyCode];
}

class SubscriptionStatus extends Equatable {
  const SubscriptionStatus({
    required this.plan,
    this.expiresAt,
  });

  const SubscriptionStatus.free() : plan = SubscriptionPlan.none, expiresAt = null;

  final SubscriptionPlan plan;

  /// Null for the free plan, or for a subscription whose server-set expiry is
  /// not yet known on the client.
  final DateTime? expiresAt;

  /// Whether the plan is active as of [now]. A subscription with an [expiresAt]
  /// in the past is treated as lapsed; a null [expiresAt] is treated as active
  /// (the free plan is excluded by the [SubscriptionPlan.none] check).
  bool isActiveAt(DateTime now) =>
      plan != SubscriptionPlan.none &&
      (expiresAt == null || expiresAt!.isAfter(now));

  bool get isActive => isActiveAt(DateTime.now());

  /// Highest level the learner may access lessons/reviews for.
  int get maxAccessibleLevel => isActive ? kUnlimitedLevel : kFreeMaxLevel;

  @override
  List<Object?> get props => [plan, expiresAt];
}
