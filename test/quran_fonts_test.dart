import 'package:ask_iman/features/quran/data/quran_fonts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const withOpen = '\u0647\u064F\u062F\u08F0\u0649'; // 2:2, open fathatan U+08F0

  test('all five Arabic fonts are offered, KFGQPC first', () {
    expect(kQuranFonts.map((f) => f.id), [
      'KfgqpcHafs',
      'AlMushaf',
      'AlMajeed',
      'AlQalam',
      'PDMS_Saleem',
    ]);
    expect(resolveQuranFont('AlQalam'), 'AlQalam');
    expect(resolveQuranFont('Unknown'), kDefaultQuranFont);
    expect(resolveQuranFont(null), kDefaultQuranFont);
  });

  test('KFGQPC text is drawn unchanged in the KFGQPC font', () {
    expect(quranTextFor(withOpen, 'KfgqpcHafs'), withOpen);
    expect(quranFontFallback('KfgqpcHafs'), isNull);
  });

  test('classic fonts get standard tanween and a KFGQPC fallback', () {
    for (final f in ['AlMushaf', 'AlMajeed', 'AlQalam', 'PDMS_Saleem']) {
      final out = quranTextFor(withOpen, f);
      expect(out, '\u0647\u064F\u062F\u064B\u0649', reason: f); // U+064B fathatan
      expect(out.runes.where((r) => r >= 0x08F0 && r <= 0x08F2), isEmpty);
      expect(quranFontFallback(f), ['KfgqpcHafs']);
    }
    // Only the three open tanween marks change; letters stay as they are.
    const plain = 'ٱلۡحَمۡدُ لِلَّهِ';
    expect(quranTextFor(plain, 'AlQalam'), plain);
  });
}
