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
      "You grade a Japanese learner's answer for a kanji or vocabulary item. "
      "The answer's language is stated in the prompt. Decide whether their "
      'answer means the same thing as ANY of the accepted meanings. Accept '
      'synonyms, paraphrases, minor typos and missing or extra articles (e.g. '
      '"a"/"the"); the wording need not match exactly. Reject answers that name '
      'a different concept. Reply with only {"accepted": true|false} — no other '
      'fields.';

  /// Human-readable language names used to frame the prompt for the model.
  static const _languageNames = {'en': 'English', 'pt': 'Portuguese'};

  /// Builds the Gemini model lazily so that constructing the grader (and reading
  /// its Riverpod provider) never touches Firebase until the first grade call.
  static MeaningJsonGenerator _defaultGenerator() {
    GenerativeModel? model;
    return (prompt) async {
      model ??= FirebaseAI.googleAI().generativeModel(
        model: _modelId,
        systemInstruction: Content.system(_systemInstruction),
        generationConfig: GenerationConfig(
          temperature: 0,
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'accepted': Schema.boolean(
                description: 'True if the answer is semantically correct.',
              ),
            },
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
    required String languageCode,
  }) async {
    final meanings = subject.meaningsFor(languageCode);
    final trimmed = answer.trim();
    if (trimmed.isEmpty) {
      return const MeaningGrade(accepted: false);
    }
    if (matchesAcceptedMeaning(meanings, trimmed)) {
      return const MeaningGrade(accepted: true);
    }
    final json =
        await _generate(buildPrompt(subject, meanings, languageCode, trimmed));
    return parseGrade(json);
  }

  /// Whether [answer] matches one of the [meanings] after case-folding and
  /// collapsing whitespace. The deterministic shortcut the fast path in [grade]
  /// uses.
  static bool matchesAcceptedMeaning(List<String> meanings, String answer) {
    final normalized = _normalizeMeaning(answer);
    if (normalized.isEmpty) return false;
    return meanings.any((m) => _normalizeMeaning(m) == normalized);
  }

  static String _normalizeMeaning(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// The grading prompt. Kanji and vocabulary differ only in framing; both are
  /// judged purely on meaning. The answer language is named so the model
  /// compares against the same-language [meanings].
  static String buildPrompt(
    Subject subject,
    List<String> meanings,
    String languageCode,
    String answer,
  ) {
    final kind =
        subject.type == SubjectType.kanji ? 'kanji' : 'vocabulary word';
    final langName = _languageNames[languageCode] ?? 'English';
    return 'Japanese $kind: ${subject.characters}\n'
        'Accepted meanings ($langName): ${meanings.join(', ')}\n'
        "Learner's answer (in $langName): $answer";
  }

  /// Parses the model's structured JSON into a [MeaningGrade]. Throws
  /// [FormatException] on missing or garbled output so the caller can treat it
  /// as a transient failure rather than a wrong answer.
  static MeaningGrade parseGrade(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      throw const FormatException('Empty grading response.');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Unexpected grading response: $raw');
    }
    return MeaningGrade(accepted: decoded['accepted'] == true);
  }
}
