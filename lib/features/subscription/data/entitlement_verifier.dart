import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../domain/subscription.dart';
import 'store_subscription_data_source.dart' show SubscriptionException;

/// Verifies store purchases and reads back the authoritative subscription
/// entitlement for a user.
///
/// Entitlement must not be decided on the client alone — a tampered app could
/// simply report itself as subscribed. [verify] therefore hands the purchase
/// token to a trusted backend (the `play-verifier` Cloud Run service) that
/// replays it against the Google Play Developer API and stamps the store's real
/// plan and expiry into Firestore. The client only ever *reads* the resulting
/// entitlement — see [CloudRunEntitlementVerifier].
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

/// [EntitlementVerifier] backed by the `play-verifier` Cloud Run service.
///
/// This is true server-side validation. [verify] POSTs the Play purchase token
/// to the service, authenticated with the signed-in user's Firebase ID token;
/// the service replays the token against the Google Play Developer API, derives
/// the real plan and expiry, and writes the entitlement to
/// `users/{userId}/subscription/current`. Google Play also pushes renewal /
/// cancellation / refund events to the same service (via Pub/Sub Real-time
/// Developer Notifications), so the stored entitlement stays current even when
/// the app is closed.
///
/// The client never decides or writes entitlement: [entitlementOf] simply reads
/// that backend-written document (Firestore security rules make the subscription
/// doc read-only to the client), so it survives reinstalls and follows the
/// signed-in account.
class CloudRunEntitlementVerifier implements EntitlementVerifier {
  CloudRunEntitlementVerifier(
    this._firestore,
    this._auth, {
    required this.baseUrl,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Base URL of the Cloud Run verifier service, e.g.
  /// `https://play-verifier-746595624595.us-central1.run.app`.
  final String baseUrl;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final http.Client _client;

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
    final user = _auth.currentUser;
    if (user == null) {
      throw const SubscriptionException(
        'You must be signed in to verify a purchase.',
      );
    }
    final idToken = await user.getIdToken();
    if (idToken == null) {
      throw const SubscriptionException(
        'Could not authenticate with the verification service.',
      );
    }

    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('$baseUrl/verify'),
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'purchaseToken': receipt.token,
          'productId': receipt.productId,
          'plan': receipt.plan.name,
        }),
      );
    } catch (e) {
      throw SubscriptionException('Could not reach the verification service: $e');
    }

    if (response.statusCode != 200) {
      throw SubscriptionException(
        'Verification failed (${response.statusCode}).',
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return _fromVerifyResponse(body);
  }

  @override
  Future<SubscriptionStatus> entitlementOf(String userId) async {
    final data = (await _entitlementDoc(userId).get()).data();
    if (data == null) return const SubscriptionStatus.free();
    return _fromFirestore(data);
  }

  SubscriptionStatus _fromVerifyResponse(Map<String, dynamic> data) {
    final expiresAt = data['expiresAt'];
    return SubscriptionStatus(
      plan: _planFromName(data['plan'] as String?),
      expiresAt: expiresAt is String ? DateTime.tryParse(expiresAt) : null,
    );
  }

  SubscriptionStatus _fromFirestore(Map<String, dynamic> data) {
    final expiresAt = data['expiresAt'];
    return SubscriptionStatus(
      plan: _planFromName(data['plan'] as String?),
      expiresAt: expiresAt is Timestamp ? expiresAt.toDate() : null,
    );
  }

  SubscriptionPlan _planFromName(String? name) =>
      SubscriptionPlan.values.firstWhere(
        (plan) => plan.name == name,
        orElse: () => SubscriptionPlan.none,
      );
}
