import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/srs/srs_providers.dart';
import '../../../core/srs/srs_stage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../presentation/components/error_retry_view.dart';
import '../../activity/application/activity_controller.dart';
import '../../activity/application/activity_providers.dart';
import '../../activity/domain/activity_stats.dart';
import '../../auth/application/account_deletion_service.dart';
import '../../auth/application/auth_providers.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../levels/application/level_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../reviews/application/review_providers.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/subscription.dart';

/// The "Home" tab: a snapshot of the learner's day — streak, due reviews,
/// available lessons, level progress, collection make-up and the week's pace.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Gate the dashboard on the two loads everything is derived from. Activity
    // is intentionally *not* gated: streak/chart degrade to zero rather than
    // blocking the whole screen if that read is slow or fails.
    final catalogue = ref.watch(allSubjectsProvider);
    final progress = ref.watch(progressControllerProvider);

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
    return const _HomeBody();
  }
}

const _weekdayNames = [
  'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY',
];
const _monthNames = [
  'JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE',
  'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER',
];

class _HomeBody extends ConsumerWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lessons = ref.watch(availableLessonsProvider);
    final reviews = ref.watch(dueReviewsProvider);
    final streak = ref.watch(currentStreakProvider);
    final levelProgress = ref.watch(currentLevelProgressProvider);
    final blockedByPaywall = ref.watch(isBlockedByPaywallProvider);
    final now = ref.watch(clockProvider)();
    final dateLabel =
        '${_weekdayNames[now.weekday - 1]} · ${_monthNames[now.month - 1]} '
        '${now.day}';

    return RefreshIndicator(
      color: AppTheme.brand,
      onRefresh: () => _refreshDashboard(ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        children: [
          _Header(streak: streak),
        const SizedBox(height: 24),
        Text(dateLabel,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            )),
        const SizedBox(height: 6),
        Text(
          streak > 0 ? 'Keep the streak alive' : 'Build your streak today',
          style: theme.textTheme.displaySmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 20),
        _ReviewsHero(dueCount: reviews.length),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _LessonsCard(
                  count: lessons.length,
                  onTap:
                      lessons.isEmpty ? null : () => context.push('/lessons'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: _LevelRingCard(progress: levelProgress)),
            ],
          ),
        ),
        if (blockedByPaywall) ...[
          const SizedBox(height: 16),
          _PaywallBanner(onTap: () => context.push('/paywall')),
        ],
        const SizedBox(height: 16),
        const _CollectionCard(),
        const SizedBox(height: 16),
        const _ThisWeekCard(),
        ],
      ),
    );
  }
}

/// Re-fetches everything the dashboard derives from: the catalogue, the
/// learner's progress, subscription status and review activity. Errors are
/// swallowed so the pull-to-refresh spinner always resolves; the individual
/// screens surface their own error states.
Future<void> _refreshDashboard(WidgetRef ref) async {
  ref.invalidate(allSubjectsProvider);
  ref.invalidate(progressControllerProvider);
  ref.invalidate(subscriptionControllerProvider);
  ref.invalidate(activityControllerProvider);
  try {
    await Future.wait([
      ref.read(allSubjectsProvider.future),
      ref.read(progressControllerProvider.future),
      ref.read(subscriptionControllerProvider.future),
      ref.read(activityControllerProvider.future),
    ]);
  } catch (_) {
    // Intentionally ignored — see doc comment.
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Row(
      children: [
        SvgPicture.asset('assets/vectors/logo.svg',
            height: 34, width: 34),
        const SizedBox(width: 10),
        Text('Tanuki Deck',
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const Spacer(),
        _StreakChip(streak: streak),
        _AccountMenu(),
      ],
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.brand.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_fire_department_rounded,
              color: AppTheme.brand, size: 18),
          const SizedBox(width: 6),
          Text('$streak',
              style: const TextStyle(
                color: AppTheme.brand,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              )),
        ],
      ),
    );
  }
}

