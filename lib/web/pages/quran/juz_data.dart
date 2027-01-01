// lib/web/pages/quran/juz_data.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — JUZ (SUPARA) REFERENCE DATA
//
// Single source of truth for the 30 juz of the Qur'an on the web. The start
// position of every juz is stored as an authoritative (surah, ayah) pair so
// the juz bookshelf, tafseer navigator and juz audio all agree on the same
// boundaries.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:ask_iman/features/quran/data/surahs_data.dart';

/// Start (surah, ayah) of each of the 30 juz (1-indexed).
const List<(int, int)> juzStartAyat = [
  (1, 1),
  (2, 142),
  (2, 253),
  (3, 93),
  (4, 24),
  (4, 148),
  (5, 82),
  (6, 111),
  (7, 88),
  (8, 41),
  (9, 93),
  (11, 6),
  (12, 53),
  (15, 1),
  (17, 1),
  (18, 75),
  (21, 1),
  (23, 1),
  (25, 21),
  (27, 56),
  (29, 46),
  (33, 31),
  (36, 28),
  (39, 32),
  (41, 47),
  (46, 1),
  (51, 31),
  (58, 1),
  (67, 1),
  (78, 1),
];

/// The surah in which juz [n] begins (1 is the first juz).
int juzStartSurah(int n) => juzStartAyat[n - 1].$1;

/// The ayah at which juz [n] begins.
int juzStartAyah(int n) => juzStartAyat[n - 1].$2;

/// Surah numbers recited in juz [n], from its start surah to the surah of its
/// last ayah. (It used to stop at the surah before the next juz's start
/// surah, which gave juz 2 and 3 no surahs at all and left surah 4 out of
/// juz 4.)
List<int> surahsInJuz(int n) {
  final r = juzRange(n);
  return List.generate(r.endSurah - r.startSurah + 1, (i) => r.startSurah + i);
}

/// A contiguous (surah, ayah) span used to clamp the reader to one juz.
///
/// [startSurah]/[startAyah] is inclusive; [endSurah]/[endAyah] is inclusive
/// too, so a juz that ends mid-surah does not leak into the next juz.
typedef JuzRange = ({int startSurah, int startAyah, int endSurah, int endAyah});

/// The inclusive ayah span of juz [n]: it ends on the ayah just before the
/// next juz starts (the last juz runs to the end of An-Nas, 114:6). The end
/// used to be the next juz's first ayah itself.
JuzRange juzRange(int n) {
  final start = juzStartAyat[n - 1];
  final isLast = n >= juzStartAyat.length;
  final (int, int) end;
  if (isLast) {
    end = (114, 6);
  } else {
    final next = juzStartAyat[n];
    end = next.$2 > 1
        ? (next.$1, next.$2 - 1)
        : (next.$1 - 1, _ayahCountOf(next.$1 - 1));
  }
  return (
    startSurah: start.$1,
    startAyah: start.$2,
    endSurah: end.$1,
    endAyah: end.$2,
  );
}

/// The last surah recited in juz [n].
int juzEndSurah(int n) => juzRange(n).endSurah;

/// The final ayah of surah [surah] within juz [n].
int juzEndAyahIn(int n, int surah) {
  final r = juzRange(n);
  if (surah < r.endSurah) return _ayahCountOf(surah);
  return r.endAyah;
}

/// Whether (surah, ayah) falls inside juz [n].
bool juzContains(int n, int surah, int ayah) {
  final r = juzRange(n);
  if (surah < r.startSurah || surah > r.endSurah) return false;
  if (surah == r.startSurah && ayah < r.startAyah) return false;
  if (surah == r.endSurah && ayah > r.endAyah) return false;
  return true;
}

int _ayahCountOf(int surah) => SurahsData.surahs[surah - 1]['ayahs'] as int;

const List<String> _arabicDigits = [
  '٠',
  '١',
  '٢',
  '٣',
  '٤',
  '٥',
  '٦',
  '٧',
  '٨',
  '٩',
];

/// Renders [n] with Arabic-Indic digits (e.g. 12 → "١٢").
String arabicNumeral(int n) {
  return n.toString().split('').map((d) => _arabicDigits[int.parse(d)]).join();
}
