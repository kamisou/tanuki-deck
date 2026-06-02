import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../presentation/components/subject_widgets.dart';
import '../application/review_session_controller.dart';
import '../domain/review_session.dart';

class ReviewsScreen extends ConsumerStatefulWidget {
  const ReviewsScreen({super.key});

  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _primaryAction(ReviewSessionState state) {
    if (state.grading) return;
    final notifier = ref.read(reviewSessionControllerProvider.notifier);
    if (state.feedback != null) {
      notifier.next();
      _controller.clear();
      _focusNode.requestFocus();
    } else {
      notifier.submit(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reviewSessionControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(state.isFinished
            ? 'Review complete'
            : 'Reviews · ${state.completedItems}/${state.totalItems}'),
      ),
      body: state.isFinished
          ? _Summary(state: state)
          : _ReviewBody(
              state: state,
              controller: _controller,
              focusNode: _focusNode,
              onPrimaryAction: () => _primaryAction(state),
            ),
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody({
    required this.state,
    required this.controller,
    required this.focusNode,
    required this.onPrimaryAction,
  });

  final ReviewSessionState state;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final subject = state.currentSubject!;
    final isReading = state.currentTask == ReviewTaskType.reading;
    final feedback = state.feedback;
    final theme = Theme.of(context);

    return Column(
      children: [
        CharacterBanner(subject: subject, height: 180),
        // Task prompt bar.
        Container(
          width: double.infinity,
          color: isReading ? const Color(0xFF333333) : const Color(0xFFEEEEEE),
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          child: Text(
            isReading ? 'Reading' : 'Meaning',
            style: TextStyle(
              color: isReading ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            enabled: feedback == null && !state.grading,
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onPrimaryAction(),
            inputFormatters: isReading
                ? null
                : [LengthLimitingTextInputFormatter(60)],
            decoration: InputDecoration(
              hintText: isReading
                  ? 'Type the reading (rōmaji or kana)'
                  : 'Type the meaning',
              border: const OutlineInputBorder(),
              filled: true,
              fillColor: feedback == null
                  ? null
                  : (feedback.correct
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.red.withValues(alpha: 0.15)),
            ),
            style: theme.textTheme.titleLarge,
          ),
        ),
        if (feedback != null) _FeedbackPanel(feedback: feedback),
        const Spacer(),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: state.grading ? null : onPrimaryAction,
              child: state.grading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(feedback == null ? 'Submit' : 'Continue'),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({required this.feedback});
  final ReviewFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = feedback.correct ? Colors.green : Colors.red;
    final change = feedback.stageChange;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(feedback.correct ? Icons.check_circle : Icons.cancel,
                  color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                feedback.correct ? 'Correct' : 'Try again',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (feedback.message != null) ...[
            const SizedBox(height: 6),
            Text(feedback.message!, style: theme.textTheme.bodyMedium),
          ],
          if (change != null && change.advanced) ...[
            const SizedBox(height: 6),
            Text('Increased to ${change.newStage.label}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.primary)),
          ],
          if (change != null && change.demoted) ...[
            const SizedBox(height: 6),
            Text('Dropped to ${change.newStage.label}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error)),
          ],
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});
  final ReviewSessionState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (state.accuracy * 100).round();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text('Session complete', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('${state.completedItems} items · $pct% accuracy',
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.pop(),
              child: const Text('Back to dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}
