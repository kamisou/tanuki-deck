import '../domain/subscription.dart';

/// Source of the purchasable plans and the purchase/restore flow.
///
/// Its job is to drive the store and hand back a [StoreReceipt] — the proof of
/// purchase. It does not decide entitlement: that is confirmed by the backend
/// (which receives Google Play webhooks) via the subscription REST API.
abstract interface class SubscriptionDataSource {
  /// The purchasable plans with their store-supplied localized prices.
  Future<List<SubscriptionOffer>> offers();

  /// Drives the store purchase flow and returns the [StoreReceipt], or null if
  /// the user cancelled or nothing was purchased.
  Future<StoreReceipt?> purchase(SubscriptionPlan plan);

  /// Restores prior purchases, returning the [StoreReceipt], or null if there
  /// was nothing to restore.
  Future<StoreReceipt?> restore();
}
