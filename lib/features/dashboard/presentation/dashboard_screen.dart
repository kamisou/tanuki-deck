import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/srs/srs_stage.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../reviews/application/review_providers.dart';
import '../../subjects/application/subject_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(allSubjectsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('日本語', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Subscription',
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: () => context.push('/paywall'),
          ),
        ],
      ),
      body: catalogue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load catalogue: $e')),
        data: (_) => const _DashboardBody(),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lessons = ref.watch(availableLessonsProvider);
    final reviews = ref.watch(dueReviewsProvider);
    final level = ref.watch(unlockedLevelProvider);
    final blockedByPaywall = ref.watch(isBlockedByPaywallProvider);
    final progress = ref.watch(progressControllerProvider).valueOrNull ?? const {};

    final burned =
        progress.values.where((s) => s.stage == SrsStage.burned).length;
    final passed = progress.values.where((s) => s.isPassed).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Level $level',
            style: theme.textTheme.titleMedium
                ?.copyWith(color: theme.colorScheme.primary)),
        const SizedBox(height: 4),
        Text('Keep your reviews up to grow your kanji & vocabulary.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                title: 'Lessons',
                count: lessons.length,
                subtitle: 'new items',
                icon: Icons.school_outlined,
                color: theme.colorScheme.primary,
                onTap: lessons.isEmpty ? null : () => context.push('/lessons'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                title: 'Reviews',
                count: reviews.length,
                subtitle: 'due now',
                icon: Icons.refresh,
                color: theme.colorScheme.tertiary,
                onTap: reviews.isEmpty ? null : () => context.push('/reviews'),
              ),
            ),
          ],
        ),
        if (blockedByPaywall) ...[
          const SizedBox(height: 16),
          _PaywallBanner(onTap: () => context.push('/paywall')),
        ],
        const SizedBox(height: 24),
        Text('Progress', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _Stat(label: 'Learned', value: progress.length),
                _Stat(label: 'Guru+', value: passed),
                _Stat(label: 'Burned', value: burned),
              ],
            ),
          ),
        ),
        if (lessons.isEmpty && reviews.isEmpty) ...[
          const SizedBox(height: 24),
          Center(
            child: Text(
              'All caught up — check back when reviews are due. 🎉',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.count,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final int count;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Card(
        color: color.withValues(alpha: 0.12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color),
                const SizedBox(height: 12),
                Text('$count',
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700, color: color)),
                Text(title, style: theme.textTheme.titleSmall),
                Text(subtitle,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text('$value',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _PaywallBanner extends StatelessWidget {
  const _PaywallBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: ListTile(
        leading: const Icon(Icons.lock_outline),
        title: const Text('Unlock level 4 and beyond'),
        subtitle: const Text('Levels 1–3 are free. Subscribe to continue.'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
