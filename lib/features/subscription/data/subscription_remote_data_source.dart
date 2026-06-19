import 'package:dio/dio.dart';

import '../domain/subscription.dart';

/// REST API client for the subscription entitlement endpoints.
///
/// The backend is the source of truth: it validates purchase tokens against the
/// Google Play Developer API and receives Pub/Sub Real-time Developer
/// Notifications (renewal, cancellation, refund) to maintain entitlement state.
///
/// `POST /subscription/verify`
/// Auth: `Authorization: Bearer <firebase_id_token>`
/// Body: `{ "purchaseToken": string, "productId": string, "plan": "monthly"|"yearly" }`
/// Call immediately after a successful Play purchase so the backend can validate
/// the token and write the initial entitlement. User identity comes from the
/// Firebase ID token — no separate user lookup needed.
///
/// `GET /subscription`
/// Auth: `Authorization: Bearer <firebase_id_token>`
/// Response: `{ "active": bool, "plan": "monthly"|"yearly"|null, "expiresAt": ISO8601|null }`
class SubscriptionRemoteDataSource {
  const SubscriptionRemoteDataSource(this._dio);

  final Dio _dio;

  /// Reports a new Play purchase to the backend for server-side validation.
  /// Must be called before [fetchStatus] on a fresh purchase, otherwise the
  /// backend has not yet written the entitlement and the status read returns free.
  Future<void> verify(StoreReceipt receipt) async {
    await _dio.post<void>(
      '/subscription/verify',
      data: {'purchaseToken': receipt.token},
    );
  }

  Future<SubscriptionStatus> fetchStatus() async {
    final response = await _dio.get<Map<String, dynamic>>('/subscription');
    final data = response.data!;
    return SubscriptionStatus(
      plan: SubscriptionPlan.values.firstWhere(
        (p) => p.name == (data['plan'] as String?),
        orElse: () => SubscriptionPlan.none,
      ),
      expiresAt: data['expiresAt'] != null
          ? DateTime.tryParse(data['expiresAt'] as String)
          : null,
    );
  }
}
