// lib/features/quran/data/tafseer_service.dart
// ─────────────────────────────────────────────────────────────────────────────
// TAFSEER — one catalog and one loader shared by the app and the website.
//
// Sources (all public, no key):
//   • api.quran.com v4  — Ibn Kathir (EN 169 / UR 160), Ma'ariful Quran (EN
//     168), Tafsir as-Sa'di (AR 91). Paged, 50 ayahs per page.
//   • api.alquran.cloud — Tafsir al-Jalalayn (ar.jalalayn), whole surah.
//
// alquran.cloud answers an unknown edition with the plain Quran text and a
// 200 status, which is how the old "en-tafsir-muyassar" request ended up
// showing ayahs where commentary should be. Every response is therefore
// checked against the edition that was asked for.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'quran_api_service.dart' show QuranDataCache;
import 'surahs_data.dart';

enum TafseerLang { english, urdu, arabic }

/// One published language edition of a tafseer book.
class TafseerEdition {
  const TafseerEdition.quranCom(this.lang, int id)
    : quranComId = id,
      alQuranCloudId = null;
  const TafseerEdition.alQuranCloud(this.lang, String id)
    : alQuranCloudId = id,
      quranComId = null;

  final TafseerLang lang;
  final int? quranComId;
  final String? alQuranCloudId;

  /// Stable cache key (v2: older caches may hold the wrong text).
  String get key =>
      quranComId != null ? 'v2-qc$quranComId' : 'v2-aqc-$alQuranCloudId';

  bool get isRtl => lang != TafseerLang.english;

  String get languageName => switch (lang) {
    TafseerLang.english => 'English',
    TafseerLang.urdu => 'Urdu',
    TafseerLang.arabic => 'Arabic',
  };
}

class TafseerBook {
  const TafseerBook({
    required this.id,
    required this.name,
    required this.shortName,
    required this.author,
    required this.lifespan,
    required this.arabicTitle,
    required this.urduTitle,
    required this.summary,
    required this.urduSummary,
    this.english,
    this.urdu,
    this.arabic,
    this.legacyNames = const [],
  });

  final String id;
  final String name;
  final String shortName;
  final String author;
  final String lifespan;
  final String arabicTitle;
  final String urduTitle;
  final String summary;
  final String urduSummary;
  final TafseerEdition? english;
  final TafseerEdition? urdu;
  final TafseerEdition? arabic;
  final List<String> legacyNames;

  /// The edition to read for the reader's language, falling back to the
  /// closest one the book is published in.
  TafseerEdition editionFor({bool preferUrdu = false}) {
    if (preferUrdu) return urdu ?? english ?? arabic!;
    return english ?? urdu ?? arabic!;
  }

  List<TafseerEdition> get editions => [?english, ?urdu, ?arabic];

  /// "EN · UR" style list of the languages available.
  String get languageCodes => editions
      .map(
        (e) => switch (e.lang) {
          TafseerLang.english => 'EN',
          TafseerLang.urdu => 'UR',
          TafseerLang.arabic => 'AR',
        },
      )
      .join(' · ');

  /// Explains a language fallback, or null when the reader gets their own
  /// language.
  String? fallbackNote({required bool preferUrdu}) {
    final e = editionFor(preferUrdu: preferUrdu);
    final wanted = preferUrdu ? TafseerLang.urdu : TafseerLang.english;
    if (e.lang == wanted) return null;
    if (preferUrdu) {
      return 'یہ تفسیر اردو میں دستیاب نہیں — ${e.languageName == 'Arabic' ? 'عربی' : 'انگریزی'} متن دکھایا جا رہا ہے';
    }
    return 'This tafseer is published in ${e.languageName}; '
        'showing the original ${e.languageName} text.';
  }
}

class TafseerEntry {
  const TafseerEntry({required this.ayah, required this.text, this.sharedWith});

  final int ayah;

  /// Plain text; paragraphs separated by blank lines, headings start with §.
  final String text;

  /// When the scholar explains this ayah together with earlier ones, the
  /// ayah whose entry carries that shared commentary.
  final int? sharedWith;

  bool get isShared => text.isEmpty && sharedWith != null;

  List<String> get paragraphs => TafseerService.paragraphs(text);

  Map<String, dynamic> toJson() => {'a': ayah, 't': text, 's': sharedWith};

