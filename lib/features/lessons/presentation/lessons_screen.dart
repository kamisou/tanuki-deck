import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: Text('Lesson ${session.index + 1} of ${session.batch.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (session.index + 1) / session.batch.length,
          ),
        ),
      ),
      body: ListView(
        children: [
          CharacterBanner(subject: subject),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _LessonDetails(subject: subject),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (session.index > 0)
                OutlinedButton(
                  onPressed: controller.previous,
                  child: const Text('Back'),
                ),
              if (session.index > 0) const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    if (session.isLast) {
                      await controller.commit();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Lessons added! They\'ll appear in reviews soon.'),
                          ),
                        );
                        context.pop();
                      }
                    } else {
                      controller.next();
                    }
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
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SubjectTypeBadge(type: subject.type),
            const Spacer(),
            Text('Level ${subject.level}',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
        const SizedBox(height: 16),
        _Section(
          title: 'Meaning',
          child: Text(subject.meanings.join(', '),
              style: theme.textTheme.titleLarge),
        ),
        if (subject.meaningMnemonic.isNotEmpty)
          _Mnemonic(text: subject.meaningMnemonic),
        if (subject.quizzesReading) ...[
          const SizedBox(height: 8),
          _Section(
            title: 'Reading',
            child: Text(subject.readings.join('、'),
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w500)),
          ),
          if (subject.readingMnemonic.isNotEmpty)
            _Mnemonic(text: subject.readingMnemonic),
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 1.2)),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}

class _Mnemonic extends StatelessWidget {
  const _Mnemonic({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: theme.textTheme.bodyMedium),
    );
  }
}
