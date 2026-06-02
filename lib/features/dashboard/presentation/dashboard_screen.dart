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
                prominent: true,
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
                prominent: false,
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

/// Flat status card for the learner's current level. Kept intentionally quiet
/// so the actionable Lessons/Reviews cards read as the primary tap targets.
class _LevelHero extends StatelessWidget {
  const _LevelHero({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = levelColor(level);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        child: Row(
          children: [
            Container(
              height: 44,
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$level',
                style: TextStyle(
                  color: color,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CURRENT LEVEL',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Level $level',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
    required this.prominent,
    required this.onTap,
  });

  final String title;
  final int count;
  final String subtitle;
  final IconData icon;
  final Color color;

  /// Whether this card is the lead action. Prominent cards carry a stronger
  /// colour glow so the secondary card reads lower in the visual hierarchy.
  final bool prominent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;

    // Prominent cards are vivid gradient tiles that pop off the page; the
    // secondary card is a flat, quietly tinted surface so it clearly sits a
    // tier lower in the visual hierarchy.
    final onCard =
        prominent ? Colors.white : theme.colorScheme.onSurface;
    final iconChipColor = prominent
        ? Colors.white.withValues(alpha: 0.22)
        : color.withValues(alpha: 0.16);

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: prominent ? colorGradient(color) : null,
          color: prominent ? null : theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
          border: prominent
              ? null
              : Border.all(color: theme.colorScheme.outlineVariant),
          boxShadow: enabled && prominent
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.45),
                    blurRadius: 30,
                    offset: const Offset(0, 14),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            splashColor: (prominent ? Colors.white : color)
                .withValues(alpha: 0.12),
            highlightColor: (prominent ? Colors.white : color)
                .withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: iconChipColor,
                          borderRadius: BorderRadius.circular(12),
                          border: prominent
                              ? Border.all(
                                  color: Colors.white.withValues(alpha: 0.35))
                              : null,
                        ),
                        child: Icon(icon,
                            color: prominent ? Colors.white : color, size: 22),
                      ),
                      Icon(Icons.arrow_forward_rounded,
                          color: prominent
                              ? Colors.white.withValues(alpha: 0.85)
                              : theme.colorScheme.onSurfaceVariant,
                          size: 20),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '$count',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: prominent ? Colors.white : color,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(title,
                      style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700, color: onCard)),
                  Text(subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: prominent
                              ? Colors.white.withValues(alpha: 0.85)
                              : theme.colorScheme.onSurfaceVariant)),
                ],
              ),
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
