// lib/features/quran/data/quran_api_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// CHANGE: Arabic edition switched from 'quran-simple' → 'quran-uthmani'
//   • quran-uthmani uses full Uthmani script with proper diacritics/tashkeel
//   • Renders correctly with ScheherazadeNew and Amiri fonts (Mushaf style)
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'kfgqpc_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Two-tier cache for surah text and tafseer.
///
/// The web Quran section used to refetch everything on every visit, and the
/// Quran tab threw away its own cache on every switch. Caching here means a
/// surah is downloaded at most once per visit (memory) and at most once ever
/// (SharedPreferences), so repeat navigation is instant.
///
/// The disk tier is LRU-capped because browsers grant roughly 5MB to
/// localStorage; the cap keeps us well inside that without evicting the
/// surahs a reader is actually working through.
class QuranDataCache {
  QuranDataCache._();

  // Kept small: SharedPreferences loads every row into memory at launch.
  static const int _maxSurahs = 8;
  static const int _maxTafseer = 8;
  static const int _maxUrdu = 6;

  static const String _surahKey = 'quran_cache_surahs';
  static const String _tafseerKey = 'quran_cache_tafseer';
  static const String _urduKey = 'quran_cache_urdu';
  static const String _lastReadKey = 'quran_cache_last_read';

  /// Surah number → JSON map of the ayah list.
  static final Map<int, Map<String, dynamic>> _surahs = {};
  static final Map<String, Map<String, dynamic>> _tafseer = {};
  static final Map<int, Map<String, dynamic>> _urdu = {};

  static bool _diskReady = false;

  static Future<void> _ensureDisk() async {
    if (_diskReady) return;
    _diskReady = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _readIndex(prefs, _surahKey, _surahs);
      _readIndex(prefs, _urduKey, _urdu);
      final rawTafseer = prefs.getStringList(_tafseerKey) ?? const [];
      for (final entry in rawTafseer) {
        final split = entry.indexOf('|');
        if (split <= 0) continue;
        try {
          final decoded = jsonDecode(entry.substring(split + 1));
          if (decoded is Map<String, dynamic>) {
            _tafseer[entry.substring(0, split)] = decoded;
          }
        } catch (_) {
          // A corrupt entry should never break startup.
        }
      }
    } catch (e) {
      debugPrint('QuranDataCache: disk init failed ($e)');
    }
  }

  static void _readIndex(
    SharedPreferences prefs,
    String key,
    Map<int, Map<String, dynamic>> target,
  ) {
    for (final entry in prefs.getStringList(key) ?? const []) {
      final split = entry.indexOf('|');
      if (split <= 0) continue;
      try {
        final num = int.parse(entry.substring(0, split));
        final decoded = jsonDecode(entry.substring(split + 1));
        if (decoded is Map<String, dynamic>) target[num] = decoded;
      } catch (_) {
        // Skip unreadable rows rather than invalidating the whole index.
      }
    }
  }

  static Future<void> _writeIndex(
    String key,
    Iterable<MapEntry<int, Map<String, dynamic>>> entries,
    int cap,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rows = entries
          .take(cap)
          .map((e) => '${e.key}|${jsonEncode(e.value)}')
          .toList();
      await prefs.setStringList(key, rows);
    } catch (e) {
      debugPrint('QuranDataCache: disk write failed ($e)');
    }
  }

  static Future<void> _writeTafseerDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rows = _tafseer.entries
          .take(_maxTafseer)
          .map((e) => '${e.key}|${jsonEncode(e.value)}')
          .toList();
      await prefs.setStringList(_tafseerKey, rows);
    } catch (e) {
      debugPrint('QuranDataCache: tafseer disk write failed ($e)');
    }
  }

  // ── Surah text ──────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> readSurah(int num) async {
    await _ensureDisk();
    final hit = _surahs[num];
    if (hit != null) {
      // Refresh recency so the LRU order reflects actual reading order.
      final value = _surahs.remove(num)!;
      _surahs[num] = value;
      return value;
    }
    return null;
  }

  static Future<void> writeSurah(int num, Map<String, dynamic> payload) async {
    await _ensureDisk();
    _surahs.remove(num);
    _surahs[num] = payload;
    await _writeIndex(_surahKey, _surahs.entries, _maxSurahs);
  }

  // ── Urdu translation (lazy, separately capped) ──────────────────────────

  static Future<Map<String, dynamic>?> readUrdu(int num) async {
    await _ensureDisk();
    final hit = _urdu.remove(num);
    if (hit != null) {
      _urdu[num] = hit;
      return hit;
    }
    return null;
  }

  static Future<void> writeUrdu(int num, Map<String, dynamic> payload) async {
    await _ensureDisk();
    _urdu.remove(num);
    _urdu[num] = payload;
    await _writeIndex(_urduKey, _urdu.entries, _maxUrdu);
  }

  // ── Tafseer ────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> readTafseer(
    int surah,
    String source,
  ) async {
    await _ensureDisk();
    final key = '$surah|$source';
    final hit = _tafseer.remove(key);
    if (hit != null) {
      _tafseer[key] = hit;
      return hit;
    }
    return null;
  }

  static Future<void> writeTafseer(
    int surah,
    String source,
    Map<String, dynamic> payload,
  ) async {
    await _ensureDisk();
    final key = '$surah|$source';
    _tafseer.remove(key);
    _tafseer[key] = payload;
    await _writeTafseerDisk();
  }

  // ── Reading intent (drives the background prefetch) ────────────────────

  static Future<int?> readLastRead() async {
    await _ensureDisk();
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_lastReadKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeLastRead(int num) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_lastReadKey, num);
    } catch (_) {
      // Non-fatal: the prefetch simply falls back to Al-Fatihah.
    }
  }

  @visibleForTesting
  static void clearForTest() {
    _surahs.clear();
    _urdu.clear();
    _tafseer.clear();
    _diskReady = false;
  }
}

