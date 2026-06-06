import 'package:equatable/equatable.dart';

/// App-wide, remotely-tunable settings.
///
/// Backed by Firebase Remote Config (see `remote_config.dart`) but defined here
/// as a plain, immutable value so the rest of the app depends on a typed config
/// — never on Remote Config directly. Every field carries a built-in default so
/// the app behaves correctly offline and before the first fetch completes.
///
/// To add a new setting: add a field + default here, a key in [_] (RemoteConfig
/// keys), map it in `fromRemoteConfig`/`remoteConfigDefaults`, then read it via
/// `appConfigProvider`.
class AppConfig extends Equatable {
  const AppConfig({
    this.freeMaxLevel = defaultFreeMaxLevel,
    this.geminiModelId = defaultGeminiModelId,
    this.meaningGradingEnabled = defaultMeaningGradingEnabled,
    this.googleServerClientId = defaultGoogleServerClientId,
  });

  /// Levels 1 through this number are free; beyond requires a subscription.
  /// The single source of truth for the built-in default (mirrored by
  /// `kFreeMaxLevel` in the subscription domain).
  static const int defaultFreeMaxLevel = 3;

  /// Gemini model used by the semantic meaning grader. Flash is fast and cheap —
  /// ample for a yes/no semantic judgement.
  static const String defaultGeminiModelId = 'gemini-2.5-flash';

  /// Whether free-text meanings are graded semantically by the LLM. When false,
  /// grading falls back to deterministic string matching only (a kill-switch for
  /// outages or cost control).
  static const bool defaultMeaningGradingEnabled = true;

  /// OAuth **web** client id (`client_type: 3`) passed to Google Sign-In as its
  /// `serverClientId`, so Firebase is handed an ID token minted for the backend
  /// client. This project's web client from `google-services.json`; held here so
  /// it can be rotated remotely without an app release.
  static const String defaultGoogleServerClientId =
      '746595624595-ef3ohon7bedmqcvmlsnrcj834tjagd72.apps.googleusercontent.com';

  /// Levels 1..[freeMaxLevel] are playable without a subscription.
  final int freeMaxLevel;

  /// The Gemini model id the meaning grader talks to.
  final String geminiModelId;

  /// When false, the meaning grader skips the LLM call and accepts only answers
  /// that match an accepted meaning deterministically.
  final bool meaningGradingEnabled;

  /// The OAuth web client id Google Sign-In is initialised with.
  final String googleServerClientId;

  /// The built-in configuration used until (and if) Remote Config overrides it.
  static const AppConfig defaults = AppConfig();

  @override
  List<Object?> get props =>
      [freeMaxLevel, geminiModelId, meaningGradingEnabled, googleServerClientId];
}
