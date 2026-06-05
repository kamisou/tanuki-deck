import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/srs/srs_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/application/account_deletion_service.dart';
import '../../auth/application/auth_providers.dart';
import '../../lessons/application/lesson_config_controller.dart';
import '../../lessons/domain/lesson_config.dart';
import '../../notifications/application/notification_providers.dart';
import '../../notifications/domain/notification_settings.dart';
import '../../settings/application/srs_config_controller.dart';

/// The learner's profile: account actions (Tanuki Pro, sign out, delete account)
/// and the configurable SRS "Review settings". All entry points that used to
/// live in the dashboard's overflow menu now live here.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _SectionLabel(l10n.profileAccountSection),
          const SizedBox(height: 12),
          const _AccountSection(),
          const SizedBox(height: 28),
          _SectionLabel(l10n.profileNotificationsSection),
          const SizedBox(height: 12),
          const _NotificationSettingsSection(),
          const SizedBox(height: 28),
          _SectionLabel(l10n.profileLessonSettingsSection),
          const SizedBox(height: 12),
          const _LessonSettingsSection(),
          const SizedBox(height: 28),
          _SectionLabel(l10n.profileReviewSettingsSection),
          const SizedBox(height: 12),
          const _ReviewSettingsSection(),
          const SizedBox(height: 28),
          const _DeleteAccountButton(),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _AccountSection extends ConsumerWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Column(
        children: [
          _ProfileTile(
            icon: Icons.workspace_premium_rounded,
            iconColor: AppTheme.brand,
            title: l10n.profileTanukiPro,
            subtitle: l10n.profileTanukiProSubtitle,
            onTap: () => context.push('/paywall'),
          ),
          const Divider(height: 1),
          _ProfileTile(
            icon: Icons.logout_rounded,
            title: l10n.accountSignOut,
            onTap: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }
}

/// Manage study reminders: a master switch plus per-kind toggles for review and
/// lesson nudges. The per-kind rows are disabled while the master is off.
/// Changes are picked up by [NotificationSync], which (re)schedules the OS
/// alarms — toggling the master on also triggers the permission request.
class _NotificationSettingsSection extends ConsumerWidget {
  const _NotificationSettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(notificationSettingsControllerProvider).valueOrNull ??
        NotificationSettings.defaults;
    final controller =
        ref.read(notificationSettingsControllerProvider.notifier);
    final subEnabled = settings.enabled;

    return Card(
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_rounded),
            title: Text(
              l10n.profileNotifications,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(l10n.profileNotificationsSubtitle),
            value: settings.enabled,
            activeThumbColor: AppTheme.brand,
            onChanged: controller.setEnabled,
          ),
          const Divider(height: 1),
          SwitchListTile(
            title: Text(l10n.profileNotifReviews),
            subtitle: Text(l10n.profileNotifReviewsSubtitle),
            value: settings.reviewsEnabled,
            activeThumbColor: AppTheme.brand,
            onChanged: subEnabled ? controller.setReviewsEnabled : null,
          ),
          SwitchListTile(
            title: Text(l10n.profileNotifLessons),
            subtitle: Text(l10n.profileNotifLessonsSubtitle),
            value: settings.lessonsEnabled,
            activeThumbColor: AppTheme.brand,
            onChanged: subEnabled ? controller.setLessonsEnabled : null,
          ),
        ],
      ),
    );
  }
}

/// Standalone, destructive account-deletion action sitting below all the cards,
/// set apart from the everyday account/settings entries above it.
class _DeleteAccountButton extends ConsumerWidget {
  const _DeleteAccountButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: TextButton.icon(
        onPressed: () => _confirmDelete(context, ref),
        style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
        icon: const Icon(Icons.delete_outline_rounded),
        label: Text(l10n.accountDeleteAccount),
      ),
    );
  }

  /// Confirms then performs account deletion. Warns that progress is erased
  /// permanently and that an active Play subscription must be cancelled
  /// separately (deletion is not a refund). On success, signs out — the router
  /// then redirects to sign-in.
  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style:
                TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(accountDeletionServiceProvider).deleteAccount();
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.deleteAccountFailed)),
      );
    }
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: iconColor ?? theme.colorScheme.onSurface),
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(Icons.chevron_right_rounded,
          color: theme.colorScheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}

/// View and tune the lesson batch size: how many new subjects are introduced in
/// a single lesson, with a reset-to-defaults action. Bounded to [LessonConfig]'s
/// valid range so a session never gets a nonsensical size.
class _LessonSettingsSection extends ConsumerWidget {
  const _LessonSettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(lessonConfigControllerProvider);
    final controller = ref.read(lessonConfigControllerProvider.notifier);

