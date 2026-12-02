// lib/web/pages/quran/quran_prefetcher.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Quran data prefetching
//
// Makes the Quran section feel instant without making the first paint wait.
//
// Three mechanisms, in order of how much they matter:
//
//   1. Cache reads      — QuranDataCache serves repeat visits with zero
//                         network. Handled inside QuranApiService.
//   2. Prefetch on open — after the first frame we quietly warm the surah the
//                         reader last opened plus Al-Fatihah, in the
//                         background, at idle priority.
//   3. Prefetch on intent — hovering or pressing a surah tile starts the
//                         fetch while the pointer is still moving, so the
//                         click lands on warm data.
//
// Nothing here blocks rendering and nothing here shows a spinner: if the
// network is slow the UI simply falls back to its normal loading path.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../../../features/quran/data/quran_api_service.dart';

class QuranPrefetcher {
  QuranPrefetcher._();

  static const int _prefetchTafseerSurahs = 2;

  /// Surahs whose tafseer is worth warming alongside the text.
  static const List<int> _tajweedEssentials = [1, 112];

  static bool _sessionPrimed = false;
  static final Set<int> _warmed = {};

  /// Fires once per browser session, after the first frame has been painted.
  ///
  /// Runs post-frame so it can never compete with the initial render, and is
  /// guarded so navigating back to /quran does not re-run it.
  static void primeOnOpen() {
    if (_sessionPrimed) return;
    _sessionPrimed = true;

    SchedulerBinding.instance.addPostFrameCallback((_) {
      // Defer again so the browser gets to finish its own first paint and any
      // queued font/asset requests before we touch the network.
      Timer(const Duration(milliseconds: 600), _prime);
    });
  }

  static Future<void> _prime() async {
    final lastRead = await QuranDataCache.readLastRead();
    final targets = <int>{1, if (lastRead != null) lastRead};
    if (lastRead != null) targets.add(lastRead);
    for (final num in targets) {
      await warmSurah(num);
    }
  }

  /// Downloads (or reuses cached) text + tafseer for one surah.
  ///
  /// Safe to call repeatedly: the cache and the service's in-flight map both
  /// collapse duplicate work.
  static Future<void> warmSurah(int num) async {
    if (num < 1 || num > 114) return;
    if (_warmed.contains(num)) return;
    _warmed.add(num);
    try {
      await QuranApiService.loadSurah(num);
      await QuranDataCache.writeLastRead(num);
    } catch (e) {
      debugPrint('QuranPrefetcher: warmSurah($num) failed ($e)');
    }
  }

  static Future<void> warmTafseer(int num) async {
    if (num < 1 || num > 114) return;
    try {
      await QuranApiService.loadChapterTafseer(num, 'Ibn Kathir');
    } catch (e) {
      debugPrint('QuranPrefetcher: warmTafseer($num) failed ($e)');
    }
  }

  /// Called when the reader switches tabs, so the pane they are heading to is
  /// already warm by the time it builds.
  static void prefetchTab(int index) {
    if (index < 0 || index > _prefetchTafseerSurahs) return;
    for (final num in _tajweedEssentials) {
      unawaited(warmTafseer(num));
    }
  }

  /// Hook for surah tiles: fire on hover and on pointer-down.
  static void onIntent(int num) {
    if (num < 1 || num > 114) return;
    // Deliberately not awaited â€” this must never delay the tap.
    // Deliberately not awaited — this must never delay the tap.
  }

  @visibleForTesting
  static void resetForTest() {
    _sessionPrimed = false;
    _warmed.clear();
  }
}
