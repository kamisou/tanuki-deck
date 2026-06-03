import '../domain/subscription.dart';

/// Source of the learner's subscription status and the purchase flow.
///
/// STUB SEAM: [StubSubscriptionDataSource] keeps state in memory and "purchases"
/// instantly. The real implementation will combine a store SDK (RevenueCat /
/// StoreKit / Play Billing) with entitlement verified in Firebase.
abstract interface class SubscriptionDataSource {
  Future<SubscriptionStatus> current();

  /// The purchasable plans with their store-supplied localized prices. Used to
  /// render the paywall; never hardcode prices in the UI.
  Future<List<SubscriptionOffer>> offers();

  /// Starts (and, in the stub, immediately completes) a purchase.
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan);

  Future<SubscriptionStatus> restore();
}

class StubSubscriptionDataSource implements SubscriptionDataSource {
  SubscriptionStatus _status = const SubscriptionStatus.free();

  @override
  Future<SubscriptionStatus> current() async => _status;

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

  @override
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) async {
    _status = SubscriptionStatus(
      plan: plan,
      expiresAt: switch (plan) {
        SubscriptionPlan.monthly => DateTime.now().add(const Duration(days: 30)),
        SubscriptionPlan.yearly => DateTime.now().add(const Duration(days: 365)),
        SubscriptionPlan.none => null,
      },
    );
    return _status;
  }

  @override
  Future<SubscriptionStatus> restore() async => _status;
}
