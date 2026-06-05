import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/srs_config_controller.dart'
    show sharedPreferencesProvider;
import '../data/lesson_config_data_source.dart';
import '../domain/lesson_config.dart';

final lessonConfigDataSourceProvider =
    FutureProvider<LessonConfigDataSource>((ref) async {
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  return SharedPrefsLessonConfigDataSource(prefs);
});

/// Holds the user's [LessonConfig], loading it from local storage on startup and
/// persisting every change. The single writer of the lesson batch size; the UI
/// reads the current value and calls [setConfig] / [reset].
class LessonConfigController extends AsyncNotifier<LessonConfig> {
  @override
  Future<LessonConfig> build() async {
    final source = await ref.watch(lessonConfigDataSourceProvider.future);
    return source.load();
  }

  Future<LessonConfigDataSource> get _source =>
      ref.read(lessonConfigDataSourceProvider.future);

  /// Applies [next] (clamped to its valid range) and persists it.
  Future<void> setConfig(LessonConfig next) async {
    final clamped = next.clamped();
    state = AsyncData(clamped);
    await (await _source).save(clamped);
  }

  /// Restores the stock batch size.
  Future<void> reset() => setConfig(LessonConfig.defaults);
}

final lessonConfigControllerProvider =
    AsyncNotifierProvider<LessonConfigController, LessonConfig>(
  LessonConfigController.new,
);
