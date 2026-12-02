// lib/core/services/notification_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// AZAN-ONLY NOTIFICATION PIPELINE
//
// The plugin is initialized for real so PrayerService can schedule the five
// daily Azan notifications. All Stop / dismiss actions are routed through
// AzanPlaybackController. Family/charity/community reminder helpers remain
// intentionally no-op.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/foundation.dart' show kIsWeb;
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
    if (kIsWeb) return;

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
      return active.where((n) => (n.id ?? -1) >= 10 && (n.id ?? -1) <= 14).toList();
    } catch (_) {
      return const [];
    }
  }

  // Family reminder helpers stay disabled (out of the approved scope).
  static Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    String? soundName,
    bool recurring = false,
    List<int>? days,
  }) async {}

  static Future<void> cancelReminder(int notificationId) async {}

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
