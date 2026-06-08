import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../progress/application/progress_controller.dart';
import '../../subjects/domain/subject.dart';
import '../domain/lesson_config.dart';
import 'lesson_config_controller.dart';
import 'lesson_providers.dart';

class LessonSessionState {
  const LessonSessionState({
    required this.batch,
    required this.index,
    required this.committed,
  });

  /// The subjects being introduced this session, in shuffled order.
  final List<Subject> batch;

  /// Index of the card currently shown.
  final int index;

  /// Whether the batch has been written to progress.
  final bool committed;

  bool get isEmpty => batch.isEmpty;
  Subject get current => batch[index];
  bool get isLast => index >= batch.length - 1;

  LessonSessionState copyWith({int? index, bool? committed}) =>
      LessonSessionState(
        batch: batch,
        index: index ?? this.index,
        committed: committed ?? this.committed,
      );
}

/// Walks the learner through a batch of new subjects (character, meaning,
/// readings) and commits them into the SRS when finished.
class LessonSessionController extends AutoDisposeNotifier<LessonSessionState> {
  @override
  LessonSessionState build() {
    // Shuffle the available pool before slicing the batch so neither which
    // subjects appear nor their order is predictable from session to session.
    // Safe to shuffle freely: availableLessons only surfaces subjects whose
    // prerequisites are already met, so every item is independently learnable.
    final available = [
      ...(ref.read(availableLessonsProvider).valueOrNull ?? const <Subject>[])
    ]..shuffle();
    // Fall back to the built-in default while the stored config is still loading
    // so a session can always start (mirrors srsEngineProvider).
    final batchSize = (ref.watch(lessonConfigControllerProvider).valueOrNull ??
            LessonConfig.defaults)
        .batchSize;
    final batch = available.take(batchSize).toList();
    return LessonSessionState(batch: batch, index: 0, committed: false);
  }

  void next() {
    if (!state.isLast) state = state.copyWith(index: state.index + 1);
  }

  void previous() {
    if (state.index > 0) state = state.copyWith(index: state.index - 1);
  }

  /// Marks every subject in the batch as learned (entering them into the SRS).
  /// The whole batch is committed atomically, so a failed write never leaves
  /// the session half-introduced — [committed] only flips once it succeeds.
  Future<void> commit() async {
    if (state.committed) return;
    final controller = ref.read(progressControllerProvider.notifier);
    await controller.completeLessons(state.batch);
    state = state.copyWith(committed: true);
  }
}

final lessonSessionControllerProvider = AutoDisposeNotifierProvider<
    LessonSessionController, LessonSessionState>(LessonSessionController.new);
