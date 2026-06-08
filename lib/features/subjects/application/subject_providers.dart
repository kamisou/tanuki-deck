import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/firestore_subject_data_source.dart';
import '../data/subject_data_source.dart';
import '../domain/subject.dart';
import '../domain/subject_repository.dart';

/// The catalogue data source. Backed by Cloud Firestore; override in
/// `ProviderScope` with a mock for tests.
final subjectDataSourceProvider = Provider<SubjectDataSource>((ref) {
  return FirestoreSubjectDataSource(ref.watch(firestoreProvider));
});

final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  return SubjectRepository(ref.watch(subjectDataSourceProvider));
});

/// The highest level present in the catalogue.
final maxLevelProvider = FutureProvider<int>((ref) {
  return ref.watch(subjectRepositoryProvider).maxLevel();
});

/// The subjects in a single level, loaded (and cached) on demand. The Levels tab
/// watches this per card so a level's grid is only read when its card expands.
final levelSubjectsProvider =
    FutureProvider.family<List<Subject>, int>((ref, level) {
  return ref.watch(subjectRepositoryProvider).levelSubjects(level);
});

/// The subjects with the given ids, loaded (and cached) on demand. Backs review
/// session windows, which fetch a handful of due subjects at a time.
final subjectsByIdsProvider =
    FutureProvider.family<List<Subject>, List<int>>((ref, ids) {
  return ref.watch(subjectRepositoryProvider).subjectsByIds(ids);
});
