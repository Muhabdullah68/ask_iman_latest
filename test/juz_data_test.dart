import 'package:ask_iman/features/quran/data/surahs_data.dart';
import 'package:ask_iman/web/pages/quran/juz_data.dart';
import 'package:flutter_test/flutter_test.dart';

int _ayahs(int s) => SurahsData.surahs[s - 1]['ayahs'] as int;

void main() {
  test('juz 2 is 2:142-2:252 and lists only Al-Baqarah', () {
    final r = juzRange(2);
    expect(
      (r.startSurah, r.startAyah, r.endSurah, r.endAyah),
      (2, 142, 2, 252),
    );
    expect(surahsInJuz(2), [2]);
  });

  test('juz 4 ends at 4:23 and includes surah 4', () {
    final r = juzRange(4);
    expect((r.endSurah, r.endAyah), (4, 23));
    expect(surahsInJuz(4), [3, 4]);
  });

  test('a juz followed by a surah start ends on the previous surah', () {
    // Juz 14 ends with An-Nahl (16:128); juz 15 starts at 17:1.
    final r = juzRange(14);
    expect((r.endSurah, r.endAyah), (16, 128));
    expect(surahsInJuz(14), [15, 16]);
  });

  test('the 30 juz cover every ayah exactly once, in order', () {
    var total = 0;
    for (var n = 1; n <= 30; n++) {
      final r = juzRange(n);
      expect(surahsInJuz(n), isNotEmpty, reason: 'juz $n');
      // Count ayat inside the range.
      for (var s = r.startSurah; s <= r.endSurah; s++) {
        final from = s == r.startSurah ? r.startAyah : 1;
        final to = s == r.endSurah ? r.endAyah : _ayahs(s);
        total += to - from + 1;
      }
      if (n < 30) {
        final next = juzRange(n + 1);
        final follows = r.endAyah == _ayahs(r.endSurah)
            ? (next.startSurah, next.startAyah) == (r.endSurah + 1, 1)
            : (next.startSurah, next.startAyah) == (r.endSurah, r.endAyah + 1);
        expect(follows, isTrue, reason: 'juz $n -> ${n + 1}');
      }
    }
    expect(total, 6236);
  });
}
