import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/remote_config.dart';
import '../data/firebase_ai_meaning_grader.dart';
import '../domain/meaning_grader.dart';
import '../domain/reading_grader.dart';

/// The semantic meaning grader, backed by Gemini via Firebase AI Logic. The
/// model and whether to grade semantically at all are driven by Remote Config
/// ([appConfigProvider]), so both can change without a release. Tests override
/// this with a fake to avoid live model calls.
final meaningGraderProvider = Provider<MeaningGrader>((ref) {
  final config = ref.watch(appConfigProvider);
  return FirebaseAiMeaningGrader(
    modelId: config.geminiModelId,
    aiGradingEnabled: config.meaningGradingEnabled,
  );
});

/// Deterministic reading grader (no backend needed).
final readingGraderProvider = Provider<ReadingGrader>((ref) {
  return const ReadingGrader();
});
