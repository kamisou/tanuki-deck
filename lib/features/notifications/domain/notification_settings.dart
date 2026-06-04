import 'package:equatable/equatable.dart';

/// The learner's local-notification preferences. A master [enabled] switch plus
/// per-kind toggles for the two reminder types the app can send.
///
/// These are a per-device preference (they govern reminders on *this* device),
/// so they live in [SharedPreferences] alongside the SRS review settings rather
/// than the per-account Firestore store.
class NotificationSettings extends Equatable {
  const NotificationSettings({
    this.enabled = true,
    this.reviewsEnabled = true,
    this.lessonsEnabled = true,
  });

  /// Master switch. When off, no reminders are scheduled regardless of the
  /// per-kind toggles below.
  final bool enabled;

  /// Remind the learner when a batch of reviews becomes due.
  final bool reviewsEnabled;

  /// Remind the learner that new lessons are waiting to be started.
  final bool lessonsEnabled;

  /// True when at least one kind of reminder would actually be scheduled.
  bool get sendsAnything => enabled && (reviewsEnabled || lessonsEnabled);

  static const defaults = NotificationSettings();

  NotificationSettings copyWith({
    bool? enabled,
    bool? reviewsEnabled,
    bool? lessonsEnabled,
  }) {
    return NotificationSettings(
      enabled: enabled ?? this.enabled,
      reviewsEnabled: reviewsEnabled ?? this.reviewsEnabled,
      lessonsEnabled: lessonsEnabled ?? this.lessonsEnabled,
    );
  }

  @override
  List<Object?> get props => [enabled, reviewsEnabled, lessonsEnabled];
}
