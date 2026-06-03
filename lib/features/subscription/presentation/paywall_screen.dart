import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../presentation/components/error_retry_view.dart';
import '../application/subscription_providers.dart';
import '../domain/subscription.dart';

class PaywallScreen extends ConsumerWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status = ref.watch(subscriptionControllerProvider);
    final offers = ref.watch(subscriptionOffersProvider);
    final controller = ref.read(subscriptionControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Go Premium')),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryView(
          message: "Couldn't load subscription details. Check your connection "
              'and try again.',
          onRetry: () => ref.invalidate(subscriptionControllerProvider),
        ),
        data: (sub) {
          if (sub.isActive) {
            return _ActiveState(plan: sub.plan, onClose: () => context.pop());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Container(
                height: 64,
                width: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.brand.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: AppTheme.brand, size: 32),
              ),
              const SizedBox(height: 20),
              Text('Learn the whole language',
                  style: theme.textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(
                'Levels 1–3 are free. Subscribe to unlock every level, with '
                'LLM-graded meanings that accept your own words.',
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant, height: 1.45),
              ),
              const SizedBox(height: 28),
              // Prices come straight from the store (localized to the user's
              // region), so the plan cards wait on the offers query.
              offers.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => ErrorRetryView(
                  message: "Couldn't load plan prices. Check your connection "
                      'and try again.',
                  onRetry: () => ref.invalidate(subscriptionOffersProvider),
                ),
                data: (byPlan) => Column(
                  children: [
                    if (byPlan[SubscriptionPlan.monthly] case final monthly?)
                      _PlanCard(
                        title: 'Monthly',
                        price: '${monthly.price} / month',
                        onTap: () => _purchase(
                            context, controller, SubscriptionPlan.monthly),
                      ),
                    if (byPlan[SubscriptionPlan.yearly] case final yearly?)
                      _PlanCard(
                        title: 'Yearly',
                        price: '${yearly.price} / year',
                        highlight: 'Best value',
                        onTap: () => _purchase(
                            context, controller, SubscriptionPlan.yearly),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => controller.restore(),
                  child: const Text('Restore purchases'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _purchase(
    BuildContext context,
    SubscriptionController controller,
    SubscriptionPlan plan,
  ) async {
    final SubscriptionStatus status;
    try {
      status = await controller.purchase(plan);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase failed: $error')),
        );
      }
      return;
    }
    if (!context.mounted) return;

    // Cancelled / nothing purchased: leave the paywall open silently.
    if (!status.isActive) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Subscription active — all levels unlocked!')),
    );
    context.pop();
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.onTap,
    this.highlight,
  });

  final String title;
  final String price;
  final String? highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final featured = highlight != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: featured
            ? AppTheme.brand.withValues(alpha: 0.1)
            : theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: featured ? AppTheme.brand : theme.colorScheme.outline,
          width: featured ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(price,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (highlight != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.brand,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(highlight!,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  )
                else
                  Icon(Icons.chevron_right_rounded,
                      color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveState extends StatelessWidget {
  const _ActiveState({required this.plan, required this.onClose});
  final SubscriptionPlan plan;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.workspace_premium_rounded,
                size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('You\'re subscribed',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('Plan: ${plan.name} · all levels unlocked',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                  onPressed: onClose, child: const Text('Continue')),
            ),
          ],
        ),
      ),
    );
  }
}
