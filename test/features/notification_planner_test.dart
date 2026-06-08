import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_stage.dart';
import 'package:japanese_learning_app/features/notifications/domain/notification_planner.dart';
import 'package:japanese_learning_app/features/notifications/domain/notification_settings.dart';
import 'package:japanese_learning_app/features/progress/domain/review_state.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';

void main() {
  const planner = NotificationPlanner();
  final now = DateTime(2026, 6, 1, 12);

  ReviewState state(
    int id, {
    DateTime? availableAt,
    SrsStage stage = SrsStage.apprentice1,
  }) =>
      ReviewState(
        subjectId: id,
        stage: stage,
        startedAt: DateTime(2026, 5),
        level: 1,
        type: SubjectType.kanji,
        availableAt: availableAt,
      );

  ReminderPlan? planOf(List<ReminderPlan> plans, ReminderKind kind) {
    for (final p in plans) {
      if (p.kind == kind) return p;
    }
    return null;
  }

  group('master switch', () {
    test('plans nothing when notifications are disabled', () {
      final plans = planner.plan(
        settings: const NotificationSettings(enabled: false),
        progress: [state(1, availableAt: now.add(const Duration(hours: 1)))],
        availableLessons: 5,
        now: now,
      );
      expect(plans, isEmpty);
    });
  });

  group('review reminders', () {
    test('fires at the next future due time with the count due by then', () {
      final plans = planner.plan(
        settings: NotificationSettings.defaults,
        progress: [
          state(1, availableAt: now.subtract(const Duration(hours: 2))), // due now
          state(2, availableAt: now.add(const Duration(hours: 1))), // next wave
          state(3, availableAt: now.add(const Duration(hours: 1))), // same wave
          state(4, availableAt: now.add(const Duration(hours: 5))), // later
        ],
        availableLessons: 0,
        now: now,
      );

      final reviews = planOf(plans, ReminderKind.reviews);
      expect(reviews, isNotNull);
      expect(reviews!.scheduledFor, now.add(const Duration(hours: 1)));
      // already-due (1) + the two releasing at the wave (2, 3) = 3.
      expect(reviews.count, 3);
    });

    test('no reminder when nothing is due in the future', () {
      final plans = planner.plan(
        settings: NotificationSettings.defaults,
        progress: [
          state(1, availableAt: now.subtract(const Duration(hours: 2))),
        ],
        availableLessons: 0,
        now: now,
      );
      expect(planOf(plans, ReminderKind.reviews), isNull);
    });

    test('ignores burned items', () {
      final plans = planner.plan(
        settings: NotificationSettings.defaults,
        progress: [
          state(1, stage: SrsStage.burned),
          state(2, availableAt: now.add(const Duration(hours: 3))),
        ],
        availableLessons: 0,
        now: now,
      );
      final reviews = planOf(plans, ReminderKind.reviews);
      expect(reviews!.count, 1);
      expect(reviews.scheduledFor, now.add(const Duration(hours: 3)));
    });

    test('skipped when reviews are toggled off', () {
      final plans = planner.plan(
        settings: const NotificationSettings(reviewsEnabled: false),
        progress: [state(1, availableAt: now.add(const Duration(hours: 1)))],
        availableLessons: 0,
        now: now,
      );
      expect(planOf(plans, ReminderKind.reviews), isNull);
    });
  });

  group('lesson reminders', () {
    test('nudges after the configured delay when lessons are waiting', () {
      const planner = NotificationPlanner(
        lessonsReminderDelay: Duration(hours: 12),
      );
      final plans = planner.plan(
        settings: NotificationSettings.defaults,
        progress: const [],
        availableLessons: 4,
        now: now,
      );
      final lessons = planOf(plans, ReminderKind.lessons);
      expect(lessons, isNotNull);
      expect(lessons!.scheduledFor, now.add(const Duration(hours: 12)));
      expect(lessons.count, 4);
    });

    test('no reminder when there are no available lessons', () {
      final plans = planner.plan(
        settings: NotificationSettings.defaults,
        progress: const [],
        availableLessons: 0,
        now: now,
      );
      expect(planOf(plans, ReminderKind.lessons), isNull);
    });

    test('skipped when lessons are toggled off', () {
      final plans = planner.plan(
        settings: const NotificationSettings(lessonsEnabled: false),
        progress: const [],
        availableLessons: 3,
        now: now,
      );
      expect(planOf(plans, ReminderKind.lessons), isNull);
    });
  });
}
