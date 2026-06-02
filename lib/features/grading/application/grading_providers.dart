import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/stub_meaning_grader.dart';
import '../domain/meaning_grader.dart';
import '../domain/reading_grader.dart';

/// The meaning grader. STUB today; override with the Firebase/LLM-backed
/// implementation to enable true semantic grading.
final meaningGraderProvider = Provider<MeaningGrader>((ref) {
  return const StubMeaningGrader();
});

/// Deterministic reading grader (no backend needed).
final readingGraderProvider = Provider<ReadingGrader>((ref) {
  return const ReadingGrader();
});
