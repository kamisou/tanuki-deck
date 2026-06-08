import '../data/subject_data_source.dart';
import 'subject.dart';

/// Reads the subject catalogue through a [SubjectDataSource] and offers cached,
/// indexed lookups. The data source is the swappable seam (Firestore in
/// production, a mock in tests); this repository stays the same.
///
/// The catalogue is fetched in slices — a level at a time, or a set of ids for a
/// session batch — and accumulated in [_byId], so any given level or document is
/// read at most once per session. There is no "load everything" path: callers
/// ask for exactly the slice they need.
class SubjectRepository {
  SubjectRepository(this._dataSource);

  final SubjectDataSource _dataSource;

  final Map<int, Subject> _byId = {};
  final Set<int> _loadedLevels = {};
  final Map<int, int> _levelCounts = {};
  final Map<int, int> _levelKanjiCounts = {};
  int? _maxLevel;

  /// All subjects in [level], cached after the first load.
  Future<List<Subject>> levelSubjects(int level) async {
    if (!_loadedLevels.contains(level)) {
      final fetched = await _dataSource.fetchByLevels([level]);
      for (final s in fetched) {
        _byId[s.id] = s;
      }
      _loadedLevels.add(level);
    }
    return [for (final s in _byId.values) if (s.level == level) s];
  }

  /// The subjects with [ids], fetching only those not already cached.
  Future<List<Subject>> subjectsByIds(Iterable<int> ids) async {
    final missing = ids.toSet()..removeWhere(_byId.containsKey);
    if (missing.isNotEmpty) {
      final fetched = await _dataSource.fetchByIds(missing);
      for (final s in fetched) {
        _byId[s.id] = s;
      }
    }
    return [
      for (final id in ids)
        if (_byId[id] != null) _byId[id]!,
    ];
  }

  /// A cached subject, or null if it has not been loaded yet.
  Subject? cached(int id) => _byId[id];

  Future<int> countSubjectsInLevel(int level) async =>
      _levelCounts[level] ??= await _dataSource.countSubjectsInLevel(level);

  Future<int> countKanjiInLevel(int level) async =>
      _levelKanjiCounts[level] ??= await _dataSource.countKanjiInLevel(level);

  Future<int> maxLevel() async => _maxLevel ??= await _dataSource.maxLevel();
}
