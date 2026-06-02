import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/firestore_progress_sync_data_source.dart';
import '../data/progress_sync_data_source.dart';
import '../domain/progress_repository.dart';

/// The signed-in user's id, or null when unauthenticated. Tracks Firebase Auth
/// state, so remote sync activates as soon as a user signs in (and the
/// repository is rebuilt for the new account on every sign-in/out).
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.uid;
});

/// Remote sync target — the single source of truth for progress. Uses Firestore
/// (scoped to the signed-in user) when a user id is available, otherwise a no-op
/// while unauthenticated.
final progressSyncDataSourceProvider = Provider<ProgressSyncDataSource>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return NoopProgressSyncDataSource();
  return FirestoreProgressSyncDataSource(ref.watch(firestoreProvider), userId);
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.watch(progressSyncDataSourceProvider));
});
