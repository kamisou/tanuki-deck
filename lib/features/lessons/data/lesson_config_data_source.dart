import 'package:shared_preferences/shared_preferences.dart';

import '../domain/lesson_config.dart';

/// Persists the user's [LessonConfig] locally. The lesson batch size is a
/// per-device preference (it tunes how many new subjects *this* learner takes on
/// at once), so it lives in [SharedPreferences] rather than the per-account
/// Firestore progress store.
abstract interface class LessonConfigDataSource {
  /// Loads the saved config, or [LessonConfig.defaults] if none is stored yet.
  Future<LessonConfig> load();

  /// Persists [config].
  Future<void> save(LessonConfig config);
}

class SharedPrefsLessonConfigDataSource implements LessonConfigDataSource {
  SharedPrefsLessonConfigDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const _batchSizeKey = 'lessons.batchSize';

  @override
  Future<LessonConfig> load() async {
    final batchSize = _prefs.getInt(_batchSizeKey);
    // Clamp on read so a hand-edited or corrupted store can't feed the session
    // engine a nonsensical value.
    return LessonConfig(
      batchSize: batchSize ?? LessonConfig.defaultBatchSize,
    ).clamped();
  }

  @override
  Future<void> save(LessonConfig config) async {
    final clamped = config.clamped();
    await _prefs.setInt(_batchSizeKey, clamped.batchSize);
  }
}
