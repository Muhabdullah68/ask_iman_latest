// lib/core/services/azan_playback_controller.dart
//
// Single authoritative controller for the active Azan session.
//
// It coordinates the in-app audio player with the local notification that
// carries the scheduled OS sound. Every Stop command (notification action,
// notification tap, app resume, or UI button) goes through this controller so
// there is only one place that can release audio and dismiss the notification.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';

import 'audio/mobile_audio_tag.dart'
    if (dart.library.html) 'audio/web_audio_tag.dart';

/// Lifecycle of one Azan playback session.
enum AzanPlaybackState {
  idle,
  scheduled,
  starting,
  playing,
  stopping,
  completed,
  failed,
}

typedef CancelAzanNotification = Future<void> Function(int notificationId);

enum AzanPlayerEvent { completed }

/// Minimal player surface so the state machine can be unit-tested without
/// spinning up platform audio channels.
abstract class AzanAudioSource {
  Future<void> setAsset(
    String path, {
    required String id,
    required String title,
  });
  Future<void> play();
  Future<void> stop();
  Stream<AzanPlayerEvent> get events;
  void dispose();
}

class _JustAudioAzanSource implements AzanAudioSource {
  _JustAudioAzanSource() {
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _controller.add(AzanPlayerEvent.completed);
      }
    });
  }

  final AudioPlayer _player = AudioPlayer();
  final StreamController<AzanPlayerEvent> _controller =
      StreamController<AzanPlayerEvent>.broadcast();

  @override
  Stream<AzanPlayerEvent> get events => _controller.stream;

  @override
  Future<void> setAsset(
    String path, {
    required String id,
    required String title,
  }) {
    return _player.setAudioSource(
      AudioSource.asset(
        path,
        tag: MediaItem(
          id: id,
          album: 'Azan',
          title: title,
          artist: 'ASK Iman',
        ),
      ),
    );
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> stop() => _player.stop();

  @override
  void dispose() {
    _controller.close();
    _player.dispose();
  }
}

class AzanPlaybackController extends ChangeNotifier {
  AzanPlaybackController._({AzanAudioSource? player})
      : _player = kIsWeb ? null : (player ?? _JustAudioAzanSource()) {
    _playerSub = _player?.events.listen((event) {
      if (event == AzanPlayerEvent.completed) unawaited(_complete());
    });
  }

  /// Exposes the same controller with an injected player for tests.
  factory AzanPlaybackController.withPlayer(AzanAudioSource player) =>
      AzanPlaybackController._(player: player);

  static final AzanPlaybackController instance = AzanPlaybackController._();

  AzanAudioSource? _player;
  StreamSubscription<AzanPlayerEvent>? _playerSub;
  Timer? _watchdog;
  CancelAzanNotification? _notificationCanceller;

  AzanPlaybackState _state = AzanPlaybackState.idle;
  String? _activeEventId;
  String? _prayerName;
  int? _notificationId;
  String? _lastError;

  AzanPlaybackState get state => _state;
  String? get activeEventId => _activeEventId;
  String? get prayerName => _prayerName;
  String? get lastError => _lastError;
  bool get isPlaying =>
      _state == AzanPlaybackState.starting ||
      _state == AzanPlaybackState.playing;

  /// Called once by [NotificationService.initialize] so the controller can
  /// dismiss the exact notification that owns the currently playing sound.
  void setNotificationCanceller(CancelAzanNotification canceller) {
    _notificationCanceller = canceller;
  }

  /// Records that an Azan is scheduled without starting playback.
  ///
  /// The pending notification is deliberately NOT recorded as owned: a Stop
  /// press (or app resume) must only silence an Azan that is sounding, never
  /// cancel the next one that has yet to fire. A session that is already
  /// playing is left untouched.
  void markScheduled({
    required String eventId,
    required String prayerName,
    required DateTime fireAt,
    required int notificationId,
  }) {
    if (isPlaying) return;
    _activeEventId = eventId;
    _prayerName = prayerName;
    _notificationId = null;
    _state = AzanPlaybackState.scheduled;
    _lastError = null;
    notifyListeners();
  }

