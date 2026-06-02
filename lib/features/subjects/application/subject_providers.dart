import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/stub_subject_data_source.dart';
import '../data/subject_data_source.dart';
import '../domain/subject.dart';
import '../domain/subject_repository.dart';

/// The catalogue data source. Override this in `ProviderScope` to swap the stub
/// for a Firebase-backed implementation later.
final subjectDataSourceProvider = Provider<SubjectDataSource>((ref) {
  return StubSubjectDataSource();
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
