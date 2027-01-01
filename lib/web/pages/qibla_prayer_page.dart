// lib/web/pages/qibla_prayer_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE: Qibla Finder (/qibla) and Prayer Times (/prayer-times).
//
// Both use the same location: the browser's location, or a city the visitor
// picks when location is blocked. The Qibla bearing comes from the app's
// tested QiblaCalculator; prayer times from PrayerService (adhan package), so
// web and app always agree.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;

import '../../core/services/prayer_service.dart';
import '../../core/theme/figma_tokens.dart';
import '../../features/ibadah/qibla_calculator.dart';
import '../widgets/web_widgets.dart';

/// City centres (latitude, longitude) for visitors who do not share location.
const List<({String name, double lat, double lng})> kQiblaCities = [
  (name: 'Karachi, Pakistan', lat: 24.8607, lng: 67.0011),
  (name: 'Lahore, Pakistan', lat: 31.5204, lng: 74.3587),
  (name: 'Islamabad, Pakistan', lat: 33.6844, lng: 73.0479),
  (name: 'Rawalpindi, Pakistan', lat: 33.5651, lng: 73.0169),
  (name: 'Peshawar, Pakistan', lat: 34.0151, lng: 71.5249),
  (name: 'Quetta, Pakistan', lat: 30.1798, lng: 66.9750),
  (name: 'Multan, Pakistan', lat: 30.1575, lng: 71.5249),
  (name: 'Faisalabad, Pakistan', lat: 31.4504, lng: 73.1350),
  (name: 'Hyderabad, Pakistan', lat: 25.3960, lng: 68.3578),
  (name: 'Kabul, Afghanistan', lat: 34.5553, lng: 69.2075),
  (name: 'Delhi, India', lat: 28.6139, lng: 77.2090),
  (name: 'Dhaka, Bangladesh', lat: 23.8103, lng: 90.4125),
  (name: 'Madinah, Saudi Arabia', lat: 24.4686, lng: 39.6142),
  (name: 'Riyadh, Saudi Arabia', lat: 24.7136, lng: 46.6753),
  (name: 'Dubai, UAE', lat: 25.2048, lng: 55.2708),
  (name: 'Doha, Qatar', lat: 25.2854, lng: 51.5310),
  (name: 'Istanbul, Turkey', lat: 41.0082, lng: 28.9784),
  (name: 'Cairo, Egypt', lat: 30.0444, lng: 31.2357),
  (name: 'Kuala Lumpur, Malaysia', lat: 3.1390, lng: 101.6869),
  (name: 'Jakarta, Indonesia', lat: -6.2088, lng: 106.8456),
  (name: 'London, UK', lat: 51.5074, lng: -0.1278),
  (name: 'Birmingham, UK', lat: 52.4862, lng: -1.8904),
  (name: 'Manchester, UK', lat: 53.4808, lng: -2.2426),
  (name: 'New York, USA', lat: 40.7128, lng: -74.0060),
  (name: 'Chicago, USA', lat: 41.8781, lng: -87.6298),
  (name: 'Houston, USA', lat: 29.7604, lng: -95.3698),
  (name: 'Toronto, Canada', lat: 43.6532, lng: -79.3832),
  (name: 'Sydney, Australia', lat: -33.8688, lng: 151.2093),
];

/// Great-circle distance in kilometres.
double distanceToKaabaKm(double lat, double lng) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(kaabaLatitude - lat);
  final dLng = rad(kaabaLongitude - lng);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat)) *
          math.cos(rad(kaabaLatitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a.toDouble()));
}

String _compassPoint(double deg) {
  const names = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  return names[((deg + 22.5) % 360 ~/ 45)];
}

class QiblaPrayerPage extends StatefulWidget {
  /// true = Qibla first (/qibla), false = Prayer Times first (/prayer-times).
  final bool qiblaFirst;
  const QiblaPrayerPage({super.key, this.qiblaFirst = true});

  @override
  State<QiblaPrayerPage> createState() => _QiblaPrayerPageState();
}