  /// Starts (or resumes) in-app Azan audio for one prayer event.
  ///
  /// Repeated calls with the same [eventId] are ignored, which prevents
  /// duplicate streams when a notification action is tapped more than once.
  Future<void> start({
    required String eventId,
    required String prayerName,
    String soundName = 'allah_o_akbar01',
    int? notificationId,
  }) async {
    if (isPlaying && _activeEventId == eventId) return;

    if (isPlaying && _activeEventId != eventId) {
      await stop(cancelNotification: false);
    }

    final safeSound = RegExp(r'^[a-z0-9_]+$').hasMatch(soundName)
        ? soundName
        : 'allah_o_akbar01';

    _activeEventId = eventId;
    _prayerName = prayerName;
    _notificationId = notificationId;
    _lastError = null;
    _setState(AzanPlaybackState.starting);

    final player = _player;
    if (player == null) {
      _lastError = 'Audio playback is not available on this platform.';
      _setState(AzanPlaybackState.failed);
      return;
    }

    try {
      await player.setAsset(
        'assets/sounds/$safeSound.mp3',
        id: eventId,
        title: '$prayerName Azan',
      );
      await player.play();
      _watchdog?.cancel();
      // A stuck player must never leave the app in PLAYING forever.
      _watchdog = Timer(const Duration(minutes: 4), () => unawaited(_complete()));
      _setState(AzanPlaybackState.playing);
    } catch (e) {
      _lastError = e.toString();
      _setState(AzanPlaybackState.failed);
    }
  }

  /// Stops audio and dismisses the notification that owns the sound.
  Future<void> stop({
    String? eventId,
    bool cancelNotification = true,
  }) async {
    if (eventId != null &&
        _activeEventId != null &&
        eventId != _activeEventId) {
      return;
    }

    final ownedNotificationId = _notificationId;
    _watchdog?.cancel();

    // Nothing is sounding: keep the scheduled state (and the pending
    // notification) intact, only make sure the player is quiet.
    if (!isPlaying && ownedNotificationId == null) {
      try {
        await _player?.stop();
      } catch (_) {}
      return;
    }

    _setState(AzanPlaybackState.stopping);

    try {
      await _player?.stop();
    } catch (_) {
      // Stop must be best-effort; never leave the controller stuck.
    }

    _activeEventId = null;
    _prayerName = null;
    _notificationId = null;

    if (cancelNotification && ownedNotificationId != null) {
      await cancelNotificationById(ownedNotificationId);
    }

    _setState(AzanPlaybackState.idle);
  }

  /// Dismisses a specific Azan notification, including one whose notification
  /// ID is only known from a tapped action response.
  Future<void> cancelNotificationById(int id) async {
    try {
      await _notificationCanceller?.call(id);
    } catch (_) {
      // The notification may already have been removed by the action itself.
    }
  }

  /// Handles both notification-body taps and Stop actions.
  Future<void> handleNotificationResponse(NotificationResponse response) async {
    final isAzan = (response.payload ?? '').startsWith('azan|') ||
        response.actionId == 'stop_azan';
    if (!isAzan) return;
    await stop(cancelNotification: false);
    final responseId = response.id;
    if (responseId != null) {
      await cancelNotificationById(responseId);
    }
  }

  /// Foreground test path used by settings. Exercises the same state machine
  /// as a real event, including Stop and automatic completion.
  Future<void> preview() => start(
        eventId: 'azan_preview_${DateTime.now().microsecondsSinceEpoch}',
        prayerName: 'Azan Test',
        soundName: 'allah_o_akbar01',
      );

  Future<void> _complete() async {
    final ownedNotificationId = _notificationId;
    _watchdog?.cancel();
    _setState(AzanPlaybackState.completed);
    if (ownedNotificationId != null) {
      await cancelNotificationById(ownedNotificationId);
    }
    _notificationId = null;
  }

  void _setState(AzanPlaybackState next) {
    if (_state == next) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _playerSub?.cancel();
    _watchdog?.cancel();
    _player?.dispose();
    _player = null;
    super.dispose();
  }
}

/// Background isolate entry point for Stop actions.
///
/// Runs in a fresh isolate, so it must not touch the app's audio player (that
/// would spin up a second player that owns nothing). Dismissing the shown
/// notification is what silences the OS-played Azan sound.
@pragma('vm:entry-point')
Future<void> azanBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  final id = response.id;
  if (id == null) return;
  try {
    await FlutterLocalNotificationsPlugin().cancel(id);
  } catch (_) {
    // Already dismissed by the action itself.
  }
}
