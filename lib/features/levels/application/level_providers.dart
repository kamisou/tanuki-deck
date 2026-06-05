import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/remote_config.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';
import '../../subscription/application/subscription_providers.dart';

/// Everything the Levels screen needs to render one level: its subjects, how
/// far through it the learner is, and whether it's unlocked / subscription-gated.
class LevelSummary {
  const LevelSummary({
    required this.level,
    required this.kanji,
    required this.vocabulary,
    required this.unlocked,
    required this.accessible,
    required this.isCurrent,
    required this.guruedKanji,
    required this.guruedItems,
  });

  final int level;
  final List<Subject> kanji;
  final List<Subject> vocabulary;

  /// Reachable through progression (Guru-ing the previous level's kanji).
  final bool unlocked;

  /// Within the learner's subscription tier (free levels or active sub).
  final bool accessible;

  /// The level the learner is actively working through.
  final bool isCurrent;

  /// Kanji at Guru+ — this is the *unlock* condition for the next level.
  final int guruedKanji;
  int get totalKanji => kanji.length;

  /// Kanji *and* vocabulary at Guru+ — full mastery of the level.
  final int guruedItems;
  int get totalItems => kanji.length + vocabulary.length;

  /// True when this level sits behind the paywall (a Tanuki Pro level).
  bool get isPro => !accessible;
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

List<Subject> _subjects(Ref ref) =>
    ref.watch(allSubjectsProvider).valueOrNull ?? const [];

Map<int, ReviewState> _progress(Ref ref) =>
    ref.watch(progressControllerProvider).valueOrNull ?? const {};

int _maxAccessibleLevel(Ref ref) {
  final freeMaxLevel = ref.watch(appConfigProvider).freeMaxLevel;
  final status = ref.watch(subscriptionControllerProvider).valueOrNull;
  return status?.maxAccessibleLevel(freeMaxLevel) ?? freeMaxLevel;
}

/// All levels defined in the catalogue, ascending, with progress + gating.
final levelSummariesProvider = Provider<List<LevelSummary>>((ref) {
  final subjects = _subjects(ref);
  final progress = _progress(ref);
  final unlockedLevel = ref.watch(unlockedLevelProvider);
  final maxAccessible = _maxAccessibleLevel(ref);

  final levels = subjects.map((s) => s.level).toSet().toList()..sort();
  bool passed(Subject s) => progress[s.id]?.isPassed ?? false;

  return [
    for (final level in levels)
      () {
        final kanji = subjects
            .where((s) => s.level == level && s.type == SubjectType.kanji)
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        final vocab = subjects
            .where((s) => s.level == level && s.type == SubjectType.vocabulary)
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        return LevelSummary(
          level: level,
          kanji: kanji,
          vocabulary: vocab,
          unlocked: level <= unlockedLevel,
          accessible: level <= maxAccessible,
          isCurrent: level == unlockedLevel,
          guruedKanji: kanji.where(passed).length,
          guruedItems: kanji.where(passed).length + vocab.where(passed).length,
        );
      }(),
  ];
});

/// Progress through the current level's kanji *and* vocabulary, for the
/// dashboard ring.
final currentLevelProgressProvider = Provider<LevelProgress>((ref) {
  final summaries = ref.watch(levelSummariesProvider);
  final currentLevel = ref.watch(unlockedLevelProvider);
  final current = summaries.where((s) => s.level == currentLevel).firstOrNull;
  return LevelProgress(
    currentLevel: currentLevel,
    guruedItems: current?.guruedItems ?? 0,
    totalItems: current?.totalItems ?? 0,
  );
});