  static TafseerEntry fromJson(Map<String, dynamic> j) => TafseerEntry(
    ayah: (j['a'] as num).toInt(),
    text: j['t'] as String? ?? '',
    sharedWith: (j['s'] as num?)?.toInt(),
  );
}

class TafseerService {
  TafseerService._();

  static const List<TafseerBook> books = [
    TafseerBook(
      id: 'ibn-kathir',
      name: 'Tafsir Ibn Kathir',
      shortName: 'Ibn Kathir',
      author: 'Imam Ibn Kathir',
      lifespan: '700–774 AH',
      arabicTitle: 'تفسير ابن كثير',
      urduTitle: 'تفسیر ابنِ کثیر',
      summary:
          'The most widely referenced classical commentary. It explains the '
          'Quran by the Quran, authentic hadith and the words of the '
          'Companions.',
      urduSummary:
          'سب سے زیادہ مستند و مقبول کلاسیکی تفسیر، جو قرآن کی تشریح قرآن، صحیح احادیث اور اقوالِ صحابہ سے کرتی ہے۔',
      english: TafseerEdition.quranCom(TafseerLang.english, 169),
      urdu: TafseerEdition.quranCom(TafseerLang.urdu, 160),
      legacyNames: ['Ibn Kathir', 'Tafsir Ibn Kathir'],
    ),
    TafseerBook(
      id: 'maariful-quran',
      name: "Ma'ariful Quran",
      shortName: "Ma'ariful Quran",
      author: 'Mufti Muhammad Shafi',
      lifespan: '1314–1396 AH',
      arabicTitle: 'معارف القرآن',
      urduTitle: 'معارف القرآن',
      summary:
          'A comprehensive commentary from the subcontinent that joins '
          'classical tafsir with fiqh and guidance for daily life.',
      urduSummary:
          'برصغیر کی جامع تفسیر جو کلاسیکی تفسیر کو فقہی احکام اور روزمرہ رہنمائی کے ساتھ جوڑتی ہے۔',
      english: TafseerEdition.quranCom(TafseerLang.english, 168),
      legacyNames: ["Ma'ariful Quran", 'Maariful Quran'],
    ),
    TafseerBook(
      id: 'as-saadi',
      name: "Tafsir as-Sa'di",
      shortName: "As-Sa'di",
      author: "Shaykh Abdur-Rahman as-Sa'di",
      lifespan: '1307–1376 AH',
      arabicTitle: 'تفسير السعدي',
      urduTitle: 'تفسیر السعدی',
      summary:
          "Taysir al-Karim ar-Rahman: a clear, concise commentary taught "
          'across the Muslim world for its focus on meaning and lessons.',
      urduSummary:
          'تیسیر الکریم الرحمٰن: سادہ اور جامع تفسیر جو معانی اور اسباق پر توجہ کے سبب دنیا بھر میں پڑھائی جاتی ہے۔',
      arabic: TafseerEdition.quranCom(TafseerLang.arabic, 91),
      legacyNames: ["As-Sa'di", "Tafsir as-Sa'di"],
    ),
    TafseerBook(
      id: 'al-jalalayn',
      name: 'Tafsir al-Jalalayn',
      shortName: 'Al-Jalalayn',
      author: 'Al-Mahalli & As-Suyuti',
      lifespan: '791–911 AH',
      arabicTitle: 'تفسير الجلالين',
      urduTitle: 'تفسیر جلالین',
      summary:
          'A concise classical commentary, often the first tafsir studied in '
          'seminaries.',
      urduSummary:
          'مختصر کلاسیکی تفسیر، جو عموماً مدارس میں سب سے پہلے پڑھائی جاتی ہے۔',
      arabic: TafseerEdition.alQuranCloud(TafseerLang.arabic, 'ar.jalalayn'),
      legacyNames: ['Al-Jalalayn', 'Jalalayn'],
    ),
    TafseerBook(
      id: 'bayan-ul-quran',
      name: 'Bayan-ul-Quran',
      shortName: 'Bayan-ul-Quran',
      author: 'Dr. Israr Ahmed',
      lifespan: '1932–2010 CE',
      arabicTitle: 'بيان القرآن',
      urduTitle: 'بیان القرآن',
      summary:
          'A modern Urdu commentary prepared from Dr. Israr Ahmed\'s complete '
          'translation-and-explanation lectures, focused on the message of '
          'the Quran for today.',
      urduSummary:
          'ڈاکٹر اسرار احمد کی اردو تفسیر، جو ان کے دورۂ ترجمۂ قرآن کے دروس سے مرتب کی گئی اور قرآن کے پیغام کو آج کے حالات سے جوڑتی ہے۔',
      urdu: TafseerEdition.quranCom(TafseerLang.urdu, 159),
      legacyNames: ['Bayan ul Quran', 'Dr Israr Ahmed', 'Israr Ahmed'],
    ),
  ];

