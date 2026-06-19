import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/remote_config.dart';
import '../../progress/application/progress_providers.dart';
import '../data/store_subscription_data_source.dart';
import '../data/subscription_data_source.dart';
import '../data/subscription_remote_data_source.dart';
import '../domain/subscription.dart';

const String _kProductId = 'jp_premium';
const String _kMonthlyBasePlanId = 'monthly';
const String _kYearlyBasePlanId = 'yearly';

/// Google Play Billing store data source.
final subscriptionDataSourceProvider = Provider<SubscriptionDataSource>((ref) {
  final source = StoreSubscriptionDataSource(
    InAppPurchase.instance,
    planIds: const {
      SubscriptionPlan.monthly: PlanStoreId(
        productId: _kProductId,
        basePlanId: _kMonthlyBasePlanId,
      ),
      SubscriptionPlan.yearly: PlanStoreId(
        productId: _kProductId,
        basePlanId: _kYearlyBasePlanId,
      ),
    },
  );
  ref.onDispose(source.dispose);
  return source;
});

/// REST API entitlement data source.
final subscriptionRemoteDataSourceProvider =
    Provider<SubscriptionRemoteDataSource>((ref) {
  return SubscriptionRemoteDataSource(ref.watch(apiClientProvider));
});

/// Purchasable plans with store-supplied localized prices, keyed by plan.
final subscriptionOffersProvider =
    FutureProvider<Map<SubscriptionPlan, SubscriptionOffer>>((ref) async {
  final offers = await ref.watch(subscriptionDataSourceProvider).offers();
  return {for (final offer in offers) offer.plan: offer};
});

/// The learner's current subscription status. Updated on launch and after any
/// purchase or restore. The REST API backend is the source of truth — it
/// receives Google Play webhooks and maintains the authoritative entitlement.
class SubscriptionController extends AsyncNotifier<SubscriptionStatus> {
  @override
  Future<SubscriptionStatus> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const SubscriptionStatus.free();
    try {
      return await _fetchEntitlement();
    } catch (_) {
      // Fail closed: treat as free tier when the API is unreachable
      return const SubscriptionStatus.free();
    }
  }

  SubscriptionDataSource get _store => ref.read(subscriptionDataSourceProvider);
  SubscriptionRemoteDataSource get _api =>
      ref.read(subscriptionRemoteDataSourceProvider);

  /// Drives a Google Play purchase. After Play confirms the purchase the receipt
  /// is posted to the backend for server-side validation; only then is the
  /// entitlement re-read.
  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) =>
      _run(() async {
        final receipt = await _store.purchase(plan);
        if (receipt == null) return _fetchEntitlement(); // cancelled
        await _api.verify(receipt);
        return _fetchEntitlement();
      });

  /// Restores prior purchases and re-checks with the backend.
  Future<SubscriptionStatus> restore() => _run(() async {
        final receipt = await _store.restore();
        if (receipt == null) return _fetchEntitlement();
        await _api.verify(receipt);
        return _fetchEntitlement();
      });

  Future<SubscriptionStatus> _fetchEntitlement() => _api.fetchStatus();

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

/// The highest level a user may access.
///
/// null = no cap (active subscriber).
/// int  = free-tier cap from Remote Config (non-subscriber or while loading).
final effectiveLevelCapProvider = Provider<int?>((ref) {
  final freeCap = ref.watch(appConfigProvider).freeLevelCap;
  return ref.watch(subscriptionControllerProvider).when(
    data: (status) => status.isActive ? null : freeCap,
    loading: () => freeCap,
    error: (_, _) => freeCap,
  );
});
