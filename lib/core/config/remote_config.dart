import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_config.dart';

/// Firebase Remote Config parameter keys. These must match the parameter names
/// configured in the Firebase console exactly. Keep this the single list of
/// keys the app knows about.
abstract final class RemoteConfigKeys {
  static const String freeMaxLevel = 'free_max_level';
  static const String geminiModelId = 'gemini_model_id';
  static const String meaningGradingEnabled = 'meaning_grading_enabled';
  static const String googleServerClientId = 'google_server_client_id';
}

/// In-app defaults registered with Remote Config. Used by `getInt`/`getBool`/…
/// whenever the server has no value for a key (e.g. offline, or the parameter
/// hasn't been published yet), so reads are always safe.
final Map<String, Object> remoteConfigDefaults = {
  RemoteConfigKeys.freeMaxLevel: AppConfig.defaults.freeMaxLevel,
  RemoteConfigKeys.geminiModelId: AppConfig.defaults.geminiModelId,
  RemoteConfigKeys.meaningGradingEnabled: AppConfig.defaults.meaningGradingEnabled,
  RemoteConfigKeys.googleServerClientId: AppConfig.defaults.googleServerClientId,
};

/// Builds the typed [AppConfig] from the live Remote Config values.
///
/// Reads are defensive: a non-positive [RemoteConfigKeys.freeMaxLevel] (which
/// would lock every level) falls back to the built-in default rather than
/// trusting a bad remote value.
AppConfig _appConfigFrom(FirebaseRemoteConfig rc) {
  final freeMaxLevel = rc.getInt(RemoteConfigKeys.freeMaxLevel);
  final geminiModelId = rc.getString(RemoteConfigKeys.geminiModelId);
  final googleServerClientId =
      rc.getString(RemoteConfigKeys.googleServerClientId);
  return AppConfig(
    freeMaxLevel:
        freeMaxLevel > 0 ? freeMaxLevel : AppConfig.defaults.freeMaxLevel,
    geminiModelId: geminiModelId.isNotEmpty
        ? geminiModelId
        : AppConfig.defaults.geminiModelId,
    meaningGradingEnabled:
        rc.getBool(RemoteConfigKeys.meaningGradingEnabled),
    googleServerClientId: googleServerClientId.isNotEmpty
        ? googleServerClientId
        : AppConfig.defaults.googleServerClientId,
  );
}

/// Initialises Firebase Remote Config: registers in-app defaults, configures
/// fetch behaviour, and pulls + activates the latest values. Call once in
/// `main`, after `Firebase.initializeApp`.
///
/// Failures are swallowed (logged in debug) — the app continues on the
/// registered defaults rather than blocking launch on a config fetch.
Future<void> initializeRemoteConfig() async {
  final rc = FirebaseRemoteConfig.instance;
  try {
    await rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        // Pull fresh values on every debug run; throttle in release so we don't
        // hammer the backend (the SDK serves cached values in between).
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(hours: 1),
      ),
    );
    await rc.setDefaults(remoteConfigDefaults);
    await rc.fetchAndActivate();
  } catch (error, stackTrace) {
    if (kDebugMode) {
      debugPrint('Remote Config init failed; using defaults: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}

/// The app's shared [FirebaseRemoteConfig] instance. Overridable in tests with
/// a fake.
final firebaseRemoteConfigProvider = Provider<FirebaseRemoteConfig>((ref) {
  return FirebaseRemoteConfig.instance;
});

/// Activates and signals real-time Remote Config updates. The stream emits each
/// time the server pushes new values, after they've been activated, so
/// [appConfigProvider] re-reads them without an app restart.
final remoteConfigUpdatesProvider = StreamProvider<void>((ref) async* {
  final rc = ref.watch(firebaseRemoteConfigProvider);
  await for (final _ in rc.onConfigUpdated) {
    await rc.activate();
    yield null;
  }
});

/// The current, typed app configuration. Read this everywhere instead of the
/// bare `k…` constants; it reflects Remote Config and updates live.
final appConfigProvider = Provider<AppConfig>((ref) {
  final rc = ref.watch(firebaseRemoteConfigProvider);
  // Rebuild whenever a real-time update is activated.
  ref.watch(remoteConfigUpdatesProvider);
  return _appConfigFrom(rc);
});