class QuranAyah {
  final int number;
  final int numberInQuran;
  final String arabic;
  final String translation;
  final String audioUrl;

  const QuranAyah({
    required this.number,
    required this.numberInQuran,
    required this.arabic,
    required this.translation,
    required this.audioUrl,
  });

  factory QuranAyah.fromJson(
    Map<String, dynamic> arabic,
    Map<String, dynamic> translation,
  ) {
    return QuranAyah(
      number: arabic['numberInSurah'] as int,
      numberInQuran: arabic['number'] as int,
      arabic: cleanArabicText(arabic['text'] as String),
      translation: translation['text'] as String,
      audioUrl: arabic['audio'] as String? ?? '',
    );
  }
}

class QuranSurahDetail {
  final int number;
  final String name;
  final String englishName;
  final String meaning;
  final String revelationType;
  final int numberOfAyahs;
  final List<QuranAyah> ayahs;

  const QuranSurahDetail({
    required this.number,
    required this.name,
    required this.englishName,
    required this.meaning,
    required this.revelationType,
    required this.numberOfAyahs,
    required this.ayahs,
  });
}

class JuzSurahGroup {
  final int surahNum;
  final String surahName;
  final String surahArabic;
  final List<Map<String, String>> ayahs;

  const JuzSurahGroup({
    required this.surahNum,
    required this.surahName,
    required this.surahArabic,
    required this.ayahs,
  });
}

class HadithModel {
  final String text;
  final String narrator;
  final String book;
  final String grade;
  final String topic;

  const HadithModel({
    required this.text,
    required this.narrator,
    required this.book,
    required this.grade,
    required this.topic,
  });
}

