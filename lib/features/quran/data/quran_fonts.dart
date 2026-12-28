// lib/features/quran/data/quran_fonts.dart
// ─────────────────────────────────────────────────────────────────────────────
// Arabic fonts for Quran text in the app.
//
// The Quran text is KFGQPC's official Hafs text (see kfgqpc_text.dart). The
// KFGQPC Hafs font draws every character in it. The four classic fonts were
// measured against all 6,236 ayahs; none of them contains the open tanween
// marks (U+08F0 to U+08F2), and some lack small waw (U+06E5), the sajdah sign
// (U+06E9) or the imala dot (U+065C). Without help those show as dotted
// circles, which is why they were removed earlier.
//
// They are back with two display-only adjustments, applied only when one of
// them is selected (the stored text is never changed):
//  * open tanween is drawn as the standard tanween of the same vowel
//    (U+08F0→U+064B, U+08F1→U+064C, U+08F2→U+064D). It is the same tanween;
//    the open form is a mushaf convention marking ikhfa or idgham.
//  * any other character the font lacks is drawn from KFGQPC Hafs through
//    fontFamilyFallback.
// ─────────────────────────────────────────────────────────────────────────────

const String kDefaultQuranFont = 'KfgqpcHafs';

/// Fonts offered in the font pickers, default first.
const List<({String id, String name})> kQuranFonts = [
  (id: 'KfgqpcHafs', name: 'KFGQPC Hafs · Uthmani (Madinah Mushaf)'),
  (id: 'AlMushaf', name: 'Al Mushaf'),
  (id: 'AlMajeed', name: 'Al Majeed'),
  (id: 'AlQalam', name: 'Indo-Pak (Al Qalam)'),
  (id: 'PDMS_Saleem', name: 'Saleem (PDMS)'),
];

final Set<String> kQuranFontIds = {for (final f in kQuranFonts) f.id};

bool isQuranFont(String? id) => id != null && kQuranFontIds.contains(id);

/// [id] if it is an offered font, otherwise the default.
String resolveQuranFont(String? id) =>
    isQuranFont(id) ? id! : kDefaultQuranFont;

/// True for the font that draws the official text completely by itself.
bool isCompleteQuranFont(String? id) => id == null || id == kDefaultQuranFont;

const Map<int, int> _openTanween = {
  0x08F0: 0x064B, // open fathatan  → fathatan
  0x08F1: 0x064C, // open dammatan  → dammatan
  0x08F2: 0x064D, // open kasratan  → kasratan
};

/// Text to draw with [font]. Unchanged for KFGQPC Hafs.
String quranTextFor(String text, String? font) {
  if (isCompleteQuranFont(font) || !_hasOpenTanween(text)) return text;
  final out = StringBuffer();
  for (final r in text.runes) {
    out.writeCharCode(_openTanween[r] ?? r);
  }
  return out.toString();
}

bool _hasOpenTanween(String text) {
  for (final u in text.codeUnits) {
    if (u >= 0x08F0 && u <= 0x08F2) return true;
  }
  return false;
}

/// Fallback so characters a classic font lacks come from KFGQPC Hafs.
List<String>? quranFontFallback(String? font) =>
    isCompleteQuranFont(font) ? null : const [kDefaultQuranFont];
