import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/srs/srs_config.dart';

/// Persists the user's [SrsConfig] locally. Review settings are a per-device
/// preference (they tune how often *this* learner is quizzed), so they live in
/// [SharedPreferences] rather than the per-account Firestore progress store.
abstract interface class SrsConfigDataSource {
  /// Loads the saved config, or [SrsConfig.defaults] if none is stored yet.
  Future<SrsConfig> load();

  /// Persists [config].
  Future<void> save(SrsConfig config);
}

class SharedPrefsSrsConfigDataSource implements SrsConfigDataSource {
  SharedPrefsSrsConfigDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const _intervalSpeedKey = 'srs.intervalSpeed';
  static const _lapsePenaltyKey = 'srs.lapsePenalty';

  @override
  Future<SrsConfig> load() async {
    final speed = _prefs.getDouble(_intervalSpeedKey);
    final penalty = _prefs.getInt(_lapsePenaltyKey);
    // Clamp on read so a hand-edited or corrupted store can't feed the engine
    // nonsensical values.
    return SrsConfig(
      intervalSpeed: speed ?? SrsConfig.defaultIntervalSpeed,
      lapsePenalty: penalty ?? SrsConfig.defaultLapsePenalty,
    ).clamped();
  }

  @override
  Future<void> save(SrsConfig config) async {
    final clamped = config.clamped();
    await _prefs.setDouble(_intervalSpeedKey, clamped.intervalSpeed);
    await _prefs.setInt(_lapsePenaltyKey, clamped.lapsePenalty);
  }
}
