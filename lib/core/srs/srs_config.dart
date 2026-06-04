import 'package:equatable/equatable.dart';

import 'srs_stage.dart';

/// User-configurable parameters for the [SrsEngine].
///
/// The defaults reproduce the original hard-coded WaniKani-style behaviour
/// exactly: each stage's default interval (see [SrsStage.defaultInterval]) is
/// used as-is, and a lapse at Guru+ drops twice as many stages as one below
/// Guru.
///
/// Two knobs are exposed, kept deliberately minimal:
///  - [intervalSpeed]: a global multiplier applied to every stage's default
///    interval. `1.0` is the stock schedule; `0.5` reviews twice as often,
///    `2.0` half as often. Burned items (no interval) are unaffected.
///  - [lapsePenalty]: how many stages an incorrect answer costs at Guru and
///    beyond, as a multiple of `ceil(incorrect / 2)`. Below Guru the penalty is
///    always 1 (a single mis-step shouldn't be punished harshly early on).
class SrsConfig extends Equatable {
  const SrsConfig({
    this.intervalSpeed = defaultIntervalSpeed,
    this.lapsePenalty = defaultLapsePenalty,
  });

  /// The stock schedule and penalty — identical to the pre-config behaviour.
  static const SrsConfig defaults = SrsConfig();

  static const double defaultIntervalSpeed = 1.0;
  static const int defaultLapsePenalty = 2;

  /// Bounds that keep the engine well-behaved. The UI validates against these.
  static const double minIntervalSpeed = 0.25;
  static const double maxIntervalSpeed = 4.0;
  static const int minLapsePenalty = 1;
  static const int maxLapsePenalty = 4;

  /// Global multiplier on every stage's default interval (clamped to
  /// [minIntervalSpeed]…[maxIntervalSpeed]).
  final double intervalSpeed;

  /// Stage drop multiplier applied to lapses at Guru+ (clamped to
  /// [minLapsePenalty]…[maxLapsePenalty]).
  final int lapsePenalty;

  /// The interval until the next review after passing at [stage], scaled by
  /// [intervalSpeed]. Null for [SrsStage.burned] (no further reviews).
  Duration? intervalFor(SrsStage stage) {
    final base = stage.defaultInterval;
    if (base == null) return null;
    final scaled = (base.inSeconds * intervalSpeed).round();
    return Duration(seconds: scaled);
  }

  SrsConfig copyWith({double? intervalSpeed, int? lapsePenalty}) {
    return SrsConfig(
      intervalSpeed: intervalSpeed ?? this.intervalSpeed,
      lapsePenalty: lapsePenalty ?? this.lapsePenalty,
    );
  }

  /// Returns a config with both fields clamped into their valid ranges, so the
  /// engine never receives nonsensical values regardless of the source.
  SrsConfig clamped() {
    return SrsConfig(
      intervalSpeed: intervalSpeed.clamp(minIntervalSpeed, maxIntervalSpeed),
      lapsePenalty: lapsePenalty.clamp(minLapsePenalty, maxLapsePenalty),
    );
  }

  @override
  List<Object?> get props => [intervalSpeed, lapsePenalty];
}
