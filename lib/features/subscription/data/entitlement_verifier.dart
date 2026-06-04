import '../domain/subscription.dart';

/// Verifies store purchases and reads back the authoritative subscription
/// entitlement for a user.
///
/// STUB SEAM: entitlement must not be decided on the client — a tampered app
/// could simply report itself as subscribed. The real implementation will hand
/// the [StoreReceipt] to a trusted backend (a Cloud Function) that replays the
/// purchase token / receipt against Google Play / the App Store, persists the
/// result under the user in Firebase, and returns the server-set expiry.
/// [StubEntitlementVerifier] trusts the client and grants entitlement in memory
/// so the flow runs end-to-end in development before that backend exists.
abstract interface class EntitlementVerifier {
  /// Validates [receipt] for [userId] against the store (server-side) and
  /// returns the authoritative entitlement, including the server-set
  /// [SubscriptionStatus.expiresAt]. Throws if the receipt is invalid,
  /// refunded, or expired.
  Future<SubscriptionStatus> verify({
    required String userId,
    required StoreReceipt receipt,
  });

  /// Re-reads the current entitlement for [userId] from the server of record
  /// (Firebase), independent of any fresh purchase — e.g. on app launch, after
  /// a renewal, or when checking whether a lapsed subscription is back.
  Future<SubscriptionStatus> entitlementOf(String userId);
}

/// In-memory [EntitlementVerifier] that trusts the client: it derives expiry
/// from the plan and remembers the last verified status per user, standing in
/// for the server of record. For development and tests only — see
/// [EntitlementVerifier] for why real verification must be server-side.
class StubEntitlementVerifier implements EntitlementVerifier {
  final Map<String, SubscriptionStatus> _entitlements = {};

  @override
  Future<SubscriptionStatus> verify({
    required String userId,
    required StoreReceipt receipt,
  }) async {
    final status = SubscriptionStatus(
      plan: receipt.plan,
      expiresAt: switch (receipt.plan) {
        SubscriptionPlan.monthly =>
          DateTime.now().add(const Duration(days: 30)),
        SubscriptionPlan.yearly =>
          DateTime.now().add(const Duration(days: 365)),
        SubscriptionPlan.none => null,
      },
    );
    _entitlements[userId] = status;
    return status;
  }

  @override
  Future<SubscriptionStatus> entitlementOf(String userId) async =>
      _entitlements[userId] ?? const SubscriptionStatus.free();
}