class _AccountMenu extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded,
          color: theme.colorScheme.onSurfaceVariant),
      onSelected: (value) {
        switch (value) {
          case 'paywall':
            context.push('/paywall');
          case 'signout':
            ref.read(authControllerProvider.notifier).signOut();
          case 'delete':
            _confirmDelete(context, ref);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'paywall', child: Text('Tanuki Pro')),
        const PopupMenuItem(value: 'signout', child: Text('Sign out')),
        // TODO: letover account deletion (handle non-recent signin)
        // PopupMenuItem(
        //   value: 'delete',
        //   child: Text(
        //     'Delete account',
        //     style: TextStyle(color: theme.colorScheme.error),
        //   ),
        // ),
      ],
    );
  }

  /// Confirms then performs account deletion. Warns that progress is erased
  /// permanently and that an active Play subscription must be cancelled
  /// separately (deletion is not a refund). On success, signs out — the router
  /// then redirects to sign-in.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final theme = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently erases your account and all your learning '
          'progress. This cannot be undone.\n\n'
          'If you have an active Google Play subscription, cancel it separately '
          'in Google Play — deleting your account is not a refund and does not '
          'stop future charges.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(accountDeletionServiceProvider).deleteAccount();
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Couldn't delete your account. Please try again."),
        ),
      );
    }
  }
}

/// The lead card: due reviews, with the Tanuki watermark and a start button.
/// When reviews are due it's a vivid, tappable copper hero; when caught up it
/// drops to a quiet flat card so the learner isn't tempted to tap a dead end.
class _ReviewsHero extends StatelessWidget {
  const _ReviewsHero({required this.dueCount});
  final int dueCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasDue = dueCount > 0;

