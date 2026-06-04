import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/features/notifications/application/notification_providers.dart';
import 'package:japanese_learning_app/features/notifications/domain/notification_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ProviderContainer makeContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  test('defaults to NotificationSettings.defaults when nothing is stored',
      () async {
    final container = makeContainer();
    final settings =
        await container.read(notificationSettingsControllerProvider.future);
    expect(settings, NotificationSettings.defaults);
  });

  test('setters persist and reload into a fresh controller', () async {
    final container = makeContainer();
    await container.read(notificationSettingsControllerProvider.future);
    final notifier =
        container.read(notificationSettingsControllerProvider.notifier);
    await notifier.setEnabled(false);
    await notifier.setReviewsEnabled(false);

    expect(
      container.read(notificationSettingsControllerProvider).requireValue,
      const NotificationSettings(enabled: false, reviewsEnabled: false),
    );

    // A fresh container reads from the same backing store.
    final reopened = makeContainer();
    final reloaded =
        await reopened.read(notificationSettingsControllerProvider.future);
    expect(
      reloaded,
      const NotificationSettings(enabled: false, reviewsEnabled: false),
    );
  });

  test('toggling a single kind leaves the others untouched', () async {
    final container = makeContainer();
    await container.read(notificationSettingsControllerProvider.future);
    final notifier =
        container.read(notificationSettingsControllerProvider.notifier);
    await notifier.setLessonsEnabled(false);

    final settings =
        container.read(notificationSettingsControllerProvider).requireValue;
    expect(settings.enabled, isTrue);
    expect(settings.reviewsEnabled, isTrue);
    expect(settings.lessonsEnabled, isFalse);
  });
}
