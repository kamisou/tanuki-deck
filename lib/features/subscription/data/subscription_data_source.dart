import '../domain/subscription.dart';

/// Source of the purchasable plans and the purchase/restore flow.
///
/// Its job is to drive the store and hand back a [StoreReceipt] — the *proof* of
/// purchase. It does not decide entitlement: that is verified server-side from
/// the receipt by an [EntitlementVerifier].
///
/// STUB SEAM: [StubSubscriptionDataSource] keeps no store connection and
/// "purchases" instantly, returning a fake receipt. The real implementation
/// ([StoreSubscriptionDataSource]) talks to a store SDK (Play Billing / StoreKit
/// via `in_app_purchase`).
abstract interface class SubscriptionDataSource {
  /// The purchasable plans with their store-supplied localized prices. Used to
  /// render the paywall; never hardcode prices in the UI.
  Future<List<SubscriptionOffer>> offers();

  /// Drives the store purchase flow and returns the [StoreReceipt] to verify
  /// server-side, or null if the user cancelled or nothing was purchased.
  Future<StoreReceipt?> purchase(SubscriptionPlan plan);

  /// Restores prior purchases, returning the [StoreReceipt] to re-verify, or
  /// null if there was nothing to restore.
  Future<StoreReceipt?> restore();
}

class StubSubscriptionDataSource implements SubscriptionDataSource {
  /// Placeholder prices so the paywall renders during development before the
  /// products exist in the Play Console. The real prices come from the store
  /// via [StoreSubscriptionDataSource.offers].
  @override
  Future<List<SubscriptionOffer>> offers() async => const [
        SubscriptionOffer(
          plan: SubscriptionPlan.monthly,
          price: r'$8.99',
          rawPrice: 8.99,
          currencyCode: 'USD',
        ),
        SubscriptionOffer(
          plan: SubscriptionPlan.yearly,
          price: r'$59.99',
          rawPrice: 59.99,
          currencyCode: 'USD',
        ),
      ];

  /// Returns a fake receipt instantly so the verify flow runs end-to-end; the
  /// [StubEntitlementVerifier] grants entitlement from it.
  @override
  Future<StoreReceipt?> purchase(SubscriptionPlan plan) async {
    if (plan == SubscriptionPlan.none) return null;
    return StoreReceipt(
      plan: plan,
      productId: 'stub_premium',
      token: 'stub-token-${plan.name}',
    );
  }

  /// Nothing to restore without a real store connection; entitlement is read
  /// back from the verifier instead.
  @override
  Future<StoreReceipt?> restore() async => null;
}