    final onColor =
        hasDue ? Colors.white : theme.colorScheme.onSurfaceVariant;
    final watermark = hasDue ? Colors.white : theme.colorScheme.onSurface;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: hasDue ? colorGradient(AppTheme.brand) : null,
        color: hasDue ? null : theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(26),
        boxShadow: hasDue
            ? [
                BoxShadow(
                  color: AppTheme.brand.withValues(alpha: 0.4),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: hasDue ? () => context.push('/reviews') : null,
          child: Stack(
            children: [
              // Faded mascot watermark.
              Positioned(
                right: -6,
                top: 8,
                child: Opacity(
                  opacity: hasDue ? 0.16 : 0.05,
                  child: SvgPicture.asset(
                    'assets/vectors/logo.svg',
                    height: 150,
                    width: 150,
                    colorFilter: ColorFilter.mode(watermark, BlendMode.srcIn),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDue ? 'REVIEWS READY' : 'ALL CAUGHT UP',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: onColor.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (hasDue)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text('$dueCount',
                              style: theme.textTheme.displayMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1,
                              )),
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text('items due now',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  fontWeight: FontWeight.w600,
                                )),
                          ),
                        ],
                      )
                    else
                      Text('No reviews due — check back soon.',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          )),
                    if (hasDue) ...[
                      const SizedBox(height: 18),
                      _HeroButton(onTap: () => context.push('/reviews')),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
              SizedBox(width: 8),
              Text('Start session',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mirrors the reviews hero at tile scale: prominent copper when lessons are
/// waiting (so the learner is drawn to start them), quiet and flat when none.
class _LessonsCard extends StatelessWidget {
  const _LessonsCard({required this.count, required this.onTap});
  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prominent = onTap != null;

    final onColor = prominent ? Colors.white : theme.colorScheme.onSurface;
    final subColor = prominent
        ? Colors.white.withValues(alpha: 0.9)
        : theme.colorScheme.onSurfaceVariant;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: prominent ? colorGradient(AppTheme.brand) : null,
        color: prominent ? null : theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
        boxShadow: prominent
            ? [
                BoxShadow(
                  color: AppTheme.brand.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 44,
                  width: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: prominent
                        ? Colors.white.withValues(alpha: 0.22)
                        : theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.menu_book_rounded,
                      color: onColor, size: 22),
                ),
                const SizedBox(height: 22),
                Text('$count',
                    style: theme.textTheme.headlineLarge
                        ?.copyWith(fontWeight: FontWeight.w800, color: onColor)),
                const SizedBox(height: 2),
                Text('lessons unlocked',
                    style: theme.textTheme.bodyMedium?.copyWith(color: subColor)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelRingCard extends StatelessWidget {
  const _LevelRingCard({required this.progress});
  final LevelProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SizedBox(
              height: 60,
              width: 60,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 60,
                    width: 60,
                    child: CircularProgressIndicator(
                      value: progress.fraction,
                      strokeWidth: 6,
                      strokeCap: StrokeCap.round,
                      backgroundColor: theme.colorScheme.surfaceContainerHigh,
                      color: AppTheme.brand,
                    ),
                  ),
                  Text('${progress.guruedItems}/${progress.totalItems}',
                      style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('To Level ${progress.nextLevel}',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('Guru every item',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Breakdown of every learned item by SRS stage: a stacked bar + legend counts.
class _CollectionCard extends ConsumerWidget {
  const _CollectionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progress =
        ref.watch(progressControllerProvider).valueOrNull ?? const {};

    final counts = <SrsCategory, int>{};
    for (final state in progress.values) {
      final c = state.stage.category;
      counts[c] = (counts[c] ?? 0) + 1;
    }
    final total = progress.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('YOUR COLLECTION',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    )),
                Text('$total items',
                    style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 16),
            if (total == 0)
              Text('Complete a lesson to start your collection.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant))
            else ...[
              _StackedBar(counts: counts),
              const SizedBox(height: 18),
              _CollectionLegend(counts: counts),
            ],
          ],
        ),
      ),
    );
  }
}

class _StackedBar extends StatelessWidget {
  const _StackedBar({required this.counts});
  final Map<SrsCategory, int> counts;

  @override
  Widget build(BuildContext context) {
    final segments = [
      for (final c in kSrsCategoryOrder)
        if ((counts[c] ?? 0) > 0) (c, counts[c]!),
    ];
    return SizedBox(
      height: 10,
      child: Row(
        // Stretch so each segment fills the 10px track — a DecoratedBox has no
        // intrinsic height and would otherwise collapse to zero and vanish.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              flex: segments[i].$2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: srsCategoryColor(segments[i].$1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CollectionLegend extends StatelessWidget {
  const _CollectionLegend({required this.counts});
  final Map<SrsCategory, int> counts;

  @override
  Widget build(BuildContext context) {
    final entries = [
      ...kSrsCategoryOrder
    ];
    // Two columns, filling left-to-right then down.
    return Column(
      children: [
        for (var i = 0; i < entries.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(child: _LegendStat(
                  category: entries[i], 
                  count: counts[entries[i]] ?? 0,
                )),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < entries.length
                      ? _LegendStat(
                          category: entries[i + 1],
                          count: counts[entries[i + 1]] ?? 0)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LegendStat extends StatelessWidget {
  const _LegendStat({required this.category, required this.count});
  final SrsCategory category;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          height: 10,
          width: 10,
          decoration: BoxDecoration(
            color: srsCategoryColor(category),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(srsCategoryLabel(category),
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurface)),
        const Spacer(),
        Text('$count',
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}

/// The current week's review counts as a small bar chart.
class _ThisWeekCard extends ConsumerWidget {
  const _ThisWeekCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final week = ref.watch(weekActivityProvider);
    final peak = week.peak;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('THIS WEEK',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    )),
                Text('${week.total} reviews',
                    style: theme.textTheme.labelMedium?.copyWith(
                        color: AppTheme.brand, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 92,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in week.days)
                    Expanded(child: _WeekBar(day: day, peak: peak)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({required this.day, required this.peak});
  final DayActivity day;
  final int peak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = day.isToday
        ? AppTheme.brand
        : AppTheme.brand.withValues(alpha: 0.28);
    // The bar lives in a flexible track above the fixed label, so it can never
    // push the column past its parent height. Floor of 6px so empty days read
    // as a tick.
    final fraction = peak == 0 ? 0.0 : day.reviews / peak;
    final barHeight = 6 + fraction * 48;

    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: barHeight,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(7),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(day.initial,
            style: theme.textTheme.labelSmall?.copyWith(
              color: day.isToday
                  ? AppTheme.brand
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: day.isToday ? FontWeight.w800 : FontWeight.w600,
            )),
      ],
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
                child: const Icon(Icons.workspace_premium_rounded,
                    color: AppTheme.brand),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Unlock Level ${kFreeMaxLevel + 1} and beyond',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('Levels 1–$kFreeMaxLevel are free. '
                        'Subscribe to continue.',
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
