import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';
import '../../subscription/application/subscription_providers.dart';
import '../domain/lesson_planner.dart';

final lessonPlannerProvider = Provider<LessonPlanner>((ref) {
  return const LessonPlanner();
});

/// Convenience: the loaded progress map, or empty while loading.
Map<int, ReviewState> _progress(Ref ref) =>
    ref.watch(progressControllerProvider).valueOrNull ?? const {};

/// Highest level unlocked through progression, capped by the subscription tier.
///
/// Walks levels from 1 while every kanji in the level has been gurued. Total
/// kanji per level comes from a catalogue aggregate (no doc reads); the passed
/// count comes from the in-memory progress map (each state carries its level),
/// so this needs no subject documents loaded.
///
/// Non-subscribers are hard-capped at [effectiveLevelCapProvider] regardless of
/// SRS progress — they cannot advance beyond the free tier.
final unlockedLevelProvider = FutureProvider<int>((ref) async {
  final progress = _progress(ref);
  final repo = ref.watch(subjectRepositoryProvider);
  final cap = ref.watch(effectiveLevelCapProvider);

  var level = 1;
  while (true) {
    final total = await repo.countKanjiInLevel(level);
    if (total == 0) break;
    final passed = progress.values
        .where((s) =>
            s.level == level && s.type == SubjectType.kanji && s.isPassed)
        .length;
    if (passed < total) break;
    level++;
  }
  return cap != null ? level.clamp(1, cap) : level;
});

/// Lessons the learner can start right now, ordered by curated position.
///
/// Only levels that still have unlearned subjects are loaded — fully-learned
/// levels contribute no lessons, so their (heavy) subject docs are never read.
/// Prerequisite checks use the full progress map, so a vocab whose component
/// kanji live in an already-completed level still gate correctly.
final availableLessonsProvider = FutureProvider<List<Subject>>((ref) async {
  final progress = _progress(ref);
  final ceiling = await ref.watch(unlockedLevelProvider.future);
  final repo = ref.watch(subjectRepositoryProvider);

  final learnedPerLevel = <int, int>{};
  for (final s in progress.values) {
    learnedPerLevel[s.level] = (learnedPerLevel[s.level] ?? 0) + 1;
  }

  final subjects = <Subject>[];
  for (var level = 1; level <= ceiling; level++) {
    final total = await repo.countSubjectsInLevel(level);
    if ((learnedPerLevel[level] ?? 0) >= total) continue; // fully learned
    subjects.addAll(await repo.levelSubjects(level));
  }

  return ref.watch(lessonPlannerProvider).availableLessons(
        all: subjects,
        progress: progress,
        unlockedLevel: ceiling,
      );
});
