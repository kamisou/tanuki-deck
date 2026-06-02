import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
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
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            children: [
              CharacterBanner(subject: subject, height: 200),
              const SizedBox(height: 20),
              // Task prompt: which property is being quizzed.
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isReading
                        ? theme.colorScheme.secondary.withValues(alpha: 0.16)
                        : AppTheme.brand.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isReading
                            ? Icons.record_voice_over_rounded
                            : Icons.lightbulb_outline_rounded,
                        size: 16,
                        color: isReading
                            ? theme.colorScheme.secondary
                            : AppTheme.brand,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isReading ? 'Reading' : 'Meaning',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: isReading
                              ? theme.colorScheme.secondary
                              : AppTheme.brand,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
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
                  fillColor: feedback == null
                      ? null
                      : (feedback.correct
                          ? FeedbackColors.correct.withValues(alpha: 0.14)
                          : FeedbackColors.incorrect.withValues(alpha: 0.14)),
                ),
                style: theme.textTheme.titleLarge,
              ),
              if (feedback != null) ...[
                const SizedBox(height: 16),
                _FeedbackPanel(feedback: feedback),
              ],
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: FilledButton(
              onPressed: state.grading ? null : onPrimaryAction,
              child: state.grading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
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
    final color =
        feedback.correct ? FeedbackColors.correct : FeedbackColors.incorrect;
    final change = feedback.stageChange;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                  feedback.correct
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: color,
                  size: 20),
              const SizedBox(width: 8),
              Text(
                feedback.correct ? 'Correct' : 'Try again',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (feedback.message != null) ...[
            const SizedBox(height: 8),
            Text(feedback.message!,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
          ],
          if (change != null && change.advanced) ...[
            const SizedBox(height: 8),
            Text('Increased to ${change.newStage.label}',
                style: theme.textTheme.bodySmall?.copyWith(
                    color: FeedbackColors.correct,
                    fontWeight: FontWeight.w600)),
          ],
          if (change != null && change.demoted) ...[
            const SizedBox(height: 8),
            Text('Dropped to ${change.newStage.label}',
                style: theme.textTheme.bodySmall?.copyWith(
                    color: FeedbackColors.incorrect,
                    fontWeight: FontWeight.w600)),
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
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text('Session complete',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('${state.completedItems} items · $pct% accuracy',
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.pop(),
                child: const Text('Back to dashboard'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
