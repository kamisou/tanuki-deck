import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/srs_config_controller.dart';
import 'srs_config.dart';
import 'srs_engine.dart';

/// The pure SRS scheduler, parameterised by the user's [SrsConfig]. Falls back
/// to [SrsConfig.defaults] (stock behaviour) while the stored config is still
/// loading, so scheduling is always available.
final srsEngineProvider = Provider<SrsEngine>((ref) {
  final config =
      ref.watch(srsConfigControllerProvider).valueOrNull ?? SrsConfig.defaults;
  return SrsEngine(config);
});

/// Injectable clock so scheduling is deterministic in tests. Override with a
/// fixed function to freeze time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
