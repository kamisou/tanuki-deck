import '../data/subject_data_source.dart';
import 'subject.dart';

/// Reads the subject catalogue through a [SubjectDataSource] and offers cached,
/// indexed lookups. The data source is the swappable seam (stub today, Firebase
/// later); this repository stays the same.
class SubjectRepository {
  SubjectRepository(this._dataSource);

  final SubjectDataSource _dataSource;

  List<Subject>? _cache;
  Map<int, Subject>? _byId;

  Future<List<Subject>> getAll() async {
    return _cache ??= await _dataSource.fetchAll();
  }

  Future<Map<int, Subject>> _index() async {
    if (_byId != null) return _byId!;
    final all = await getAll();
    return _byId = {for (final s in all) s.id: s};
  }

  Future<Subject?> getById(int id) async => (await _index())[id];

  Future<List<Subject>> getMany(Iterable<int> ids) async {
    final index = await _index();
    return [
      for (final id in ids)
        if (index[id] != null) index[id]!,
    ];
  }

  Future<List<Subject>> getByLevel(int level) async {
    final all = await getAll();
    return all.where((s) => s.level == level).toList();
  }

  Future<int> maxLevel() => _dataSource.maxLevel();
}
