import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notification_settings.dart';

/// Persists [NotificationSettings] locally. Reminder preferences govern *this*
/// device, so they live in [SharedPreferences] rather than the per-account
/// Firestore progress store.
abstract interface class NotificationSettingsDataSource {
  /// Loads the saved settings, or [NotificationSettings.defaults] if none are
  /// stored yet.
  Future<NotificationSettings> load();

  /// Persists [settings].
  Future<void> save(NotificationSettings settings);
}

class SharedPrefsNotificationSettingsDataSource
    implements NotificationSettingsDataSource {
  SharedPrefsNotificationSettingsDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const _enabledKey = 'notifications.enabled';
  static const _reviewsKey = 'notifications.reviews';
  static const _lessonsKey = 'notifications.lessons';

  @override
  Future<NotificationSettings> load() async {
    return NotificationSettings(
      enabled: _prefs.getBool(_enabledKey) ?? NotificationSettings.defaults.enabled,
      reviewsEnabled:
          _prefs.getBool(_reviewsKey) ?? NotificationSettings.defaults.reviewsEnabled,
      lessonsEnabled:
          _prefs.getBool(_lessonsKey) ?? NotificationSettings.defaults.lessonsEnabled,
    );
  }

  @override
  Future<void> save(NotificationSettings settings) async {
    await _prefs.setBool(_enabledKey, settings.enabled);
    await _prefs.setBool(_reviewsKey, settings.reviewsEnabled);
    await _prefs.setBool(_lessonsKey, settings.lessonsEnabled);
  }
}
