import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../domain/subscription.dart';
import 'subscription_data_source.dart';

/// Identifies a plan within the store.
///
/// Google Play groups several auto-renewing plans (e.g. monthly and yearly)
/// under a single subscription product as distinct base plans, so the plans
/// share a [productId] and differ only by [basePlanId].
class PlanStoreId {
  const PlanStoreId({required this.productId, required this.basePlanId});

  final String productId;
  final String basePlanId;
}

/// Thrown when a store purchase or restore cannot be completed.
class SubscriptionException implements Exception {
  const SubscriptionException(this.message);
  final String message;

  @override
  String toString() => 'SubscriptionException: $message';
}

/// [SubscriptionDataSource] backed by Google Play Billing via `in_app_purchase`.
///
/// Store purchases are inherently asynchronous: [InAppPurchase.buyNonConsumable]
/// only starts the flow, and the outcome arrives later on the shared
/// [InAppPurchase.purchaseStream]. This class listens to that stream for its
/// lifetime and bridges each update back to the [Future] returned by
/// [purchase]/[restore] via a [Completer].
class StoreSubscriptionDataSource implements SubscriptionDataSource {
  StoreSubscriptionDataSource(this._iap, {required this.planIds}) {
    _purchaseSubscription = _iap.purchaseStream.listen(
      _onPurchaseUpdated,
      onError: _failPending,
    );
  }

  final InAppPurchase _iap;

  /// Maps each paid plan to its store identity.
  final Map<SubscriptionPlan, PlanStoreId> planIds;

  late final StreamSubscription<List<PurchaseDetails>> _purchaseSubscription;

  Completer<StoreReceipt?>? _pending;

  Set<String> get _productIds =>
      planIds.values.map((id) => id.productId).toSet();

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
        offers.add(SubscriptionOffer(
          plan: entry.key,
          price: details.price,
          rawPrice: details.rawPrice,
          currencyCode: details.currencyCode,
        ));
      }
    }
    return offers;
  }

  @override
  Future<StoreReceipt?> purchase(SubscriptionPlan plan) async {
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

    final completer = _arm();
    await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
    return completer.future;
  }

  @override
  Future<StoreReceipt?> restore() async {
    final completer = _arm();
    await _iap.restorePurchases();
    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        _pending = null;
        return null;
      },
    );
  }

  /// Picks the [ProductDetails] matching [id] from a query response by
  /// matching on [PlanStoreId.basePlanId] (each base plan is a separate entry).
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
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final receipt = StoreReceipt(
            token: purchase.verificationData.serverVerificationData,
          );
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
          _resolvePending(receipt);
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
          _resolvePending(null);
      }
    }
  }

  Completer<StoreReceipt?> _arm() {
    final completer = Completer<StoreReceipt?>();
    _pending = completer;
    return completer;
  }

  void _resolvePending(StoreReceipt? receipt) {
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) pending.complete(receipt);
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

  String _describe(PlanStoreId id) =>
      'Base plan "${id.basePlanId}" of product "${id.productId}"';

  void dispose() => _purchaseSubscription.cancel();
}
