import 'package:equatable/equatable.dart';

enum SubjectType { kanji, vocabulary }

/// A learnable item: a single kanji or a vocabulary word.
///
/// Per the product spec, **kanji are quizzed on meaning only**, while
/// **vocabulary is quizzed on meaning *and* reading (furigana)**. Readings are
/// therefore only populated for vocabulary, and only the most common reading(s)
/// are stored (no separate kun/on distinction is surfaced to the learner).
class Subject extends Equatable {
  const Subject({
    required this.id,
    required this.type,
    required this.level,
    required this.characters,
    required this.meanings,
    required this.lessonPosition,
    this.readings = const [],
    this.componentSubjectIds = const [],
  });

  final int id;
  final SubjectType type;

  /// 1-based level. Levels 1–3 are free; later levels are subscription-gated.
  final int level;

  /// The displayed character(s): e.g. `一` or `日本`.
  final String characters;

  /// Accepted meanings keyed by Unicode language identifier (no region), e.g.
  /// `{'en': ['person'], 'pt': ['pessoa']}` — primary meaning first per list.
  /// These seed the fast-path grader and act as a fallback/hint; the real grader
  /// judges semantics via an LLM. Resolve a list with [meaningsFor].
  final Map<String, List<String>> meanings;

  /// Accepted readings as hiragana (vocabulary only). Empty for kanji.
  final List<String> readings;

  /// Component kanji [Subject.id]s for a vocabulary word — its prerequisites.
  final List<int> componentSubjectIds;

  /// Curated ordering used by the lesson planner to prioritise lessons.
  final int lessonPosition;

  /// Accepted meanings for [lang], falling back to `'en'` then any available
  /// language. Empty only if the subject has no meanings at all.
  List<String> meaningsFor(String lang) {
    final exact = meanings[lang];
    if (exact != null && exact.isNotEmpty) return exact;
    final en = meanings['en'];
    if (en != null && en.isNotEmpty) return en;
    for (final list in meanings.values) {
      if (list.isNotEmpty) return list;
    }
    return const [];
  }

  /// The first accepted meaning for [lang] under the same fallback chain, or ''.
  String primaryMeaningFor(String lang) {
    final list = meaningsFor(lang);
    return list.isNotEmpty ? list.first : '';
  }

  /// Whether this subject is quizzed on its reading (vocabulary only).
  bool get quizzesReading =>
      type == SubjectType.vocabulary && readings.isNotEmpty;

  @override
  List<Object?> get props => [id];
}
