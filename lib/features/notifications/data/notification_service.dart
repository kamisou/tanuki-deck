import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Thin wrapper over [FlutterLocalNotificationsPlugin]: the only place that
/// talks to the OS notification APIs. Initialises the plugin and the timezone
/// database, manages the Android notification permission, and schedules /
/// cancels the app's review and lesson reminders.
///
/// Every entry point is best-effort: reminders are a side channel, so a platform
/// that lacks the plugin (e.g. a unit-test environment) or a transient failure
/// is logged and swallowed rather than allowed to crash the app.
///
/// Reminders use *inexact* alarms, so the app never needs the intrusive
/// SCHEDULE_EXACT_ALARM permission — a few minutes' drift on a study nudge is
/// fine, and the OS batches them efficiently.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'study_reminders';
  static const _channelName = 'Study reminders';
  static const _channelDescription =
      'Reminders when reviews or lessons are ready.';

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Initialises the plugin and the local timezone, returning whether the
  /// plugin is ready to use. Idempotent — safe to call before every operation.
  Future<bool> init() async {
    if (_initialized) return true;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (error, stack) {
        // Fall back to UTC if the platform can't report a zone — reminders
        // still fire, just interpreted against UTC.
        _report('timezone lookup failed', error, stack);
      }

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (error, stack) {
      _report('initialization failed', error, stack);
    }
    return _initialized;
  }

  /// Requests the runtime notification permission (Android 13+). Returns whether
  /// notifications are permitted afterwards. On older Android the permission is
  /// granted at install time, so this resolves to `true`.
  Future<bool> requestPermission() async {
    if (!await init()) return false;
    try {
      final granted = await _android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (error, stack) {
      _report('permission request failed', error, stack);
      return false;
    }
  }

  /// Whether the app may currently post notifications.
  Future<bool> hasPermission() async {
    if (!await init()) return false;
    try {
      final enabled = await _android?.areNotificationsEnabled();
      return enabled ?? true;
    } catch (error, stack) {
      _report('permission check failed', error, stack);
      return false;
    }
  }

  /// Schedules (or replaces, by [id]) a reminder to fire at [when] with the
  /// given [title]/[body]. Times in the past are ignored.
  Future<void> schedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
  }) async {
    if (!await init()) return;

    try {
      final scheduledDate = tz.TZDateTime.from(when, tz.local);
      if (!scheduledDate.isAfter(tz.TZDateTime.now(tz.local))) return;

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (error, stack) {
      _report('schedule failed', error, stack);
    }
  }

  /// Cancels the reminder with [id], if any is pending.
  Future<void> cancel(int id) async {
    if (!await init()) return;
    try {
      await _plugin.cancel(id);
    } catch (error, stack) {
      _report('cancel failed', error, stack);
    }
  }

  /// Cancels every pending reminder.
  Future<void> cancelAll() async {
    if (!await init()) return;
    try {
      await _plugin.cancelAll();
    } catch (error, stack) {
      _report('cancelAll failed', error, stack);
    }
  }

  void _report(String what, Object error, StackTrace stack) {
    debugPrintStack(
      label: 'NotificationService: $what: $error',
      stackTrace: stack,
    );
  }
}
