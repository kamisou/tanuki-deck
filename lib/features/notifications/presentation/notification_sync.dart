import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/srs/srs_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../lessons/application/lesson_providers.dart';
import '../../progress/application/progress_controller.dart';
import '../../progress/domain/review_state.dart';
import '../application/notification_providers.dart';
import '../application/notification_scheduler.dart';
import '../domain/notification_planner.dart';

/// Invisible coordinator that keeps the OS-scheduled reminders in sync with the
/// learner's state. It re-plans whenever the relevant data changes, when the
/// reminder settings change, and on every app resume/pause — the moments the
/// "next review wave" or "lessons waiting" picture can shift.
///
/// Rendered around the signed-in home so it lives for the whole authenticated
/// session and has a [BuildContext] for localized notification text.
class NotificationSync extends ConsumerStatefulWidget {
  const NotificationSync({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotificationSync> createState() => _NotificationSyncState();
}

class _NotificationSyncState extends ConsumerState<NotificationSync>
    with WidgetsBindingObserver {
  bool _permissionRequested = false;
  bool _syncing = false;
  bool _resyncQueued = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestSync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.paused) {
      _requestSync();
    }
  }

  /// Runs a sync, coalescing overlapping requests so the latest state always
  /// gets a final pass (alarms are replaced by id, so a re-run is harmless).
  Future<void> _requestSync() async {
    if (_syncing) {
      _resyncQueued = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _resyncQueued = false;
        await _sync();
      } while (_resyncQueued && mounted);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _sync() async {
    if (!mounted) return;

    final settings = ref.read(notificationSettingsControllerProvider).valueOrNull;
    if (settings == null) return; // Preferences still loading.

    final progress = ref.read(progressControllerProvider).valueOrNull ??
        const <int, ReviewState>{};
    final availableLessons =
        ref.read(availableLessonsProvider).valueOrNull?.length ?? 0;
    final now = ref.read(clockProvider)();
    final l10n = AppLocalizations.of(context)!;

    // Ask for the runtime notification permission once, the first time reminders
    // are actually wanted.
    if (settings.enabled && !_permissionRequested) {
      _permissionRequested = true;
      await ref.read(notificationServiceProvider).requestPermission();
    }

    await ref.read(notificationSchedulerProvider).sync(
          settings: settings,
          progress: progress.values,
          availableLessons: availableLessons,
          now: now,
          text: (plan) => _textFor(l10n, plan),
        );
  }

  ReminderText _textFor(AppLocalizations l10n, ReminderPlan plan) {
    return switch (plan.kind) {
      ReminderKind.reviews => ReminderText(
          title: l10n.notifReviewsTitle,
          body: l10n.notifReviewsBody(plan.count),
        ),
      ReminderKind.lessons => ReminderText(
          title: l10n.notifLessonsTitle,
          body: l10n.notifLessonsBody(plan.count),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Re-plan whenever the inputs that shape the reminders change.
    ref.listen(notificationSettingsControllerProvider, (_, _) => _requestSync());
    ref.listen(progressControllerProvider, (_, _) => _requestSync());
    ref.listen(availableLessonsProvider, (_, _) => _requestSync());
    return widget.child;
  }
}
