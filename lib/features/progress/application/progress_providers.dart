import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/firestore_progress_sync_data_source.dart';
import '../data/progress_local_data_source.dart';
import '../data/progress_sync_data_source.dart';
import '../domain/progress_repository.dart';

/// Local store for progress. Override to swap in persistent storage.
final progressLocalDataSourceProvider = Provider<ProgressLocalDataSource>((ref) {
  return InMemoryProgressLocalDataSource();
});

/// The signed-in user's id, or null when unauthenticated. Tracks Firebase Auth
/// state, so remote sync activates as soon as a user signs in (or in/out).
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.uid;
});

/// Remote sync target. Uses Firestore (scoped to the signed-in user) when a user
/// id is available, otherwise a no-op so the app stays fully functional
/// offline/unauthenticated.
final progressSyncDataSourceProvider = Provider<ProgressSyncDataSource>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return NoopProgressSyncDataSource();
  return FirestoreProgressSyncDataSource(ref.watch(firestoreProvider), userId);
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(
    ref.watch(progressLocalDataSourceProvider),
    ref.watch(progressSyncDataSourceProvider),
  );
});
