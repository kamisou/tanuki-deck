import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/haptics/haptics_service.dart';
import '../../../core/kana/kana.dart';
import '../../../core/l10n/active_language.dart';
import '../../../core/srs/srs_stage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../presentation/components/subject_study_notes.dart';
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
      ref.read(hapticsServiceProvider).selection();
      notifier.next();
      _controller.clear();
      _focusNode.requestFocus();
    } else {
      notifier.submit(_controller.text);
    }
  }

  /// Translates review-session state transitions into haptics: a heartbeat pulse
  /// while the semantic grader is thinking, then a success/error/celebration
  /// buzz the instant the verdict lands.
  void _onStateChange(ReviewSessionState? prev, ReviewSessionState next) {
    final haptics = ref.read(hapticsServiceProvider);

    if (next.grading && !(prev?.grading ?? false)) {
      haptics.startThinking();
    } else if (!next.grading && (prev?.grading ?? false)) {
      haptics.stopThinking();
    }

    final feedback = next.feedback;
    if (feedback != null && prev?.feedback == null) {
      if (feedback.retry) {
        haptics.warning();
      } else if (!feedback.correct) {
        haptics.error();
      } else if (feedback.itemCompleted) {
        haptics.celebrate();
      } else {
        haptics.success();
      }
    }

    if (next.isFinished && !(prev?.isFinished ?? false)) {
      haptics.success();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reviewSessionControllerProvider, _onStateChange);
    final state = ref.watch(reviewSessionControllerProvider);

    if (state.isFinished) {
      return Scaffold(
        body: SafeArea(child: _Summary(state: state)),
      );
    }

    // No loaded card yet, but more due items are on the way: show a spinner while
    // the next window of content is fetched.
    if (state.isLoadingMore) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    final subject = state.currentSubject!;
    final stageCategory =
        ref
            .watch(progressControllerProvider)
            .valueOrNull?[subject.id]
            ?.stage
            .category ??
        SrsCategory.apprentice;

    final displayTask = state.feedback?.task ?? state.currentTask;

    return Scaffold(
      // The answer bar lifts itself above the keyboard via its own viewInsets
      // padding; letting the Scaffold also resize would subtract the inset
      // twice and crush (or overflow) the notes area when the keyboard is up.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            _ReviewTopBar(
              completed: state.completedItems,
              remaining: state.remaining,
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
                      task: displayTask,
                      stageCategory: stageCategory,
                      feedback: state.feedback,
                    ),
                    // Once an answer is graded, surface the mnemonic and the
                    // learner's own note so they can reinforce or jot something
                    // before moving on.
                    if (state.feedback != null) ...[
                      const SizedBox(height: 16),
                      SubjectStudyNotes(subject: subject),
                    ],
                  ],
                ),
              ),
            ),
            _AnswerBar(
              controller: _controller,
              focusNode: _focusNode,
              state: state,
              task: displayTask,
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
    required this.remaining,
    required this.total,
    required this.onClose,
  });

  final int completed;
  final int remaining;
  final int total;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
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
          Text(
            l10n.reviewsLeft(remaining),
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

/// The prompt card. It carries no top border — only the stage dot — and the
/// whole surface is tinted by the task being asked (copper = meaning, indigo =
/// reading) so the learner reads the mode at a glance. On a graded answer it
/// flashes green (correct) or red (wrong), revealing the expected answer when
/// wrong.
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
    final l10n = AppLocalizations.of(context)!;
    final isReading = task == ReviewTaskType.reading;
    final wrong = feedback != null && !feedback!.correct;
    final correct = feedback != null && feedback!.correct;

    final stageColor = srsCategoryColor(stageCategory);
    final taskColor = isReading ? theme.colorScheme.secondary : AppTheme.brand;

    final tint = wrong
        ? FeedbackColors.incorrect
        : (correct ? FeedbackColors.correct : taskColor);
    final fill = Color.alphaBlend(
      tint.withValues(alpha: wrong || correct ? 0.18 : 0.10),
      theme.colorScheme.surfaceContainer,
    );
    final border = (wrong || correct)
        ? tint.withValues(alpha: 0.6)
        : theme.colorScheme.outlineVariant;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 26),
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
                        color: stageColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      srsCategoryLabel(stageCategory, l10n),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: stageColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Text(
                  subjectLabel(subject.type, l10n).toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FittedBox(
              fit: BoxFit.scaleDown,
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
              label: isReading
                  ? l10n.reviewsTaskReading
                  : l10n.reviewsTaskMeaning,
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
                    Text(
                      l10n.reviewsAnswerLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.brand.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _expectedAnswer(
                          resolveLanguageCode(Localizations.localeOf(context)),
                        ),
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
    );
  }

  String _expectedAnswer(String languageCode) {
    if (task == ReviewTaskType.reading) {
      return subject.readings.isNotEmpty ? subject.readings.first : '';
    }
    return subject.primaryMeaningFor(languageCode);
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
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    );
  }
}

