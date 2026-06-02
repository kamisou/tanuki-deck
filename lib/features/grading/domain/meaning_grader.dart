import 'package:equatable/equatable.dart';

import '../../subjects/domain/subject.dart';

/// Result of grading a free-text meaning answer.
class MeaningGrade extends Equatable {
  const MeaningGrade({
    required this.accepted,
    required this.confidence,
    this.feedback,
  });

  /// Whether the answer is accepted as semantically correct.
  final bool accepted;

  /// Grader confidence in [0, 1]. Useful for surfacing "close, but…" hints.
  final double confidence;

  /// Optional short note shown to the learner (e.g. why it was rejected).
  final String? feedback;

  @override
  List<Object?> get props => [accepted, confidence, feedback];
}

/// Grades a learner's free-text *meaning* answer.
///
/// This is the app's defining feature: meanings are judged **semantically** so
/// synonyms and paraphrases pass, rather than matched against a fixed list.
///
/// The production implementation is [FirebaseAiMeaningGrader], which asks a
/// Gemini model (via Firebase AI Logic) to judge the answer.
abstract interface class MeaningGrader {
  Future<MeaningGrade> grade({
    required Subject subject,
    required String answer,
  });
}
