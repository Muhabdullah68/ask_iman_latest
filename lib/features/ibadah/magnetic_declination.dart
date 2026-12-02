import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Supplies east-positive magnetic declination in degrees.
///
/// iOS `flutter_compass` already reports true heading, so this is used only on
/// Android, where the plugin reports magnetic heading. The channel is backed by
/// Android's GeomagneticField API and requires no new dependency.
abstract class MagneticDeclinationProvider {
  const MagneticDeclinationProvider();

  Future<double?> getDeclination({
    required double latitude,
    required double longitude,
    double altitude = 0,
    DateTime? time,
  });
}

class MethodChannelMagneticDeclinationProvider
    extends MagneticDeclinationProvider {
  MethodChannelMagneticDeclinationProvider({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.askiman.ask_iman/qibla';

  final MethodChannel _channel;
  String? _cacheKey;
  double? _cachedDeclination;

  @override
  Future<double?> getDeclination({
    required double latitude,
    required double longitude,
    double altitude = 0,
    DateTime? time,
  }) async {
    if (kIsWeb) return null;

    final now = time ?? DateTime.now();
    // Declination changes slowly. A 0.01-degree location bucket and a one-hour
    // time bucket avoid a platform call on every compass frame.
    final key = '${latitude.toStringAsFixed(2)}|'
        '${longitude.toStringAsFixed(2)}|'
        '${now.millisecondsSinceEpoch ~/ 3600000}';
    if (key == _cacheKey && _cachedDeclination != null) {
      return _cachedDeclination;
    }

    try {
      final value = await _channel.invokeMethod<double>(
        'getMagneticDeclination',
        <String, Object?>{
          'latitude': latitude,
          'longitude': longitude,
          'altitude': altitude,
          'timeMillis': now.millisecondsSinceEpoch,
        },
      );
      if (value == null) return null;
      _cacheKey = key;
      _cachedDeclination = value;
      return value;
    } catch (_) {
      // Unsupported platform or failed native call. Caller will mark the
      // heading reference as unknown rather than guessing.
      return null;
    }
  }
}

class NoOpMagneticDeclinationProvider extends MagneticDeclinationProvider {
  const NoOpMagneticDeclinationProvider();

  @override
  Future<double?> getDeclination({
    required double latitude,
    required double longitude,
    double altitude = 0,
    DateTime? time,
  }) =>
      Future<double?>.value(null);
}