class _LocalData {
  // Uthmani script — matches quran-uthmani API edition
  // Surah 1: ayah 1 IS the Bismillah (it is genuinely part of Al-Fatihah).
  static const Map<int, List<Map<String, String>>> ayahs = {
    1: [
      {
        'a': 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
        't':
            'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
        'tu': 'اللہ کے نام سے جو بہت بڑا مہربان نہایت رحم والا ہے',
        'num': '1',
      },
      {
        'a': 'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ',
        't': '[All] praise is [due] to Allah, Lord of the worlds –',
        'tu': 'سب تعریفیں اللہ ہی کے لیے ہیں جو تمام جہانوں کا پالنے والا ہے',
        'num': '2',
      },
      {
        'a': 'ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
        't': 'The Entirely Merciful, the Especially Merciful,',
        'tu': 'بہت بڑا مہربان نہایت رحم والا ہے',
        'num': '3',
      },
      {
        'a': 'مَٰلِكِ يَوۡمِ ٱلدِّينِ',
        't': 'Sovereign of the Day of Recompense.',
        'tu': 'روزِ جزا کا مالک ہے',
        'num': '4',
      },
      {
        'a': 'إِيَّاكَ نَعۡبُدُ وَإِيَّاكَ نَسۡتَعِينُ',
        't': 'It is You we worship and You we ask for help.',
        'tu': 'ہم تیری ہی عبادت کرتے ہیں اور تجھ ہی سے مدد چاہتے ہیں',
        'num': '5',
      },
      {
        'a': 'ٱهۡدِنَا ٱلصِّرَٰطَ ٱلۡمُسۡتَقِيمَ',
        't': 'Guide us to the straight path –',
        'tu': 'ہمیں سیدھی راہ دکھا',
        'num': '6',
      },
      {
        'a':
            'صِرَٰطَ ٱلَّذِينَ أَنۡعَمۡتَ عَلَيۡهِمۡ غَيۡرِ ٱلۡمَغۡضُوبِ عَلَيۡهِمۡ وَلَا ٱلضَّآلِّينَ',
        't':
            'The path of those upon whom You have bestowed favor, not of those who have earned [Your] anger or of those who are astray.',
        'tu':
            'ان لوگوں کی راہ جن پر تو نے انعام کیا نہ کہ ان کی جن پر غضب کیا گیا اور نہ گمراہوں کی',
        'num': '7',
      },
    ],
    36: [
      {'a': 'يسٓ', 't': 'Ya, Seen.', 'num': '1'},
      {'a': 'وَٱلۡقُرۡءَانِ ٱلۡحَكِيمِ', 't': 'By the wise Quran.', 'num': '2'},
      {
        'a': 'إِنَّكَ لَمِنَ ٱلۡمُرۡسَلِينَ',
        't': 'Indeed you, [O Muhammad], are from among the messengers,',
        'num': '3',
      },
      {
        'a': 'عَلَىٰ صِرَٰطٍ مُّسۡتَقِيمٍ',
        't': 'On a straight path.',
        'num': '4',
      },
      {
        'a': 'تَنزِيلَ ٱلۡعَزِيزِ ٱلرَّحِيمِ',
        't': '[This is] a revelation of the Exalted in Might, the Merciful,',
        'num': '5',
      },
    ],
    67: [
      {
        'a':
            'تَبَٰرَكَ ٱلَّذِي بِيَدِهِ ٱلۡمُلۡكُ وَهُوَ عَلَىٰ كُلِّ شَيۡءٍ قَدِيرٌ',
        't':
            'Blessed is He in whose hand is dominion, and He is over all things competent –',
        'num': '1',
      },
      {
        'a':
            'ٱلَّذِي خَلَقَ ٱلۡمَوۡتَ وَٱلۡحَيَوٰةَ لِيَبۡلُوَكُمۡ أَيُّكُمۡ أَحۡسَنُ عَمَلًا',
        't':
            '[He] who created death and life to test you [as to] which of you is best in deed –',
        'num': '2',
      },
      {
        'a': 'ٱلَّذِي خَلَقَ سَبۡعَ سَمَٰوَٰتٍ طِبَاقًا',
        't': '[And] who created seven heavens in layers.',
        'num': '3',
      },
    ],
    112: [
      {
        'a': 'قُلۡ هُوَ ٱللَّهُ أَحَدٌ',
        't': 'Say, "He is Allah, [who is] One,',
        'num': '1',
      },
      {'a': 'ٱللَّهُ ٱلصَّمَدُ', 't': 'Allah, the Eternal Refuge.', 'num': '2'},
      {
        'a': 'لَمۡ يَلِدۡ وَلَمۡ يُولَدۡ',
        't': 'He neither begets nor is born,',
        'num': '3',
      },
      {
        'a': 'وَلَمۡ يَكُن لَّهُۥ كُفُوًا أَحَدٌ',
        't': 'Nor is there to Him any equivalent."',
        'num': '4',
      },
    ],
    113: [
      {
        'a': 'قُلۡ أَعُوذُ بِرَبِّ ٱلۡفَلَقِ',
        't': 'Say, "I seek refuge in the Lord of daybreak',
        'num': '1',
      },
      {
        'a': 'مِن شَرِّ مَا خَلَقَ',
        't': 'From the evil of that which He created',
        'num': '2',
      },
      {
        'a': 'وَمِن شَرِّ غَاسِقٍ إِذَا وَقَبَ',
        't': 'And from the evil of darkness when it settles',
        'num': '3',
      },
      {
        'a': 'وَمِن شَرِّ ٱلنَّفَّٰثَٰتِ فِي ٱلۡعُقَدِ',
        't': 'And from the evil of the blowers in knots',
        'num': '4',
      },
      {
        'a': 'وَمِن شَرِّ حَاسِدٍ إِذَا حَسَدَ',
        't': 'And from the evil of an envier when he envies."',
        'num': '5',
      },
    ],
    114: [
      {
        'a': 'قُلۡ أَعُوذُ بِرَبِّ ٱلنَّاسِ',
        't': 'Say, "I seek refuge in the Lord of mankind,',
        'num': '1',
      },
      {'a': 'مَلِكِ ٱلنَّاسِ', 't': 'The Sovereign of mankind.', 'num': '2'},
      {'a': 'إِلَٰهِ ٱلنَّاسِ', 't': 'The God of mankind,', 'num': '3'},
      {
        'a': 'مِن شَرِّ ٱلۡوَسۡوَاسِ ٱلۡخَنَّاسِ',
        't': 'From the evil of the retreating whisperer –',
        'num': '4',
      },
      {
        'a': 'ٱلَّذِي يُوَسۡوِسُ فِي صُدُورِ ٱلنَّاسِ',
        't': 'Who whispers [evil] into the breasts of mankind –',
        'num': '5',
      },
      {
        'a': 'مِنَ ٱلۡجِنَّةِ وَٱلنَّاسِ',
        't': 'From among the jinn and mankind."',
        'num': '6',
      },
    ],
  };

