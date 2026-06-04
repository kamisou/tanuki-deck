import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/subscription.dart';

/// Verifies store purchases and reads back the authoritative subscription
/// entitlement for a user.
///
/// Entitlement must not be decided on the client alone — a tampered app could
/// simply report itself as subscribed. The intended end state hands the
/// [StoreReceipt] to a trusted backend (a Cloud Function) that replays the
/// purchase token / receipt against Google Play / the App Store and stamps the
/// store's real expiry. Until that exists, [FirestoreEntitlementVerifier]
/// persists the entitlement in Firestore (guarded by security rules) so it
/// survives reinstalls and follows the account — see its doc for the caveat.
abstract interface class EntitlementVerifier {
  /// Validates [receipt] for [userId] and returns the authoritative
  /// entitlement, including the [SubscriptionStatus.expiresAt]. Throws if the
  /// receipt is invalid, refunded, or expired.
  Future<SubscriptionStatus> verify({
    required String userId,
    required StoreReceipt receipt,
  });

  /// Re-reads the current entitlement for [userId] from the server of record
  /// (Firestore), independent of any fresh purchase — e.g. on app launch, after
  /// a renewal, or when checking whether a lapsed subscription is back.
  Future<SubscriptionStatus> entitlementOf(String userId);
}

/// [EntitlementVerifier] backed by Cloud Firestore. The learner's entitlement
/// lives at `users/{userId}/subscription/current`, so it persists across
/// reinstalls and devices and follows the signed-in account.
///
/// CAVEAT — this is not true server-side validation. A Flutter client cannot
/// replay a Play Billing purchase token against the Google Play Developer API:
/// that call needs a service-account credential which must never ship inside
/// the app. So [verify] trusts the [StoreReceipt] the store already handed the
/// client and derives the expiry from the purchased plan, rather than reading
/// the store's real renewal date. Firestore security rules are what guard these
/// writes. A Cloud Function that validates the token and stamps the
/// authoritative expiry can later replace the body of [verify] without touching
/// callers or [entitlementOf].
class FirestoreEntitlementVerifier implements EntitlementVerifier {
  FirestoreEntitlementVerifier(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _entitlementDoc(String userId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('subscription')
          .doc('current');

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
    await _entitlementDoc(userId).set(_toFirestore(status));
    return status;
  }

  @override
  Future<SubscriptionStatus> entitlementOf(String userId) async {
    final data = (await _entitlementDoc(userId).get()).data();
    if (data == null) return const SubscriptionStatus.free();
    return _fromFirestore(data);
  }

  Map<String, dynamic> _toFirestore(SubscriptionStatus status) => {
        'plan': status.plan.name,
        'expiresAt':
            status.expiresAt == null ? null : Timestamp.fromDate(status.expiresAt!),
      };

  SubscriptionStatus _fromFirestore(Map<String, dynamic> data) {
    final expiresAt = data['expiresAt'];
    return SubscriptionStatus(
      plan: SubscriptionPlan.values.firstWhere(
        (plan) => plan.name == data['plan'],
        orElse: () => SubscriptionPlan.none,
      ),
      expiresAt: expiresAt is Timestamp ? expiresAt.toDate() : null,
    );
  }
}
