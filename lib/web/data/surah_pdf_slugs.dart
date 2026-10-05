/// Surah number -> PDF filename slug in `assets/pdf/surah_pdfs/`.
///
/// The bundled PDFs use transliterations that do not match `SurahsData`
/// ("Al-Baqarah" vs "Baqarah", "Ya-Sin" vs "Yaseen"), and the directory also
/// contains a stray `Shuara` duplicate of `Ash-Shuara`. Rather than deriving
/// a slug at runtime, this table is the single explicit source of truth.
library;

import 'package:ask_iman/features/quran/data/surahs_data.dart';

const String _prefix = '_islam_pdfsurat_Arabic_Surah-';
const String _suffix = '-in-Arabic.pdf';

/// Slugs for surahs 1-114, indexed by `surah - 1`.
const List<String> surahPdfSlugs = <String>[
  'Fatiha', // 1
  'Baqarah', // 2
  'Al-Imran', // 3
  'Nisa', // 4
  'Maidah', // 5
  'Anam', // 6
  'Araf', // 7
  'Anfal', // 8
  'Taubah', // 9
  'Yunus', // 10
  'Hud', // 11
  'Yusuf', // 12
  'Ar-Rad', // 13
  'Ibrahim', // 14
  'Hijr', // 15
  'Nahl', // 16
  'Isra', // 17
  'Kahf', // 18
  'Maryam', // 19
  'Taha', // 20
  'Anbiya', // 21
  'Hajj', // 22
  'Muminun', // 23
  'Noor', // 24
  'Furqan', // 25
  'Ash-Shuara', // 26 (the stray `Shuara` file is a duplicate of this one)
  'Naml', // 27
  'Qasas', // 28
  'Ankabut', // 29
  'Rum', // 30
  'Luqman', // 31
  'Sajdah', // 32
  'Ahzab', // 33
  'Saba', // 34
  'Fatir', // 35
  'Yaseen', // 36
  'Saffat', // 37
  'Sad', // 38
  'Zumar', // 39
  'Ghafir', // 40
  'Fussilat', // 41
  'Shura', // 42
  'Zukhruf', // 43
  'Dukhan', // 44
  'Jathiya', // 45
  'Al-Ahqaf', // 46
  'Muhammad', // 47
  'Fath', // 48
  'Hujurat', // 49
  'Qaf', // 50
  'Dhariyat', // 51
  'Tur', // 52
  'Najm', // 53
  'Qamar', // 54
  'Rahman', // 55
  'Waqiah', // 56
  'Hadid', // 57
  'Mujadila', // 58
  'Hashr', // 59
  'Mumtahanah', // 60
  'Saff', // 61
  'Jumuah', // 62
  'Munafiqun', // 63
  'Taghabun', // 64
  'Talaq', // 65
  'Tahrim', // 66
  'Mulk', // 67
  'Qalam', // 68
  'Haqqah', // 69
  'Maarij', // 70
  'Nooh', // 71
  'Jinn', // 72
  'Muminun', // 73
  'Mudassir', // 74
  'Qiyamah', // 75
  'Insan', // 76
  'Mursalat', // 77
  'Naba', // 78
  'Naziat', // 79
  'Abasa', // 80
  'Takwir', // 81
  'Infitar', // 82
  'Mutaffifin', // 83
  'Inshiqaq', // 84
  'Buruj', // 85
  'Tariq', // 86
  'Ala', // 87
  'Ghashiya', // 88
  'Fajr', // 89
  'Balad', // 90
  'Shams', // 91
  'Lail', // 92
  'Duha', // 93
  'Sharh', // 94
  'Tin', // 95
  'Alaq', // 96
  'Qadr', // 97
  'Bayyinah', // 98
  'Zalzalah', // 99
  'Adiyat', // 100
  'Qariah', // 101
  'Takathur', // 102
  'Asr', // 103
  'Humazah', // 104
  'Fil', // 105
  'Quraish', // 106
  'Maun', // 107
  'Kauthar', // 108
  'Kafirun', // 109
  'Nasr', // 110
  'Masad', // 111
  'Ikhlas', // 112
  'Falaq', // 113
  'Nas', // 114
];

/// Surahs with no usable PDF in the asset bundle.
///
/// 94 (Ash-Sharh) simply has no file. Note that 23 and 73 are *both* called
/// Al-Mu'minun in the Qur'an, and the bundle ships a single `Muminun` file for
/// them, so the table points both numbers at the same asset.
const Set<int> surahsWithoutPdf = <int>{94};

/// The bundled asset path for [surah], or null when the surah is out of
/// range or has no bundled PDF.
String? surahPdfAssetPath(int surah) {
  if (surah < 1 || surah > SurahsData.surahs.length) return null;
  if (surahsWithoutPdf.contains(surah)) return null;
  final slug = surahPdfSlugs[surah - 1];
  return 'assets/pdf/surah_pdfs/$_prefix$slug$_suffix';
}

/// The surah a `/quran/pdf?surah=N` request should fall back to when N is
/// missing, unparseable or out of range.
int clampSurahParam(String? raw) {
  final parsed = int.tryParse(raw ?? '');
  if (parsed == null) return 1;
  return parsed.clamp(1, SurahsData.surahs.length);
}
