import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../data/store_subscription_data_source.dart';
import '../data/subscription_data_source.dart';
import '../domain/subscription.dart';

/// Store product ids, supplied at build time with
/// `--dart-define=SUB_MONTHLY_ID=...` (etc.). The defaults match the ids set up
/// in App Store Connect / the Play Console; override per flavour if they differ.
const String _kMonthlyProductId =
    String.fromEnvironment('SUB_MONTHLY_ID', defaultValue: 'jp_premium_monthly');
const String _kYearlyProductId =
    String.fromEnvironment('SUB_YEARLY_ID', defaultValue: 'jp_premium_yearly');
const String _kLifetimeProductId = String.fromEnvironment(
  'SUB_LIFETIME_ID',
  defaultValue: 'jp_premium_lifetime',
);

/// Source of the learner's subscription status and the purchase flow. Backed by
/// the platform store (App Store / Google Play) via `in_app_purchase`; override
/// in `ProviderScope` with [StubSubscriptionDataSource] for tests or to run
/// without a store connection.
final subscriptionDataSourceProvider = Provider<SubscriptionDataSource>((ref) {
  final source = StoreSubscriptionDataSource(
    InAppPurchase.instance,
    productIds: const {
      SubscriptionPlan.monthly: _kMonthlyProductId,
      SubscriptionPlan.yearly: _kYearlyProductId,
      SubscriptionPlan.lifetime: _kLifetimeProductId,
    },
  );
  ref.onDispose(source.dispose);
  return source;
});

/// The learner's current subscription status. Mutated through
/// [SubscriptionController]; read this for gating decisions.
class SubscriptionController extends AsyncNotifier<SubscriptionStatus> {
  @override
  Future<SubscriptionStatus> build() {
    // Restore on launch so a paying user who reopens the app is recognised as
    // subscribed without having to tap Restore manually. The store restore
    // falls back to the current status when there is nothing to restore.
    //
    // NOTE: entitlement is still derived client-side; the authoritative check
    // belongs server-side (verify the receipt/purchase token and persist
    // entitlement in Firebase) — see [StoreSubscriptionDataSource].
    return ref.watch(subscriptionDataSourceProvider).restore();
  }

  SubscriptionDataSource get _source =>
      ref.read(subscriptionDataSourceProvider);

  Future<SubscriptionStatus> purchase(SubscriptionPlan plan) =>
      _run(() => _source.purchase(plan));

  Future<SubscriptionStatus> restore() => _run(_source.restore);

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