class _QiblaPrayerPageState extends State<QiblaPrayerPage> {
  final _svc = PrayerService();
  String? _city;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    _svc.addListener(_changed);
  }

  @override
  void dispose() {
    _svc.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _asked = true;
      _city = null;
    });
    await _svc.refresh();
  }

  void _pickCity(String? name) {
    if (name == null) return;
    final c = kQiblaCities.firstWhere((c) => c.name == name);
    setState(() => _city = name);
    _svc.setManualLocation(c.lat, c.lng);
  }

  @override
  Widget build(BuildContext context) {
    final pos = _svc.position;
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final qibla = _QiblaCard(position: pos);
    final prayer = _PrayerCard(svc: _svc, hasPosition: pos != null);
    final first = widget.qiblaFirst ? qibla : prayer;
    final second = widget.qiblaFirst ? prayer : qibla;
    return WebPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          WebSectionHeader(
            eyebrow: 'Tools',
            title: widget.qiblaFirst ? 'Qibla Finder' : 'Prayer Times',
            subtitle: widget.qiblaFirst
                ? 'The direction of the Kaaba in Makkah from where you are, '
                      'with today\'s prayer times.'
                : 'Today\'s prayer times for your location, with the Qibla '
                      'direction.',
          ),
          const SizedBox(height: 24),
          _LocationBar(
            loading: _svc.isLoading,
            error: _asked && pos == null ? _svc.error : null,
            position: pos,
            city: _city,
            onUseLocation: _useMyLocation,
            onPickCity: _pickCity,
          ),
          const SizedBox(height: 20),
          if (wide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: first),
                  const SizedBox(width: 20),
                  Expanded(child: second),
                ],
              ),
            )
          else ...[
            first,
            const SizedBox(height: 20),
            second,
          ],
        ],
      ),
    );
  }
}

BoxDecoration _cardDeco(BuildContext context) {
  final figma = context.figma;
  return BoxDecoration(
    color: figma.surfaceCard,
    borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
    border: Border.all(color: figma.borderHairline),
    boxShadow: figma.cardShadows,
  );
}

