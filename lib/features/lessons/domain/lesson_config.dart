import 'package:equatable/equatable.dart';

/// User-configurable parameters for lesson sessions.
///
/// A per-device study preference — how many brand-new subjects the learner is
/// introduced to in one lesson batch. Kept deliberately minimal (a single knob)
/// and mirrors the SRS settings pattern: a typed, immutable value with a
/// built-in default and a [clamped] guard so the session engine never receives
/// a nonsensical size regardless of the source.
class LessonConfig extends Equatable {
  const LessonConfig({this.batchSize = defaultBatchSize});

  /// The stock batch size used until the learner changes it.
  static const int defaultBatchSize = 10;

  /// Bounds that keep a session sensible. The UI validates against these.
  static const int minBatchSize = 3;
  static const int maxBatchSize = 20;

  /// Number of new subjects introduced per lesson batch (clamped to
  /// [minBatchSize]…[maxBatchSize]).
  final int batchSize;

  /// The built-in configuration used until the stored value is loaded.
  static const LessonConfig defaults = LessonConfig();

  LessonConfig copyWith({int? batchSize}) =>
      LessonConfig(batchSize: batchSize ?? this.batchSize);

  /// Returns a config with [batchSize] clamped into its valid range, so the
  /// session engine never receives a nonsensical value regardless of the source.
  LessonConfig clamped() =>
      LessonConfig(batchSize: batchSize.clamp(minBatchSize, maxBatchSize));

  @override
  List<Object?> get props => [batchSize];
}
