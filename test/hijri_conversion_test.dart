import 'package:ask_iman/core/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Hijri -> Gregorian is the exact inverse of Gregorian -> Hijri', () {
    var g = DateTime(2024, 1, 1);
    for (var i = 0; i < 1500; i++) {
      final h = HijriDate.fromGregorian(g);
      expect(
        HijriDate.toGregorian(h.day, h.month, h.year),
        g,
        reason: '${h.formatted} should map back to $g',
      );
      g = DateTime(g.year, g.month, g.day + 1);
    }
  });

  test('months have 29 or 30 days and follow on from each other', () {
    for (var y = 1445; y <= 1450; y++) {
      for (var m = 1; m <= 12; m++) {
        final n = HijriDate.daysInMonth(m, y);
        expect(n, inInclusiveRange(29, 30));
        final last = HijriDate.toGregorian(n, m, y);
        final next = m == 12
            ? HijriDate.toGregorian(1, 1, y + 1)
            : HijriDate.toGregorian(1, m + 1, y);
        expect(next, DateTime(last.year, last.month, last.day + 1));
      }
    }
  });

  test('known dates (Umm al-Qura, within the documented +/- 1 day)', () {
    // 1 Ramadan 1447 = 18 Feb 2026; Eid al-Fitr 1447 = 20 Mar 2026;
    // Eid al-Adha 1447 = 27 May 2026.
    expect(HijriDate.toGregorian(1, 9, 1447), DateTime(2026, 2, 18));
    expect(HijriDate.toGregorian(1, 10, 1447), DateTime(2026, 3, 20));
    expect(HijriDate.toGregorian(10, 12, 1447), DateTime(2026, 5, 27));
  });
}
