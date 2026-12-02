import 'dart:math' as math;

/// Verified Kaaba coordinates used by the Qibla feature.
const double kaabaLatitude = 21.4225;
const double kaabaLongitude = 39.8262;

enum HeadingQuality { reliable, low, unreliable, unavailable }

enum LocationQuality { good, fair, poor, unavailable }

enum QiblaConfidence { high, medium, low, unavailable }

/// Pure Qibla geometry and reliability helpers.
///
/// Keeping these separate from the widget makes the religiously important
/// bearing calculation unit-testable without platform channels.
class QiblaCalculator {
  const QiblaCalculator._();

  /// Normalizes any degree value into the range [0, 360).
  static double normalizeDegrees(double degrees) =>
      (degrees % 360 + 360) % 360;

  /// Signed shortest rotation from [from] to [to], in (-180, 180].
  static double shortestAngularDifference(double to, double from) {
    var diff = normalizeDegrees(to - from);
    if (diff > 180) diff -= 360;
    return diff;
  }

  /// Initial great-circle bearing from a coordinate to the Kaaba, in degrees
  /// clockwise from true north.
  static double initialBearing({
    required double latitude,
    required double longitude,
    double destinationLatitude = kaabaLatitude,
    double destinationLongitude = kaabaLongitude,
  }) {
    final lat1 = latitude * math.pi / 180;
    final lon1 = longitude * math.pi / 180;
    final lat2 = destinationLatitude * math.pi / 180;
    final lon2 = destinationLongitude * math.pi / 180;
    final dLon = lon2 - lon1;

    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    return normalizeDegrees(math.atan2(y, x) * 180 / math.pi);
  }

  /// Converts a magnetic heading to a true heading using east-positive
  /// declination. Returns null when declination is unavailable.
  static double? magneticToTrueHeading({
    required double magneticHeading,
    double? declinationDegrees,
  }) {
    if (declinationDegrees == null) return null;
    return normalizeDegrees(magneticHeading + declinationDegrees);
  }

  static String directionLabel(double degrees) {
    const directions = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final normalized = normalizeDegrees(degrees);
    return directions[((normalized + 22.5) / 45).floor() % 8];
  }

  static HeadingQuality classifyHeadingAccuracy(double? accuracyDegrees) {
    if (accuracyDegrees == null || accuracyDegrees < 0) {
      return HeadingQuality.unavailable;
    }
    if (accuracyDegrees <= 10) return HeadingQuality.reliable;
    if (accuracyDegrees <= 25) return HeadingQuality.low;
    return HeadingQuality.unreliable;
  }

  static LocationQuality classifyLocationAccuracy(double? accuracyMeters) {
    if (accuracyMeters == null || accuracyMeters < 0) {
      return LocationQuality.unavailable;
    }
    if (accuracyMeters <= 25) return LocationQuality.good;
    if (accuracyMeters <= 100) return LocationQuality.fair;
    return LocationQuality.poor;
  }

  /// Prevents the UI from showing falsely precise guidance.
  static QiblaConfidence confidence({
    required HeadingQuality headingQuality,
    required LocationQuality locationQuality,
    required bool headingIsStale,
    required bool compassAvailable,
    required bool headingReferenceKnown,
  }) {
    if (!compassAvailable || headingQuality == HeadingQuality.unavailable) {
      return QiblaConfidence.unavailable;
    }
    if (headingIsStale || headingQuality == HeadingQuality.unreliable) {
      return QiblaConfidence.unavailable;
    }
    if (!headingReferenceKnown) return QiblaConfidence.low;
    if (locationQuality == LocationQuality.unavailable ||
        locationQuality == LocationQuality.poor) {
      return QiblaConfidence.low;
    }
    if (headingQuality == HeadingQuality.low ||
        locationQuality == LocationQuality.fair) {
      return QiblaConfidence.medium;
    }
    return QiblaConfidence.high;
  }
}
