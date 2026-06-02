import '../domain/subscription.dart';

/// Source of the learner's subscription status and the purchase flow.
///
/// STUB SEAM: [StubSubscriptionDataSource] keeps state in memory and "purchases"
/// instantly. The real implementation will combine a store SDK (RevenueCat /
/// StoreKit / Play Billing) with entitlement verified in Firebase.
abstract interface class SubscriptionDataSource {
  Future<SubscriptionStatus> current();

  /// Starts (and, in the stub, immediately completes) a purchase.
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan);

  Future<SubscriptionStatus> restore();
}

class StubSubscriptionDataSource implements SubscriptionDataSource {
  SubscriptionStatus _status = const SubscriptionStatus.free();

  @override
  Future<SubscriptionStatus> current() async => _status;

  @override
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) async {
    _status = SubscriptionStatus(
      plan: plan,
      expiresAt: switch (plan) {
        SubscriptionPlan.monthly => DateTime.now().add(const Duration(days: 30)),
        SubscriptionPlan.yearly => DateTime.now().add(const Duration(days: 365)),
        SubscriptionPlan.lifetime || SubscriptionPlan.none => null,
      },
    );
    return _status;
  }

  @override
  Future<SubscriptionStatus> restore() async => _status;
}
