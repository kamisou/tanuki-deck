import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/lessons/domain/lesson_planner.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  const planner = LessonPlanner();
  final now = DateTime(2026, 6);

  const k1 = Subject(
    id: 1,
    type: SubjectType.kanji,
    level: 1,
    characters: '人',
    meanings: {'en': ['person']},
    lessonPosition: 1,
  );
  const v1 = Subject(
    id: 101,
    type: SubjectType.vocabulary,
    level: 1,
    characters: '一人',
    meanings: {'en': ['one person']},
    readings: ['ひとり'],
    componentSubjectIds: [1],
    lessonPosition: 2,
  );
  const k2 = Subject(
    id: 2,
    type: SubjectType.kanji,
    level: 2,
    characters: '大',
    meanings: {'en': ['big']},
    lessonPosition: 3,
  );
  const all = [k1, v1, k2];

  ReviewState state(int id, SrsStage stage) =>
      ReviewState(subjectId: id, stage: stage, startedAt: DateTime(2026, 5));

  group('prerequisite gating', () {
    test('vocabulary is locked until its component kanji is learned', () {
      final lessons = planner.availableLessons(
        all: all,
        progress: const {},
        maxAccessibleLevel: 3,
      );
      expect(lessons.map((s) => s.id), [1]); // only the kanji
    });

    test('vocabulary unlocks once the kanji is learned', () {
      final lessons = planner.availableLessons(
        all: all,
        progress: {1: state(1, SrsStage.apprentice1)},
        maxAccessibleLevel: 3,
      );
      expect(lessons.map((s) => s.id), [101]);
    });
  });

  group('level unlock', () {
    test('next level is locked until all kanji in the level are Guru+', () {
      expect(
        planner.unlockedLevel(all, {1: state(1, SrsStage.apprentice4)}),
        1,
      );
    });

    test('guru-ing the level kanji unlocks the next level', () {
      final progress = {1: state(1, SrsStage.guru1)};
      expect(planner.unlockedLevel(all, progress), 2);
      final lessons = planner.availableLessons(
        all: all,
        progress: progress,
        maxAccessibleLevel: 3,
      );
      // Curated order: vocab (pos 2) then the newly-unlocked level-2 kanji (pos 3).
      expect(lessons.map((s) => s.id), [101, 2]);
    });
  });

  group('subscription gating', () {
    test('levels beyond the accessible max are excluded', () {
      final progress = {1: state(1, SrsStage.guru1)};
      final lessons = planner.availableLessons(
        all: all,
        progress: progress,
        maxAccessibleLevel: 1, // free tier capped at level 1
      );
      expect(lessons.map((s) => s.id), [101]); // k2 (level 2) excluded
    });
  });

  group('due reviews', () {
    test('returns only items whose availableAt has passed', () {
      final progress = {
        1: state(1, SrsStage.apprentice1)
            .copyWith(availableAt: now.subtract(const Duration(hours: 1))),
        101: state(101, SrsStage.apprentice1)
            .copyWith(availableAt: now.add(const Duration(hours: 1))),
      };
      final due = planner.dueReviews(all: all, progress: progress, now: now);
      expect(due.map((s) => s.id), [1]);
    });
  });
}
