import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/srs/srs_stage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../presentation/components/subject_widgets.dart';
import '../../progress/application/progress_controller.dart';
import '../../subjects/domain/subject.dart';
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

    if (state.isFinished) {
      return Scaffold(body: SafeArea(child: _Summary(state: state)));
    }

    final subject = state.currentSubject!;
    final stageCategory = ref
            .watch(progressControllerProvider)
            .valueOrNull?[subject.id]
            ?.stage
            .category ??
        SrsCategory.apprentice;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _ReviewTopBar(
              completed: state.completedItems,
              total: state.totalItems,
              onClose: () => context.pop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 28),
                    _ReviewCard(
                      subject: subject,
                      task: state.currentTask,
                      stageCategory: stageCategory,
                      feedback: state.feedback,
                    ),
                  ],
                ),
              ),
            ),
            _AnswerBar(
              controller: _controller,
              focusNode: _focusNode,
              state: state,
              onPrimaryAction: () => _primaryAction(state),
            ),
          ],
        ),
      ),
    );
  }
}

/// Close button + thin progress + "N left" counter.
class _ReviewTopBar extends StatelessWidget {
  const _ReviewTopBar({
    required this.completed,
    required this.total,
    required this.onClose,
  });

  final int completed;
  final int total;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = total - completed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 20, 4),
      child: Row(
        children: [
          Material(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                height: 44,
                width: 44,
                child: Icon(Icons.close_rounded, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : completed / total,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHigh,
                color: AppTheme.brand,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text('$remaining left',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

/// The prompt card: stage-accented, showing the character, the task being
/// quizzed, and (on a wrong answer) the revealed correct answer.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.subject,
    required this.task,
    required this.stageCategory,
    required this.feedback,
  });

  final Subject subject;
  final ReviewTaskType task;
  final SrsCategory stageCategory;
  final ReviewFeedback? feedback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isReading = task == ReviewTaskType.reading;
    final wrong = feedback != null && !feedback!.correct;
    final correct = feedback != null && feedback!.correct;

    final stageColor = srsCategoryColor(stageCategory);
    final accent = wrong
        ? FeedbackColors.incorrect
        : (correct ? FeedbackColors.correct : stageColor);
    final taskColor = isReading ? theme.colorScheme.secondary : AppTheme.brand;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: wrong
              ? FeedbackColors.incorrect
              : theme.colorScheme.outlineVariant,
          width: wrong ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Container(height: 5, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 10,
                          width: 10,
                          decoration: BoxDecoration(
                              color: stageColor, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Text(srsCategoryLabel(stageCategory),
                            style: theme.textTheme.titleSmall?.copyWith(
                                color: stageColor,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                    Text(subjectLabel(subject.type).toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        )),
                  ],
                ),
                const SizedBox(height: 24),
                FittedBox(
                  child: Text(
                    subject.characters,
                    style: japaneseTextStyle(
                      color: Colors.white,
                      fontSize: 88,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _TaskPill(
                  label: isReading ? 'Reading' : 'Meaning',
                  color: taskColor,
                ),
                if (wrong) ...[
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ANSWER',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            )),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.brand.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _expectedAnswer(),
                            style: const TextStyle(
                              color: AppTheme.brand,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _expectedAnswer() {
    if (task == ReviewTaskType.reading) {
      return subject.readings.isNotEmpty ? subject.readings.first : '';
    }
    return subject.primaryMeaning;
  }
}

class _TaskPill extends StatelessWidget {
  const _TaskPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          )),
    );
  }
}

/// The bottom answer field with a coloured submit/continue button and a hint.
class _AnswerBar extends StatelessWidget {
  const _AnswerBar({
    required this.controller,
    required this.focusNode,
    required this.state,
    required this.onPrimaryAction,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ReviewSessionState state;
  final VoidCallback onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isReading = state.currentTask == ReviewTaskType.reading;
    final feedback = state.feedback;
    final wrong = feedback != null && !feedback.correct;
    final hasFeedback = feedback != null;

    final accent = wrong
        ? FeedbackColors.incorrect
        : (isReading ? theme.colorScheme.secondary : AppTheme.brand);

    final String hint;
    if (wrong) {
      hint = 'Item returns later this session · ↵ to continue';
    } else if (hasFeedback) {
      hint = 'Correct · ↵ to continue';
    } else {
      hint = 'Press ↵ to check';
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autofocus: true,
                  enabled: !state.grading,
                  readOnly: hasFeedback,
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onPrimaryAction(),
                  inputFormatters: isReading
                      ? null
                      : [LengthLimitingTextInputFormatter(60)],
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: isReading
                        ? 'reading — kana or rōmaji'
                        : 'meaning in English',
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: wrong
                            ? FeedbackColors.incorrect
                            : theme.colorScheme.outline,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: accent, width: 2),
                    ),
                    suffixIcon: wrong
                        ? const Icon(Icons.close_rounded,
                            color: FeedbackColors.incorrect)
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _SubmitButton(
                color: accent,
                grading: state.grading,
                onTap: onPrimaryAction,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(hint,
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({
    required this.color,
    required this.grading,
    required this.onTap,
  });

  final Color color;
  final bool grading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: grading ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 58,
          width: 58,
          child: grading
              ? const Padding(
                  padding: EdgeInsets.all(18),
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.arrow_forward_rounded, color: Colors.white),
        ),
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
                child: const Text('Back to home'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
