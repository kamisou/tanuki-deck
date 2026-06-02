import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../domain/subscription.dart';
import 'subscription_data_source.dart';

/// Thrown when a store purchase or restore cannot be completed (store
/// unavailable, product missing, or the billing client reports an error).
class SubscriptionException implements Exception {
  const SubscriptionException(this.message);
  final String message;

  @override
  String toString() => 'SubscriptionException: $message';
}

/// A [SubscriptionDataSource] backed by the platform store via
/// [`in_app_purchase`](https://pub.dev/packages/in_app_purchase) — StoreKit on
/// iOS, Play Billing on Android.
///
/// Store purchases are inherently asynchronous: [InAppPurchase.buyNonConsumable]
/// only *starts* the flow, and the outcome (purchased, restored, cancelled,
/// error — possibly after a pending step like ask-to-buy) arrives later on the
/// shared [InAppPurchase.purchaseStream]. This class listens to that stream for
/// its lifetime and bridges each update back to the [Future] returned by
/// [purchase]/[restore] via a [Completer], so callers keep the simple
/// request/response shape of [SubscriptionDataSource].
///
/// Entitlement is currently derived from the purchase locally. Receipt
/// validation and the authoritative expiry belong server-side (verify the
/// purchase token / receipt against the store, persist entitlement in Firebase);
/// until then [SubscriptionStatus.expiresAt] is left null for subscriptions.
class StoreSubscriptionDataSource implements SubscriptionDataSource {
  StoreSubscriptionDataSource(this._iap, {required this.productIds}) {
    _purchaseSubscription = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: _failPending,
    );
  }

  final InAppPurchase _iap;

  /// Maps each paid plan to the product id configured in App Store Connect /
  /// the Play Console. Monthly/yearly are auto-renewable subscriptions; lifetime
  /// is a non-consumable.
  final Map<SubscriptionPlan, String> productIds;

  late final StreamSubscription<List<PurchaseDetails>> _purchaseSubscription;

  SubscriptionStatus _status = const SubscriptionStatus.free();

  /// Bridges the async [InAppPurchase.purchaseStream] back to the in-flight
  /// [purchase]/[restore] call. Null when no request is awaiting an update.
  Completer<SubscriptionStatus>? _pending;

  @override
  Future<SubscriptionStatus> current() async => _status;

  @override
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) async {
    if (!await _iap.isAvailable()) {
      throw const SubscriptionException('The store is not available.');
    }

    final productId = productIds[plan];
    if (productId == null) {
      throw SubscriptionException('No product configured for $plan.');
    }

    final response = await _iap.queryProductDetails({productId});
    if (response.error != null) {
      throw SubscriptionException(response.error!.message);
    }
    if (response.productDetails.isEmpty) {
      throw SubscriptionException(
        'Product "$productId" is not available in the store.',
      );
    }

    final completer = _arm();
    final param = PurchaseParam(productDetails: response.productDetails.first);
    // All plans (subscriptions and the lifetime unlock) are non-consumable from
    // the billing client's perspective — the entitlement is never used up.
    await _iap.buyNonConsumable(purchaseParam: param);
    return completer.future;
  }

  @override
  Future<SubscriptionStatus> restore() async {
    final completer = _arm();
    await _iap.restorePurchases();
    // The stream emits nothing when there is nothing to restore, so fall back to
    // the current status after a short grace period rather than hanging.
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        _pending = null;
        return _status;
      },
    );
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          // Awaiting user/store action (e.g. ask-to-buy, SCA). Keep waiting.
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _status = _statusFor(_planFor(purchase.productID));
          // The store keeps redelivering a purchase until it is acknowledged.
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          _resolvePending(_status);
        case PurchaseStatus.error:
          _failPending(
            purchase.error ??
                IAPError(
                  source: 'store',
                  code: 'purchase_error',
                  message: 'The purchase could not be completed.',
                ),
          );
        case PurchaseStatus.canceled:
          // User backed out; leave entitlement unchanged.
          _resolvePending(_status);
      }
    }
  }

  /// Begins awaiting the next stream update, discarding any stale waiter.
  Completer<SubscriptionStatus> _arm() {
    final completer = Completer<SubscriptionStatus>();
    _pending = completer;
    return completer;
  }

  void _resolvePending(SubscriptionStatus status) {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) pending.complete(status);
  }

  void _failPending(Object error, [StackTrace? stackTrace]) {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(
        error is IAPError ? SubscriptionException(error.message) : error,
        stackTrace,
      );
    }
  }

  SubscriptionPlan _planFor(String productId) {
    for (final entry in productIds.entries) {
      if (entry.value == productId) return entry.key;
    }
    return SubscriptionPlan.none;
  }

  SubscriptionStatus _statusFor(SubscriptionPlan plan) {
    // expiresAt is intentionally null: the real expiry comes from server-side
    // receipt validation, not the client. Gating only needs [isActive] today.
    return SubscriptionStatus(plan: plan);
  }

  /// Stops listening to the purchase stream. Call when the data source is no
  /// longer needed (wired via `ref.onDispose`).
  void dispose() => _purchaseSubscription.cancel();
}
