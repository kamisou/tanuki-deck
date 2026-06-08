import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/active_language.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../presentation/components/subject_study_notes.dart';
import '../../subjects/domain/subject.dart';
import '../application/lesson_session_controller.dart';

class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(lessonSessionControllerProvider);
    final controller = ref.read(lessonSessionControllerProvider.notifier);
    final l10n = AppLocalizations.of(context)!;

    if (session.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.lessonsTitle)),
        body: Center(child: Text(l10n.lessonsNoneAvailable)),
      );
    }

    final subject = session.current;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _LessonTopBar(
              index: session.index,
              total: session.batch.length,
              onClose: () => context.pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                children: [
                  Text(
                    subject.type == SubjectType.kanji
                        ? l10n.lessonsNewKanji
                        : l10n.lessonsNewVocabulary,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppTheme.brand,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _LessonCard(subject: subject),
                  const SizedBox(height: 16),
                  SubjectStudyNotes(subject: subject),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                spacing: 16,
                children: [
                  if (session.index > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: controller.previous,
                        child: Text(l10n.commonBack),
                      ),
                    ),
                  Expanded(
                    flex: session.index > 0 ? 2 : 1,
                    child: FilledButton(
                      onPressed: () => _onPrimary(context, session, controller),
                      child: Text(
                        session.isLast ? l10n.commonFinish : l10n.commonNext,
                      ),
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

  Future<void> _onPrimary(
    BuildContext context,
    LessonSessionState session,
    LessonSessionController controller,
  ) async {
    if (!session.isLast) {
      controller.next();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    try {
      await controller.commit();
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.lessonsSaveFailed)),
      );
      return;
    }
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.lessonsSaved)),
    );
    context.pop();
  }
}

/// Close button + segmented progress + "i/n" counter.
class _LessonTopBar extends StatelessWidget {
  const _LessonTopBar({
    required this.index,
    required this.total,
    required this.onClose,
  });

  final int index;
  final int total;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 4),
      child: Row(
        children: [
          _CloseButton(onTap: onClose),
          const SizedBox(width: 14),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < total; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= index
                            ? AppTheme.brand
                            : theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          Text(
            '${index + 1}/$total',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: const SizedBox(
          height: 44,
          width: 44,
          child: Icon(Icons.close_rounded, size: 22),
        ),
      ),
    );
  }
}

/// The teaching card: a character panel atop the meaning (and reading) detail.
class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final panelColor = Color.alphaBlend(
      AppTheme.brand.withValues(alpha: 0.16),
      theme.colorScheme.surfaceContainerHigh,
    );
    final description = subject.descriptionFor(l10n.localeName);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            color: panelColor,
            alignment: Alignment.center,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  subject.characters,
                  style: japaneseTextStyle(
                    color: Colors.white,
                    fontSize: 96,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DetailLabel(l10n.lessonsDetailMeaning),
                const SizedBox(height: 6),
                Text(
                  subject
                      .meaningsFor(
                        resolveLanguageCode(Localizations.localeOf(context)),
                      )
                      .join(', '),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subject.quizzesReading) ...[
                  const SizedBox(height: 18),
                  _DetailLabel(l10n.lessonsDetailReading),
                  const SizedBox(height: 6),
                  Text(
                    subject.readings.join('、'),
                    style: japaneseTextStyle(
                      color: theme.colorScheme.onSurface,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.adjust_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        subject.quizzesReading
                            ? l10n.lessonsQuizMeaningAndReading
                            : l10n.lessonsQuizMeaning,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLabel extends StatelessWidget {
  const _DetailLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
      ),
    );
  }
}
