import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japanese_learning_app/core/srs/srs_config.dart';
import 'package:japanese_learning_app/core/srs/srs_providers.dart';
import 'package:japanese_learning_app/features/settings/application/srs_config_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ProviderContainer makeContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  test('defaults to SrsConfig.defaults when nothing is stored', () async {
    final container = makeContainer();
    final config =
        await container.read(srsConfigControllerProvider.future);
    expect(config, SrsConfig.defaults);
  });

  test('update persists and is reloaded into a fresh controller', () async {
    final container = makeContainer();
    await container.read(srsConfigControllerProvider.future);
    await container
        .read(srsConfigControllerProvider.notifier)
        .setConfig(const SrsConfig(intervalSpeed: 2.0, lapsePenalty: 3));

    expect(container.read(srsConfigControllerProvider).requireValue,
        const SrsConfig(intervalSpeed: 2.0, lapsePenalty: 3));

    // A new container reads from the same backing store.
    final reopened = makeContainer();
    final reloaded =
        await reopened.read(srsConfigControllerProvider.future);
    expect(reloaded, const SrsConfig(intervalSpeed: 2.0, lapsePenalty: 3));
  });

  test('update clamps out-of-range values before persisting', () async {
    final container = makeContainer();
    await container.read(srsConfigControllerProvider.future);
    await container
        .read(srsConfigControllerProvider.notifier)
        .setConfig(const SrsConfig(intervalSpeed: 100, lapsePenalty: 100));

    final stored = container.read(srsConfigControllerProvider).requireValue;
    expect(stored.intervalSpeed, SrsConfig.maxIntervalSpeed);
    expect(stored.lapsePenalty, SrsConfig.maxLapsePenalty);
  });

  test('reset restores defaults', () async {
    final container = makeContainer();
    await container.read(srsConfigControllerProvider.future);
    final notifier = container.read(srsConfigControllerProvider.notifier);
    await notifier.setConfig(const SrsConfig(intervalSpeed: 0.5));
    await notifier.reset();
    expect(container.read(srsConfigControllerProvider).requireValue,
        SrsConfig.defaults);
  });

  test('srsEngineProvider reflects the loaded config', () async {
    final container = makeContainer();
    await container.read(srsConfigControllerProvider.future);
    await container
        .read(srsConfigControllerProvider.notifier)
        .setConfig(const SrsConfig(intervalSpeed: 0.5));

    final engine = container.read(srsEngineProvider);
    expect(engine.config.intervalSpeed, 0.5);
    final t = engine.startLesson(now: DateTime(2026, 6, 1, 12));
    // Apprentice I default 4h → 2h at 0.5×.
    expect(t.availableAt, DateTime(2026, 6, 1, 14));
  });
}
