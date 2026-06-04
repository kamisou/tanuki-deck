import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../progress/application/progress_providers.dart';
import '../data/entitlement_verifier.dart';
import '../data/store_subscription_data_source.dart';
import '../data/subscription_data_source.dart';
import '../domain/subscription.dart';

/// Store ids, supplied at build time with `--dart-define=SUB_PRODUCT_ID=...`
/// (etc.). Monthly and yearly are two **base plans** of one auto-renewable
/// subscription product, so they share [_kSubscriptionProductId] and differ only
/// by base plan id. Defaults are placeholders — set the real ids once the
/// products exist in the Play Console. Override per flavour if they differ.
const String _kSubscriptionProductId =
    String.fromEnvironment('SUB_PRODUCT_ID', defaultValue: 'jp_premium');
const String _kMonthlyBasePlanId =
    String.fromEnvironment('SUB_MONTHLY_BASE_PLAN', defaultValue: 'monthly');
const String _kYearlyBasePlanId =
    String.fromEnvironment('SUB_YEARLY_BASE_PLAN', defaultValue: 'yearly');

/// When true (`--dart-define=SUB_USE_STUB=true`), the in-memory
/// [StubSubscriptionDataSource] is used instead of the real store — handy in
/// development before the products are configured, so the paywall and its
/// (placeholder) prices render without a store connection. Production builds
/// leave this false and talk to Google Play.
const bool _kUseStub = bool.fromEnvironment('SUB_USE_STUB');

/// Source of the learner's subscription status and the purchase flow. Backed by
/// the platform store (App Store / Google Play) via `in_app_purchase`; override
/// in `ProviderScope` with [StubSubscriptionDataSource] for tests or to run
/// without a store connection.
final subscriptionDataSourceProvider = Provider<SubscriptionDataSource>((ref) {
  if (_kUseStub) return StubSubscriptionDataSource();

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

/// Server-side verification of purchases and the authoritative entitlement.
///
/// Currently the in-memory [StubEntitlementVerifier]; swap for the backend-backed
/// implementation (a Cloud Function that validates the receipt against the store
/// and persists entitlement in Firebase) once it exists. Override in
/// `ProviderScope` for tests.
final entitlementVerifierProvider = Provider<EntitlementVerifier>(
  (ref) => StubEntitlementVerifier(),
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
