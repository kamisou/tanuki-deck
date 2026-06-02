import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../progress/application/progress_controller.dart';
import '../../subjects/domain/subject.dart';
import 'lesson_providers.dart';

/// Number of new subjects introduced per lesson batch.
const int kLessonBatchSize = 5;

class LessonSessionState {
  const LessonSessionState({
    required this.batch,
    required this.index,
    required this.committed,
  });

  /// The subjects being introduced this session, in curated order.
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
/// readings, mnemonics) and commits them into the SRS when finished.
class LessonSessionController extends AutoDisposeNotifier<LessonSessionState> {
  @override
  LessonSessionState build() {
    final available = ref.read(availableLessonsProvider);
    final batch = available.take(kLessonBatchSize).toList();
    return LessonSessionState(batch: batch, index: 0, committed: false);
  }

  void next() {
    if (!state.isLast) state = state.copyWith(index: state.index + 1);
  }

  void previous() {
    if (state.index > 0) state = state.copyWith(index: state.index - 1);
  }

  /// Marks every subject in the batch as learned (entering them into the SRS).
  Future<void> commit() async {
    if (state.committed) return;
    final controller = ref.read(progressControllerProvider.notifier);
    for (final subject in state.batch) {
      await controller.completeLesson(subject.id);
    }
    state = state.copyWith(committed: true);
  }
}

final lessonSessionControllerProvider = AutoDisposeNotifierProvider<
    LessonSessionController, LessonSessionState>(LessonSessionController.new);
