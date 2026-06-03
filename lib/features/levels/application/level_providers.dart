import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';
import '../../subscription/application/subscription_providers.dart';
import '../../subscription/domain/subscription.dart';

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

  final int guruedKanji;
  int get totalKanji => kanji.length;

  /// True when this level sits behind the paywall (a Tanuki Pro level).
  bool get isPro => !accessible;
}

/// Progress toward unlocking the next level: how many of the current level's
/// kanji have reached Guru. Drives the dashboard's level ring.
class LevelProgress {
  const LevelProgress({
    required this.currentLevel,
    required this.guruedKanji,
    required this.totalKanji,
  });

  final int currentLevel;
  final int guruedKanji;
  final int totalKanji;

  int get nextLevel => currentLevel + 1;
  double get fraction => totalKanji == 0 ? 0 : guruedKanji / totalKanji;
}

List<Subject> _subjects(Ref ref) =>
    ref.watch(allSubjectsProvider).valueOrNull ?? const [];

Map<int, ReviewState> _progress(Ref ref) =>
    ref.watch(progressControllerProvider).valueOrNull ?? const {};

int _maxAccessibleLevel(Ref ref) =>
    ref.watch(subscriptionControllerProvider).valueOrNull?.maxAccessibleLevel ??
    kFreeMaxLevel;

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
          ..sort((a, b) => a.lessonPosition.compareTo(b.lessonPosition));
        final vocab = subjects
            .where((s) => s.level == level && s.type == SubjectType.vocabulary)
            .toList()
          ..sort((a, b) => a.lessonPosition.compareTo(b.lessonPosition));
        return LevelSummary(
          level: level,
          kanji: kanji,
          vocabulary: vocab,
          unlocked: level <= unlockedLevel,
          accessible: level <= maxAccessible,
          isCurrent: level == unlockedLevel,
          guruedKanji: kanji.where(passed).length,
        );
      }(),
  ];
});

/// Progress through the current level's kanji, for the dashboard ring.
final currentLevelProgressProvider = Provider<LevelProgress>((ref) {
  final summaries = ref.watch(levelSummariesProvider);
  final currentLevel = ref.watch(unlockedLevelProvider);
  final current = summaries.where((s) => s.level == currentLevel).firstOrNull;
  return LevelProgress(
    currentLevel: currentLevel,
    guruedKanji: current?.guruedKanji ?? 0,
    totalKanji: current?.totalKanji ?? 0,
  );
});