  static TafseerBook get defaultBook => books.first;

  /// Finds a book by id, display name or a name used by older code.
  static TafseerBook byName(String? nameOrId) {
    if (nameOrId == null) return defaultBook;
    final q = nameOrId.trim().toLowerCase();
    for (final b in books) {
      if (b.id == q ||
          b.name.toLowerCase() == q ||
          b.shortName.toLowerCase() == q ||
          b.legacyNames.any((n) => n.toLowerCase() == q)) {
        return b;
      }
    }
    for (final b in books) {
      if (q.contains(b.shortName.toLowerCase().split(' ').last)) return b;
    }
    return defaultBook;
  }

  static final Map<String, Future<List<TafseerEntry>?>> _inFlight = {};
  static final Map<String, List<TafseerEntry>> _memory = {};

  /// Commentary for every ayah of [surah] in [edition]; null when the source
  /// is unreachable. Cached in memory and on disk.
  static Future<List<TafseerEntry>?> chapter(
    TafseerEdition edition,
    int surah,
  ) {
    final key = '${edition.key}|$surah';
    final hit = _memory[key];
    if (hit != null) return Future.value(hit);
    return _inFlight[key] ??= _loadChapter(edition, surah).whenComplete(() {
      _inFlight.remove(key);
    });
  }

  /// Commentary for one ayah, resolving ayahs explained together with an
  /// earlier one. Returns (entry, the entry carrying the text).
  static Future<(TafseerEntry, TafseerEntry)?> forAyah(
    TafseerEdition edition,
    int surah,
    int ayah,
  ) async {
    final list = await chapter(edition, surah);
    if (list == null) return null;
    TafseerEntry? own;
    for (final e in list) {
      if (e.ayah == ayah) own = e;
    }
    if (own == null) return null;
    if (own.text.isNotEmpty || own.sharedWith == null) return (own, own);
    final carrier = list.firstWhere(
      (e) => e.ayah == own!.sharedWith,
      orElse: () => own!,
    );
    return (own, carrier);
  }

  static Future<List<TafseerEntry>?> _loadChapter(
    TafseerEdition edition,
    int surah,
  ) async {
    final key = '${edition.key}|$surah';
    try {
      final cached = await QuranDataCache.readTafseer(surah, edition.key);
      final rows = cached?['entries'] as List?;
      if (rows != null && rows.isNotEmpty) {
        final list = rows
            .map((r) => TafseerEntry.fromJson(Map<String, dynamic>.from(r)))
            .toList();
        _memory[key] = list;
        return list;
      }
    } catch (_) {
      // A bad cache row falls through to the network.
    }

    final raw = edition.quranComId != null
        ? await _fetchQuranCom(edition.quranComId!, surah)
        : await _fetchAlQuranCloud(edition.alQuranCloudId!, surah);
    if (raw == null || raw.isEmpty) return null;

    final list = _withSharing(raw, surah);
    _memory[key] = list;
    unawaited(
      QuranDataCache.writeTafseer(surah, edition.key, {
        'entries': [for (final e in list) e.toJson()],
      }),
    );
    return list;
  }

  /// One entry per ayah of the surah. Ayahs a scholar explains as a group
  /// come back empty or are left out entirely; both are marked as explained
  /// with the nearest earlier ayah that carries text.
  @visibleForTesting
  static List<TafseerEntry> withSharing(List<(int, String)> raw, int surah) =>
      _withSharing(raw, surah);

