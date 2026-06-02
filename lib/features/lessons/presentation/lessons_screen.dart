import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../presentation/components/subject_widgets.dart';
import '../../subjects/domain/subject.dart';
import '../application/lesson_session_controller.dart';

class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(lessonSessionControllerProvider);
    final controller = ref.read(lessonSessionControllerProvider.notifier);

    if (session.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lessons')),
        body: const Center(child: Text('No lessons available right now.')),
      );
    }

    final subject = session.current;
    final accent = levelColor(subject.level);
    final progress = (session.index + 1) / session.batch.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Lesson ${session.index + 1} of ${session.batch.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            color: accent,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          CharacterBanner(subject: subject),
          const SizedBox(height: 20),
          _LessonDetails(subject: subject),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            spacing: 16,
            children: [
              if (session.index > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: controller.previous,
                    child: const Text('Back'),
                  ),
                ),
              ],
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  onPressed: () async {
                    if (!session.isLast) {
                      controller.next();
                      return;
                    }
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await controller.commit();
                    } catch (_) {
                      // The remote write failed; commit() leaves the batch
                      // uncommitted so tapping Finish again retries it.
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                              "Couldn't save your lessons. Check your "
                              'connection and tap Finish again.'),
                        ),
                      );
                      return;
                    }
                    if (!context.mounted) return;
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Lessons added! They\'ll appear in reviews soon.'),
                      ),
                    );
                    context.pop();
                  },
                  child: Text(session.isLast ? 'Finish' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonDetails extends StatelessWidget {
  const _LessonDetails({required this.subject});
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SubjectTypeBadge(type: subject.type),
          ],
        ),
        const SizedBox(height: 16),
        _Section(
          title: 'Meaning',
          accent: levelColor(subject.level),
          child: Text(subject.meanings.join(', '),
              style: Theme.of(context).textTheme.headlineSmall),
        ),
        if (subject.quizzesReading) ...[
          const SizedBox(height: 8),
          _Section(
            title: 'Reading',
            accent: levelColor(subject.level),
            child: Text(subject.readings.join('、'),
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(
      {required this.title, required this.child, required this.accent});
  final String title;
  final Widget child;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
