import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../../../core/srs/srs_providers.dart';
import '../../progress/application/progress_providers.dart';
import '../data/activity_data_source.dart';
import '../data/firestore_activity_data_source.dart';
import '../domain/activity_repository.dart';
import '../domain/activity_stats.dart';
import 'activity_controller.dart';

/// Remote activity store — Firestore scoped to the signed-in user, or a no-op
/// while unauthenticated. Mirrors [progressSyncDataSourceProvider].
final activityDataSourceProvider = Provider<ActivityDataSource>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return NoopActivityDataSource();
  return FirestoreActivityDataSource(ref.watch(firestoreProvider), userId);
});

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return ActivityRepository(ref.watch(activityDataSourceProvider));
});

/// Current review streak in days. Degrades to 0 while activity loads/fails.
final currentStreakProvider = Provider<int>((ref) {
  final byDay = ref.watch(activityControllerProvider).valueOrNull ?? const {};
  return ActivityStats.currentStreak(byDay, ref.watch(clockProvider)());
});

/// The current Monday→Sunday week of review counts for the dashboard chart.
final weekActivityProvider = Provider<WeekActivity>((ref) {
  final byDay = ref.watch(activityControllerProvider).valueOrNull ?? const {};
  return ActivityStats.currentWeek(byDay, ref.watch(clockProvider)());
});