  static const Map<int, Map<String, String>> tafseer = {
    1: {
      'Ibn Kathir':
          'Al-Fatihah is the greatest surah in the Quran. The Prophet said it is "the Mother of the Book, the seven oft-repeated verses, and the Great Quran." It encompasses praise of Allah, affirmation of His lordship, His mercy and sovereignty over the Day of Judgment, the declaration of exclusive worship, and the supplication for guidance.',
      "Ma'ariful Quran":
          "Mufti Muhammad Shafi explains: Allah Himself taught this surah as the perfect way for humanity to address Him. The seven verses cover three realities: divine attributes (Rahman, Rahim, Malik), the covenant of exclusive worship, and the request for guidance.",
      'Al-Jalalayn':
          'Bismillah: In the name of Allah, the name encompassing all divine attributes. Al-hamdulillah: all praise belongs to Allah exclusively, as He alone is the source of all blessing.',
    },
    36: {
      'Ibn Kathir':
          'The Prophet described Ya-Sin as "the heart of the Quran." The surah confirms prophethood through an oath on the Quran, then narrates the parable of the city whose people rejected messengers.',
      "Ma'ariful Quran":
          "The Quran uses Ya-Sin to introduce its affirmation of the Prophets mission. Three major themes: prophethood, resurrection, and divine power manifest in creation.",
      'Al-Jalalayn':
          "The oath Wal Quranil Hakeem has its response in Innaka la minal mursaleen confirming the Prophets status.",
    },
    67: {
      'Ibn Kathir':
          "Al-Mulk protects its reciter from punishment in the grave. Tabaraka indicates that Allahs blessings are perfect and overflowing. He created death before life as a test.",
      "Ma'ariful Quran":
          'The surah opens with an affirmation that all sovereignty belongs exclusively to Allah. The purpose of death and life is to test who is best in deeds.',
      'Al-Jalalayn':
          'Tabaraka: Exalted is He, whose blessings are perfect. Bi yadihi al-mulk: In His hand is dominion. The creation of death before life signifies that this world is temporary by design.',
    },
    112: {
      'Ibn Kathir':
          "Surah Al-Ikhlas is equivalent to one third of the Quran. Ahad means He is absolutely One. As-Samad means the Master whom all creation depends upon.",
      "Ma'ariful Quran":
          'This surah refutes three forms of shirk: partners with Allah, claiming He has offspring, and comparing Him to creation.',
      'Al-Jalalayn':
          'Say (qul) — a command to declare. Huwa: He — pointing to the divine essence. Ahad: the Unique One with no equal.',
    },
  };
}

/// Tidies Arabic text without removing anything meaningful: trims the
/// trailing newline the API adds to every ayah. All diacritics, Uthmani marks
/// (sukun, madda, small waw/yeh, iqlab, open tanween) and waqf signs are kept.
///
/// Quranic text is then replaced by the official KFGQPC text (see
/// [KfgqpcText]), which the KFGQPC Hafs font renders without dotted circles.
/// This used to strip U+0640, U+06DD–U+06ED and U+08F0–U+08FF, which removed
/// real Quranic marks to hide font problems.
String cleanArabicText(String text) => text.trim();

