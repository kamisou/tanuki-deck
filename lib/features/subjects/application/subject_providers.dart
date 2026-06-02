import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_providers.dart';
import '../data/firestore_subject_data_source.dart';
import '../data/subject_data_source.dart';
import '../domain/subject.dart';
import '../domain/subject_repository.dart';

/// The catalogue data source. Backed by Cloud Firestore; override in
/// `ProviderScope` with [StubSubjectDataSource] to run fully offline or in tests.
final subjectDataSourceProvider = Provider<SubjectDataSource>((ref) {
  return FirestoreSubjectDataSource(ref.watch(firestoreProvider));
});

final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  return SubjectRepository(ref.watch(subjectDataSourceProvider));
});

/// All subjects in the catalogue.
final allSubjectsProvider = FutureProvider<List<Subject>>((ref) async {
  return ref.watch(subjectRepositoryProvider).getAll();
});

/// The highest level present in the catalogue.
final maxLevelProvider = FutureProvider<int>((ref) async {
  return ref.watch(subjectRepositoryProvider).maxLevel();
});
