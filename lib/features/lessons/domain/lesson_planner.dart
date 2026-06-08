import '../../progress/domain/review_state.dart';
import '../../subjects/domain/subject.dart';

/// Pure planning logic over the catalogue and the learner's progress. No I/O —
/// fully unit-testable.
///
/// Rules (from the product spec):
///  - **Level unlock:** Guru-ing *all kanji* in a level unlocks the next level.
///  - **Prerequisite gating:** a vocabulary word is locked until all of its
///    component kanji have been learned (lesson completed).
///  - **Prioritisation:** available lessons are ordered by level, then by
///    their catalogue order ([Subject.id]) within a level.
class LessonPlanner {
  const LessonPlanner();

  /// The highest level the learner has unlocked through progression. Level 1 is
  /// always unlocked.
  int unlockedLevel(List<Subject> all, Map<int, ReviewState> progress) {
    var level = 1;
    while (true) {
      final kanji = all
          .where((s) => s.type == SubjectType.kanji && s.level == level)
          .toList();
      if (kanji.isEmpty) break;
      final allGurued = kanji.every((k) {
        final state = progress[k.id];
        return state != null && state.isPassed;
      });
      if (!allGurued) break;
      level++;
    }
    return level;
  }

  bool _isLearned(int subjectId, Map<int, ReviewState> progress) =>
      progress.containsKey(subjectId);

  /// Whether a subject's prerequisites are satisfied (all component kanji
  /// learned). Kanji have no prerequisites here.
  bool prerequisitesMet(Subject subject, Map<int, ReviewState> progress) {
    return subject.componentSubjectIds
        .every((id) => _isLearned(id, progress));
  }

  /// Lessons the learner can start now: not yet learned, within the unlocked
  /// level, prerequisites met — ordered by curated position.
  ///
  /// [unlockedLevel] may be supplied when the caller has already computed the
  /// ceiling (e.g. from aggregates, when only a slice of the catalogue is
  /// loaded); otherwise it is derived from [all].
  List<Subject> availableLessons({
    required List<Subject> all,
    required Map<int, ReviewState> progress,
    int? unlockedLevel,
  }) {
    final ceiling = unlockedLevel ?? this.unlockedLevel(all, progress);

    final lessons = all.where((s) {
      if (_isLearned(s.id, progress)) return false;
      if (s.level > ceiling) return false;
      return prerequisitesMet(s, progress);
    }).toList()
      ..sort((a, b) {
        final byLevel = a.level.compareTo(b.level);
        return byLevel != 0 ? byLevel : a.id.compareTo(b.id);
      });
    return lessons;
  }

  /// Subjects due for review now, soonest-due first.
  List<Subject> dueReviews({
    required List<Subject> all,
    required Map<int, ReviewState> progress,
    required DateTime now,
  }) {
    final due = all.where((s) {
      final state = progress[s.id];
      return state != null && state.isDue(now);
    }).toList()
      ..sort((a, b) {
        final av = progress[a.id]!.availableAt!;
        final bv = progress[b.id]!.availableAt!;
        return av.compareTo(bv);
      });
    return due;
  }
}
