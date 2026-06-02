import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/srs/srs_providers.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subjects/application/subject_providers.dart';
import '../../subjects/domain/subject.dart';

/// Subjects currently due for review, soonest-due first.
final dueReviewsProvider = Provider<List<Subject>>((ref) {
  final subjects = ref.watch(allSubjectsProvider).valueOrNull ?? const [];
  final progress =
      ref.watch(progressControllerProvider).valueOrNull ?? const <int, ReviewState>{};
  final now = ref.watch(clockProvider)();
  return ref.watch(lessonPlannerProvider).dueReviews(
        all: subjects,
        progress: progress,
        now: now,
      );
});
