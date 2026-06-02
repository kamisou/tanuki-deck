import '../../../core/kana/kana.dart';
import '../../subjects/domain/subject.dart';

class ReadingGrade {
  const ReadingGrade({
    required this.accepted,
    required this.normalized,
  });

  final bool accepted;

  /// The learner's input normalised to hiragana (shown back on a mismatch).
  final String normalized;
}

/// Grades a *reading* answer deterministically. Unlike meaning, readings are
/// not semantic: the learner's input (rōmaji or kana) is normalised to
/// hiragana and compared exactly against the subject's accepted readings.
class ReadingGrader {
  const ReadingGrader();

  ReadingGrade grade({required Subject subject, required String answer}) {
    final normalized = normalizeReading(answer);
    final accepted = subject.readings.map(katakanaToHiragana).toSet();
    return ReadingGrade(
      accepted: normalized.isNotEmpty && accepted.contains(normalized),
      normalized: normalized,
    );
  }
}
