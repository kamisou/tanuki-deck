import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../progress/application/progress_providers.dart';
import '../data/entitlement_verifier.dart';
import '../data/store_subscription_data_source.dart';
import '../data/subscription_data_source.dart';
import '../domain/subscription.dart';

/// Store ids of the live subscription product in the Play Console. Monthly and
/// yearly are two **base plans** of one auto-renewable subscription product, so
/// they share [_kSubscriptionProductId] and differ only by base plan id.
const String _kSubscriptionProductId = 'jp_premium';
const String _kMonthlyBasePlanId = 'monthly';
const String _kYearlyBasePlanId = 'yearly';

/// Base URL of the `play-verifier` Cloud Run service that performs server-side
/// Google Play purchase verification (see backend/play-verifier).
const String _kVerifierBaseUrl =
    'https://play-verifier-746595624595.southamerica-east1.run.app';

/// Source of the learner's subscription status and the purchase flow. Backed by
/// the platform store (App Store / Google Play) via `in_app_purchase`; override
/// in `ProviderScope` with a fake [SubscriptionDataSource] in tests.
final subscriptionDataSourceProvider = Provider<SubscriptionDataSource>((ref) {
  final source = StoreSubscriptionDataSource(
    InAppPurchase.instance,
    planIds: const {
      SubscriptionPlan.monthly: PlanStoreId(
        productId: _kSubscriptionProductId,
        basePlanId: _kMonthlyBasePlanId,
      ),
      SubscriptionPlan.yearly: PlanStoreId(
        productId: _kSubscriptionProductId,
        basePlanId: _kYearlyBasePlanId,
      ),
    },
  );
  ref.onDispose(source.dispose);
  return source;
});

/// Server-side verification of purchases and the authoritative entitlement,
/// performed by the `play-verifier` Cloud Run service and persisted in Firestore
/// (scoped per signed-in user). Override in `ProviderScope` for tests. See
/// [CloudRunEntitlementVerifier].
final entitlementVerifierProvider = Provider<EntitlementVerifier>(
  (ref) => CloudRunEntitlementVerifier(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
    baseUrl: _kVerifierBaseUrl,
  ),
);

/// The purchasable plans with their store-supplied localized prices, keyed by
/// plan for easy lookup in the paywall. Re-fetched when the data source changes
/// (e.g. invalidated on retry).
final subscriptionOffersProvider =
    FutureProvider<Map<SubscriptionPlan, SubscriptionOffer>>((ref) async {
  final offers = await ref.watch(subscriptionDataSourceProvider).offers();
  return {for (final offer in offers) offer.plan: offer};
});

/// The learner's current subscription status. Mutated through
/// [SubscriptionController]; read this for gating decisions.
class SubscriptionController extends AsyncNotifier<SubscriptionStatus> {
  @override
  Future<SubscriptionStatus> build() {
    // Entitlement is the verifier's call (the server of record), not the
    // client's. On launch we read the signed-in user's entitlement from it;
    // rebuilds when auth changes so the status follows the account.
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return Future.value(const SubscriptionStatus.free());
    return ref.watch(entitlementVerifierProvider).entitlementOf(userId);
  }

  SubscriptionDataSource get _source =>
      ref.read(subscriptionDataSourceProvider);

  EntitlementVerifier get _verifier => ref.read(entitlementVerifierProvider);

  /// Drives a store purchase, then verifies the resulting receipt server-side
  /// for the signed-in user — the verifier, not the store flow, decides the
  /// entitlement. A cancelled purchase leaves the current entitlement intact.
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) => _run(() async {
        final userId = _requireUserId();
        final receipt = await _source.purchase(plan);
        if (receipt == null) return _verifier.entitlementOf(userId);
        return _verifier.verify(userId: userId, receipt: receipt);
      });

  /// Restores prior purchases and re-verifies them; falls back to the user's
  /// recorded entitlement when there is nothing to restore.
  Future<SubscriptionStatus> restore() => _run(() async {
        final userId = _requireUserId();
        final receipt = await _source.restore();
        if (receipt == null) return _verifier.entitlementOf(userId);
        return _verifier.verify(userId: userId, receipt: receipt);
      });

  String _requireUserId() {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      throw const SubscriptionException(
        'You must be signed in to manage your subscription.',
      );
    }
    return userId;
  }

  /// Runs a store action, surfacing progress as loading and the new status on
  /// success. On failure the previous status is restored (so gating and the
  /// paywall stay intact) and the error is rethrown for the caller to display.
  Future<SubscriptionStatus> _run(
    Future<SubscriptionStatus> Function() action,
  ) async {
    final previous = state.valueOrNull ?? const SubscriptionStatus.free();
    state = const AsyncLoading<SubscriptionStatus>().copyWithPrevious(state);
    try {
      final status = await action();
      state = AsyncData(status);
      return status;
    } catch (error, stackTrace) {
      state = AsyncData(previous);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

final subscriptionControllerProvider =
    AsyncNotifierProvider<SubscriptionController, SubscriptionStatus>(
  SubscriptionController.new,
);
