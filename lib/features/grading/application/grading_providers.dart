import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_ai_meaning_grader.dart';
import '../domain/meaning_grader.dart';
import '../domain/reading_grader.dart';

/// The semantic meaning grader, backed by Gemini via Firebase AI Logic. Tests
/// override this with a fake to avoid live model calls.
final meaningGraderProvider = Provider<MeaningGrader>((ref) {
  return FirebaseAiMeaningGrader();
});

/// Deterministic reading grader (no backend needed).
final readingGraderProvider = Provider<ReadingGrader>((ref) {
  return const ReadingGrader();
});