class _LocationBar extends StatelessWidget {
  final bool loading;
  final String? error;
  final Position? position;
  final String? city;
  final VoidCallback onUseLocation;
  final ValueChanged<String?> onPickCity;
  const _LocationBar({
    required this.loading,
    required this.error,
    required this.position,
    required this.city,
    required this.onUseLocation,
    required this.onPickCity,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final status = loading
        ? 'Finding your location…'
        : city != null
        ? 'Using $city'
        : position != null
        ? 'Using your location '
              '(${position!.latitude.toStringAsFixed(2)}, '
              '${position!.longitude.toStringAsFixed(2)})'
        : 'Share your location or choose a city.';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: _cardDeco(context),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(Icons.place_rounded, color: figma.accentGoldAmber),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: figma.textHeading,
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Location is not available (${error!.replaceFirst('Exception: ', '')}). '
                      'Choose your city instead.',
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 13,
                        color: figma.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          WebButton(
            label: 'Use my location',
            icon: Icons.my_location_rounded,
            loading: loading,
            onPressed: onUseLocation,
          ),
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              initialValue: city,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Or choose a city',
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: [
                for (final c in kQiblaCities)
                  DropdownMenuItem(
                    value: c.name,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: onPickCity,
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaCard extends StatelessWidget {
  final Position? position;
  const _QiblaCard({required this.position});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final double? bearing = position == null
        ? null
        : QiblaCalculator.initialBearing(
            latitude: position!.latitude,
            longitude: position!.longitude,
          );
    final double? km = position == null
        ? null
        : distanceToKaabaKm(position!.latitude, position!.longitude);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDeco(context),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.explore_rounded, color: figma.accentGoldAmber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Qibla direction',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: figma.textHeading,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: 240,
            height: 240,
            child: CustomPaint(
              painter: _CompassPainter(
                bearing: bearing,
                ring: figma.borderHairline,
                text: figma.textMuted,
                north: figma.textHeading,
                arrow: FigmaTokens.brandDeepGreen,
                gold: figma.accentGoldAmber,
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (bearing == null)
            Text(
              'Share your location or choose a city to see the Qibla.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 14,
                color: figma.textMuted,
              ),
            )
          else ...[
            Text(
              '${bearing.toStringAsFixed(1)}° ${_compassPoint(bearing)}',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: figma.textHeading,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'clockwise from true north · ${km!.round()} km to the Kaaba',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 14,
                color: figma.textBody,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'How to use: hold a compass flat, turn until it points north, '
              'then face ${bearing.toStringAsFixed(0)}° to the right of north. '
              'A phone compass shows magnetic north, which can differ from true '
              'north by a few degrees. The Ask Iman app corrects this '
              'automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13,
                height: 1.6,
                color: figma.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double? bearing;
  final Color ring, text, north, arrow, gold;
  _CompassPainter({
    required this.bearing,
    required this.ring,
    required this.text,
    required this.north,
    required this.arrow,
    required this.gold,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 4;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ring,
    );
    for (var d = 0; d < 360; d += 15) {
      final a = (d - 90) * math.pi / 180;
      final long = d % 90 == 0;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - (long ? 14 : 7));
      final p2 = c + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = long ? 2 : 1
          ..color = text.withValues(alpha: long ? 0.9 : 0.5),
      );
    }
    const labels = {'N': 0, 'E': 90, 'S': 180, 'W': 270};
    labels.forEach((l, d) {
      final a = (d - 90) * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: l,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: l == 'N' ? north : text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.cos(a), math.sin(a)) * (r - 28);
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    });
    if (bearing == null) return;
    final a = (bearing! - 90) * math.pi / 180;
    final dir = Offset(math.cos(a), math.sin(a));
    final tip = c + dir * (r - 40);
    canvas.drawLine(
      c,
      tip,
      Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = arrow,
    );
    final side = Offset(-dir.dy, dir.dx);
    final head = Path()
      ..moveTo(tip.dx + dir.dx * 14, tip.dy + dir.dy * 14)
      ..lineTo(tip.dx + side.dx * 9, tip.dy + side.dy * 9)
      ..lineTo(tip.dx - side.dx * 9, tip.dy - side.dy * 9)
      ..close();
    canvas.drawPath(head, Paint()..color = arrow);
    canvas.drawCircle(c, 7, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.bearing != bearing;
}

class _PrayerCard extends StatelessWidget {
  final PrayerService svc;
  final bool hasPosition;
  const _PrayerCard({required this.svc, required this.hasPosition});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final prayers = hasPosition ? svc.todayPrayers : const <PrayerInfo>[];
    final label = TextStyle(
      fontFamily: FigmaTokens.fontFamilyUiSans,
      fontSize: 15,
      color: figma.textBody,
    );
    Widget row(String name, String time, {bool next = false}) => Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: next ? figma.accentGoldSurface : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              next ? '$name · next' : name,
              style: label.copyWith(
                fontWeight: next ? FontWeight.w800 : FontWeight.w600,
                color: figma.textHeading,
              ),
            ),
          ),
          Text(
            time,
            style: label.copyWith(
              fontWeight: FontWeight.w800,
              color: figma.textHeading,
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDeco(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.mosque_outlined, color: figma.accentGoldAmber),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Today's prayer times",
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: figma.textHeading,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            HijriDate.today.formatted,
            style: label.copyWith(fontSize: 13, color: figma.textMuted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 250,
                child: DropdownButtonFormField<String>(
                  initialValue: svc.calculationMethodName,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Calculation method',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: [
                    for (final m in kCalculationMethods.keys)
                      DropdownMenuItem(
                        value: m,
                        child: Text(m, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) svc.setCalculationMethod(v);
                  },
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  initialValue: svc.madhabName == 'Hanafi'
                      ? 'Hanafi'
                      : "Shafi'i",
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Asr time',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Hanafi', child: Text('Hanafi')),
                    DropdownMenuItem(
                      value: "Shafi'i",
                      child: Text(
                        "Shafi'i, Maliki, Hanbali",
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) svc.setMadhab(v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (prayers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Share your location or choose a city to see prayer times.',
                textAlign: TextAlign.center,
                style: label.copyWith(color: figma.textMuted),
              ),
            )
          else ...[
            for (final p in prayers.take(1))
              row(p.name, p.timeFormatted, next: p.isNext),
            row('Sunrise', svc.sunriseFormatted),
            for (final p in prayers.skip(1))
              row(p.name, p.timeFormatted, next: p.isNext),
            const SizedBox(height: 10),
            Text(
              'Times are shown in this device\'s time zone. Your mosque may '
              'differ by a few minutes.',
              style: label.copyWith(fontSize: 12.5, color: figma.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
