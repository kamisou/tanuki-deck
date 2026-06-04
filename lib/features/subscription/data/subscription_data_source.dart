import '../domain/subscription.dart';

/// Source of the purchasable plans and the purchase/restore flow.
///
/// Its job is to drive the store and hand back a [StoreReceipt] — the *proof* of
/// purchase. It does not decide entitlement: that is verified from the receipt
/// by an [EntitlementVerifier].
///
/// The production implementation ([StoreSubscriptionDataSource]) talks to a
/// store SDK (Play Billing / StoreKit via `in_app_purchase`); tests override the
/// provider with a fake.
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
