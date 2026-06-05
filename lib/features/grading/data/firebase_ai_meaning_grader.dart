import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';

import '../../../core/config/app_config.dart';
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
  FirebaseAiMeaningGrader({
    String modelId = AppConfig.defaultGeminiModelId,
    this.aiGradingEnabled = AppConfig.defaultMeaningGradingEnabled,
    MeaningJsonGenerator? generate,
  }) : _generate = generate ?? _defaultGenerator(modelId);

  final MeaningJsonGenerator _generate;

  /// When false, the LLM is never called: only the deterministic match decides,
  /// so anything that isn't an accepted meaning is rejected. A kill-switch for
  /// Gemini outages or cost control (see [AppConfig.meaningGradingEnabled]).
  final bool aiGradingEnabled;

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
  static MeaningJsonGenerator _defaultGenerator(String modelId) {
    GenerativeModel? model;
    return (prompt) async {
      model ??= FirebaseAI.googleAI().generativeModel(
        model: modelId,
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
    // Kill-switch: with semantic grading off, only the deterministic match
    // above can accept — anything else is rejected without an LLM call.
    if (!aiGradingEnabled) {
      return const MeaningGrade(accepted: false);
    }
    final json =
        await _generate(buildPrompt(subject, meanings, languageCode, trimmed));
    return parseGrade(json);
  }

  /// Whether [answer] matches one of the [meanings] after case-folding, folding
  /// Latin diacritics and collapsing whitespace. The deterministic shortcut the
  /// fast path in [grade] uses.
  static bool matchesAcceptedMeaning(List<String> meanings, String answer) {
    final normalized = _normalizeMeaning(answer);
    if (normalized.isEmpty) return false;
    return meanings.any((m) => _normalizeMeaning(m) == normalized);
  }

  /// Lowercases, folds Latin diacritics and collapses whitespace. Folding both
  /// the answer and the stored meanings lets the fast path accept accent
  /// differences in either direction (e.g. "coração"/"coracao", "café"/"cafe"),
  /// so a stray (or missing) accent doesn't waste an AI call.
  static String _normalizeMeaning(String value) =>
      _foldDiacritics(value.toLowerCase())
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ');

  /// Maps the precomposed lowercase Latin accented letters used by the app's
  /// languages (English, Portuguese) to their base letter.
  static const _diacriticFolds = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n', 'ý': 'y', 'ÿ': 'y',
  };

  /// Strips accentuation: replaces precomposed accented letters with their base
  /// (via [_diacriticFolds]) and drops any combining diacritical marks (NFD
  /// input, U+0300–U+036F). Other characters pass through unchanged.
  static String _foldDiacritics(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      final ch = String.fromCharCode(rune);
      final folded = _diacriticFolds[ch];
      if (folded != null) {
        buffer.write(folded);
      } else if (rune >= 0x0300 && rune <= 0x036f) {
        continue;
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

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
