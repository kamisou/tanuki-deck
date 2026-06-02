import '../../subjects/domain/subject.dart';
import '../domain/meaning_grader.dart';

/// Offline approximation of the LLM meaning grader.
///
/// It is NOT semantic — it can't know that "automobile" means "car". It accepts
/// an answer when, after normalisation, it equals an accepted meaning, contains
/// one as a whole word, is within a small edit distance (typo tolerance), or
/// maps to one through a tiny hand-rolled synonym table. This is enough to
/// exercise the review flow end-to-end; replace with the real LLM grader to get
/// true semantic grading.
class StubMeaningGrader implements MeaningGrader {
  const StubMeaningGrader();

  @override
  Future<MeaningGrade> grade({
    required Subject subject,
    required String answer,
  }) async {
    final input = _normalize(answer);
    if (input.isEmpty) {
      return const MeaningGrade(
        accepted: false,
        confidence: 1,
        feedback: 'Type a meaning.',
      );
    }

    final accepted = subject.meanings.map(_normalize).toList();
    final inputWords = input.split(' ').where((w) => w.isNotEmpty).toSet();

    for (final target in accepted) {
      // Exact match.
      if (input == target) {
        return const MeaningGrade(accepted: true, confidence: 1);
      }
      // Whole-word containment ("a person" contains "person").
      final targetWords = target.split(' ');
      if (targetWords.every(inputWords.contains)) {
        return const MeaningGrade(accepted: true, confidence: 0.9);
      }
      // Synonym mapping (simulated semantics).
      if (_synonyms[input]?.contains(target) ?? false) {
        return const MeaningGrade(accepted: true, confidence: 0.85);
      }
      // Typo tolerance for single-word answers.
      if (!input.contains(' ') && !target.contains(' ')) {
        final distance = _levenshtein(input, target);
        final tolerance = target.length <= 4 ? 1 : 2;
        if (distance <= tolerance) {
          return MeaningGrade(
            accepted: true,
            confidence: 0.7,
            feedback: 'Close enough — the spelling is "${subject.primaryMeaning}".',
          );
        }
      }
    }

    return MeaningGrade(
      accepted: false,
      confidence: 0.8,
      feedback: 'Not quite. Expected something like "${subject.primaryMeaning}".',
    );
  }

  static String _normalize(String raw) => raw
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'^(to|the|a|an)\s+'), '')
      .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  /// A tiny synonym table standing in for semantic understanding.
  static const Map<String, Set<String>> _synonyms = {
    'automobile': {'car'},
    'auto': {'car'},
    'human': {'person'},
    'people': {'person'},
    'individual': {'person'},
    'large': {'big'},
    'huge': {'big'},
    'tiny': {'small', 'little'},
    'origin': {'book', 'origin'},
    'source': {'origin'},
    'cash': {'money'},
    'currency': {'money'},
    'flame': {'fire'},
    'mount': {'mountain'},
    'stream': {'river'},
    'adult': {'adult'},
    'grown up': {'adult'},
  };

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var previous = List<int>.generate(b.length + 1, (i) => i);
    var current = List<int>.filled(b.length + 1, 0);

    for (var i = 0; i < a.length; i++) {
      current[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a[i] == b[j] ? 0 : 1;
        current[j + 1] = [
          current[j] + 1,
          previous[j + 1] + 1,
          previous[j] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      final tmp = previous;
      previous = current;
      current = tmp;
    }
    return previous[b.length];
  }
}
