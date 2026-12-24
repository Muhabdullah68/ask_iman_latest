import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ask_iman/core/services/azan_playback_controller.dart';

class FakeAzanPlayer implements AzanAudioSource {
  final StreamController<AzanPlayerEvent> _events =
      StreamController<AzanPlayerEvent>.broadcast();

  int setAssetCalls = 0;
  int playCalls = 0;
  int stopCalls = 0;

  @override
  Stream<AzanPlayerEvent> get events => _events.stream;

  @override
  Future<void> setAsset(
    String path, {
    required String id,
    required String title,
  }) async {
    setAssetCalls++;
  }

  @override
  Future<void> play() async {
    playCalls++;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  void emitCompleted() => _events.add(AzanPlayerEvent.completed);

  @override
  void dispose() => _events.close();
}

void main() {
  test('start enters PLAYING and duplicate event ids do not restart audio',
      () async {
    final fake = FakeAzanPlayer();
    final controller = AzanPlaybackController.withPlayer(fake);

    await controller.start(
      eventId: 'fajr-1',
      prayerName: 'Fajr',
      notificationId: 10,
    );
    expect(controller.state, AzanPlaybackState.playing);

    await controller.start(
      eventId: 'fajr-1',
      prayerName: 'Fajr',
      notificationId: 10,
    );
    expect(fake.setAssetCalls, 1);
    expect(fake.playCalls, 1);

    controller.dispose();
  });

  test('stop releases audio and dismisses the owned notification', () async {
    final fake = FakeAzanPlayer();
    final controller = AzanPlaybackController.withPlayer(fake);
    final cancelled = <int>[];
    controller.setNotificationCanceller((id) async => cancelled.add(id));

    await controller.start(
      eventId: 'dhuhr-1',
      prayerName: 'Dhuhr',
      notificationId: 11,
    );
    await controller.stop();

    expect(fake.stopCalls, 1);
    expect(cancelled, [11]);
    expect(controller.state, AzanPlaybackState.idle);
    expect(controller.activeEventId, isNull);

    controller.dispose();
  });

  test('player completion moves to COMPLETED and clears the notification',
      () async {
    final fake = FakeAzanPlayer();
    final controller = AzanPlaybackController.withPlayer(fake);
    final cancelled = <int>[];
    controller.setNotificationCanceller((id) async => cancelled.add(id));

    await controller.start(
      eventId: 'asr-1',
      prayerName: 'Asr',
      notificationId: 12,
    );
    fake.emitCompleted();
    await Future<void>.delayed(Duration.zero);

    expect(controller.state, AzanPlaybackState.completed);
    expect(cancelled, [12]);

    controller.dispose();
  });

  test('Stop while only scheduled never cancels the pending Azan', () async {
    final fake = FakeAzanPlayer();
    final controller = AzanPlaybackController.withPlayer(fake);
    final cancelled = <int>[];
    controller.setNotificationCanceller((id) async => cancelled.add(id));

    controller.markScheduled(
      eventId: 'maghrib-1',
      prayerName: 'Maghrib',
      fireAt: DateTime.now().add(const Duration(hours: 1)),
      notificationId: 13,
    );
    await controller.stop();

    expect(cancelled, isEmpty);
    expect(controller.state, AzanPlaybackState.scheduled);

    controller.dispose();
  });

  test('rescheduling does not interrupt an Azan that is playing', () async {
    final fake = FakeAzanPlayer();
    final controller = AzanPlaybackController.withPlayer(fake);

    await controller.start(
      eventId: 'isha-1',
      prayerName: 'Isha',
      notificationId: 14,
    );
    controller.markScheduled(
      eventId: 'fajr-2',
      prayerName: 'Fajr',
      fireAt: DateTime.now().add(const Duration(hours: 8)),
      notificationId: 15,
    );

    expect(controller.state, AzanPlaybackState.playing);
    expect(controller.activeEventId, 'isha-1');

    controller.dispose();
  });
}
