import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ask_iman/features/ibadah/qibla_calculator.dart';

/// Independent reference calculation using haversine central angle plus the
/// spherical law of cosines for the initial bearing.
double referenceBearing({
  required double lat1,
  required double lon1,
  required double lat2,
  required double lon2,
}) {
  final phi1 = lat1 * math.pi / 180;
  final phi2 = lat2 * math.pi / 180;
  final deltaLon = (lon2 - lon1) * math.pi / 180;
  final deltaPhi = phi2 - phi1;

  final a = math.pow(math.sin(deltaPhi / 2), 2) +
      math.cos(phi1) * math.cos(phi2) * math.pow(math.sin(deltaLon / 2), 2);
  final deltaSigma = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  if (deltaSigma == 0) return 0;

  final cosBearing = (math.sin(phi2) -
          math.sin(phi1) * math.cos(deltaSigma)) /
      (math.cos(phi1) * math.sin(deltaSigma));
  var bearing = math.acos(
    math.max(-1.0, math.min(1.0, cosBearing)),
  );
  if (math.sin(deltaLon) < 0) bearing = 2 * math.pi - bearing;

  return (bearing * 180 / math.pi + 360) % 360;
}

void main() {
  group('QiblaCalculator.initialBearing', () {
    const cities = <String, (double, double, double)>{
      'Lahore': (31.5204, 74.3587, 260.366),
      'Karachi': (24.8607, 67.0011, 267.741),
      'Islamabad': (33.6844, 73.0479, 255.912),
      'Makkah': (21.4225, 39.8262, 0.0),
      'London': (51.5074, -0.1278, 118.987),
      'Amsterdam': (52.3676, 4.9041, 125.595),
      'New York': (40.7128, -74.006, 58.482),
    };

    for (final entry in cities.entries) {
      test('matches reference value for ${entry.key}', () {
        final (lat, lon, expected) = entry.value;
        expect(
          QiblaCalculator.initialBearing(latitude: lat, longitude: lon),
          closeTo(expected, 0.6),
        );
      });
    }

    test('agrees with independent law-of-cosines calculation', () {
      final samples = <(double, double)>[
        (31.5204, 74.3587),
        (51.5074, -0.1278),
        (40.7128, -74.006),
        (-33.8688, 151.2093),
      ];
      for (final (lat, lon) in samples) {
        final actual = QiblaCalculator.initialBearing(
          latitude: lat,
          longitude: lon,
        );
        final expected = referenceBearing(
          lat1: lat,
          lon1: lon,
          lat2: kaabaLatitude,
          lon2: kaabaLongitude,
        );
        expect(actual, closeTo(expected, 0.01));
      }
    });
  });

  group('heading helpers', () {
    test('normalizes degrees and shortest angular difference', () {
      expect(QiblaCalculator.normalizeDegrees(-10), 350);
      expect(QiblaCalculator.normalizeDegrees(370), 10);
      expect(
        QiblaCalculator.shortestAngularDifference(350, 10),
        -20,
      );
      expect(
        QiblaCalculator.shortestAngularDifference(10, 350),
        20,
      );
    });

    test('converts magnetic heading with east-positive declination', () {
      final heading = QiblaCalculator.magneticToTrueHeading(
        magneticHeading: 358,
        declinationDegrees: 5,
      );
      expect(heading, 3);
      expect(
        QiblaCalculator.magneticToTrueHeading(
          magneticHeading: 90,
          declinationDegrees: null,
        ),
        isNull,
      );
    });

    test('classifies reliability and suppresses false precision', () {
      expect(
        QiblaCalculator.classifyHeadingAccuracy(4),
        HeadingQuality.reliable,
      );
      expect(QiblaCalculator.classifyHeadingAccuracy(40), HeadingQuality.unreliable);
      expect(
        QiblaCalculator.classifyLocationAccuracy(200),
        LocationQuality.poor,
      );

      final unavailable = QiblaCalculator.confidence(
        headingQuality: HeadingQuality.unreliable,
        locationQuality: LocationQuality.good,
        headingIsStale: false,
        compassAvailable: true,
        headingReferenceKnown: true,
      );
      expect(unavailable, QiblaConfidence.unavailable);

      final high = QiblaCalculator.confidence(
        headingQuality: HeadingQuality.reliable,
        locationQuality: LocationQuality.good,
        headingIsStale: false,
        compassAvailable: true,
        headingReferenceKnown: true,
      );
      expect(high, QiblaConfidence.high);
    });
  });
}
