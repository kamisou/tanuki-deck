import '../data/subject_data_source.dart';
import 'subject.dart';

/// Reads the subject catalogue through a [SubjectDataSource] and offers cached,
/// indexed lookups. The data source is the swappable seam (stub today, Firebase
/// later); this repository stays the same.
class SubjectRepository {
  SubjectRepository(this._dataSource);

  final SubjectDataSource _dataSource;

  List<Subject>? _cache;

  Future<List<Subject>> getAll() async {
    return _cache ??= await _dataSource.fetchAll();
  }

  Future<int> maxLevel() => _dataSource.maxLevel();
}
