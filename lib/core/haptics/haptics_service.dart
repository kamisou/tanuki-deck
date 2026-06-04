import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:haptic_feedback/haptic_feedback.dart';

/// Thin, app-flavoured wrapper around [Haptics] that gives the rest of the app
/// a small vocabulary of *intent-named* vibrations (success, error, a thinking
/// pulse, …) rather than raw [HapticsType] values.
///
/// Two things make it safe to call from anywhere:
///  - device capability is probed once, lazily, and cached — calls on a device
///    that can't vibrate (or an unsupported platform) are silently no-ops;
///  - every primitive is fire-and-forget, so the UI never has to `await` a buzz.
///
/// Construction is dependency-injected (the capability probe and the vibrate
/// function) so widget tests can assert on intent without touching a real
/// method channel.
class HapticsService {
  HapticsService({
    this.enabled = true,
    Future<bool> Function()? canVibrate,
    Future<void> Function(HapticsType type)? vibrate,
  })  : _canVibrate = canVibrate ?? Haptics.canVibrate,
        _vibrate = vibrate ?? Haptics.vibrate;

  /// When false, every cue is a no-op. Lets a future settings toggle (or a test)
  /// silence haptics without touching call sites.
  final bool enabled;
  final Future<bool> Function() _canVibrate;
  final Future<void> Function(HapticsType type) _vibrate;

  /// Probed once and reused; a device either supports haptics or it doesn't for
  /// the life of the session.
  Future<bool>? _capable;

  Timer? _thinkingTimer;

  Future<void> _fire(HapticsType type) async {
    if (!enabled) return;
    final capable = await (_capable ??= _canVibrate());
    if (!capable) return;
    try {
      await _vibrate(type);
    } catch (_) {
      // A failed vibration must never bubble into the UI flow.
    }
  }

  /// A light, incidental tick — UI elements changing value, advancing a card.
  void selection() => _fire(HapticsType.selection);

  /// A correct answer: the system "success" notification pattern.
  void success() => _fire(HapticsType.success);

  /// A wrong answer: the system "error" notification pattern.
  void error() => _fire(HapticsType.error);

  /// A soft, non-failing nudge — used when the grader recoverably stumbles and
  /// we ask the learner to try again.
  void warning() => _fire(HapticsType.warning);

  /// A richer celebration for a fully-completed subject (e.g. an SRS stage-up):
  /// the success pattern followed by a little "pop" so finishing an item feels
  /// distinct from merely passing one task of it.
  Future<void> celebrate() async {
    await _fire(HapticsType.success);
    await Future<void>.delayed(const Duration(milliseconds: 110));
    await _fire(HapticsType.light);
  }

  /// Begins a gentle, heartbeat-like pulse to signal that the semantic grader is
  /// "thinking". The first pulse is deferred briefly so that fast/deterministic
  /// grading (e.g. readings) stays silent — only a genuinely slow LLM round-trip
  /// is felt. Always pair with [stopThinking].
  void startThinking() {
    stopThinking();
    _thinkingTimer = Timer(const Duration(milliseconds: 350), () {
      _fire(HapticsType.soft);
      _thinkingTimer = Timer.periodic(
        const Duration(milliseconds: 550),
        (_) => _fire(HapticsType.soft),
      );
    });
  }

  /// Stops the [startThinking] pulse. Safe to call even if no pulse is running.
  void stopThinking() {
    _thinkingTimer?.cancel();
    _thinkingTimer = null;
  }

  void dispose() => stopThinking();
}

/// App-wide [HapticsService]. A single instance so the thinking-pulse timer is
/// shared and reliably cancellable; overridable in tests with a fake that
/// records intents.
final hapticsServiceProvider = Provider<HapticsService>((ref) {
  final service = HapticsService();
  ref.onDispose(service.dispose);
  return service;
});
