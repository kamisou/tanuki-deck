import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'srs_engine.dart';

/// The pure SRS scheduler.
final srsEngineProvider = Provider<SrsEngine>((ref) => const SrsEngine());

/// Injectable clock so scheduling is deterministic in tests. Override with a
/// fixed function to freeze time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