/// The bottom answer field with a coloured submit/continue button and a hint.
/// On a reading task, rōmaji is transliterated to kana as the learner types.
class _AnswerBar extends StatefulWidget {
  const _AnswerBar({
    required this.controller,
    required this.focusNode,
    required this.state,
    required this.task,
    required this.onPrimaryAction,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ReviewSessionState state;
  final ReviewTaskType task;
  final VoidCallback onPrimaryAction;

  // The meaning grader is the LLM-powered one; reading is graded
  // deterministically and resolves instantly. Only the semantic grader gets the
  // "AI at work" treatment.
  static bool _isAiGrading(_AnswerBar w) =>
      w.state.grading && w.task == ReviewTaskType.meaning;

  @override
  State<_AnswerBar> createState() => _AnswerBarState();
}

class _AnswerBarState extends State<_AnswerBar> {
  // Fast grades (quick LLM responses) shouldn't flash the AI affordances. Wait
  // this long after grading begins before revealing the rainbow ring and the
  // "grading" label; if grading finishes first, neither ever appears. Both share
  // this one signal so they animate in lockstep.
  static const _aiRevealDelay = Duration(milliseconds: 350);
  Timer? _revealTimer;
  bool _showAiGrading = false;

  @override
  void initState() {
    super.initState();
    if (_AnswerBar._isAiGrading(widget)) _scheduleReveal();
  }

  @override
  void didUpdateWidget(_AnswerBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final aiGrading = _AnswerBar._isAiGrading(widget);
    if (aiGrading == _AnswerBar._isAiGrading(oldWidget)) return;
    if (aiGrading) {
      _scheduleReveal();
    } else {
      _revealTimer?.cancel();
      _revealTimer = null;
      if (_showAiGrading) setState(() => _showAiGrading = false);
    }
  }

  void _scheduleReveal() {
    _revealTimer?.cancel();
    _revealTimer = Timer(_aiRevealDelay, () {
      if (!mounted || !_AnswerBar._isAiGrading(widget)) return;
      setState(() => _showAiGrading = true);
    });
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final state = widget.state;
    final task = widget.task;
    final isReading = task == ReviewTaskType.reading;
    final feedback = state.feedback;
    final wrong = feedback != null && !feedback.correct;
    final correct = feedback != null && feedback.correct;
    final hasFeedback = feedback != null;

    final accent = wrong
        ? FeedbackColors.incorrect
        : correct
        ? FeedbackColors.correct
        : (isReading ? theme.colorScheme.secondary : AppTheme.brand);

    final String hint;
    if (wrong) {
      hint = l10n.reviewsHintReturnsLater;
    } else if (correct) {
      hint = l10n.reviewsHintCorrect;
    } else {
      hint = l10n.reviewsHintCheck;
    }

    final Color? fieldFill = (wrong || correct)
        ? accent.withValues(alpha: 0.12)
        : null;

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
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  children: [
                    // Mirrors the rainbow ring: reserves its line and only fades opacity,
                    // revealed by the same delayed [_showAiGrading] signal.
                    AnimatedOpacity(
                      opacity: _showAiGrading ? 1 : 0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          l10n.reviewsGradingLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    _AiGradientBorder(
                      active: _showAiGrading,
                      borderRadius: BorderRadius.circular(16),
                      child: TextField(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        autofocus: true,
                        readOnly: hasFeedback,
                        textAlign: TextAlign.center,
                        textInputAction: hasFeedback
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onSubmitted: (_) => widget.onPrimaryAction(),
                        onChanged: isReading
                            ? (value) {
                                final converted = convertRomajiToKanaLive(
                                  value,
                                );
                                if (converted != value) {
                                  widget.controller.value = TextEditingValue(
                                    text: converted,
                                    selection: TextSelection.collapsed(
                                      offset: converted.length,
                                    ),
                                  );
                                }
                              }
                            : null,
                        inputFormatters: isReading
                            ? null
                            : [LengthLimitingTextInputFormatter(60)],
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          filled: fieldFill != null,
                          fillColor: fieldFill,
                          hintText: isReading
                              ? l10n.reviewsFieldHintReading
                              : l10n.reviewsFieldHintMeaning,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: (wrong || correct)
                                  ? accent
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: accent, width: 2),
                          ),
                          suffixIcon: wrong
                              ? const Icon(
                                  Icons.close_rounded,
                                  color: FeedbackColors.incorrect,
                                )
                              : (correct
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: FeedbackColors.correct,
                                      )
                                    : null),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _SubmitButton(
                color: accent,
                grading: state.grading,
                onTap: widget.onPrimaryAction,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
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
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.arrow_forward_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

/// Wraps [child] with an animated, rotating multi-colour "AI" border — the
/// glowing rainbow ring seen on GenAI input fields — to signal that the
/// LLM-powered grader is thinking. When [active] is false the child renders
/// untouched and nothing animates.
class _AiGradientBorder extends StatefulWidget {
  const _AiGradientBorder({
    required this.active,
    required this.borderRadius,
    required this.child,
  });

  final bool active;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  State<_AiGradientBorder> createState() => _AiGradientBorderState();
}

class _AiGradientBorderState extends State<_AiGradientBorder>
    with TickerProviderStateMixin {
  // One full sweep rotation per cycle; the fade controls border opacity so the
  // ring eases in/out instead of popping.
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  static const _rainbow = [
    Color(0xFF7C73F0), // indigo
    Color(0xFF36C9FF), // cyan
    Color(0xFF34D399), // green
    Color(0xFFF5C84B), // amber
    Color(0xFFFF6FA5), // pink
    Color(0xFF7C73F0), // back to indigo for a seamless loop
  ];

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      _spin.repeat();
      _fade.value = 1;
    }
  }

  @override
  void didUpdateWidget(_AiGradientBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      _spin.repeat();
      _fade.forward();
    } else {
      _fade.reverse().then((_) {
        if (mounted && !widget.active) _spin.stop();
      });
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_spin, _fade]),
      builder: (context, child) {
        if (_fade.value == 0) return child!;
        return CustomPaint(
          foregroundPainter: _AiBorderPainter(
            rotation: _spin.value * 2 * math.pi,
            opacity: _fade.value,
            borderRadius: widget.borderRadius,
            colors: _rainbow,
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _AiBorderPainter extends CustomPainter {
  _AiBorderPainter({
    required this.rotation,
    required this.opacity,
    required this.borderRadius,
    required this.colors,
  });

  final double rotation;
  final double opacity;
  final BorderRadius borderRadius;
  final List<Color> colors;

  static const double _stroke = 2.5;

  // A `shader` overrides `Paint.color`, so opacity has to be baked into the
  // gradient stops themselves.
  Shader _shader(Rect rect, double alpha) => SweepGradient(
    colors: [for (final c in colors) c.withValues(alpha: alpha)],
    transform: GradientRotation(rotation),
  ).createShader(rect);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect).deflate(_stroke / 2);

    // Soft blurred halo behind the crisp ring for the glow effect.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke * 2.6
        ..shader = _shader(rect, opacity * 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Crisp gradient border.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..shader = _shader(rect, opacity),
    );
  }

  @override
  bool shouldRepaint(_AiBorderPainter old) =>
      old.rotation != rotation ||
      old.opacity != opacity ||
      old.colors != colors;
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});
  final ReviewSessionState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final pct = (state.accuracy * 100).round();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              l10n.reviewsSummaryComplete,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.reviewsSummaryStats(state.completedItems, pct),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.pop(),
                child: Text(l10n.reviewsBackToHome),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
