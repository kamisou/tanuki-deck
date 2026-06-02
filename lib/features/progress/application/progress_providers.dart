import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/progress_local_data_source.dart';
import '../data/progress_sync_data_source.dart';
import '../domain/progress_repository.dart';

/// Local store for progress. Override to swap in persistent storage.
final progressLocalDataSourceProvider = Provider<ProgressLocalDataSource>((ref) {
  return InMemoryProgressLocalDataSource();
});

/// Remote sync target. Override to swap in the Firebase implementation.
final progressSyncDataSourceProvider = Provider<ProgressSyncDataSource>((ref) {
  return NoopProgressSyncDataSource();
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(
    ref.watch(progressLocalDataSourceProvider),
    ref.watch(progressSyncDataSourceProvider),
  );
});
