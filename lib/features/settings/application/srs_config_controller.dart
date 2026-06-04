import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/srs/srs_config.dart';
import '../data/srs_config_data_source.dart';

/// The app-wide [SharedPreferences] instance. Overridden in tests with an
/// in-memory store (`SharedPreferences.setMockInitialValues`).
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) {
  return SharedPreferences.getInstance();
});

final srsConfigDataSourceProvider =
    FutureProvider<SrsConfigDataSource>((ref) async {
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  return SharedPrefsSrsConfigDataSource(prefs);
});

/// Holds the user's [SrsConfig], loading it from local storage on startup and
/// persisting every change. The single writer of review settings; the UI reads
/// the current value and calls [update] / [reset].
class SrsConfigController extends AsyncNotifier<SrsConfig> {
  @override
  Future<SrsConfig> build() async {
    final source = await ref.watch(srsConfigDataSourceProvider.future);
    return source.load();
  }

  Future<SrsConfigDataSource> get _source =>
      ref.read(srsConfigDataSourceProvider.future);

  /// Applies [next] (clamped to valid ranges) and persists it.
  Future<void> setConfig(SrsConfig next) async {
    final clamped = next.clamped();
    state = AsyncData(clamped);
    await (await _source).save(clamped);
  }

  /// Restores the stock schedule and penalty.
  Future<void> reset() => setConfig(SrsConfig.defaults);
}

final srsConfigControllerProvider =
    AsyncNotifierProvider<SrsConfigController, SrsConfig>(
  SrsConfigController.new,
);
