import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../presentation/components/error_retry_view.dart';
import '../../../presentation/components/subject_widgets.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';
import '../application/level_providers.dart';

/// The "Levels" tab: every level in the catalogue rendered as an expandable
/// card revealing its kanji & vocabulary grid (coloured by SRS stage). The
/// current level starts expanded; past and future levels start collapsed but can
/// be expanded or collapsed freely.
class LevelsTab extends ConsumerWidget {
  const LevelsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final summariesAsync = ref.watch(levelSummariesProvider);
    final currentLevel = ref.watch(unlockedLevelProvider).valueOrNull ?? 1;
    final progress =
        ref.watch(progressControllerProvider).valueOrNull ?? const {};

    if (summariesAsync.hasError) {
      return ErrorRetryView(
        message: l10n.levelsLoadError,
        onRetry: () {
          ref.invalidate(subjectRepositoryProvider);
          ref.invalidate(progressControllerProvider);
        },
      );
    }

    final summaries = summariesAsync.valueOrNull;
    if (summaries == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (summaries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 18),
            Text(
              l10n.levelsEmptyTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.levelsEmptyBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 160),
      children: [
        Text(
          l10n.levelsTitle,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 20),
        for (final summary in summaries) ...[
          _LevelCard(
            summary: summary,
            progress: progress,
            currentLevel: currentLevel,
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

/// A level card that expands to reveal its kanji & vocabulary grid or collapses
/// to a one-line summary. The current level starts expanded; past (completed)
/// and future (locked) levels start collapsed but can be toggled freely.
///
/// The grid's subjects are loaded lazily on expand (via [levelSubjectsProvider]),
/// so the Levels tab renders every level's header from counts alone and only
/// reads a level's documents when its card is opened.
class _LevelCard extends ConsumerStatefulWidget {
  const _LevelCard({
    required this.summary,
    required this.progress,
    required this.currentLevel,
  });

  final LevelSummary summary;
  final Map<int, ReviewState> progress;
  final int currentLevel;

  @override
  ConsumerState<_LevelCard> createState() => _LevelCardState();
}

class _LevelCardState extends ConsumerState<_LevelCard> {
  late bool _expanded = widget.summary.isCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final summary = widget.summary;
    final completed = summary.unlocked && !summary.isCurrent;

    final Color accent = summary.isCurrent
        ? AppTheme.brand
        : completed
        ? FeedbackColors.correct
        : theme.colorScheme.onSurfaceVariant;

    final String subtitle = switch (summary) {
      _ when summary.isPaywalled => l10n.levelsPaywallSubtitle,
      _ when summary.isCurrent => l10n.levelsGuruProgress(
        summary.guruedItems,
        summary.totalItems,
      ),
      _ when completed => l10n.levelsCompletedSubtitle(summary.totalKanji),
      _ when summary.level == widget.currentLevel + 1 =>
        l10n.levelsUnlockSubtitle(widget.currentLevel),
      _ => l10n.levelsCompletePrevious,
    };

    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (summary.isPaywalled) {
                  context.push('/paywall');
                  return;
                }
                Feedback.forTap(context);
                setState(() => _expanded = !_expanded);
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LevelBadge(level: summary.level, color: accent),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              l10n.levelsLevel(summary.level),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (summary.isCurrent) ...[
                              const SizedBox(width: 10),
                              _Tag(
                                label: l10n.levelsTagCurrent,
                                color: FeedbackColors.correct,
                              ),
                            ],
                            if (summary.isPaywalled) ...[
                              const SizedBox(width: 10),
                              _Tag(
                                label: l10n.levelsTagPaywall,
                                color: AppTheme.brand,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: double.infinity),
                child: _expanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _LevelGrids(
                            level: summary.level,
                            progress: widget.progress,
                            paywalled: summary.isPaywalled,
                          ),
                          const SizedBox(height: 20),
                          const Divider(),
                          const SizedBox(height: 14),
                          const SrsLegend(),
                        ],
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ),
          ],
        ),
      ),
    );

    if (!summary.isPaywalled) return card;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => context.push('/paywall'),
      child: card,
    );
  }
}

/// Loads a level's subjects on demand and renders the kanji & vocabulary grids.
/// Shows a small spinner while the level's documents are fetched.
class _LevelGrids extends ConsumerWidget {
  const _LevelGrids({
    required this.level,
    required this.progress,
    required this.paywalled,
  });

  final int level;
  final Map<int, ReviewState> progress;
  final bool paywalled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final subjectsAsync = ref.watch(levelSubjectsProvider(level));

    return subjectsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          l10n.levelsLoadError,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ),
      data: (subjects) {
        final kanji = subjects
            .where((s) => s.type == SubjectType.kanji)
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        final vocab = subjects
            .where((s) => s.type == SubjectType.vocabulary)
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kanji.isNotEmpty) ...[
              const SizedBox(height: 22),
              _GridSection(
                title: l10n.levelsSectionKanji,
                count: kanji.length,
                subjects: kanji,
                progress: progress,
                paywalled: paywalled,
              ),
            ],
            if (vocab.isNotEmpty) ...[
              const SizedBox(height: 20),
              _GridSection(
                title: l10n.levelsSectionVocabulary,
                count: vocab.length,
                subjects: vocab,
                progress: progress,
                paywalled: paywalled,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _GridSection extends StatefulWidget {
  const _GridSection({
    required this.title,
    required this.count,
    required this.subjects,
    required this.progress,
    required this.paywalled,
  });

  final String title;
  final int count;
  final List<Subject> subjects;
  final Map<int, ReviewState> progress;
  final bool paywalled;

  @override
  State<_GridSection> createState() => _GridSectionState();
}

class _GridSectionState extends State<_GridSection> {
  bool _showLocked = false;

  bool _locked(Subject s) {
    if (widget.paywalled) return true;
    if (widget.progress.containsKey(s.id)) return false;
    return !s.componentSubjectIds.every(widget.progress.containsKey);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final unlocked = widget.subjects.where((s) => !_locked(s)).toList();
    final locked = widget.subjects.where(_locked).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.title,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            Text(
              '${widget.count}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _tileWrap(unlocked),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _showLocked = !_showLocked),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _showLocked
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _showLocked
                        ? l10n.levelsHideLocked
                        : l10n.levelsLockedCount(locked.length),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showLocked) ...[
            const SizedBox(height: 8),
            _tileWrap(locked),
          ],
        ],
      ],
    );
  }

  Widget _tileWrap(List<Subject> subjects) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final s in subjects)
          SizedBox(
            width: subjectTileWidth(s),
            child: SubjectTile(
              subject: s,
              category: widget.progress[s.id]?.stage.category,
              locked: _locked(s),
            ),
          ),
      ],
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level, required this.color});
  final int level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      width: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: colorGradient(color),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '$level',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Small pill tag (CURRENT / PRO).
class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
