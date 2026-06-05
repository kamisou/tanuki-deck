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

/// The "Levels" tab: every level in the catalogue, the current one expanded into
/// its kanji & vocabulary grid (coloured by SRS stage), the rest summarised as
/// locked / completed / Tanuki Pro cards.
class LevelsTab extends ConsumerWidget {
  const LevelsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final catalogue = ref.watch(allSubjectsProvider);
    final summaries = ref.watch(levelSummariesProvider);
    final currentLevel = ref.watch(unlockedLevelProvider);
    final progress =
        ref.watch(progressControllerProvider).valueOrNull ?? const {};

    if (catalogue.hasError) {
      return ErrorRetryView(
        message: l10n.levelsLoadError,
        onRetry: () {
          ref.invalidate(allSubjectsProvider);
          ref.invalidate(progressControllerProvider);
        },
      );
    }

    if (catalogue.isLoading) {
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

    final standard = summaries.where((s) => !s.isPro).toList();
    final pro = summaries.where((s) => s.isPro).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      children: [
        Text(
          l10n.levelsTitle,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 20),
        for (final summary in standard) ...[
          summary.isCurrent
              ? _CurrentLevelCard(summary: summary, progress: progress)
              : _CompactLevelCard(summary: summary, currentLevel: currentLevel),
          const SizedBox(height: 14),
        ],
        if (pro.isNotEmpty) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              'TANUKI PRO',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
          for (final summary in pro) ...[
            _CompactLevelCard(summary: summary, currentLevel: currentLevel),
            const SizedBox(height: 14),
          ],
          _CompactCard(
            icon: Icons.hourglass_bottom_outlined,
            iconColor: theme.colorScheme.onSurfaceVariant,
            title: l10n.levelsAndMore,
            subtitle: l10n.levelsAndMoreSubtitle,
            textStyle: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

/// The expanded card for the level the learner is working through.
class _CurrentLevelCard extends StatelessWidget {
  const _CurrentLevelCard({required this.summary, required this.progress});

  final LevelSummary summary;
  final Map<int, ReviewState> progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LevelBadge(level: summary.level, color: AppTheme.brand),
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
                          const SizedBox(width: 10),
                          _Tag(
                            label: l10n.levelsTagCurrent,
                            color: FeedbackColors.correct,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.levelsGuruProgress(
                          summary.guruedItems,
                          summary.totalItems,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: summary.totalItems == 0
                    ? 0
                    : summary.guruedItems / summary.totalItems,
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                color: AppTheme.brand,
              ),
            ),
            if (summary.kanji.isNotEmpty) ...[
              const SizedBox(height: 22),
              _GridSection(
                title: l10n.levelsSectionKanji,
                count: summary.kanji.length,
                subjects: summary.kanji,
                progress: progress,
              ),
            ],
            if (summary.vocabulary.isNotEmpty) ...[
              const SizedBox(height: 20),
              _GridSection(
                title: l10n.levelsSectionVocabulary,
                count: summary.vocabulary.length,
                subjects: summary.vocabulary,
                progress: progress,
              ),
            ],
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 14),
            const SrsLegend(),
          ],
        ),
      ),
    );
  }
}

class _GridSection extends StatefulWidget {
  const _GridSection({
    required this.title,
    required this.count,
    required this.subjects,
    required this.progress,
  });

  final String title;
  final int count;
  final List<Subject> subjects;
  final Map<int, ReviewState> progress;

  @override
  State<_GridSection> createState() => _GridSectionState();
}

class _GridSectionState extends State<_GridSection> {
  bool _showLocked = false;

  bool _locked(Subject s) {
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

/// A one-line summary card.
class _CompactCard extends StatelessWidget {
  const _CompactCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.textStyle,
    this.subtitleTextStyle,
    this.leading,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final TextStyle? textStyle;
  final TextStyle? subtitleTextStyle;
  final List<Widget>? leading;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              height: 56,
              width: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textStyle),
                  const SizedBox(height: 2),
                  Text(subtitle, style: subtitleTextStyle),
                ],
              ),
            ),
            ...?leading,
          ],
        ),
      ),
    );
  }
}

/// A one-line summary card for a non-current level: completed, locked, or Pro.
class _CompactLevelCard extends StatelessWidget {
  const _CompactLevelCard({required this.summary, required this.currentLevel});

  final LevelSummary summary;
  final int currentLevel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final completed = summary.unlocked && !summary.isCurrent;

    final (IconData icon, Color iconColor, String subtitle) = switch (summary) {
      _ when summary.isPro => (
        Icons.workspace_premium_rounded,
        AppTheme.brand,
        l10n.levelsProSubtitle,
      ),
      _ when completed => (
        Icons.check_circle_rounded,
        FeedbackColors.correct,
        l10n.levelsCompletedSubtitle(summary.totalKanji),
      ),
      _ when summary.level == currentLevel + 1 => (
        Icons.lock_outline_rounded,
        theme.colorScheme.onSurfaceVariant,
        l10n.levelsUnlockSubtitle(currentLevel),
      ),
      _ => (
        Icons.lock_outline_rounded,
        theme.colorScheme.onSurfaceVariant,
        l10n.levelsCompletePrevious,
      ),
    };

    final card = _CompactCard(
      icon: icon,
      iconColor: iconColor,
      title: l10n.levelsLevel(summary.level),
      subtitle: subtitle,
      textStyle: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.3,
      ),
      leading: summary.isPro
          ? [
              const SizedBox(width: 10),
              const _Tag(label: 'PRO', color: AppTheme.brand),
            ]
          : null,
    );

    if (!summary.isPro) return card;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => context.push('/paywall'),
      child: card,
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
