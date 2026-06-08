import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/subjects/data/subject_data_source.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject.dart';
import 'package:japanese_learning_app/features/subjects/domain/subject_repository.dart';

/// Records every fetch so the cache's "load once" behaviour can be asserted.
class _RecordingCatalogue implements SubjectDataSource {
  _RecordingCatalogue(this.all);
  final List<Subject> all;
  final List<List<int>> levelFetches = [];
  final List<List<int>> idFetches = [];

  @override
  Future<List<Subject>> fetchByLevels(Iterable<int> levels) async {
    levelFetches.add(levels.toList());
    return all.where((s) => levels.contains(s.level)).toList();
  }

  @override
  Future<List<Subject>> fetchByIds(Iterable<int> ids) async {
    idFetches.add(ids.toList());
    return all.where((s) => ids.contains(s.id)).toList();
  }

  @override
  Future<int> countSubjectsInLevel(int level) async =>
      all.where((s) => s.level == level).length;

  @override
  Future<int> countKanjiInLevel(int level) async =>
      all.where((s) => s.level == level && s.type == SubjectType.kanji).length;

  @override
  Future<int> maxLevel() async =>
      all.fold<int>(0, (a, s) => a > s.level ? a : s.level);
}

Subject _kanji(int id, int level) => Subject(
      id: id,
      type: SubjectType.kanji,
      level: level,
      characters: '字',
      meanings: const {'en': ['x']},
    );

void main() {
  final catalogue = [
    _kanji(1, 1),
    _kanji(2, 1),
    _kanji(3, 2),
  ];

  test('levelSubjects fetches a level at most once', () async {
    final source = _RecordingCatalogue(catalogue);
    final repo = SubjectRepository(source);

    final first = await repo.levelSubjects(1);
    final second = await repo.levelSubjects(1);

    expect(first.map((s) => s.id).toSet(), {1, 2});
    expect(second.map((s) => s.id).toSet(), {1, 2});
    expect(source.levelFetches, [
      [1]
    ], reason: 'second call should be served from cache');
  });

  test('subjectsByIds only fetches ids not already cached', () async {
    final source = _RecordingCatalogue(catalogue);
    final repo = SubjectRepository(source);

    await repo.subjectsByIds([1, 2]);
    await repo.subjectsByIds([2, 3]); // 2 is cached, only 3 is missing

    expect(source.idFetches, [
      [1, 2],
      [3],
    ]);
    expect(repo.cached(3)?.id, 3);
  });

  test('subjectsByIds returns cached subjects loaded via levelSubjects', () async {
    final source = _RecordingCatalogue(catalogue);
    final repo = SubjectRepository(source);

    await repo.levelSubjects(1); // caches 1 and 2
    final byId = await repo.subjectsByIds([1, 2]);

    expect(byId.map((s) => s.id), [1, 2]);
    expect(source.idFetches, isEmpty, reason: 'both already cached by level');
  });

  test('counts are memoised', () async {
    final source = _RecordingCatalogue(catalogue);
    final repo = SubjectRepository(source);

    expect(await repo.countKanjiInLevel(1), 2);
    expect(await repo.countSubjectsInLevel(1), 2);
    expect(await repo.maxLevel(), 2);
  });
}
