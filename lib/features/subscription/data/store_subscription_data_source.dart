import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../domain/subscription.dart';
import 'subscription_data_source.dart';

/// Identifies a plan within the store.
///
/// Google Play groups several auto-renewing plans (e.g. monthly and yearly)
/// under a single **subscription product** as distinct **base plans**, so the
/// plans share a [productId] and differ only by [basePlanId].
class PlanStoreId {
  const PlanStoreId({required this.productId, required this.basePlanId});

  /// The store product id (`queryProductDetails` is keyed on this).
  final String productId;

  /// The Google Play base plan id distinguishing this plan within [productId].
  final String basePlanId;
}

/// Thrown when a store purchase or restore cannot be completed (store
/// unavailable, product missing, or the billing client reports an error).
class SubscriptionException implements Exception {
  const SubscriptionException(this.message);
  final String message;

  @override
  String toString() => 'SubscriptionException: $message';
}

/// A [SubscriptionDataSource] backed by the platform store via
/// [`in_app_purchase`](https://pub.dev/packages/in_app_purchase) — Play Billing
/// on Android.
///
/// Prices are read from the store, not hardcoded: [offers] returns each plan's
/// localized, currency-formatted price as the store reports it.
///
/// Base plans: querying a subscription product returns one [ProductDetails] per
/// base plan/offer — all sharing the product id — so plans are matched on
/// [PlanStoreId.basePlanId] (read from [GooglePlayProductDetails]) and the
/// matching offer's `offerToken` is what gets purchased.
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
  StoreSubscriptionDataSource(this._iap, {required this.planIds}) {
    _purchaseSubscription = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: _failPending,
    );
  }

  final InAppPurchase _iap;

  /// Maps each paid plan to its store identity. The plans are base plans of one
  /// auto-renewable subscription product.
  final Map<SubscriptionPlan, PlanStoreId> planIds;

  late final StreamSubscription<List<PurchaseDetails>> _purchaseSubscription;

  SubscriptionStatus _status = const SubscriptionStatus.free();

  /// Bridges the async [InAppPurchase.purchaseStream] back to the in-flight
  /// [purchase]/[restore] call. Null when no request is awaiting an update.
  Completer<SubscriptionStatus>? _pending;

  /// The plan whose purchase is in flight, so the resulting status names the
  /// exact base plan the user bought (the stream only carries the product id,
  /// which monthly and yearly share). Null for restores.
  SubscriptionPlan? _pendingPlan;

  /// The distinct product ids to query (monthly/yearly collapse to one).
  Set<String> get _productIds =>
      planIds.values.map((id) => id.productId).toSet();

  @override
  Future<SubscriptionStatus> current() async => _status;

  @override
  Future<List<SubscriptionOffer>> offers() async {
    if (!await _iap.isAvailable()) {
      throw const SubscriptionException('The store is not available.');
    }

    final response = await _iap.queryProductDetails(_productIds);
    if (response.error != null) {
      throw SubscriptionException(response.error!.message);
    }

    final offers = <SubscriptionOffer>[];
    for (final entry in planIds.entries) {
      final details = _select(response.productDetails, entry.value);
      if (details != null) {
        offers.add(
          SubscriptionOffer(
            plan: entry.key,
            price: details.price,
            rawPrice: details.rawPrice,
            currencyCode: details.currencyCode,
          ),
        );
      }
    }
    return offers;
  }

  @override
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) async {
    if (!await _iap.isAvailable()) {
      throw const SubscriptionException('The store is not available.');
    }

    final storeId = planIds[plan];
    if (storeId == null) {
      throw SubscriptionException('No product configured for $plan.');
    }

    final response = await _iap.queryProductDetails({storeId.productId});
    if (response.error != null) {
      throw SubscriptionException(response.error!.message);
    }
    final details = _select(response.productDetails, storeId);
    if (details == null) {
      throw SubscriptionException(
        '${_describe(storeId)} is not available in the store.',
      );
    }

    final completer = _arm(plan);
    // Pass the selected ProductDetails so the billing client uses the right base
    // plan's offerToken; subscriptions are non-consumable from its perspective.
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
    return completer.future;
  }

  @override
  Future<SubscriptionStatus> restore() async {
    final completer = _arm(null);
    await _iap.restorePurchases();
    // The stream emits nothing when there is nothing to restore, so fall back to
    // the current status after a short grace period rather than hanging.
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        _pending = null;
        _pendingPlan = null;
        return _status;
      },
    );
  }

  /// Picks the [ProductDetails] matching [id] from a query response. The query
  /// returns one entry per base plan (all sharing the product id), so we match
  /// on [PlanStoreId.basePlanId].
  ProductDetails? _select(List<ProductDetails> all, PlanStoreId id) {
    for (final details in all) {
      if (details is GooglePlayProductDetails &&
          details.id == id.productId &&
          _basePlanId(details) == id.basePlanId) {
        return details;
      }
    }
    return null;
  }

  /// The base plan id behind a [GooglePlayProductDetails], or null if it is not
  /// a subscription offer.
  String? _basePlanId(GooglePlayProductDetails details) {
    final index = details.subscriptionIndex;
    final offerDetails = details.productDetails.subscriptionOfferDetails;
    if (index == null || offerDetails == null || index >= offerDetails.length) {
      return null;
    }
    return offerDetails[index].basePlanId;
  }

  Future<void> _onPurchaseUpdated(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          // Awaiting user/store action (e.g. ask-to-buy, SCA). Keep waiting.
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _status = _statusFor(_resolvePlan(purchase.productID));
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
  Completer<SubscriptionStatus> _arm(SubscriptionPlan? plan) {
    final completer = Completer<SubscriptionStatus>();
    _pending = completer;
    _pendingPlan = plan;
    return completer;
  }

  void _resolvePending(SubscriptionStatus status) {
    final pending = _pending;
    _pending = null;
    _pendingPlan = null;
    if (pending != null && !pending.isCompleted) pending.complete(status);
  }

  void _failPending(Object error, [StackTrace? stackTrace]) {
    final pending = _pending;
    _pending = null;
    _pendingPlan = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(
        error is IAPError ? SubscriptionException(error.message) : error,
        stackTrace,
      );
    }
  }

  /// The plan for a completed purchase. For an in-flight purchase we know the
  /// exact base plan ([_pendingPlan]); on restore the stream only carries the
  /// product id, so monthly/yearly can't be told apart here — we fall back to
  /// the first plan with that product id. Gating only needs [SubscriptionStatus.
  /// isActive]; the precise restored base plan comes from server-side
  /// validation.
  SubscriptionPlan _resolvePlan(String productId) =>
      _pendingPlan ?? _planForProduct(productId);

  SubscriptionPlan _planForProduct(String productId) {
    for (final entry in planIds.entries) {
      if (entry.value.productId == productId) return entry.key;
    }
    return SubscriptionPlan.none;
  }

  SubscriptionStatus _statusFor(SubscriptionPlan plan) {
    // expiresAt is intentionally null: the real expiry comes from server-side
    // receipt validation, not the client. Gating only needs [isActive] today.
    return SubscriptionStatus(plan: plan);
  }

  String _describe(PlanStoreId id) =>
      'Base plan "${id.basePlanId}" of product "${id.productId}"';

  /// Stops listening to the purchase stream. Call when the data source is no
  /// longer needed (wired via `ref.onDispose`).
  void dispose() => _purchaseSubscription.cancel();
}
