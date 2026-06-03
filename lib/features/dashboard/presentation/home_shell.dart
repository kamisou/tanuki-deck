import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../levels/presentation/levels_screen.dart';
import '../../lessons/application/lesson_providers.dart';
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
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: const [HomeTab(), LevelsTab()],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: const _SessionFab(),
      bottomNavigationBar: _BottomBar(
        index: _index,
        onSelect: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// Central lightning button. Routes to reviews when items are due, else to
/// lessons when new ones are available, else sits disabled.
class _SessionFab extends ConsumerWidget {
  const _SessionFab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(dueReviewsProvider);
    final lessons = ref.watch(availableLessonsProvider);

    final String? target = reviews.isNotEmpty
        ? '/reviews'
        : (lessons.isNotEmpty ? '/lessons' : null);
    final enabled = target != null;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        height: 60,
        width: 60,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: enabled ? colorGradient(AppTheme.brand) : null,
            color: enabled ? null : Theme.of(context).colorScheme.surfaceContainerHigh,
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppTheme.brand.withValues(alpha: 0.5),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? () => context.push(target) : null,
              child: Icon(
                Icons.bolt_rounded,
                size: 30,
                color: enabled
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BottomAppBar(
      height: 76,
      color: theme.colorScheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          Expanded(
            child: _NavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              selected: index == 0,
              onTap: () => onSelect(0),
            ),
          ),
          const SizedBox(width: 72), // notch reserved for the FAB
          Expanded(
            child: _NavItem(
              icon: Icons.grid_view_rounded,
              label: 'Levels',
              selected: index == 1,
              onTap: () => onSelect(1),
            ),
          ),
        ],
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
    return InkResponse(
      onTap: onTap,
      radius: 48,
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
