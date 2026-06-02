import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../../subjects/domain/subject.dart';
import '../domain/meaning_grader.dart';

/// Generates the grader's JSON response for a single prompt. Injectable so the
/// prompt-building and response-parsing logic can be unit-tested without a live
/// model.
typedef MeaningJsonGenerator = Future<String?> Function(String prompt);

/// The real, semantic [MeaningGrader]: it asks a Gemini model (via Firebase AI
/// Logic) whether the learner's free-text answer means the same thing as the
/// subject, so synonyms and paraphrases are accepted. Both kanji and vocabulary
/// are graded on meaning here; vocabulary readings are handled separately by the
/// deterministic [ReadingGrader].
class FirebaseAiMeaningGrader implements MeaningGrader {
  FirebaseAiMeaningGrader({MeaningJsonGenerator? generate})
      : _generate = generate ?? _defaultGenerator();

  final MeaningJsonGenerator _generate;

  /// Flash is fast and cheap — ample for a yes/no semantic judgement.
  static const _modelId = 'gemini-2.5-flash';

  static const _systemInstruction =
      "You grade a Japanese learner's English answer for a kanji or vocabulary "
      'item. Decide whether their answer means the same thing as ANY of the '
      'accepted meanings. Accept synonyms, paraphrases, minor typos and missing '
      'or extra articles (e.g. "a"/"the"); the wording need not match exactly. '
      'Reject answers that name a different concept. Respond only with the '
      'requested JSON.';

  /// Builds the Gemini model lazily so that constructing the grader (and reading
  /// its Riverpod provider) never touches Firebase until the first grade call.
  static MeaningJsonGenerator _defaultGenerator() {
    GenerativeModel? model;
    return (prompt) async {
      model ??= FirebaseAI.googleAI().generativeModel(
        model: _modelId,
        systemInstruction: Content.system(_systemInstruction),
        generationConfig: GenerationConfig(
          // Deterministic grading: the same answer should grade the same way.
          temperature: 0,
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'accepted': Schema.boolean(
                description: 'True if the answer is semantically correct.',
              ),
              'confidence': Schema.number(
                description: 'Certainty the verdict is right, from 0 to 1.',
                minimum: 0,
                maximum: 1,
              ),
              'feedback': Schema.string(
                description: 'One short sentence shown to the learner, mainly '
                    'when the answer is rejected.',
                nullable: true,
              ),
            },
            optionalProperties: ['feedback'],
          ),
        ),
      );
      final response = await model!.generateContent([Content.text(prompt)]);
      return response.text;
    };
  }

  @override
  Future<MeaningGrade> grade({
    required Subject subject,
    required String answer,
  }) async {
    final trimmed = answer.trim();
    if (trimmed.isEmpty) {
      return const MeaningGrade(
        accepted: false,
        confidence: 1,
        feedback: 'Type a meaning.',
      );
    }
    // Fast path: an answer that exactly matches an accepted meaning (ignoring
    // case and surrounding/extra whitespace) is unambiguously correct. Accept it
    // without calling Gemini — cheaper, instant, and works offline for the
    // common case.
    if (matchesAcceptedMeaning(subject, trimmed)) {
      return const MeaningGrade(accepted: true, confidence: 1);
    }
    final json = await _generate(buildPrompt(subject, trimmed));
    return parseGrade(json, subject);
  }

  /// Whether [answer] matches one of [subject]'s accepted meanings after
  /// case-folding and collapsing whitespace. The deterministic shortcut the
  /// fast path in [grade] uses.
  static bool matchesAcceptedMeaning(Subject subject, String answer) {
    final normalized = _normalizeMeaning(answer);
    if (normalized.isEmpty) return false;
    return subject.meanings.any((m) => _normalizeMeaning(m) == normalized);
  }

  static String _normalizeMeaning(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// The grading prompt. Kanji and vocabulary differ only in framing; both are
  /// judged purely on meaning.
  static String buildPrompt(Subject subject, String answer) {
    final kind =
        subject.type == SubjectType.kanji ? 'kanji' : 'vocabulary word';
    return 'Japanese $kind: ${subject.characters}\n'
        'Accepted meanings: ${subject.meanings.join(', ')}\n'
        "Learner's answer: $answer";
  }

  /// Parses the model's structured JSON into a [MeaningGrade]. Throws
  /// [FormatException] on missing or garbled output so the caller can treat it
  /// as a transient failure rather than a wrong answer.
  static MeaningGrade parseGrade(String? raw, Subject subject) {
    if (raw == null || raw.trim().isEmpty) {
      throw const FormatException('Empty grading response.');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Unexpected grading response: $raw');
    }

    final accepted = decoded['accepted'] == true;

    final rawConfidence = decoded['confidence'];
    final double confidence = rawConfidence is num
        ? rawConfidence.toDouble().clamp(0.0, 1.0)
        : (accepted ? 1.0 : 0.0);

    final rawFeedback = decoded['feedback'];
    final feedback = rawFeedback is String && rawFeedback.trim().isNotEmpty
        ? rawFeedback.trim()
        : (accepted
            ? null
            : 'Not quite. Expected something like "${subject.primaryMeaning}".');

    return MeaningGrade(
      accepted: accepted,
      confidence: confidence,
      feedback: feedback,
    );
  }
}