class QuranApiService {
  QuranApiService._();

  static const String _base = 'https://api.alquran.cloud/v1';
  // CHANGED: quran-uthmani-hafs for authentic Uthmani script with proper diacritics
  static const String _arabic = 'quran-uthmani-hafs';
  static const String _english = 'en.sahih';
  static const String _urdu = 'ur.ahmedali';
  static const String _audio = 'ar.alafasy';

  static Future<List<Map<String, String>>?> getLocalAyahs(int surahNum) async {
    final ayahs = _LocalData.ayahs[surahNum];
    if (ayahs == null) return null;
    return KfgqpcText.apply(
      surahNum,
      ayahs
          .map(
            (ayah) => {
              'a': cleanArabicText(ayah['a']!),
              't': ayah['t']!,
              'tu': ayah['tu'] ?? ayah['t']!,
              'num': ayah['num']!,
            },
          )
          .toList(),
    );
  }

  /// In-flight de-duplication so the prefetcher and a real read never race to
  /// download the same surah twice.
  static final Map<String, Future<dynamic>> _inFlight = {};

  static Future<T> _dedupe<T>(String key, Future<T> Function() run) {
    final existing = _inFlight[key];
    if (existing != null) return existing.then((v) => v as T);
    final future = run();
    _inFlight[key] = future;
    future.whenComplete(() => _inFlight.remove(key));
    return future;
  }

  /// Fetches Arabic + English (2 requests). Urdu is intentionally NOT included:
  /// it is only needed by the translation view, so it is fetched lazily via
  /// [fetchUrdu] and cached separately.
  static Future<List<Map<String, String>>?> fetchSurah(int num) async {
    return _dedupe<List<Map<String, String>>?>('surah:$num', () async {
      try {
        final results = await Future.wait([
          http.get(Uri.parse('$_base/surah/$num/$_arabic')),
          http.get(Uri.parse('$_base/surah/$num/$_english')),
        ]).timeout(const Duration(seconds: 15));

        if (results.any((r) => r.statusCode != 200)) return null;

        final arAyahs = jsonDecode(results[0].body)['data']['ayahs'] as List;
        final enAyahs = jsonDecode(results[1].body)['data']['ayahs'] as List;
        if (enAyahs.length != arAyahs.length) {
          debugPrint('fetchSurah: edition length mismatch for $num');
          return null;
        }

        return KfgqpcText.apply(num, List.generate(
          arAyahs.length,
          (i) => {
            'a': cleanArabicText(arAyahs[i]['text'] as String),
            't': enAyahs[i]['text'] as String,
            'tu': '',
            'num': '${arAyahs[i]['numberInSurah']}',
            'audio': arAyahs[i]['audio'] as String? ?? '',
          },
        ));
      } catch (e) {
        debugPrint('fetchSurah error: $e');
        return null;
      }
    });
  }

  /// Lazy Urdu translation for a surah. Kept separate from [fetchSurah] so the
  /// common path costs 2 requests instead of 3.
  static Future<Map<String, String>?> fetchUrdu(int num) async {
    return _dedupe<Map<String, String>?>('urdu:$num', () async {
      try {
        final r = await http
            .get(Uri.parse('$_base/surah/$num/$_urdu'))
            .timeout(const Duration(seconds: 15));
        if (r.statusCode != 200) return null;
        final ayahs = jsonDecode(r.body)['data']['ayahs'] as List;
        return {
          for (final a in ayahs) '${a['numberInSurah']}': a['text'] as String,
        };
      } catch (e) {
        debugPrint('fetchUrdu error: $e');
        return null;
      }
    });
  }

