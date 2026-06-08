import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../levels/presentation/levels_screen.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../notifications/presentation/notification_sync.dart';
import '../../reviews/application/review_providers.dart';
import 'dashboard_screen.dart';

/// The signed-in home: a two-tab shell (Home / Levels) with a central session
/// button that launches the most relevant action — reviews if any are due,
/// otherwise new lessons.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final scaffoldColor = Theme.of(context).scaffoldBackgroundColor;
    // Keeps review/lesson reminders scheduled for the whole signed-in session.
    return NotificationSync(
      child: Scaffold(
        extendBody: true,
        body: Stack(
          children: [
            SafeArea(
              child: IndexedStack(
                index: _index,
                children: const [HomeTab(), LevelsTab()],
              ),
            ),
            // Softly fades scrolling content into the scaffold colour as it
            // passes under the floating bar, so edges don't look clipped.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 120,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        scaffoldColor.withValues(alpha: 0),
                        scaffoldColor,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: const _SessionFab(),
        bottomNavigationBar: _BottomBar(
          index: _index,
          onSelect: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}

/// Central lightning button. Routes to reviews when items are due, else to
/// lessons when new ones are available, else sits disabled. A thick "cut-out"
/// border in the scaffold colour punches it out of the floaty bar, and a copper
/// glow draws the eye when there's a session to start (strongest for reviews).
class _SessionFab extends ConsumerWidget {
  const _SessionFab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final reviewCount = ref.watch(dueReviewCountProvider);
    final lessonCount =
        ref.watch(availableLessonsProvider).valueOrNull?.length ?? 0;

    final String? target = reviewCount > 0
        ? '/reviews'
        : (lessonCount > 0 ? '/lessons' : null);
    final enabled = target != null;
    final emphasised = reviewCount > 0;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        height: 64,
        width: 64,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: enabled ? colorGradient(AppTheme.brand) : null,
          color: enabled ? null : theme.colorScheme.surfaceContainerHighest,
          border: Border.all(color: theme.scaffoldBackgroundColor, width: 5),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppTheme.brand.withValues(alpha: emphasised ? 0.6 : 0.32),
                    blurRadius: emphasised ? 26 : 16,
                    spreadRadius: emphasised ? 2 : 0,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => context.push(target) : null,
            child: Icon(
              Icons.bolt_rounded,
              size: 28,
              color: enabled
                  ? Colors.white
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// A detached, rounded "floaty" nav bar that hovers above the screen edge with
/// the session FAB rising over its centre.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      child: Container(
        height: 66,
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: theme.colorScheme.surfaceContainerHigh,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: _NavItem(
                  icon: Icons.home_rounded,
                  label: l10n.navHome,
                  selected: index == 0,
                  onTap: () => onSelect(0),
                ),
              ),
              const SizedBox(width: 64),
              Expanded(
                child: _NavItem(
                  icon: Icons.grid_view_rounded,
                  label: l10n.navLevels,
                  selected: index == 1,
                  onTap: () => onSelect(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color =
        selected ? AppTheme.brand : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
