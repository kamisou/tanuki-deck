import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';
import '../domain/lesson_planner.dart';

final lessonPlannerProvider = Provider<LessonPlanner>((ref) {
  return const LessonPlanner();
});

/// Convenience: the loaded catalogue, or empty while loading.
List<Subject> _subjects(Ref ref) =>
    ref.watch(allSubjectsProvider).valueOrNull ?? const [];

/// Convenience: the loaded progress map, or empty while loading.
Map<int, ReviewState> _progress(Ref ref) =>
    ref.watch(progressControllerProvider).valueOrNull ?? const {};

/// Highest level unlocked through progression.
final unlockedLevelProvider = Provider<int>((ref) {
  return ref
      .watch(lessonPlannerProvider)
      .unlockedLevel(_subjects(ref), _progress(ref));
});

/// Lessons the learner can start right now, ordered by curated position.
final availableLessonsProvider = Provider<List<Subject>>((ref) {
  return ref.watch(lessonPlannerProvider).availableLessons(
        all: _subjects(ref),
        progress: _progress(ref),
      );
});
