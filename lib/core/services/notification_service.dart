// lib/core/services/notification_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// LOCAL NOTIFICATION PIPELINE
//
// The plugin is initialized for real so PrayerService can schedule the daily
// Azan notifications. All Stop / dismiss actions are routed through
// AzanPlaybackController. Family group reminders are scheduled here too, on
// their own channels so they never share the Azan sound or ids.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;

import 'azan_playback_controller.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();

  static const String azanChannelId = 'prayer_azan_channel';
  static const String azanChannelName = 'Prayer Azan Notifications';
  static const String stopAzanActionId = 'stop_azan';

  static Future<void> initialize({
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    if (kIsWeb) {
      // Family reminder code builds TZDateTimes on web too.
      tz_data.initializeTimeZones();
      return;
    }

    AzanPlaybackController.instance.setNotificationCanceller(cancelNotification);

    await _configureLocalTimeZone();
    await createAzanChannel();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    final iOS = DarwinInitializationSettings(
      notificationCategories: [
        DarwinNotificationCategory(
          'azan',
          actions: [
            DarwinNotificationAction.plain(stopAzanActionId, 'Stop Azan'),
          ],
        ),
      ],
    );

    await plugin.initialize(
      InitializationSettings(android: android, iOS: iOS),
      onDidReceiveNotificationResponse: (response) async {
        await AzanPlaybackController.instance.handleNotificationResponse(
          response,
        );
        onDidReceiveNotificationResponse?.call(response);
      },
      onDidReceiveBackgroundNotificationResponse:
          onDidReceiveBackgroundNotificationResponse ??
          azanBackgroundNotificationResponse,
    );
  }

  /// Requests POST_NOTIFICATIONS on Android 13+. Other platforms no-op.
  static Future<bool> requestPermission() async {
    if (kIsWeb) return true;
    try {
      final granted = await plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      return granted != false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> createAzanChannel() async {
    if (kIsWeb) return;
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        azanChannelId,
        azanChannelName,
        description: 'Azan (call to prayer) notifications',
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('allah_o_akbar01'),
        playSound: true,
        enableVibration: true,
      ),
    );
  }

  static Future<void> cancelNotification(int notificationId) async {
    if (kIsWeb) return;
    try {
      await plugin.cancel(notificationId);
    } catch (_) {
      // Already dismissed — safe to ignore.
    }
  }

  static Future<List<ActiveNotification>> activeAzanNotifications() async {
    if (kIsWeb) return const [];
    try {
      final active = await plugin.getActiveNotifications();
      // Azan ids span 10–44 (seven days × five prayers).
      return active
          .where((n) => (n.id ?? -1) >= 10 && (n.id ?? -1) <= 44)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Sounds a family reminder may use (files in android res/raw).
  static const List<String> reminderSounds = [
    'alarm1',
    'alarm2',
    'alarm3',
    'alarm4',
    'alarm5',
  ];

  /// Id of the weekly notification for [weekday] (1 = Mon … 7 = Sun) of a
  /// recurring reminder. Kept positive and 32-bit for Android.
  static int reminderDayId(int id, int weekday) =>
      (id + weekday * 7919) % 0x7FFFFFFF;

  /// Schedules a family group reminder.
  ///
  /// * one-off: fires once at [scheduledDate] (skipped if already past);
  /// * [recurring] with [days] (1 = Mon … 7 = Sun): weekly on each day;
  /// * [recurring] without days: daily at the same time.
  ///
  /// Android fixes a channel's sound when it is created, so each sound gets
  /// its own channel.
  static Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    String? soundName,
    bool recurring = false,
    List<int>? days,
  }) async {
    if (kIsWeb) return;
    final sound = reminderSounds.contains(soundName) ? soundName : null;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        sound == null ? 'family_reminders' : 'family_reminders_$sound',
        sound == null ? 'Group Reminders' : 'Group Reminders ($sound)',
        channelDescription: 'Reminders set in your family and friends groups',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: true,
        sound: sound == null ? null : RawResourceAndroidNotificationSound(sound),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      ),
    );

    final now = tz.TZDateTime.now(tz.local);
    Future<void> schedule(
      int notificationId,
      tz.TZDateTime at, [
      DateTimeComponents? repeat,
    ]) async {
      try {
        await plugin.zonedSchedule(
          notificationId,
          title,
          body,
          at,
          details,
          payload: 'reminder|$id',
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: repeat,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e) {
        debugPrint('Reminder: schedule failed ($notificationId): $e');
      }
    }

    // First occurrence at the reminder's clock time on or after now.
    tz.TZDateTime nextAt(bool Function(tz.TZDateTime) matches) {
      var t = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        scheduledDate.hour,
        scheduledDate.minute,
      );
      for (var i = 0; i < 8 && (!t.isAfter(now) || !matches(t)); i++) {
        t = t.add(const Duration(days: 1));
      }
      return t;
    }

    if (!recurring) {
      // "Send now" reminders are due within seconds; an inexact alarm could
      // hold them back for minutes, so show them straight away.
      if (scheduledDate.difference(now) < const Duration(minutes: 1)) {
        try {
          await plugin.show(id, title, body, details, payload: 'reminder|$id');
        } catch (e) {
          debugPrint('Reminder: show failed ($id): $e');
        }
        return;
      }
      await schedule(id, scheduledDate);
      return;
    }
    final weekdays = (days ?? const <int>[])
        .where((d) => d >= 1 && d <= 7)
        .toSet();
    if (weekdays.isEmpty) {
      await schedule(id, nextAt((_) => true), DateTimeComponents.time);
      return;
    }
    for (final d in weekdays) {
      await schedule(
        reminderDayId(id, d),
        nextAt((t) => t.weekday == d),
        DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// Cancels a reminder in every form [scheduleReminder] may have used.
  static Future<void> cancelReminder(int notificationId) async {
    if (kIsWeb) return;
    await cancelNotification(notificationId);
    for (var d = 1; d <= 7; d++) {
      await cancelNotification(reminderDayId(notificationId, d));
    }
  }

  /// Uses the device zone name when available. The timezone package is bundled
  /// already, so no additional dependency is required. An offset-based IANA
  /// fallback keeps scheduling correct for fixed-offset devices; DST zones are
  /// refreshed daily by PrayerService.
  static Future<void> _configureLocalTimeZone() async {
    tz_data.initializeTimeZones();
    final now = DateTime.now();
    try {
      tz.setLocalLocation(tz.getLocation(now.timeZoneName));
      return;
    } catch (_) {
      // Fall through to offset-based location.
    }

    final offset = now.timeZoneOffset;
    final sign = offset.isNegative ? '+' : '-';
    final hours = offset.inHours.abs();
    final minutes = offset.inMinutes.abs() % 60;
    final base = 'Etc/GMT$sign$hours';
    final candidates = <String>[
      if (minutes == 0) base,
      if (minutes != 0) '$base:$minutes',
      'UTC',
    ];
    for (final name in candidates) {
      try {
        tz.setLocalLocation(tz.getLocation(name));
        return;
      } catch (_) {
        // Try next candidate.
      }
    }
  }
}
