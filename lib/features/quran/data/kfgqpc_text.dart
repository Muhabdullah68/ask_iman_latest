// lib/features/quran/data/kfgqpc_text.dart
// ─────────────────────────────────────────────────────────────────────────────
// Official King Fahd Glorious Quran Printing Complex (KFGQPC) Hafs text.
//
// The app and website render Quranic Arabic in the KFGQPC Hafs font. The API text
// (alquran.cloud `quran-uthmani-hafs`) uses a different Uthmani encoding
// (Farsi yeh U+06CC, U+06E4 madda, U+06DF rounded zero, inserted tatweels),
// which this font cannot shape, producing dotted circles. The bundled files in
// assets/quran/kfgqpc/ hold KFGQPC's own text from the font package, in the
// exact encoding the font was built for, one JSON list of ayahs per surah.
//
// It was verified at build time: every surah has the same ayah count as the
// API and all 6,236 ayahs have identical letters; the Bismillah is removed
// from ayah 1 (except Al-Fatihah) because the reader shows it once as a tile.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class KfgqpcText {
  KfgqpcText._();

  static final Map<int, Future<List<String>?>> _cache = {};

  /// The ayahs of [surah] (1-based list order), or null if unavailable.
  static Future<List<String>?> surah(int surah) {
    if (surah < 1 || surah > 114) return Future.value(null);
    return _cache.putIfAbsent(surah, () async {
      try {
        final raw = await rootBundle.loadString(
          'assets/quran/kfgqpc/${surah.toString().padLeft(3, '0')}.json',
        );
        return (json.decode(raw) as List).cast<String>();
      } catch (e) {
        debugPrint('KfgqpcText: surah $surah unavailable: $e');
        // Allow a later retry instead of caching the failure.
        Future.microtask(() => _cache.remove(surah));
        return null;
      }
    });
  }

  /// Returns [ayahs] with each `a` (Arabic) replaced by the official text,
  /// matched by the ayah's `num`. Ayahs that cannot be matched keep their
  /// original text, so a missing asset never blanks the reader.
  static Future<List<Map<String, String>>> apply(
    int surah,
    List<Map<String, String>> ayahs,
  ) async {
    final text = await KfgqpcText.surah(surah);
    if (text == null) return ayahs;
    return [
      for (final a in ayahs)
        () {
          final n = int.tryParse(a['num'] ?? '');
          if (n == null || n < 1 || n > text.length) return a;
          return {...a, 'a': text[n - 1]};
        }(),
    ];
  }
}
