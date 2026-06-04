import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/srs_config_controller.dart'
    show sharedPreferencesProvider;
import '../data/notification_service.dart';
import '../data/notification_settings_data_source.dart';
import '../domain/notification_settings.dart';
import 'notification_scheduler.dart';

/// The single [NotificationService] for the app. Kept as a plain provider so it
/// can be overridden with a fake (wrapping a mock plugin) in tests.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationSettingsDataSourceProvider =
    FutureProvider<NotificationSettingsDataSource>((ref) async {
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  return SharedPrefsNotificationSettingsDataSource(prefs);
});

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return NotificationScheduler(ref.watch(notificationServiceProvider));
});

/// Holds the learner's [NotificationSettings], loading them on startup and
/// persisting every change. The single writer of reminder preferences; the UI
/// reads the current value and calls the setters.
class NotificationSettingsController
    extends AsyncNotifier<NotificationSettings> {
  @override
  Future<NotificationSettings> build() async {
    final source = await ref.watch(notificationSettingsDataSourceProvider.future);
    return source.load();
  }

  Future<void> _save(NotificationSettings next) async {
    state = AsyncData(next);
    final source =
        await ref.read(notificationSettingsDataSourceProvider.future);
    await source.save(next);
  }

  NotificationSettings get _current =>
      state.value ?? NotificationSettings.defaults;

  Future<void> setEnabled(bool value) =>
      _save(_current.copyWith(enabled: value));

  Future<void> setReviewsEnabled(bool value) =>
      _save(_current.copyWith(reviewsEnabled: value));

  Future<void> setLessonsEnabled(bool value) =>
      _save(_current.copyWith(lessonsEnabled: value));
}

final notificationSettingsControllerProvider =
    AsyncNotifierProvider<NotificationSettingsController, NotificationSettings>(
  NotificationSettingsController.new,
);