  /// Fetches Arabic + English + Urdu together (3 requests). Kept for callers
  /// that genuinely want all translations up front.
  static Future<List<Map<String, String>>?> fetchSurahFull(int num) async {
    try {
      final results = await Future.wait([
        http.get(Uri.parse('$_base/surah/$num/$_arabic')),
        http.get(Uri.parse('$_base/surah/$num/$_english')),
        http.get(Uri.parse('$_base/surah/$num/$_urdu')),
      ]).timeout(const Duration(seconds: 15));

      if (results.any((r) => r.statusCode != 200)) return null;

      final arAyahs = jsonDecode(results[0].body)['data']['ayahs'] as List;
      final enAyahs = jsonDecode(results[1].body)['data']['ayahs'] as List;
      final urAyahs = jsonDecode(results[2].body)['data']['ayahs'] as List;

      return KfgqpcText.apply(num, List.generate(
        arAyahs.length,
        (i) => {
          'a': cleanArabicText(arAyahs[i]['text'] as String),
          't': enAyahs[i]['text'] as String,
          'tu': urAyahs[i]['text'] as String,
          'num': '${arAyahs[i]['numberInSurah']}',
          'audio': arAyahs[i]['audio'] as String? ?? '',
        },
      ));
    } catch (e) {
      debugPrint('fetchSurahFull error: $e');
      return null;
    }
  }

  static Future<List<JuzSurahGroup>?> fetchJuz(int juzNum) async {
    try {
      final results = await Future.wait([
        http.get(Uri.parse('$_base/juz/$juzNum/$_arabic')),
        http.get(Uri.parse('$_base/juz/$juzNum/$_english')),
        http.get(Uri.parse('$_base/juz/$juzNum/$_urdu')),
      ]).timeout(const Duration(seconds: 18));

      if (results.any((r) => r.statusCode != 200)) return null;

      final arAyahs = jsonDecode(results[0].body)['data']['ayahs'] as List;
      final enAyahs = jsonDecode(results[1].body)['data']['ayahs'] as List;
      final urAyahs = jsonDecode(results[2].body)['data']['ayahs'] as List;

      final Map<int, _SurahBuf> buf = {};
      for (int i = 0; i < arAyahs.length; i++) {
        final ar = arAyahs[i];
        final en = enAyahs[i];
        final ur = urAyahs[i];
        final sNum = ar['surah']['number'] as int;
        final sName = ar['surah']['englishName'] as String;
        final sArabic = ar['surah']['name'] as String;

        buf.putIfAbsent(sNum, () => _SurahBuf(sNum, sName, sArabic));
        buf[sNum]!.ayahs.add({
          'a': cleanArabicText(ar['text'] as String),
          't': en['text'] as String,
          'tu': ur['text'] as String,
          'num': '${ar['numberInSurah']}',
        });
      }

      return Future.wait(
        buf.values.map(
          (b) async => JuzSurahGroup(
            surahNum: b.num,
            surahName: b.name,
            surahArabic: b.arabic,
            ayahs: await KfgqpcText.apply(b.num, b.ayahs),
          ),
        ),
      );
    } catch (e) {
      debugPrint('fetchJuz error: $e');
      return null;
    }
  }

  static Future<String?> getLocalTafseer(int surahNum, String source) async {
    return _LocalData.tafseer[surahNum]?[source];
  }

