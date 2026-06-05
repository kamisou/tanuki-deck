import 'package:equatable/equatable.dart';

import '../../../core/config/app_config.dart';

/// Built-in default for the free level cap — levels 1 through this number are
/// free; beyond requires a subscription. This is the static fallback; the live
/// value is tunable via Remote Config and read through `appConfigProvider`
/// ([AppConfig.freeMaxLevel]).
const int kFreeMaxLevel = AppConfig.defaultFreeMaxLevel;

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

/// The store's proof of a completed purchase or restore: what was bought plus
/// the opaque purchase token (Android / Play Billing) or receipt (iOS /
/// StoreKit) that a trusted backend replays against the store to confirm the
/// purchase is genuine. It carries no entitlement decision itself — it is the
/// *input* to server-side verification, not its result.
class StoreReceipt extends Equatable {
  const StoreReceipt({
    required this.plan,
    required this.productId,
    required this.token,
  });

  /// The plan the receipt is for. On a fresh purchase this is the exact base
  /// plan bought; on a restore it may be the product's first plan (the store
  /// only reports the product id) — the authoritative plan comes back from
  /// verification.
  final SubscriptionPlan plan;

  /// The store product id the purchase belongs to.
  final String productId;

  /// The opaque purchase token / receipt data the backend validates.
  final String token;

  @override
  List<Object?> get props => [plan, productId, token];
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

  /// Highest level the learner may access lessons/reviews for. A non-active plan
  /// is capped at [freeMaxLevel] (the configurable free tier, defaulting to
  /// [kFreeMaxLevel]); an active subscription is effectively unlimited.
  int maxAccessibleLevel([int freeMaxLevel = kFreeMaxLevel]) =>
      isActive ? kUnlimitedLevel : freeMaxLevel;

  @override
  List<Object?> get props => [plan, expiresAt];
}