  static List<TafseerEntry> _withSharing(List<(int, String)> raw, int surah) {
    final byAyah = <int, String>{};
    for (final (ayah, text) in raw) {
      // Keep the longer text if a source repeats an ayah.
      if ((byAyah[ayah]?.length ?? -1) < text.length) byAyah[ayah] = text;
    }
    final total = surah >= 1 && surah <= 114
        ? (SurahsData.surahs[surah - 1]['ayahs'] as int)
        : (byAyah.keys.isEmpty
              ? 0
              : byAyah.keys.reduce((a, b) => a > b ? a : b));
    final out = <TafseerEntry>[];
    int? carrier;
    for (var ayah = 1; ayah <= total; ayah++) {
      final text = byAyah[ayah] ?? '';
      if (text.isNotEmpty) {
        carrier = ayah;
        out.add(TafseerEntry(ayah: ayah, text: text));
      } else {
        out.add(TafseerEntry(ayah: ayah, text: '', sharedWith: carrier));
      }
    }
    return out;
  }

  static Future<List<(int, String)>?> _fetchQuranCom(int id, int surah) async {
    Future<Map<String, dynamic>?> page(int p) async {
      final r = await http
          .get(
            Uri.parse(
              'https://api.quran.com/api/v4/tafsirs/$id/by_chapter/$surah'
              '?per_page=50&page=$p',
            ),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    }

    try {
      final first = await page(1);
      if (first == null) return null;
      final pages = <Map<String, dynamic>>[first];
      final total =
          ((first['pagination'] as Map?)?['total_pages'] as num?)?.toInt() ?? 1;
      // No surah has more than 6 pages at 50 ayahs/page. Refuse rather than
      // silently serving a truncated commentary if the API ever paginates more.
      if (total < 1 || total > 40) return null;
      if (total > 1) {
        final rest = await Future.wait([
          for (var p = 2; p <= total; p++) page(p),
        ]);
        for (final r in rest) {
          if (r == null) return null; // never show a surah with holes
          pages.add(r);
        }
      }
      final out = <(int, String)>[];
      for (final p in pages) {
        for (final t in (p['tafsirs'] as List? ?? const [])) {
          final key = (t['verse_key'] as String? ?? '').split(':');
          final ayah = key.length == 2 ? int.tryParse(key[1]) : null;
          if (ayah == null) continue;
          out.add((ayah, cleanHtml(t['text'] as String? ?? '')));
        }
      }
      return out;
    } catch (e) {
      debugPrint('Tafseer: quran.com $id/$surah failed: $e');
      return null;
    }
  }

  static Future<List<(int, String)>?> _fetchAlQuranCloud(
    String edition,
    int surah,
  ) async {
    try {
      final r = await http
          .get(Uri.parse('https://api.alquran.cloud/v1/surah/$surah/$edition'))
          .timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) return null;
      final data =
          (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['data'] as Map?;
      // Guard against the silent fallback to the Quran text.
      if ((data?['edition'] as Map?)?['identifier'] != edition) return null;
      return [
        for (final a in (data?['ayahs'] as List? ?? const []))
          (
            (a['numberInSurah'] as num).toInt(),
            cleanHtml(a['text'] as String? ?? ''),
          ),
      ];
    } catch (e) {
      debugPrint('Tafseer: alquran.cloud $edition/$surah failed: $e');
      return null;
    }
  }

  /// HTML to plain text that keeps the scholar's paragraphs and headings.
  @visibleForTesting
  static String cleanHtml(String html) {
    var s = html
        .replaceAll(RegExp(r'<h[1-6][^>]*>', caseSensitive: false), '\n\n§')
        .replaceAll(RegExp(r'</h[1-6]>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n\n')
        .replaceAll(
          RegExp(r'</(p|div|li|blockquote)>', caseSensitive: false),
          '\n\n',
        )
        .replaceAll(RegExp(r'<[^>]+>'), '');
    s = s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&rsquo;', '’')
        .replaceAll('&lsquo;', '‘')
        .replaceAll('&ldquo;', '“')
        .replaceAll('&rdquo;', '”')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAllMapped(
          RegExp(r'&#(\d+);'),
          (m) => String.fromCharCode(int.parse(m[1]!)),
        )
        .replaceAll('&amp;', '&');
    final parts = s
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((p) => p.isNotEmpty && p != '§')
        .toList();
    return parts.join('\n\n');
  }

  static List<String> paragraphs(String text) => text
      .split('\n\n')
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  static bool isHeading(String paragraph) => paragraph.startsWith('§');

  static String headingText(String paragraph) =>
      paragraph.startsWith('§') ? paragraph.substring(1).trim() : paragraph;
}
