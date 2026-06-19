import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/srs/srs_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../../subscription/application/subscription_providers.dart';

/// Ids of subjects due for review now, soonest-due first.
///
/// Derived from the in-memory progress map (which carries each item's
/// `availableAt`), so it needs no catalogue read — the heavy subject content is
/// fetched in windows by the review session as the learner works through them.
///
/// Subjects in levels beyond the subscription cap are excluded — their progress
/// is preserved but they don't appear in the review queue while unsubscribed.
final dueReviewIdsProvider = Provider<List<int>>((ref) {
  final progress =
      ref.watch(progressControllerProvider).valueOrNull ?? const <int, ReviewState>{};
  final now = ref.watch(clockProvider)();
  final cap = ref.watch(effectiveLevelCapProvider);

  final due = progress.values
      .where((s) => s.isDue(now) && (cap == null || s.level <= cap))
      .toList()
    ..sort((a, b) => a.availableAt!.compareTo(b.availableAt!));
  return [for (final s in due) s.subjectId];
});

/// How many reviews are due now (dashboard headline).
final dueReviewCountProvider = Provider<int>((ref) {
  return ref.watch(dueReviewIdsProvider).length;
});