    return async.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      // Settings persistence can't really fail at read time (defaults are used),
      // but surface the stock defaults rather than an error if it ever does.
      error: (_, _) => _LessonSettingsBody(
        config: LessonConfig.defaults,
        controller: controller,
      ),
      data: (config) =>
          _LessonSettingsBody(config: config, controller: controller),
    );
  }
}

class _LessonSettingsBody extends StatelessWidget {
  const _LessonSettingsBody({required this.config, required this.controller});

  final LessonConfig config;
  final LessonConfigController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingHeader(
              title: l10n.profileLessonBatchSize,
              value: l10n.profileLessonBatchSizeValue(config.batchSize),
              hint: l10n.profileLessonBatchSizeHint,
            ),
            Slider(
              value: config.batchSize.toDouble(),
              min: LessonConfig.minBatchSize.toDouble(),
              max: LessonConfig.maxBatchSize.toDouble(),
              divisions:
                  LessonConfig.maxBatchSize - LessonConfig.minBatchSize,
              label: '${config.batchSize}',
              activeColor: AppTheme.brand,
              onChanged: (v) =>
                  controller.setConfig(config.copyWith(batchSize: v.round())),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final message = l10n.profileLessonResetDone;
                  await controller.reset();
                  messenger.showSnackBar(SnackBar(content: Text(message)));
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(l10n.profileResetDefaults),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// View and tune the SRS schedule: a global review-speed multiplier and the
/// Guru+ lapse penalty, with a reset-to-defaults action. Both controls are
/// bounded to [SrsConfig]'s valid ranges so the engine never sees bad values.
class _ReviewSettingsSection extends ConsumerWidget {
  const _ReviewSettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(srsConfigControllerProvider);
    final controller = ref.read(srsConfigControllerProvider.notifier);

    return async.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      // Settings persistence can't really fail at read time (defaults are used),
      // but surface the stock defaults rather than an error if it ever does.
      error: (_, _) => _ReviewSettingsBody(
        config: SrsConfig.defaults,
        controller: controller,
      ),
      data: (config) =>
          _ReviewSettingsBody(config: config, controller: controller),
    );
  }
}

class _ReviewSettingsBody extends StatelessWidget {
  const _ReviewSettingsBody({required this.config, required this.controller});

  final SrsConfig config;
  final SrsConfigController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final speedPercent = (config.intervalSpeed * 100).round();

    // Speed slider steps in 25% increments across the allowed 0.25–4.0 range.
    final speedDivisions =
        ((SrsConfig.maxIntervalSpeed - SrsConfig.minIntervalSpeed) / 0.25)
            .round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingHeader(
              title: l10n.profileReviewSpeed,
              value: l10n.profileReviewSpeedValue(speedPercent),
              hint: l10n.profileReviewSpeedHint,
            ),
            Slider(
              value: config.intervalSpeed,
              min: SrsConfig.minIntervalSpeed,
              max: SrsConfig.maxIntervalSpeed,
              divisions: speedDivisions,
              label: '$speedPercent%',
              activeColor: AppTheme.brand,
              onChanged: (v) =>
                  controller.setConfig(config.copyWith(intervalSpeed: v)),
            ),
            const SizedBox(height: 16),
            _SettingHeader(
              title: l10n.profileLapsePenalty,
              value: l10n.profileLapsePenaltyValue(config.lapsePenalty),
              hint: l10n.profileLapsePenaltyHint,
            ),
            Slider(
              value: config.lapsePenalty.toDouble(),
              min: SrsConfig.minLapsePenalty.toDouble(),
              max: SrsConfig.maxLapsePenalty.toDouble(),
              divisions: SrsConfig.maxLapsePenalty - SrsConfig.minLapsePenalty,
              label: '${config.lapsePenalty}×',
              activeColor: AppTheme.brand,
              onChanged: (v) =>
                  controller.setConfig(config.copyWith(lapsePenalty: v.round())),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final message = l10n.profileResetDone;
                  await controller.reset();
                  messenger.showSnackBar(SnackBar(content: Text(message)));
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(l10n.profileResetDefaults),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingHeader extends StatelessWidget {
  const _SettingHeader({
    required this.title,
    required this.value,
    required this.hint,
  });

  final String title;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text(value,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.brand, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 2),
        Text(hint,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
