import '../domain/subject.dart';
import 'subject_data_source.dart';

/// In-memory seed catalogue used until a real backend (Firebase) is wired up.
///
/// The data is deliberately small but internally consistent: every vocabulary
/// word's [Subject.componentSubjectIds] reference kanji that exist in an
/// equal-or-lower level, so prerequisite gating and level unlocks behave
/// realistically. Levels 1–3 are free; level 4 exercises the paywall.
class StubSubjectDataSource implements SubjectDataSource {
  StubSubjectDataSource();

  static final List<Subject> _catalogue = _buildCatalogue();

  @override
  Future<List<Subject>> fetchAll() async => List.unmodifiable(_catalogue);

  @override
  Future<int> maxLevel() async =>
      _catalogue.map((s) => s.level).reduce((a, b) => a > b ? a : b);

  static List<Subject> _buildCatalogue() {
    var pos = 0;
    int next() => ++pos;

    Subject kanji(
      int id,
      int level,
      String char,
      List<String> meanings,
    ) =>
        Subject(
          id: id,
          type: SubjectType.kanji,
          level: level,
          characters: char,
          meanings: meanings,
          lessonPosition: next(),
        );

    Subject vocab(
      int id,
      int level,
      String word,
      List<String> meanings,
      List<String> readings,
      List<int> components,
    ) =>
        Subject(
          id: id,
          type: SubjectType.vocabulary,
          level: level,
          characters: word,
          meanings: meanings,
          readings: readings,
          componentSubjectIds: components,
          lessonPosition: next(),
        );

    return [
      // ---------------- Level 1 ----------------
      kanji(1, 1, '一', ['one']),
      kanji(2, 1, '二', ['two']),
      kanji(3, 1, '三', ['three']),
      kanji(4, 1, '人', ['person']),
      kanji(5, 1, '日', ['sun', 'day']),
      kanji(6, 1, '本', ['book', 'origin']),
      vocab(101, 1, '一つ', ['one thing', 'one'], ['ひとつ'], [1]),
      vocab(102, 1, '二つ', ['two things', 'two'], ['ふたつ'], [2]),
      vocab(103, 1, '一人', ['one person', 'alone'], ['ひとり'], [1, 4]),
      vocab(104, 1, '二人', ['two people'], ['ふたり'], [2, 4]),
      vocab(105, 1, '日本', ['japan'], ['にほん', 'にっぽん'], [5, 6]),
      vocab(106, 1, '本', ['book'], ['ほん'], [6]),

      // ---------------- Level 2 ----------------
      kanji(7, 2, '大', ['big', 'large']),
      kanji(8, 2, '小', ['small', 'little']),
      kanji(9, 2, '山', ['mountain']),
      kanji(10, 2, '川', ['river']),
      kanji(11, 2, '水', ['water']),
      vocab(107, 2, '大きい', ['big', 'large'], ['おおきい'], [7]),
      vocab(108, 2, '小さい', ['small', 'little'], ['ちいさい'], [8]),
      vocab(109, 2, '山', ['mountain'], ['やま'], [9]),
      vocab(110, 2, '川', ['river'], ['かわ'], [10]),
      vocab(111, 2, '水', ['water'], ['みず'], [11]),
      vocab(112, 2, '大人', ['adult'], ['おとな'], [7, 4]),

      // ---------------- Level 3 ----------------
      kanji(12, 3, '火', ['fire']),
      kanji(13, 3, '月', ['moon', 'month']),
      kanji(14, 3, '木', ['tree', 'wood']),
      kanji(15, 3, '金', ['gold', 'money']),
      kanji(16, 3, '土', ['earth', 'soil']),
      vocab(113, 3, '火', ['fire'], ['ひ'], [12]),
      vocab(114, 3, '月', ['moon'], ['つき'], [13]),
      vocab(115, 3, '木', ['tree'], ['き'], [14]),
      vocab(116, 3, '火山', ['volcano'], ['かざん'], [12, 9]),
      vocab(117, 3, '一月', ['january'], ['いちがつ'], [1, 13]),

      // ---------------- Level 4 (subscription-gated) ----------------
      kanji(17, 4, '年', ['year']),
      kanji(18, 4, '時', ['time', 'hour']),
      kanji(19, 4, '何', ['what']),
      kanji(20, 4, '今', ['now']),
      vocab(118, 4, '今', ['now'], ['いま'], [20]),
      vocab(119, 4, '今日', ['today'], ['きょう'], [20, 5]),
      vocab(120, 4, '何', ['what'], ['なに', 'なん'], [19]),
      vocab(121, 4, '一年', ['one year'], ['いちねん'], [1, 17]),
    ];
  }
}
