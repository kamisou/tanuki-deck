import 'package:equatable/equatable.dart';

import '../../../core/config/app_config.dart';

/// Built-in default for the free level cap — levels 1 through this number are
/// free; beyond requires a subscription. The live value is tunable via Remote
/// Config and read through `appConfigProvider` ([AppConfig.freeLevelCap]).
const int kFreeMaxLevel = AppConfig.defaultFreeLevelCap;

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

/// The store's proof of a completed purchase or restore.
///
/// The [token] is sent to the backend via `POST /subscription/verify` so it can
/// validate the purchase against the Google Play Developer API and write the
/// entitlement. The backend also receives the same token in Pub/Sub Real-time
/// Developer Notifications (renewal, cancellation, refund) — the app never
/// needs to derive plan or product details itself.
class StoreReceipt extends Equatable {
  const StoreReceipt({required this.token});

  /// The opaque Play Billing purchase token.
  final String token;

  @override
  List<Object?> get props => [token];
}

class SubscriptionStatus extends Equatable {
  const SubscriptionStatus({
    required this.plan,
    this.expiresAt,
  });

  const SubscriptionStatus.free()
      : plan = SubscriptionPlan.none,
        expiresAt = null;

  final SubscriptionPlan plan;

  /// Null for the free plan, or for a subscription whose server-set expiry is
  /// not yet known on the client.
  final DateTime? expiresAt;

  bool isActiveAt(DateTime now) =>
      plan != SubscriptionPlan.none &&
      (expiresAt == null || expiresAt!.isAfter(now));

  bool get isActive => isActiveAt(DateTime.now());

  /// Highest level accessible. Non-subscribers are capped at [freeMaxLevel];
  /// an active subscription is effectively unlimited.
  int maxAccessibleLevel([int freeMaxLevel = kFreeMaxLevel]) =>
      isActive ? kUnlimitedLevel : freeMaxLevel;

  @override
  List<Object?> get props => [plan, expiresAt];
}
