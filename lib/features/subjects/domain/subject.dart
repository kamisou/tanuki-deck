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
    this.meaningMnemonic = '',
    this.readingMnemonic = '',
  });

  final int id;
  final SubjectType type;

  /// 1-based level. Levels 1–3 are free; later levels are subscription-gated.
  final int level;

  /// The displayed character(s): e.g. `一` or `日本`.
  final String characters;

  /// Accepted English meanings, primary first. These seed the stub grader and
  /// act as a fallback/hint; the real grader judges semantics via an LLM.
  final List<String> meanings;

  /// Accepted readings as hiragana (vocabulary only). Empty for kanji.
  final List<String> readings;

  /// Component kanji [Subject.id]s for a vocabulary word — its prerequisites.
  final List<int> componentSubjectIds;

  /// Curated ordering used by the lesson planner to prioritise lessons.
  final int lessonPosition;

  final String meaningMnemonic;
  final String readingMnemonic;

  String get primaryMeaning => meanings.isNotEmpty ? meanings.first : '';

  /// Whether this subject is quizzed on its reading (vocabulary only).
  bool get quizzesReading =>
      type == SubjectType.vocabulary && readings.isNotEmpty;

  @override
  List<Object?> get props => [id];
}
