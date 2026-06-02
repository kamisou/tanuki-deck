import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/srs/srs_stage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../presentation/components/error_retry_view.dart';
import '../../auth/application/auth_providers.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../reviews/application/review_providers.dart';
import '../../subjects/application/subject_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The dashboard and everything derived from it (lessons, reviews, level)
    // need both the catalogue and the learner's progress. Gate on both: show a
    // single loading/error state rather than letting derived providers silently
    // fall back to empty data on a failed load.
    final catalogue = ref.watch(allSubjectsProvider);
    final progress = ref.watch(progressControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tanuki Deck'),
        actions: [
          IconButton(
            tooltip: 'Subscription',
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: () => context.push('/paywall'),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _body(ref, catalogue, progress),
    );
  }

  Widget _body(
    WidgetRef ref,
    AsyncValue<Object?> catalogue,
    AsyncValue<Object?> progress,
  ) {
    if (catalogue.hasError || progress.hasError) {
      return ErrorRetryView(
        message: "Couldn't load your dashboard. Check your connection and "
            'try again.',
        onRetry: () {
          ref.invalidate(allSubjectsProvider);
          ref.invalidate(progressControllerProvider);
        },
      );
    }
    if (!catalogue.hasValue || !progress.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    return const _DashboardBody();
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
    final progress =
        ref.watch(progressControllerProvider).valueOrNull ?? const {};

    final burned =
        progress.values.where((s) => s.stage == SrsStage.burned).length;
    final passed = progress.values.where((s) => s.isPassed).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'Keep your reviews up to grow your\nkanji & vocabulary.',
          style: theme.textTheme.titleMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant, height: 1.3),
        ),
        const SizedBox(height: 20),
        _LevelHero(level: level),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                title: 'Lessons',
                count: lessons.length,
                subtitle: 'new items',
                icon: Icons.auto_stories_rounded,
                color: levelColor(level),
                onTap: lessons.isEmpty ? null : () => context.push('/lessons'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _ActionCard(
                title: 'Reviews',
                count: reviews.length,
                subtitle: 'due now',
                icon: Icons.bolt_rounded,
                color: AppTheme.brand,
                onTap: reviews.isEmpty ? null : () => context.push('/reviews'),
              ),
            ),
          ],
        ),
        if (blockedByPaywall) ...[
          const SizedBox(height: 16),
          _PaywallBanner(onTap: () => context.push('/paywall')),
        ],
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text('Progress',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
            child: Row(
              children: [
                _Stat(label: 'Learned', value: progress.length),
                _StatDivider(),
                _Stat(label: 'Guru+', value: passed),
                _StatDivider(),
                _Stat(label: 'Burned', value: burned),
              ],
            ),
          ),
        ),
        if (lessons.isEmpty && reviews.isEmpty) ...[
          const SizedBox(height: 28),
          Center(
            child: Text(
              'All caught up — check back when reviews are due. 🎉',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ],
    );
  }
}

/// Hero card for the learner's current level, painted in that level's colour.
class _LevelHero extends StatelessWidget {
  const _LevelHero({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    final color = levelColor(level);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: levelGradient(level),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CURRENT LEVEL',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Level $level',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 56,
            width: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
            ),
            child: Text(
              '$level',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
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
      opacity: enabled ? 1 : 0.5,
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 40,
                  width: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 18),
                Text(
                  '$count',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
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
              style: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      color: Theme.of(context).colorScheme.outlineVariant,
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
      color: AppTheme.brand.withValues(alpha: 0.12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.brand.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.lock_outline_rounded,
                    color: AppTheme.brand),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Unlock level 4 and beyond',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('Levels 1–3 are free. Subscribe to continue.',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
