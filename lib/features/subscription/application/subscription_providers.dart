import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/subscription_data_source.dart';
import '../domain/subscription.dart';

final subscriptionDataSourceProvider = Provider<SubscriptionDataSource>((ref) {
  return StubSubscriptionDataSource();
});

/// The learner's current subscription status. Mutated through
/// [SubscriptionController]; read this for gating decisions.
class SubscriptionController extends AsyncNotifier<SubscriptionStatus> {
  @override
  Future<SubscriptionStatus> build() {
    return ref.watch(subscriptionDataSourceProvider).current();
  }

  SubscriptionDataSource get _source =>
      ref.read(subscriptionDataSourceProvider);

  Future<void> purchase(SubscriptionPlan plan) async {
    state = const AsyncLoading();
    state = AsyncData(await _source.purchase(plan));
  }

  Future<void> restore() async {
    state = AsyncData(await _source.restore());
  }
}

final subscriptionControllerProvider =
    AsyncNotifierProvider<SubscriptionController, SubscriptionStatus>(
  SubscriptionController.new,
);