  static Future<String?> fetchTafseer(
    int surahNum,
    int ayahNum,
    String source, {
    bool isUrdu = false,
  }) async {
    final Map<String, int> ids = isUrdu
        ? {'Ibn Kathir': 159, "Ma'ariful Quran": 161, 'Al-Jalalayn': 74}
        : {'Ibn Kathir': 169, "Ma'ariful Quran": 168, 'Al-Jalalayn': 74};

    final id = isUrdu
        ? (source == 'Ibn Kathir'
              ? 159
              : (source == "Ma'ariful Quran" ? 161 : 158))
        : (ids[source] ?? 169);

    try {
      final r = await http
          .get(
            Uri.parse(
              'https://api.quran.com/api/v4/tafsirs/$id/by_ayah?verse_key=$surahNum:$ayahNum',
            ),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      final text = jsonDecode(r.body)['tafsir']?['text'] as String?;
      return text
          ?.replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    } catch (_) {
      return null;
    }
  }

  /// alquran.cloud whole-surah tafsir edition. This endpoint returns EVERY ayah
  /// of a surah in a single request, which is what makes the tafseer tab feel
  /// instant: the quran.com fallback below is paginated at 10 records per page,
  /// so Al-Baqarah needs 29 round trips there.
  static const String _tafseerWholeSurah = 'en-tafsir-muyassar';

  /// Fetches the entire Tafseer for a chapter.
  ///
  /// Primary path is one request for the complete surah. The quran.com path is
  /// kept only as a fallback and now walks every page — the previous
  /// implementation read a single page and silently returned tafseer for the
  /// first 10 ayahs only, leaving the rest of long surahs blank.
  static Future<List<Map<String, dynamic>>?> fetchChapterTafseer(
    int surahNum,
    String source, {
    bool isUrdu = false,
  }) async {
    if (!isUrdu) {
      final primary = await _fetchWholeSurahTafseer(surahNum);
      if (primary != null && primary.isNotEmpty) return primary;
      debugPrint(
        'fetchChapterTafseer: falling back to quran.com for $surahNum',
      );
    }
    return _fetchPagedTafseer(surahNum, source, isUrdu: isUrdu);
  }

  static Future<List<Map<String, dynamic>>?> _fetchWholeSurahTafseer(
    int surahNum,
  ) async {
    try {
      final r = await http
          .get(Uri.parse('$_base/surah/$surahNum/$_tafseerWholeSurah'))
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return null;

      final ayahs = jsonDecode(r.body)['data']?['ayahs'] as List?;
      if (ayahs == null || ayahs.isEmpty) return null;

      return ayahs.map((a) {
        final raw = (a['text'] as String? ?? '').trim();
        return {
          'ayah_key': '$surahNum:${a['numberInSurah']}',
          'text': raw.replaceAll(RegExp(r'\s+'), ' ').trim(),
        };
      }).toList();
    } catch (e) {
      debugPrint('_fetchWholeSurahTafseer error: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>?> _fetchPagedTafseer(
    int surahNum,
    String source, {
    required bool isUrdu,
  }) async {
    final Map<String, int> ids = isUrdu
        ? {'Ibn Kathir': 159, "Ma'ariful Quran": 161, 'Al-Jalalayn': 74}
        : {'Ibn Kathir': 169, "Ma'ariful Quran": 168, 'Al-Jalalayn': 74};

    final id = isUrdu
        ? (source == 'Ibn Kathir'
              ? 159
              : (source == "Ma'ariful Quran" ? 161 : 158))
        : (ids[source] ?? 169);

    try {
      final collected = <Map<String, dynamic>>[];
      // Hard ceiling so a malformed `total_pages` can never spin forever.
      for (var page = 1; page <= 40; page++) {
        final r = await http
            .get(
              Uri.parse(
                'https://api.quran.com/api/v4/tafsirs/$id/by_chapter/$surahNum?page=$page',
              ),
              headers: {'Accept': 'application/json'},
            )
            .timeout(const Duration(seconds: 20));
        if (r.statusCode != 200) break;

        final data = jsonDecode(r.body);
        final tafsirs = data['tafsirs'] as List?;
        if (tafsirs == null || tafsirs.isEmpty) break;

        for (final t in tafsirs) {
          collected.add({
            'ayah_key': t['verse_key'],
            'text': (t['text'] as String)
                .replaceAll(RegExp(r'<[^>]*>'), ' ')
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim(),
          });
        }

        final pagination = data['pagination'] as Map<String, dynamic>?;
        final totalPages = (pagination?['total_pages'] as num?)?.toInt() ?? 1;
        if (page >= totalPages) break;
      }

      return collected.isEmpty ? null : collected;
    } catch (e) {
      debugPrint('_fetchPagedTafseer error: $e');
      return null;
    }
  }

  /// Reads a surah's ayahs from cache first, falling back to the network.
  ///
  /// [applyUrdu] lets the translation view lazily pull in the Urdu edition
  /// without the initial load paying for it.
  static Future<List<Map<String, String>>?> loadSurah(
    int num, {
    bool withUrdu = false,
  }) async {
    if (!withUrdu) {
      final cached = await QuranDataCache.readSurah(num);
      if (cached != null) {
        final list = (cached['ayahs'] as List?)
            ?.map((e) => Map<String, String>.from(e as Map))
            .toList();
        // Older caches hold the stripped API text: swap in the official text.
        if (list != null && list.isNotEmpty) return KfgqpcText.apply(num, list);
      }
    }

    final fresh = await fetchSurah(num);
    if (fresh != null && !withUrdu) {
      await QuranDataCache.writeSurah(num, {'ayahs': fresh});
    }

    if (!withUrdu) return fresh;

    final urdu = await fetchUrdu(num);
    if (urdu != null) await QuranDataCache.writeUrdu(num, urdu);
    return _mergeUrdu(fresh ?? const [], urdu);
  }

  static List<Map<String, String>> _mergeUrdu(
    List<Map<String, String>> ayahs,
    Map<String, String>? urdu,
  ) {
    if (urdu == null || urdu.isEmpty) return ayahs;
    return ayahs
        .map((a) => {...a, 'tu': urdu[a['num']] ?? a['t'] ?? ''})
        .toList();
  }

  /// Reads a chapter's tafseer from cache first, falling back to the network.
  static Future<List<Map<String, dynamic>>?> loadChapterTafseer(
    int surahNum,
    String source, {
    bool isUrdu = false,
  }) async {
    if (!isUrdu) {
      final cached = await QuranDataCache.readTafseer(surahNum, source);
      if (cached != null) {
        final list = (cached['entries'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        if (list != null && list.isNotEmpty) return list;
      }
    }

    final fresh = await fetchChapterTafseer(surahNum, source, isUrdu: isUrdu);
    if (fresh != null && !isUrdu) {
      await QuranDataCache.writeTafseer(surahNum, source, {'entries': fresh});
    }
    return fresh;
  }

  static Future<QuranSurahDetail?> getSurah(int surahNumber) async {
    try {
      final results = await Future.wait([
        http.get(Uri.parse('$_base/surah/$surahNumber/$_arabic')),
        http.get(Uri.parse('$_base/surah/$surahNumber/$_english')),
      ]).timeout(const Duration(seconds: 15));
      if (results[0].statusCode != 200 || results[1].statusCode != 200) {
        return null;
      }
      final arabicJson = jsonDecode(results[0].body)['data'];
      final transJson = jsonDecode(results[1].body)['data'];
      final arabicAyahs = arabicJson['ayahs'] as List;
      final transAyahs = transJson['ayahs'] as List;
      final official = await KfgqpcText.surah(surahNumber);
      final ayahs = List.generate(arabicAyahs.length, (i) {
        final a = QuranAyah.fromJson(
          arabicAyahs[i] as Map<String, dynamic>,
          transAyahs[i] as Map<String, dynamic>,
        );
        if (official == null || a.number < 1 || a.number > official.length) {
          return a;
        }
        return QuranAyah(
          number: a.number,
          numberInQuran: a.numberInQuran,
          arabic: official[a.number - 1],
          translation: a.translation,
          audioUrl: a.audioUrl,
        );
      });
      return QuranSurahDetail(
        number: arabicJson['number'] as int,
        name: arabicJson['name'] as String,
        englishName: arabicJson['englishName'] as String,
        meaning: arabicJson['englishNameTranslation'] as String,
        revelationType: arabicJson['revelationType'] as String,
        numberOfAyahs: arabicJson['numberOfAyahs'] as int,
        ayahs: ayahs,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<QuranAyah?> getRandomAyah() async {
    final day =
        DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays +
        1;
    final ayahNum = (day % 6236) + 1;
    try {
      final results = await Future.wait([
        http.get(Uri.parse('$_base/ayah/$ayahNum/$_arabic')),
        http.get(Uri.parse('$_base/ayah/$ayahNum/$_english')),
        http.get(Uri.parse('$_base/ayah/$ayahNum/$_audio')),
      ]);
      if (results.any((r) => r.statusCode != 200)) return null;
      final ad = jsonDecode(results[0].body)['data'];
      final td = jsonDecode(results[1].body)['data'];
      final au = jsonDecode(results[2].body)['data'];
      final inSurah = ad['numberInSurah'] as int;
      final official = await KfgqpcText.surah(ad['surah']['number'] as int);
      return QuranAyah(
        number: inSurah,
        numberInQuran: ad['number'] as int,
        arabic: official != null && inSurah >= 1 && inSurah <= official.length
            ? official[inSurah - 1]
            : cleanArabicText(ad['text'] as String),
        translation: td['text'] as String,
        audioUrl: au['audio'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

class _SurahBuf {
  final int num;
  final String name;
  final String arabic;
  final List<Map<String, String>> ayahs = [];
  _SurahBuf(this.num, this.name, this.arabic);
}

class QuranCache {
  static final Map<int, QuranSurahDetail> _s = {};
  static final Map<String, String> _t = {};
  static QuranSurahDetail? getSurah(int n) => _s[n];
  static void putSurah(QuranSurahDetail s) => _s[s.number] = s;
  static String? getTafseer(String k) => _t[k];
  static void putTafseer(String k, String v) => _t[k] = v;
  static void clear() {
    _s.clear();
    _t.clear();
  }
}

class HadithApiService {
  static Future<HadithModel?> getHadithOfDay() async => null;
}
