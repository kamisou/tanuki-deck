import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/subscription_providers.dart';
import '../domain/subscription.dart';

class PaywallScreen extends ConsumerWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status = ref.watch(subscriptionControllerProvider);
    final controller = ref.read(subscriptionControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Go Premium')),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (sub) {
          if (sub.isActive) {
            return _ActiveState(plan: sub.plan, onClose: () => context.pop());
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Learn the whole language',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Levels 1–3 are free. Subscribe to unlock every level, with '
                'LLM-graded meanings that accept your own words.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              _PlanCard(
                title: 'Monthly',
                price: '\$8.99 / month',
                onTap: () => _purchase(
                    context, controller, SubscriptionPlan.monthly),
              ),
              _PlanCard(
                title: 'Yearly',
                price: '\$59.99 / year',
                highlight: 'Best value',
                onTap: () => _purchase(
                    context, controller, SubscriptionPlan.yearly),
              ),
              _PlanCard(
                title: 'Lifetime',
                price: '\$149.99 once',
                onTap: () => _purchase(
                    context, controller, SubscriptionPlan.lifetime),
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
    await controller.purchase(plan);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subscription active — all levels unlocked!')),
      );
      context.pop();
    }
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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        subtitle: Text(price),
        trailing: highlight != null
            ? Chip(
                label: Text(highlight!),
                backgroundColor: theme.colorScheme.primaryContainer,
              )
            : const Icon(Icons.chevron_right),
        onTap: onTap,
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
            Icon(Icons.workspace_premium,
                size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('You\'re subscribed', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Plan: ${plan.name} · all levels unlocked',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 24),
            FilledButton(onPressed: onClose, child: const Text('Continue')),
          ],
        ),
      ),
    );
  }
}
