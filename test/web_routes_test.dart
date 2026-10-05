import 'package:flutter_test/flutter_test.dart';
import 'package:ask_iman/features/quran/data/surahs_data.dart';
import 'package:ask_iman/web/data/surah_pdf_slugs.dart';
import 'package:ask_iman/web/web_router.dart' show WebRoutes;

void main() {
  group('WebRoutes.surah', () {
    test('bare surah has no query string', () {
      expect(WebRoutes.surah(2), '/quran/surah/2');
    });

    test('preserves tarjuma mode', () {
      expect(WebRoutes.surah(2, tarjuma: true), '/quran/surah/2?mode=tarjuma');
    });

    test('includes a valid ayah', () {
      expect(
        WebRoutes.surah(2, ayah: 5, tarjuma: true),
        '/quran/surah/2?mode=tarjuma&ayah=5',
      );
    });

    test('drops a non-positive ayah', () {
      expect(WebRoutes.surah(2, ayah: 0), '/quran/surah/2');
      expect(WebRoutes.surah(2, ayah: -3), '/quran/surah/2');
    });
  });

  group('WebRoutes.pdf', () {
    test('builds the pdf route', () {
      expect(WebRoutes.pdf(36), '/quran/pdf?surah=36');
    });
  });

  group('clampSurahParam', () {
    test('parses a valid value', () {
      expect(clampSurahParam('18'), 18);
    });

    test('falls back to 1 for missing or unparseable input', () {
      expect(clampSurahParam(null), 1);
      expect(clampSurahParam('abc'), 1);
      expect(clampSurahParam(''), 1);
    });

    test('clamps out-of-range values', () {
      expect(clampSurahParam('0'), 1);
      expect(clampSurahParam('-5'), 1);
      expect(clampSurahParam('999'), 114);
    });
  });

  group('PDF slugs', () {
    test('covers every surah exactly once', () {
      expect(surahPdfSlugs.length, SurahsData.surahs.length);
      expect(
        surahPdfSlugs.map((s) => surahPdfSlugs.toSet().contains(s)).length,
        surahPdfSlugs.length,
      );
    });

    test('uses no empty or duplicate-prone slugs for distinct names', () {
      expect(surahPdfSlugs.every((s) => s.isNotEmpty), isTrue);
      // 23 and 73 are both Al-Mu'minun, so a repeat is expected exactly twice.
      final counts = <String, int>{};
      for (final s in surahPdfSlugs) {
        counts[s] = (counts[s] ?? 0) + 1;
      }
      expect(counts['Muminun'], 2);
    });

    test('asset path is null only for surahs known to have no PDF', () {
      for (var s = 1; s <= SurahsData.surahs.length; s++) {
        final path = surahPdfAssetPath(s);
        if (surahsWithoutPdf.contains(s)) {
          expect(path, isNull, reason: 'surah $s');
        } else {
          expect(path, isNotNull, reason: 'surah $s');
          expect(
            path,
            startsWith('assets/pdf/surah_pdfs/'),
            reason: 'surah $s',
          );
        }
      }
    });

    test('rejects out-of-range surahs', () {
      expect(surahPdfAssetPath(0), isNull);
      expect(surahPdfAssetPath(115), isNull);
    });
  });
}
