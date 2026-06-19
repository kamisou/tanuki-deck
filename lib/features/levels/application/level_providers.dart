import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';
import '../../subscription/application/subscription_providers.dart';

/// A level's headline numbers for the Levels tab — counts and progress, but
/// **not** the subject documents themselves. Counts come from catalogue
/// aggregates and the in-memory progress map, so the whole list renders without
/// reading any subject docs; a card loads its subjects (via
/// [levelSubjectsProvider]) only when it is expanded.
class LevelSummary {
  const LevelSummary({
    required this.level,
    required this.kanjiCount,
    required this.vocabCount,
    required this.unlocked,
    required this.isCurrent,
    required this.guruedKanji,
    required this.guruedItems,
    required this.isPaywalled,
  });

  final int level;
  final int kanjiCount;
  final int vocabCount;

  /// Reachable through SRS progression (Guru-ing the previous level's kanji).
  final bool unlocked;

  /// The level the learner is actively working through.
  final bool isCurrent;

  /// Kanji at Guru+ — this is the *unlock* condition for the next level.
  final int guruedKanji;
  int get totalKanji => kanjiCount;

  /// Kanji *and* vocabulary at Guru+ — full mastery of the level.
  final int guruedItems;
  int get totalItems => kanjiCount + vocabCount;

  /// True when this level is beyond the free-tier cap and requires a subscription.
  final bool isPaywalled;
}

/// Progress toward fully mastering the current level: how many of its kanji and
/// vocabulary have reached Guru. Drives the dashboard's level ring.
class LevelProgress {
  const LevelProgress({
    required this.currentLevel,
    required this.guruedItems,
    required this.totalItems,
  });

  final int currentLevel;
  final int guruedItems;
  final int totalItems;

  int get nextLevel => currentLevel + 1;
  double get fraction => totalItems == 0 ? 0 : guruedItems / totalItems;
}

Map<int, ReviewState> _progress(Ref ref) =>
    ref.watch(progressControllerProvider).valueOrNull ?? const {};

/// All levels in the catalogue, ascending, with progress + gating — counts only.
final levelSummariesProvider = FutureProvider<List<LevelSummary>>((ref) async {
  final progress = _progress(ref);
  final repo = ref.watch(subjectRepositoryProvider);
  final maxLevel = await ref.watch(maxLevelProvider.future);
  final unlockedLevel = await ref.watch(unlockedLevelProvider.future);
  final cap = ref.watch(effectiveLevelCapProvider);

  // Fetch every level's aggregate counts in parallel so the tab opens in one
  // round-trip rather than maxLevel sequential queries.
  final levels = [for (var l = 1; l <= maxLevel; l++) l];
  final kanjiCounts = await Future.wait(levels.map(repo.countKanjiInLevel));
  final totalCounts = await Future.wait(levels.map(repo.countSubjectsInLevel));

  int guruedKanji(int level) => progress.values
      .where((s) =>
          s.level == level && s.type == SubjectType.kanji && s.isPassed)
      .length;
  int guruedItems(int level) =>
      progress.values.where((s) => s.level == level && s.isPassed).length;

  return [
    for (var i = 0; i < levels.length; i++)
      LevelSummary(
        level: levels[i],
        kanjiCount: kanjiCounts[i],
        vocabCount: totalCounts[i] - kanjiCounts[i],
        unlocked: levels[i] <= unlockedLevel,
        isCurrent: levels[i] == unlockedLevel,
        guruedKanji: guruedKanji(levels[i]),
        guruedItems: guruedItems(levels[i]),
        isPaywalled: cap != null && levels[i] > cap,
      ),
  ];
});

/// Progress through the current level's kanji *and* vocabulary, for the
/// dashboard ring.
final currentLevelProgressProvider = FutureProvider<LevelProgress>((ref) async {
  final summaries = await ref.watch(levelSummariesProvider.future);
  final currentLevel = await ref.watch(unlockedLevelProvider.future);
  final current = summaries.where((s) => s.level == currentLevel).firstOrNull;
  return LevelProgress(
    currentLevel: currentLevel,
    guruedItems: current?.guruedItems ?? 0,
    totalItems: current?.totalItems ?? 0,
  );
});
