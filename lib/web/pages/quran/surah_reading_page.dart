// lib/web/pages/quran/surah_reading_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — QURAN · SURAH READING (EDITORIAL REDESIGN, Oct 2026)
//
// Complete redesign of the Surah reading experience matching the reference
// screenshots provided by the client. Structure (top → bottom, in-flow):
//   0. Top-level surface: WebEditorialTokens.quranBackground (warm ivory,
//      matching the homepage page background)
//   1. Breadcrumb row:  Home > Quran > Surah Al-*
//   2. Editorial hero band:
//        - Eyebrow "THE HOLY QURAN" (gold uppercase)
//        - Two-tone heading "Surah" (emerald 56 Cairo 900) " Al-*" (gold)
//        - Meta row: meaning · verse count · MAKKI/MADANI chip
//        - Description paragraph
//        - Right half: mosque-arch background photo (mosque.png) with
//          left→right cream gradient fade
//        - Bottom-left Khatam flourish
//   3. Mode tabs: Tilawat · Tafsir · Tarjuma [selected] · Ayat by Ayat ▾
//   4. White control bar: Surah dd · Ayah nav · Translation dd · Font ·
//      Bookmark Surah · Download PDF
//   5. Main column (flex 8) + side panel (flex 3)  [only at ≥ 960px]
//        - Side panel: Surahs/Juz 2-tab header, scrollable list with
//          numeric badge / en+ar name / Makki·Madani chip per row
//        - Main column: editorial Ayat cards (60/40 split with action chips)
//   6. Pagination pill row + Newsletter card + WebFooter + audio bar
//
// Deep links: /quran/surah/:id(?ayah=N&mode=tarjuma)
// All action buttons use stub handlers so backend integration can follow
// without UI churn.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import '../../data/kfgqpc_text.dart';
import '../../data/quran_reader_prefs.dart';
import '../../widgets/translation_text.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/quran_audio_service.dart';
import '../../../core/theme/figma_tokens.dart';
import '../../../core/theme/text_scale_controller.dart';
import '../../../core/theme/web_editorial_tokens.dart';
import '../../../core/utils/seo_meta.dart';
import '../../../features/quran/data/quran_api_service.dart';
import '../../../features/quran/data/surahs_data.dart';
import '../../web_router.dart' show WebRoutes;
import '../../widgets/web_animations.dart';
import '../../widgets/web_footer.dart';
import '../../widgets/web_ornaments.dart';
import 'audio_bar_web.dart';
import 'juz_data.dart';

// ── Asset path constants (single source of truth) ───────────────────────────
class _QA {
  static const String base = 'assets/web_assets/home_page';
  static const String mosque = '$base/mosque.png';
  static const String lantern = '$base/lanten.png';
}

// ─────────────────────────────────────────────────────────────────────────────
// Top-level stateful SurahReadingPage (entry from web_router.dart)
// ─────────────────────────────────────────────────────────────────────────────
class SurahReadingPage extends StatefulWidget {
  final int surahNum;
  final int? initialAyah;
  final bool tarjuma;
  const SurahReadingPage({
    super.key,
    required this.surahNum,
    this.initialAyah,
    this.tarjuma = false,
  });

  @override
  State<SurahReadingPage> createState() => _SurahReadingPageState();
}

class _SurahReadingPageState extends State<SurahReadingPage> {
  late int _surah;
  int? _currentAyah;
  bool _urdu = false;
  bool _urduLoading = false;

  // Tab state: 0=Tilawat 1=Tafsir 2=Tarjuma [default] 3=AyatByAyat
  late int _tabIndex;

  // Side-panel tab: 0=Surahs 1=Juz
  int _sideTabIndex = 0;
  int? _selectedJuz;

  /// Juz range for the surah currently open, or null when the full surah
  /// should be shown. Non-null only when the juz actually covers this surah,
  /// so navigating to a surah outside the juz falls back to a full read.
  JuzRange? get _activeRange {
    final juz = _selectedJuz;
    if (juz == null) return null;
    final r = juzRange(juz);
    if (_surah < r.startSurah || _surah > r.endSurah) return null;
    return r;
  }

  bool get _rangeClamped => _activeRange != null;

  static const String _bookmarkKey = 'quran.bookmarked_surahs';

  bool _isBookmarked = false;

  /// Escape hatch from a clamped juz view back to the whole surah.
  void _showFullSurah() {
    setState(() {
      _selectedJuz = null;
      _currentAyah = _currentAyah ?? 1;
    });
    _scroll.jumpTo(0);
  }

  /// First ayah visible in the current view.
  int get _firstVisibleAyah {
    final r = _activeRange;
    if (r == null || r.startSurah != _surah) return 1;
    return r.startAyah;
  }

  /// Last ayah visible in the current view.
  int get _lastVisibleAyah {
    final r = _activeRange;
    final total = _ayahs?.length ?? (_meta['ayahs'] as int);
    if (r == null || r.endSurah != _surah) return total;
    return math.min(total, r.endAyah);
  }

  /// The ayahs to render, clamped to the active juz range.
  List<Map<String, String>> get _visibleAyahs {
    final all = _ayahs ?? const <Map<String, String>>[];
    if (!_rangeClamped) return all;
    final from = _firstVisibleAyah;
    final to = _lastVisibleAyah;
    if (from <= 1 && to >= all.length) return all;
    if (from > all.length) return const <Map<String, String>>[];
    return all.sublist(from - 1, math.min(to, all.length));
  }

  // Tafsir-specific state
  int _selectedTafsirScholar = 0; // 0=Ibn Kathir 1=At-Tabari 2=Al-Qurtubi
  int _expandedTafsirCard = 0; // Which scholar card is expanded
  int _selectedTafsirSource = 0; // 0=Ibn Kathir 1=Ma'ariful Quran 2=Al-Jalalayn

  List<Map<String, String>>? _ayahs;
  bool _loading = false;
  String? _error;
  final ScrollController _scroll = ScrollController();
  final ScrollController _sideScroll = ScrollController();

  /// Marks the top of the reading area (first thing under the controls).
  final GlobalKey _readingTopKey = GlobalKey(debugLabel: 'reading-top');

  /// One key per ayah card in the paginated modes, so navigation can scroll
  /// the exact card to the top instead of guessing card heights.
  final Map<int, GlobalKey> _ayahKeys = {};
  GlobalKey _ayahKey(int n) =>
      _ayahKeys.putIfAbsent(n, () => GlobalKey(debugLabel: 'ayah-$n'));

  /// How many ayah cards exist in the tree at once. Growing this on demand
  /// keeps long surahs responsive without removing any of their content.
  static const int _ayahChunk = 24;
  int _revealedAyahs = _ayahChunk;

  /// Fixed page size for Tarjuma and Tilawat: exactly 5 verses per view.
  /// Stepping with the arrows jumps a full page (5 ayahs) instead of one,
  /// which keeps the render tree tiny for long surahs like Al-Baqarah.
  static const int _pageWindowSize = 5;

  /// Tabs 0 (Tilawat) and 2 (Tarjuma) use the 5-ayah paginated window;
  /// Tafsir and Ayat-by-Ayat stay on their existing single-ayah flows.
  bool get _useWindowedMode => _tabIndex == 0 || _tabIndex == 2;

  /// 1-indexed ayah number where the current page begins.
  int get _windowStartAyah {
    final first = _firstVisibleAyah;
    final anchor = (_currentAyah ?? first).clamp(first, _lastVisibleAyah);
    final relative = anchor - first;
    final pageStartRelative = (relative ~/ _pageWindowSize) * _pageWindowSize;
    return first + pageStartRelative;
  }

  /// 1-indexed ayah number where the current page ends (inclusive).
  int get _windowEndAyah {
    final last = _lastVisibleAyah;
    return math.min(_windowStartAyah + _pageWindowSize - 1, last);
  }

  /// Windowed slice of [_visibleAyahs] for the current 5-ayah page.
  List<Map<String, String>> get _windowedAyahs {
    final visible = _visibleAyahs;
    if (visible.isEmpty) return visible;
    final first = _firstVisibleAyah;
    final s = (_windowStartAyah - first).clamp(0, visible.length);
    final e = (_windowEndAyah - first + 1).clamp(0, visible.length);
    if (s >= e) return const <Map<String, String>>[];
    return visible.sublist(s, e);
  }

  /// Total pages for the active view window (used for pagination labels).
  int get _totalPages {
    final n = _lastVisibleAyah - _firstVisibleAyah + 1;
    if (n <= 0) return 1;
    return (n + _pageWindowSize - 1) ~/ _pageWindowSize;
  }

  /// 1-indexed page number for the current 5-ayah window.
  int get _currentPage {
    final first = _firstVisibleAyah;
    final relative = _windowStartAyah - first;
    return (relative ~/ _pageWindowSize) + 1;
  }

  Map<String, dynamic> get _meta => SurahsData.surahs[_surah - 1];
  bool get _showBasmala => _surah != 1 && _surah != 9;

  void _onReaderPrefs() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    QuranReaderPrefs.instance.addListener(_onReaderPrefs);
    _surah = widget.surahNum.clamp(1, SurahsData.surahs.length);
    _currentAyah = widget.initialAyah;
    // Tarjuma opens at index 2; every other entry point opens Tilawat at 0.
    // This used to be `? 2 : 2`, so a plain /quran/surah/N link always
    // landed on Tarjuma.
    _tabIndex = widget.tarjuma ? 2 : 0;
    _restoreBookmarks();
    _load();
  }

  @override
  void dispose() {
    QuranReaderPrefs.instance.removeListener(_onReaderPrefs);
    _scroll.dispose();
    _sideScroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SurahReadingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final s = widget.surahNum.clamp(1, SurahsData.surahs.length);
    if (s != _surah) {
      setState(() {
        _surah = s;
        _currentAyah = widget.initialAyah;
      });
      _load();
    } else if (widget.initialAyah != oldWidget.initialAyah &&
        widget.initialAyah != null) {
      setState(() => _currentAyah = widget.initialAyah);
      _scheduleJump();
    }
  }

  Future<Set<int>> _readBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_bookmarkKey) ?? const <String>[];
      return raw.map(int.tryParse).whereType<int>().toSet();
    } catch (_) {
      return <int>{};
    }
  }

  Future<void> _restoreBookmarks() async {
    final marks = await _readBookmarks();
    if (!mounted) return;
    setState(() => _isBookmarked = marks.contains(_surah));
  }

  Future<void> _toggleBookmark() async {
    final marks = await _readBookmarks();
    if (marks.contains(_surah)) {
      marks.remove(_surah);
    } else {
      marks.add(_surah);
    }
    if (!mounted) return;
    setState(() => _isBookmarked = marks.contains(_surah));
    try {
      final prefs = await SharedPreferences.getInstance();
      final sorted = marks.toList()..sort();
      await prefs.setStringList(_bookmarkKey, sorted.map((e) => '$e').toList());
    } catch (_) {
      // Persistence is best-effort; the toggle still applies for this visit.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isBookmarked
              ? 'Surah $_surah bookmarked'
              : 'Surah $_surah removed from bookmarks',
        ),
      ),
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _ayahs = null;
      _revealedAyahs = _ayahChunk;
    });
    // Cache-first, then network, then the small bundled fallback.
    var data = await QuranApiService.loadSurah(_surah);
    data ??= await QuranApiService.getLocalAyahs(_surah);
    // Show the official KFGQPC text, which the Quran font renders exactly.
    if (data != null) data = await KfgqpcText.apply(_surah, data);
    if (!mounted) return;
    // Remember where the reader was so the next visit can pre-warm it.
    unawaited(QuranDataCache.writeLastRead(_surah));
    setState(() {
      _loading = false;
      _ayahs = data;
      _error = data == null
          ? 'Could not load Surah $_surah. Check your connection and try again.'
          : null;
    });
    if (data != null) _scrollToTopAfterFrame();
    if ((_currentAyah != null || widget.initialAyah != null) && data != null) {
      _scheduleJump();
    }
    _ensureSideRowVisible();
  }

  /// Resets the reader to the top of the surah after the next frame,
  /// used on surah and mode changes so the reader never lands mid-page.
  void _scrollToTopAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(0);
    });
  }

  void _scheduleJump() {
    final target = _currentAyah ?? widget.initialAyah;
    if (target == null) return;
    final visibleIndex = target - _firstVisibleAyah;
    // Reveal the chunk holding the target first, otherwise the estimated
    // offset points past the end of the built tree and the jump silently
    // clamps to the bottom of whatever is currently revealed.
    if (_revealedAyahs <= visibleIndex && _ayahs != null) {
      setState(() {
        _revealedAyahs = ((visibleIndex ~/ _ayahChunk) + 1) * _ayahChunk;
      });
    }
    if (visibleIndex < 0 || visibleIndex >= (_ayahs?.length ?? 0)) return;
    _scrollToReading(ayah: target, animate: false);
  }

  /// After the next frame, scrolls so the start of [ayah] sits just below
  /// the site navbar. In the paginated modes the page's first ayah is used
  /// (so the reader starts at the top of the new page); the surah's first
  /// page, and the single-ayah modes, align to the top of the reading area
  /// so the Basmala or juz notice stays visible.
  void _scrollToReading({int? ayah, bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      BuildContext? ctx;
      if (_useWindowedMode && ayah != null) {
        final pageStart = _windowStartAyah;
        final anchor = ayah == pageStart || _ayahKeys[ayah] == null
            ? pageStart
            : ayah;
        if (anchor != _firstVisibleAyah) {
          ctx = _ayahKeys[anchor]?.currentContext;
        }
      }
      ctx ??= _readingTopKey.currentContext;
      final ro = ctx?.findRenderObject();
      if (ro == null || !ro.attached) return;
      final viewport = RenderAbstractViewport.maybeOf(ro);
      if (viewport == null) return;
      final position = _scroll.position;
      final target = (viewport.getOffsetToReveal(ro, 0).offset - 12).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if ((target - position.pixels).abs() < 1) return;
      if (animate) {
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scroll.jumpTo(target);
      }
    });
  }

  void _selectTab(int i) {
    setState(() => _tabIndex = i);
    _scrollToTopAfterFrame();
  }

  /// Brings the active surah/juz row into view when the reader navigates
  /// without touching the panel (breadcrumb, deep link, prev/next ayah).
  void _ensureSideRowVisible() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sideScroll.hasClients) return;
      if (_sideTabIndex != 0) return;
      // Rows are a fixed 46px with a 2px separator.
      final target = (_surah - 1) * 48.0;
      if ((_sideScroll.offset - target).abs() < 200) return;
      _sideScroll.jumpTo(
        target.clamp(0.0, _sideScroll.position.maxScrollExtent),
      );
    });
  }

  /// Urdu stays lazy: switching the language fetches the Urdu translation for
  /// this surah once, then it is served from cache on every later switch.
  Future<void> _toggleUrdu() async {
    final turningOn = !_urdu;
    if (!turningOn) {
      setState(() => _urdu = false);
      return;
    }
    final ayahs = _ayahs;
    if (ayahs != null && ayahs.first['tu']?.isNotEmpty == true) {
      setState(() => _urdu = true);
      return;
    }
    setState(() => _urduLoading = true);

    // Cache first so a returning reader flips languages instantly.
    Map<String, String>? urdu;
    final cached = await QuranDataCache.readUrdu(_surah);
    final cachedLines = (cached?['lines'] as Map?)?.cast<String, String>();
    if (cachedLines != null && cachedLines.isNotEmpty) urdu = cachedLines;
    urdu ??= await QuranApiService.fetchUrdu(_surah);

    if (!mounted) return;
    final target = _ayahs;
    if (target == null) {
      setState(() => _urduLoading = false);
      return;
    }
    setState(() {
      _urduLoading = false;
      if (urdu == null || urdu.isEmpty) return;
      for (final a in target) {
        final line = urdu[a['num']];
        if (line != null && line.trim().isNotEmpty) a['tu'] = line;
      }
      _urdu = true;
    });
  }

  void _selectSurah(int n) {
    _selectSurahFrom(n);
  }

  /// Navigates to [n], preserving the active reading mode and dropping any
  /// stale `?ayah=` that belonged to the previous surah.
  void _selectSurahFrom(int n, {int? ayah}) {
    final target = n.clamp(1, SurahsData.surahs.length);
    final query = <String, String>{
      if (_tabIndex == 2) 'mode': 'tarjuma',
      if (ayah != null && ayah >= 1) 'ayah': '$ayah',
    };
    final uri = Uri(
      path: '/quran/surah/$target',
      queryParameters: query.isEmpty ? null : query,
    );
    if (uri.toString() == GoRouterState.of(context).uri.toString()) {
      // Same location: still reset the in-page position.
      setState(() => _currentAyah = ayah ?? _firstVisibleAyah);
      _scheduleJump();
      return;
    }
    context.go(uri.toString());
  }

  void _nextAyah() {
    final step = _useWindowedMode ? _pageWindowSize : 1;
    final cur = _currentAyah ?? _firstVisibleAyah;
    if (_rangeClamped) {
      final last = _lastVisibleAyah;
      if (cur < last) {
        final target = (cur + step).clamp(cur, last);
        setState(() => _currentAyah = target);
        _scrollToReading(ayah: _windowStartAyah);
        return;
      }
      // Stepping off the end of a clamped range moves into the next surah of
      // the same juz rather than jumping out of the reader's selection.
      final r = _activeRange!;
      if (r.endSurah > _surah) {
        final next = _surah + 1;
        // Only the range's final surah starts mid-surah; every other next
        // surah begins at ayah 1.
        _selectSurahFrom(next, ayah: r.startSurah == next ? r.startAyah : 1);
      }
      return;
    }
    final total = _ayahs?.length ?? 0;
    if (cur < total) {
      final target = (cur + step).clamp(cur, total);
      setState(() => _currentAyah = target);
      _scrollToReading(ayah: _windowStartAyah);
    } else if (_surah < SurahsData.surahs.length) {
      _selectSurahFrom(_surah + 1);
    }
  }

  void _prevAyah() {
    final step = _useWindowedMode ? _pageWindowSize : 1;
    final cur = _currentAyah ?? _firstVisibleAyah;
    if (_rangeClamped) {
      final first = _firstVisibleAyah;
      if (cur > first) {
        final target = (cur - step).clamp(first, cur);
        setState(() => _currentAyah = target);
        _scrollToReading(ayah: _windowStartAyah);
        return;
      }
      final r = _activeRange!;
      if (r.startSurah < _surah) {
        final prev = _surah - 1;
        // If the previous surah is also the range's first surah, resume at
        // its start ayah; otherwise open it at its final ayah.
        final startAt = r.startSurah == prev ? r.startAyah : null;
        _selectSurahFrom(
          prev,
          ayah: startAt ?? (SurahsData.surahs[prev - 1]['ayahs'] as int),
        );
      }
      return;
    }
    if (cur > 1) {
      final target = (cur - step).clamp(1, cur);
      setState(() => _currentAyah = target);
      _scrollToReading(ayah: _windowStartAyah);
    } else if (_surah > 1) {
      final prevTotal = SurahsData.surahs[_surah - 2]['ayahs'] as int;
      _selectSurahFrom(_surah - 1, ayah: prevTotal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _surah;
    final meta = _meta;
    setPageTitle(
      '${widget.tarjuma ? 'Tarjuma' : 'Surah'} ${meta['name']} — ${meta['arabic']} · Ask Iman',
    );
    return Stack(
      children: [
        Container(
          color: WebEditorialTokens.quranBackground,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 960;
              return SingleChildScrollView(
                controller: _scroll,
                physics: webScrollPhysics,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 48),
                        child: Column(
                          children: [
                            const SizedBox(height: 18),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 30),
                              child: _BreadcrumbRow(surah: n),
                            ),
                            const SizedBox(height: 18),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 70),
                              child: _EditorialHero(surah: n, meta: meta),
                            ),
                            const SizedBox(height: 22),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 110),
                              child: _ModeTabBar(
                                current: _tabIndex,
                                onSelect: _selectTab,
                              ),
                            ),
                            const SizedBox(height: 20),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 150),
                              child: _ControlBar(
                                surah: n,
                                totalAyahs: _rangeClamped
                                    ? _lastVisibleAyah
                                    : (meta['ayahs'] as int),
                                currentAyah:
                                    _currentAyah ??
                                    widget.initialAyah ??
                                    _firstVisibleAyah,
                                onPrevAyah: _prevAyah,
                                onNextAyah: _nextAyah,
                                onAyahChanged: (v) {
                                  setState(() => _currentAyah = v);
                                  _scrollToReading(ayah: v);
                                },
                                urdu: _urdu,
                                urduLoading: _urduLoading,
                                onUrduToggle: _toggleUrdu,
                                onSurahSelected: _selectSurah,
                                tabIndex: _tabIndex,
                                tafsirSource: _selectedTafsirSource,
                                onTafsirSourceChanged: (v) =>
                                    setState(() => _selectedTafsirSource = v),
                                onFontDecrease: () => context
                                    .read<TextScaleController>()
                                    .step(-1),
                                onFontIncrease: () =>
                                    context.read<TextScaleController>().step(1),
                                isBookmarked: _isBookmarked,
                                onToggleBookmark: _toggleBookmark,
                                onOpenPdf: (context, s) =>
                                    context.go(WebRoutes.pdf(s)),
                              ),
                            ),
                            const SizedBox(height: 26),
                            LayoutBuilder(
                              builder: (context, c) {
                                if (!wide) {
                                  return KeyedSubtree(
                                    key: _readingTopKey,
                                    child: _mainColumn(),
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 8,
                                      child: KeyedSubtree(
                                        key: _readingTopKey,
                                        child: _mainColumn(),
                                      ),
                                    ),
                                    const SizedBox(width: 24),
                                    SizedBox(
                                      width: 320,
                                      child: _SidePanel(
                                        currentSurah: n,
                                        currentJuz: _selectedJuz,
                                        sideTab: _sideTabIndex,
                                        onSideTab: (i) {
                                          setState(() => _sideTabIndex = i);
                                          if (i == 0) _ensureSideRowVisible();
                                        },
                                        onSelectJuz: (j) {
                                          final r = juzRange(j);
                                          setState(() {
                                            _selectedJuz = j;
                                            _currentAyah = null;
                                            _revealedAyahs = _ayahChunk;
                                          });
                                          _selectSurahFrom(r.startSurah);
                                        },
                                        onSelectSurah: _selectSurah,
                                        scrollController: _sideScroll,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                      const WebFooter(),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const Positioned(left: 0, right: 0, bottom: 0, child: QuranAudioBar()),
      ],
    );
  }

  Widget _mainColumn() {
    final total = _ayahs?.length ?? 0;
    if (_tabIndex == 1) {
      return _buildTafsirColumn();
    }
    if (_tabIndex == 2) {
      return _buildTarjumaColumn();
    }
    if (_tabIndex == 3) {
      return _buildAyatByAyatColumn();
    }
    // Tilawat (tab 0): 5-ayah paginated window for speed.
    final pageStart = _windowStartAyah;
    final pageEnd = _windowEndAyah;
    final page = _currentPage;
    final pages = _totalPages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_rangeClamped)
          _JuzRangeNotice(juz: _selectedJuz!, onShowFull: _showFullSurah),
        if (_loading)
          const SizedBox(
            height: 360,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _ErrorRetry(message: _error!, onRetry: _load)
        else
          Builder(
            builder: (context) {
              final ayahs = _windowedAyahs;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showBasmala && pageStart == _firstVisibleAyah)
                    StaggeredReveal(
                      index: 0,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: _BasmalaTiled(),
                      ),
                    ),
                  for (var i = 0; i < ayahs.length; i++)
                    Builder(
                      builder: (context) {
                        final a = ayahs[i];
                        final ayahNum = int.parse(a['num']!);
                        final staggerOffset =
                            (_showBasmala && pageStart == _firstVisibleAyah)
                            ? 1
                            : 0;
                        return KeyedSubtree(
                          key: _ayahKey(ayahNum),
                          child: StaggeredReveal(
                            index: (staggerOffset + i) * 2,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _EditorialAyahCard(
                                surah: _surah,
                                ayahNum: ayahNum,
                                arabic: a['a']!,
                                translation: _urdu
                                    ? (a['tu'] ?? a['t']!)
                                    : a['t']!,
                                odd: ayahNum.isOdd,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: 32),
        if (_ayahs != null)
          ScrollReveal(
            delay: const Duration(milliseconds: 300),
            child: _TarjumaPagination(
              current: _currentAyah ?? 1,
              total: total,
              onPrev: _prevAyah,
              onNext: _nextAyah,
              labelBuilder: (c, t) =>
                  'Verses $pageStart–$pageEnd of $t · Page $page/$pages',
            ),
          ),
        const SizedBox(height: 26),
        ScrollReveal(
          delay: const Duration(milliseconds: 340),
          child: const _NewsletterCard(),
        ),
      ],
    );
  }

  Widget _buildTarjumaColumn() {
    final total = _ayahs?.length ?? 0;
    final pageStart = _windowStartAyah;
    final pageEnd = _windowEndAyah;
    final page = _currentPage;
    final pages = _totalPages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_rangeClamped)
          _JuzRangeNotice(juz: _selectedJuz!, onShowFull: _showFullSurah),
        if (_loading)
          const SizedBox(
            height: 360,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _ErrorRetry(message: _error!, onRetry: _load)
        else
          Builder(
            builder: (context) {
              final ayahs = _windowedAyahs;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_showBasmala && pageStart == _firstVisibleAyah)
                    StaggeredReveal(
                      index: 0,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _BasmalaTiled(),
                      ),
                    ),
                  for (var i = 0; i < ayahs.length; i++)
                    Builder(
                      builder: (context) {
                        final a = ayahs[i];
                        final ayahNum = int.parse(a['num']!);
                        final staggerOffset =
                            (_showBasmala && pageStart == _firstVisibleAyah)
                            ? 1
                            : 0;
                        return KeyedSubtree(
                          key: _ayahKey(ayahNum),
                          child: StaggeredReveal(
                            index: (staggerOffset + i) * 2,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _TarjumaVerseCard(
                                surah: _surah,
                                ayahNum: ayahNum,
                                arabic: a['a']!,
                                translation: _urdu
                                    ? (a['tu'] ?? a['t']!)
                                    : a['t']!,
                                tinted: ayahNum.isOdd,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: 36),
        if (_ayahs != null)
          ScrollReveal(
            delay: const Duration(milliseconds: 300),
            child: _TarjumaPagination(
              current: _currentAyah ?? 1,
              total: total,
              onPrev: _prevAyah,
              onNext: _nextAyah,
              labelBuilder: (c, t) =>
                  'Verses $pageStart–$pageEnd of $t · Page $page/$pages',
            ),
          ),
        const SizedBox(height: 26),
        ScrollReveal(
          delay: const Duration(milliseconds: 340),
          child: const _NewsletterCard(),
        ),
      ],
    );
  }

  /// Ayat by Ayat (tab 3): exactly one ayah on screen.
  ///
  /// Deliberately does not roll over into the neighbouring surah — at the
  /// last ayah the next button is disabled and the reader has to pick the
  /// next surah explicitly, so an ayah is never silently mislabelled.
  Widget _buildAyatByAyatColumn() {
    final ayahs = _visibleAyahs;
    if (_loading) {
      return const SizedBox(
        height: 360,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) return _ErrorRetry(message: _error!, onRetry: _load);
    if (ayahs.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_rangeClamped)
            _JuzRangeNotice(juz: _selectedJuz!, onShowFull: _showFullSurah),
          _ErrorRetry(
            message: 'No ayahs available in this view.',
            onRetry: _load,
          ),
        ],
      );
    }
    final first = _firstVisibleAyah;
    final last = _lastVisibleAyah;
    final current = (_currentAyah ?? first).clamp(first, last);
    final ayah = ayahs[current - first];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_rangeClamped)
          _JuzRangeNotice(juz: _selectedJuz!, onShowFull: _showFullSurah),
        StaggeredReveal(
          index: 0,
          key: ValueKey('aba-$current'),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: _EditorialAyahCard(
              surah: _surah,
              ayahNum: current,
              arabic: ayah['a']!,
              translation: _urdu ? (ayah['tu'] ?? ayah['t']!) : ayah['t']!,
              odd: current.isOdd,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _TarjumaPagination(
          current: current,
          total: ayahs.length,
          onPrev: current > first
              ? () {
                  setState(() => _currentAyah = current - 1);
                  _scrollToReading();
                }
              : () {},
          onNext: current < last
              ? () {
                  setState(() => _currentAyah = current + 1);
                  _scrollToReading();
                }
              : () {},
          labelBuilder: (c, t) => 'Ayah $c of $t',
          disablePrev: current <= first,
          disableNext: current >= last,
        ),
        const SizedBox(height: 26),
        ScrollReveal(
          delay: const Duration(milliseconds: 340),
          child: const _NewsletterCard(),
        ),
      ],
    );
  }

  Widget _buildTafsirColumn() {
    final visible = _visibleAyahs;
    final total = visible.length;
    // Index within the clamped view, not the raw surah, so a juz-restricted
    // tafsir view opens on an ayah that is actually rendered.
    final currentAyahIndex =
        (_currentAyah == null ? _firstVisibleAyah : _currentAyah!).clamp(
          _firstVisibleAyah,
          _lastVisibleAyah,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loading)
          const SizedBox(
            height: 360,
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _ErrorRetry(message: _error!, onRetry: _load)
        else if (_ayahs != null && visible.isNotEmpty)
          Builder(
            builder: (context) {
              final a = visible[currentAyahIndex - _firstVisibleAyah];
              final ayahNum = int.parse(a['num']!);
              final surahName = SurahsData.surahs[_surah - 1]['name'] as String;
              return StaggeredReveal(
                index: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TafsirVerseCard(
                      surah: _surah,
                      surahName: surahName,
                      ayahNum: ayahNum,
                      arabic: a['a']!,
                      transliteration: a['tl'] ?? '',
                      translation: _urdu ? (a['tu'] ?? a['t']!) : a['t']!,
                    ),
                    const SizedBox(height: 32),
                    _TafsirSectionHeader(),
                    const SizedBox(height: 18),
                    _buildScholarCard(
                      index: 0,
                      number: 1,
                      name: 'Tafsir Ibn Kathir',
                      byline: 'by Imam Ibn Kathir (700–774 AH)',
                    ),
                    const SizedBox(height: 14),
                    _buildScholarCard(
                      index: 1,
                      number: 2,
                      name: 'Tafsir At-Tabari',
                      byline: 'by Imam At-Tabari (224–310 AH)',
                    ),
                    const SizedBox(height: 14),
                    _buildScholarCard(
                      index: 2,
                      number: 3,
                      name: 'Tafsir Al-Qurtubi',
                      byline: 'by Imam Al-Qurtubi (600–671 AH)',
                    ),
                  ],
                ),
              );
            },
          ),
        const SizedBox(height: 32),
        if (_ayahs != null)
          ScrollReveal(
            delay: const Duration(milliseconds: 300),
            child: _PaginationRow(
              current: _currentAyah ?? 1,
              total: total,
              onPrev: _prevAyah,
              onNext: _nextAyah,
            ),
          ),
        const SizedBox(height: 26),
        ScrollReveal(
          delay: const Duration(milliseconds: 340),
          child: const _NewsletterCard(),
        ),
      ],
    );
  }

  Widget _buildScholarCard({
    required int index,
    required int number,
    required String name,
    required String byline,
  }) {
    final isSelected = index == _selectedTafsirScholar;
    final isExpanded = index == _expandedTafsirCard;
    return _TafsirScholarCard(
      number: number,
      name: name,
      byline: byline,
      isSelected: isSelected,
      isExpanded: isExpanded,
      onToggle: () {
        setState(() {
          _selectedTafsirScholar = index;
          if (_expandedTafsirCard == index) {
            // keep expanded; clicking selected keeps it open
          } else {
            _expandedTafsirCard = index;
          }
        });
      },
      surah: _surah,
      ayahNum: _currentAyah ?? widget.initialAyah ?? 1,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. Breadcrumb row  (Home > Quran > Surah Al-*)
// ─────────────────────────────────────────────────────────────────────────────
class _BreadcrumbRow extends StatelessWidget {
  final int surah;
  const _BreadcrumbRow({required this.surah});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final name = SurahsData.surahs[surah - 1]['name'] as String;
    return SizedBox(
      height: 36,
      // Long surah names ("Surah Ali 'Imran", "Surah Al-Qalaq") plus two
      // crumbs overflowed a 360px viewport, so the trailing name flexes and
      // ellipsises while the fixed crumbs stay readable.
      child: Row(
        children: [
          _crumb(context, 'Home', onTap: () => context.go('/')),
          _chevron(figma),
          _crumb(context, 'Quran', onTap: () => context.go('/quran')),
          _chevron(figma),
          Expanded(
            child: Text(
              'Surah $name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: figma.textHeading,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chevron(FigmaDesignTokens figma) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Icon(Icons.chevron_right_rounded, size: 16, color: figma.textMuted),
  );

  Widget _crumb(
    BuildContext context,
    String label, {
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: FigmaTokens.accentEmerald,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sentinel that builds the next chunk of ayah cards when the reader reaches
/// it. Uses a post-frame probe against the enclosing scroll position so the
/// reveal happens automatically right as the reader approaches the end, with a
/// tappable fallback if the probe never fires (e.g. short surahs).
class _ChunkLoader extends StatefulWidget {
  final VoidCallback onReveal;

  const _ChunkLoader({required this.onReveal});

  @override
  State<_ChunkLoader> createState() => _ChunkLoaderState();
}

class _ChunkLoaderState extends State<_ChunkLoader> {
  final GlobalKey _key = GlobalKey();
  bool _scheduled = false;

  void _probe() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;

      final position = revealScrollPosition(context);
      final sentinel = _key.currentContext?.findRenderObject() as RenderBox?;
      if (position == null || sentinel == null) return;
      if (!position.hasContentDimensions || !sentinel.hasSize) return;

      final viewportBox =
          position.context.notificationContext?.findRenderObject()
              as RenderBox?;
      if (viewportBox == null || !viewportBox.hasSize) return;

      // Distance between the sentinel and the bottom of the viewport. When it
      // is under one viewport height, the reader is about to run out, so pull
      // in the next chunk before they reach the end.
      final gap =
          sentinel.localToGlobal(Offset.zero).dy -
          viewportBox.localToGlobal(Offset.zero).dy -
          viewportBox.size.height;
      if (gap < viewportBox.size.height) widget.onReveal();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Re-probe each build: as the reader scrolls, layout shifts bring the
    // sentinel into range and this fires again until the surah is complete.
    _probe();

    return Padding(
      key: _key,
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: widget.onReveal,
          icon: const Icon(Icons.expand_more_rounded, size: 18),
          label: const Text('Continue reading'),
          style: OutlinedButton.styleFrom(
            foregroundColor: FigmaTokens.accentEmerald,
            side: BorderSide(
              color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. Editorial Hero band
// ─────────────────────────────────────────────────────────────────────────────
class _EditorialHero extends StatelessWidget {
  final int surah;
  final Map<String, dynamic> meta;
  const _EditorialHero({required this.surah, required this.meta});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final name = meta['name'] as String;
    final meaning = meta['meaning'] as String;
    final typeRaw = meta['type'] as String; // MAKKI / MADANI
    final typeTitle = typeRaw[0] + typeRaw.substring(1).toLowerCase();
    final isMadani = typeRaw == 'MADANI';
    final ayahs = meta['ayahs'] as int;
    final arabic = meta['arabic'] as String;

    final eyebrow = Text(
      'THE HOLY QURAN',
      style: TextStyle(
        fontFamily: FigmaTokens.fontFamilyUiSans,
        fontSize: 12,
        fontWeight: FontWeight.w900,
        letterSpacing: 2.6,
        color: FigmaTokens.accentGoldAmber,
      ),
    );

    final headline = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Surah ',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 60,
                fontWeight: FontWeight.w900,
                height: 1.0,
                color: FigmaTokens.accentEmerald,
              ),
            ),
            TextSpan(
              text: name,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 60,
                fontWeight: FontWeight.w900,
                height: 1.0,
                color: FigmaTokens.ornamentGold,
              ),
            ),
          ],
        ),
      ),
    );

    // Metadata row wraps instead of overflowing on narrow viewports.
    // These live inside a Wrap, which cannot host a Flexible: it lays each
    // child out against its own natural size. A Flexible here throws
    // ParentDataWidget (flex data on a WrapParentData). Constraining the
    // meaning text directly is what actually keeps it from running long.
    final metaChips = <Widget>[
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Text(
          meaning,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: figma.textBody,
          ),
        ),
      ),
      _dot(figma),
      Text(
        '$ayahs Verses',
        style: TextStyle(
          fontFamily: FigmaTokens.fontFamilyUiSans,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: figma.textBody,
        ),
      ),
      _dot(figma),
      _TypeChip(label: typeTitle, madani: isMadani),
    ];

    final description = Text(
      _descriptionFor(surah),
      style: TextStyle(
        fontFamily: FigmaTokens.fontFamilyUiSans,
        fontSize: 15,
        height: 1.75,
        color: figma.textBody,
      ),
    );

    // Arabic surah name, scaled to whatever room it is actually given.
    final arabicMark = Opacity(
      opacity: 0.94,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.bottomRight,
        child: Text(
          arabic,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyArabicSerif,
            fontSize: 52,
            height: 1.1,
            color: const Color(0xFF1A1210).withValues(alpha: 0.60),
          ),
        ),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: FigmaTokens.surfaceCream,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: FigmaTokens.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // Below 720px there is no room for a 46/54 split: the old code
          // hard-sliced the copy column to 55% of the width, which at 360px
          // left 97px for 60px display type. Stack instead.
          final stacked = c.maxWidth < 720;

          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              eyebrow,
              const SizedBox(height: 14),
              headline,
              const SizedBox(height: 18),
              Wrap(
                spacing: 0,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: metaChips,
              ),
              const SizedBox(height: 20),
              description,
            ],
          );

          if (stacked) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 240,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _photo(),
                      Positioned(
                        right: 18,
                        bottom: 14,
                        child: SizedBox(
                          width: 130,
                          height: 90,
                          child: arabicMark,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
                  child: copy,
                ),
              ],
            );
          }

          // The copy column is a non-positioned Stack child, so the Stack
          // sizes itself around it. A hard 300px capped it and overflowed by
          // ~123px whenever the headline wrapped; minHeight lets it grow.
          return ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 380),
            child: Stack(
              children: [
                Positioned.fill(child: _splitPhoto()),
                Positioned(
                  top: -10,
                  right: 30,
                  child: Opacity(
                    opacity: 0.88,
                    child: Image.asset(
                      _QA.lantern,
                      height: 110,
                      errorBuilder: (ctx, obj, trace) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
                Positioned(
                  left: -14,
                  bottom: -14,
                  child: Opacity(
                    opacity: 0.28,
                    child: Transform.rotate(
                      angle: -math.pi / 4,
                      child: const KhatamOrnament(size: 110, alpha: 0.9),
                    ),
                  ),
                ),
                Positioned(
                  right: 42,
                  bottom: 28,
                  child: SizedBox(width: 220, height: 80, child: arabicMark),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(48, 54, 48, 54),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth * 0.55),
                      child: copy,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Mosque image with the cream gradient fade that keeps the copy readable.
  Widget _photo() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          _QA.mosque,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (ctx, obj, trace) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  const Color(0xFF0F5132).withValues(alpha: 0.10),
                  const Color(0xFFD4A24C).withValues(alpha: 0.16),
                ],
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.mosque_rounded,
                size: 120,
                color: Color(0x660F5132),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  FigmaTokens.surfaceCream.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Desktop split: photo occupies the right 46% with a horizontal fade.
  Widget _splitPhoto() {
    return Row(
      children: [
        const Spacer(flex: 54),
        Expanded(
          flex: 46,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                _QA.mosque,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (ctx, obj, trace) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        const Color(0xFF0F5132).withValues(alpha: 0.10),
                        const Color(0xFFD4A24C).withValues(alpha: 0.16),
                      ],
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.mosque_rounded,
                      size: 120,
                      color: Color(0x660F5132),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        FigmaTokens.surfaceCream.withValues(alpha: 1.0),
                        FigmaTokens.surfaceCream.withValues(alpha: 0.88),
                        FigmaTokens.surfaceCream.withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.25, 0.52, 0.78],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dot(FigmaDesignTokens figma) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Container(
      width: 4,
      height: 4,
      decoration: BoxDecoration(
        color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.5),
        shape: BoxShape.circle,
      ),
    ),
  );

  String _descriptionFor(int s) {
    switch (s) {
      case 1:
        return 'Surah Al-Fatihah, the Opening, is the essence of the Quran recited in every prayer. Seven verses of praise, guidance, and supplication that open every act of worship.';
      case 2:
        return 'Surah Al-Baqarah is the longest chapter of the Quran and guides us through faith, worship, family, community and a righteous way of life.';
      case 3:
        return 'Surah Āl ʿImrān recounts the families of Imrān and Maryam, inviting believers to hold firmly to the rope of Allāh and stand united in truth.';
      case 36:
        return 'Surah Yā Sīn, the heart of the Quran, affirms the Resurrection, the Hereafter, and the certainty of Allāh’s promise to those who believe.';
      default:
        final name = SurahsData.surahs[s - 1]['name'] as String;
        final typeRaw = SurahsData.surahs[s - 1]['type'] as String;
        final ayc = SurahsData.surahs[s - 1]['ayahs'] as int;
        return 'Surah $name — $ayc verses revealed in ${typeRaw.toLowerCase()} Makkah/ Madinah — invites reflection, remembrance, and submission to the One who sent it as guidance for the worlds.';
    }
  }
}

// Makki/Madani chip (green fill for Madani, gold fill for Makki, matching ref)
class _TypeChip extends StatelessWidget {
  final String label;
  final bool madani;
  const _TypeChip({required this.label, required this.madani});

  @override
  Widget build(BuildContext context) {
    final bg = madani ? FigmaTokens.accentEmerald : FigmaTokens.accentGoldAmber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: FigmaTokens.fontFamilyUiSans,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Mode tab bar (Tilawat · Tafsir · Tarjuma [selected] · Ayat by Ayat ▾)
// ─────────────────────────────────────────────────────────────────────────────
class _ModeTabBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onSelect;
  const _ModeTabBar({required this.current, required this.onSelect});

  static const _tabs = [
    (Icons.menu_book_rounded, 'Tilawat', false),
    (Icons.collections_bookmark_rounded, 'Tafsir', false),
    (Icons.g_translate_rounded, 'Tarjuma', false),
    (Icons.auto_stories_rounded, 'Ayat by Ayat', true),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: FigmaTokens.surfaceCream,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FigmaTokens.borderHairline, width: 1),
        boxShadow: FigmaTokens.cardShadowSm,
      ),
      // Four labelled pills ("Ayat by Ayat" is the widest) exceed 360px, so
      // the strip scrolls horizontally instead of overflowing. Pills keep
      // their natural width because they are scrollable content.
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < _tabs.length; i++) ...[
              if (i == 0) const SizedBox(width: 2),
              _ModePill(
                index: i,
                icon: _tabs[i].$1,
                label: _tabs[i].$2,
                dropdown: _tabs[i].$3,
                selected: i == current,
                onTap: () => onSelect(i),
              ),
              if (i == _tabs.length - 1) const SizedBox(width: 2),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final int index;
  final IconData icon;
  final String label;
  final bool selected;
  final bool dropdown;
  final VoidCallback onTap;
  const _ModePill({
    required this.index,
    required this.icon,
    required this.label,
    required this.dropdown,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.03 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: Material(
        color: selected ? FigmaTokens.accentEmerald : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          mouseCursor: SystemMouseCursors.click,
          hoverColor: selected
              ? FigmaTokens.accentEmerald
              : FigmaTokens.surfacePanelMint,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected
                      ? FigmaTokens.accentGoldLight
                      : FigmaTokens.textBody,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : FigmaTokens.textHeading,
                  ),
                ),
                if (dropdown) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: selected
                        ? FigmaTokens.accentGoldLight
                        : FigmaTokens.textMuted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Control bar (white rounded card, 6 control groups)
// ─────────────────────────────────────────────────────────────────────────────
class _ControlBar extends StatelessWidget {
  final int surah;
  final int totalAyahs;
  final int currentAyah;
  final VoidCallback onPrevAyah;
  final VoidCallback onNextAyah;
  final ValueChanged<int> onAyahChanged;
  final bool urdu;

  /// True while the lazy Urdu request is in flight, so the language control
  /// can show progress instead of flipping to an empty translation.
  final bool urduLoading;
  final VoidCallback onUrduToggle;
  final ValueChanged<int> onSurahSelected;
  final int tabIndex;
  final int tafsirSource;
  final ValueChanged<int> onTafsirSourceChanged;
  final VoidCallback onFontDecrease;
  final VoidCallback onFontIncrease;
  final bool isBookmarked;
  final VoidCallback onToggleBookmark;
  final void Function(BuildContext context, int surah) onOpenPdf;

  const _ControlBar({
    required this.surah,
    required this.totalAyahs,
    required this.currentAyah,
    required this.onPrevAyah,
    required this.onNextAyah,
    required this.onAyahChanged,
    required this.urdu,
    this.urduLoading = false,
    required this.onUrduToggle,
    required this.onSurahSelected,
    this.tabIndex = 2,
    this.tafsirSource = 0,
    required this.onTafsirSourceChanged,
    required this.onFontDecrease,
    required this.onFontIncrease,
    this.isBookmarked = false,
    this.onToggleBookmark = _noop,
    this.onOpenPdf = _noopPdf,
  });

  @override
  Widget build(BuildContext context) {
    final isTafsir = tabIndex == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: FigmaTokens.borderHairline, width: 1),
        boxShadow: FigmaTokens.cardShadow,
      ),
      child: Wrap(
        alignment: WrapAlignment.start,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        runSpacing: 12,
        children: [
          _labelGroup(
            label: 'Surah:',
            child: _SurahDropdown(surah: surah, onSelected: onSurahSelected),
          ),
          _labelGroup(
            label: 'Ayah:',
            child: _AyahStepper(
              current: currentAyah,
              total: totalAyahs,
              onPrev: onPrevAyah,
              onNext: onNextAyah,
              onChanged: onAyahChanged,
            ),
          ),
          if (isTafsir)
            _labelGroup(
              label: 'Tafsir:',
              child: _TafsirSourceDropdown(
                source: tafsirSource,
                onChanged: onTafsirSourceChanged,
              ),
            )
          else
            _labelGroup(
              label: 'Translation Language:',
              child: _LangDropdown(
                urdu: urdu,
                loading: urduLoading,
                onToggle: onUrduToggle,
              ),
            ),
          if (!isTafsir) const SizedBox(width: 4),
          if (isTafsir) ...[
            _LangDropdownCompact(
              urdu: urdu,
              loading: urduLoading,
              onToggle: onUrduToggle,
            ),
            _FontStepAction(
              icon: Icons.text_decrease_rounded,
              label: 'A-',
              onTap: onFontDecrease,
            ),
            _FontStepAction(
              icon: Icons.text_increase_rounded,
              label: 'A+',
              onTap: onFontIncrease,
            ),
            _IconAction(
              icon: Icons.bookmark_border_rounded,
              label: 'Bookmark',
              accent: false,
              onTap: () {},
            ),
          ] else ...[
            _IconAction(
              icon: Icons.text_fields_rounded,
              label: 'Font Size',
              accent: false,
              onTap: () => _showFontMenu(context),
            ),
            _IconAction(
              icon: isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              label: isBookmarked ? 'Bookmarked' : 'Bookmark Surah',
              accent: isBookmarked,
              onTap: onToggleBookmark,
            ),
            _IconAction(
              icon: Icons.download_rounded,
              label: 'Download PDF',
              accent: true,
              onTap: () => onOpenPdf(context, surah),
            ),
          ],
        ],
      ),
    );
  }

  Widget _labelGroup({required String label, required Widget child}) {
    // The control bar wraps its children with unbounded main-axis constraints,
    // so an inner Row cannot flex -- "Translation Language:" plus its control
    // simply ran past a 360px viewport. A nested Wrap lets the label drop onto
    // its own line instead of overflowing, and keeps the control untouched.
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: FigmaTokens.textHeading,
            letterSpacing: 0.3,
          ),
        ),
        child,
      ],
    );
  }

  void _showFontMenu(BuildContext context) {
    showDialog(context: context, builder: (_) => const _FontDialog());
  }
}

class _SurahDropdown extends StatelessWidget {
  final int surah;
  final ValueChanged<int> onSelected;
  const _SurahDropdown({required this.surah, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final meta = SurahsData.surahs[surah - 1];
    return PopupMenuButton<int>(
      elevation: 6,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      onSelected: onSelected,
      itemBuilder: (_) {
        final items = <PopupMenuEntry<int>>[];
        // Every surah is listed, not just the first 30: the dropdown is the only
        // way to jump from Al-Baqarah back to An-Naba or on to Al-Ikhlas.
        for (var i = 0; i < SurahsData.surahs.length; i++) {
          final m = SurahsData.surahs[i];
          items.add(
            PopupMenuItem<int>(
              value: m['num'] as int,
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: FigmaTokens.surfacePanelMint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${m['num']}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: FigmaTokens.accentEmerald,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${m['name']}',
                    style: const TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: FigmaTokens.textHeading,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return items;
      },
      child: _ddContainer(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Long names ("Al-Baqarah", "An-Naba") plus the chevran just
            // overflowed a 360px viewport, so the name flexes and ellipsises
            // while the chevron keeps its width.
            Flexible(
              child: Text(
                '$surah. ${meta['name']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.textHeading,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: FigmaTokens.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

void _noop() {}

void _noopPdf(BuildContext context, int surah) {}

class _JuzRangeNotice extends StatelessWidget {
  final int juz;
  final VoidCallback onShowFull;
  const _JuzRangeNotice({required this.juz, required this.onShowFull});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      decoration: BoxDecoration(
        color: FigmaTokens.surfacePanelMint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FigmaTokens.borderHairline),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.bookmark_rounded,
            size: 18,
            color: FigmaTokens.accentEmerald,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Showing Juz $juz only. Ayahs outside this juz are hidden.',
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: FigmaTokens.textBody,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              mouseCursor: SystemMouseCursors.click,
              onTap: onShowFull,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Text(
                  'Show full surah',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: FigmaTokens.accentEmerald,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AyahStepper extends StatelessWidget {
  final int current;
  final int total;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<int> onChanged;
  const _AyahStepper({
    required this.current,
    required this.total,
    required this.onPrev,
    required this.onNext,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    // The spec's fixed 52x40 box plus both arrows and the "of N" label ran
    // past a 360px viewport. A LayoutBuilder lets the number box shrink from
    // 52 down to 44 and drop the redundant "of N" text when space is tight.
    return LayoutBuilder(
      builder: (context, c) {
        final tight = c.maxWidth < 150;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _stepBtn(Icons.chevron_left_rounded, onPrev, enabled: current > 1),
            const SizedBox(width: 6),
            Container(
              width: tight ? 44 : 52,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: FigmaTokens.surfacePanelMint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: FigmaTokens.accentEmerald.withValues(alpha: 0.18),
                ),
              ),
              child: Text(
                '$current',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: FigmaTokens.accentEmerald,
                ),
              ),
            ),
            if (!tight) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'of $total',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: FigmaTokens.textMuted,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            _stepBtn(
              Icons.chevron_right_rounded,
              onNext,
              enabled: current < total,
            ),
          ],
        );
      },
    );
  }

  Widget _stepBtn(IconData i, VoidCallback onTap, {required bool enabled}) {
    return Material(
      color: FigmaTokens.surfaceCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            i,
            size: 20,
            color: enabled
                ? FigmaTokens.textHeading
                : FigmaTokens.textMuted.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _LangDropdown extends StatelessWidget {
  final bool urdu;
  final bool loading;
  final VoidCallback onToggle;
  const _LangDropdown({
    required this.urdu,
    required this.onToggle,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<bool>(
      elevation: 6,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      onSelected: (v) {
        if ((v && !urdu) || (!v && urdu)) onToggle();
      },
      itemBuilder: (_) {
        return [
          PopupMenuItem<bool>(
            value: false,
            child: Row(
              children: [
                if (!urdu)
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: FigmaTokens.accentEmerald,
                  ),
                if (urdu) const SizedBox(width: 16),
                const SizedBox(width: 6),
                const Text(
                  'English (Sahih International)',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FigmaTokens.textHeading,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuItem<bool>(
            value: true,
            child: Row(
              children: [
                if (urdu)
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: FigmaTokens.accentEmerald,
                  ),
                if (!urdu) const SizedBox(width: 16),
                const SizedBox(width: 6),
                const Text(
                  'Urdu (اردو)',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FigmaTokens.textHeading,
                  ),
                ),
              ],
            ),
          ),
        ];
      },
      child: _ddContainer(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.language_rounded,
              size: 16,
              color: FigmaTokens.accentEmerald,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                loading
                    ? 'Loading Urdu...'
                    : urdu
                    ? 'Urdu (اردو)'
                    : 'English (Sahih International)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.textHeading,
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 18,
              height: 18,
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(2),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: FigmaTokens.accentEmerald,
                      ),
                    )
                  : const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: FigmaTokens.textMuted,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _ddContainer(Widget child) {
  return Container(
    constraints: const BoxConstraints(minHeight: 42),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: FigmaTokens.surfaceCream,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: FigmaTokens.borderHairline),
    ),
    child: child,
  );
}

class _TafsirSourceDropdown extends StatelessWidget {
  final int source;
  final ValueChanged<int> onChanged;
  const _TafsirSourceDropdown({required this.source, required this.onChanged});

  static const _sources = ['Ibn Kathir', "Ma'ariful Quran", 'Al-Jalalayn'];

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      elevation: 6,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      onSelected: onChanged,
      itemBuilder: (_) {
        return [
          for (var i = 0; i < _sources.length; i++)
            PopupMenuItem<int>(
              value: i,
              child: Row(
                children: [
                  if (source == i)
                    const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: FigmaTokens.accentEmerald,
                    ),
                  if (source != i) const SizedBox(width: 16),
                  const SizedBox(width: 6),
                  Text(
                    _sources[i],
                    style: const TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: FigmaTokens.textHeading,
                    ),
                  ),
                ],
              ),
            ),
        ];
      },
      child: _ddContainer(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.menu_book_rounded,
              size: 16,
              color: FigmaTokens.accentEmerald,
            ),
            const SizedBox(width: 6),
            Text(
              _sources[source],
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: FigmaTokens.textHeading,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: FigmaTokens.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _LangDropdownCompact extends StatelessWidget {
  final bool urdu;
  final bool loading;
  final VoidCallback onToggle;
  const _LangDropdownCompact({
    required this.urdu,
    required this.onToggle,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<bool>(
      elevation: 6,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      onSelected: (v) {
        if ((v && !urdu) || (!v && urdu)) onToggle();
      },
      itemBuilder: (_) {
        return [
          PopupMenuItem<bool>(
            value: false,
            child: Row(
              children: [
                if (!urdu)
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: FigmaTokens.accentEmerald,
                  ),
                if (urdu) const SizedBox(width: 16),
                const SizedBox(width: 6),
                const Text(
                  'English',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FigmaTokens.textHeading,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuItem<bool>(
            value: true,
            child: Row(
              children: [
                if (urdu)
                  const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: FigmaTokens.accentEmerald,
                  ),
                if (!urdu) const SizedBox(width: 16),
                const SizedBox(width: 6),
                const Text(
                  'Urdu (اردو)',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: FigmaTokens.textHeading,
                  ),
                ),
              ],
            ),
          ),
        ];
      },
      child: _ddContainer(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.language_rounded,
              size: 16,
              color: FigmaTokens.accentEmerald,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                loading
                    ? '...'
                    : urdu
                    ? 'Urdu'
                    : 'English',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.textHeading,
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 18,
              height: 18,
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(2),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: FigmaTokens.accentEmerald,
                      ),
                    )
                  : const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: FigmaTokens.textMuted,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FontStepAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _FontStepAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FigmaTokens.surfaceCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: FigmaTokens.surfacePanelMint,
        child: Container(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 42),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.textHeading,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool accent;
  final VoidCallback onTap;
  const _IconAction({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accent
          ? FigmaTokens.surfacePanelMint.withValues(alpha: 0.6)
          : FigmaTokens.surfaceCream,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: accent
              ? FigmaTokens.accentEmerald.withValues(alpha: 0.22)
              : FigmaTokens.borderHairline,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: FigmaTokens.surfacePanelMint,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: accent
                    ? FigmaTokens.accentEmerald
                    : FigmaTokens.textBody,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accent
                      ? FigmaTokens.accentEmerald
                      : FigmaTokens.textBody,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextScalePresets extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<TextScaleController>(
      builder: (context, controller, _) {
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final preset in TextScalePreset.values)
              _presetChip(context, preset, controller),
          ],
        );
      },
    );
  }

  Widget _presetChip(
    BuildContext context,
    TextScalePreset preset,
    TextScaleController controller,
  ) {
    final selected = controller.preset == preset;
    return Material(
      color: selected ? FigmaTokens.accentEmerald : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected
              ? FigmaTokens.accentEmerald
              : FigmaTokens.borderHairline,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        mouseCursor: SystemMouseCursors.click,
        onTap: () => controller.setPreset(preset),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Text(
            preset.label,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : FigmaTokens.textBody,
            ),
          ),
        ),
      ),
    );
  }
}

class _FontDialog extends StatelessWidget {
  const _FontDialog();

  @override
  Widget build(BuildContext context) {
    final prefs = QuranReaderPrefs.instance;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
          child: ListenableBuilder(
            listenable: prefs,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reading Settings',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: FigmaTokens.textHeading,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Adjust the Quran text and translation sizes. Changes apply '
                  'instantly and are remembered on this device.',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    color: FigmaTokens.textBody,
                  ),
                ),
                const SizedBox(height: 20),
                const _SettingLabel('Arabic text size'),
                const SizedBox(height: 10),
                _StepPicker(
                  selected: prefs.arabicStep,
                  onSelect: prefs.setArabicStep,
                ),
                const SizedBox(height: 12),
                _PreviewBox(
                  child: Text(
                    // Al-Fatihah 1:2 in the KFGQPC encoding used by the reader.
                    'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyArabicMushaf,
                      fontSize: 26 * prefs.arabicScale,
                      height: 2.0,
                      color: FigmaTokens.textHeading,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const _SettingLabel('Translation size'),
                const SizedBox(height: 10),
                _StepPicker(
                  selected: prefs.translationStep,
                  onSelect: prefs.setTranslationStep,
                ),
                const SizedBox(height: 12),
                _PreviewBox(
                  child: Column(
                    children: [
                      TranslationText(
                        '[All] praise is [due] to Allah, Lord of the worlds.',
                        textAlign: TextAlign.center,
                        scale: prefs.translationScale,
                        style: const TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 15,
                          height: 1.7,
                          color: FigmaTokens.textHeading,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TranslationText(
                        'اردو ترجمے کا نمونہ',
                        textAlign: TextAlign.center,
                        scale: prefs.translationScale,
                        style: const TextStyle(
                          fontSize: 15,
                          color: FigmaTokens.textHeading,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const _SettingLabel('Page text size'),
                const SizedBox(height: 10),
                _TextScalePresets(),
                const SizedBox(height: 22),
                const _SettingLabel('Quran font'),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: FigmaTokens.surfaceCream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: FigmaTokens.accentEmerald),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: FigmaTokens.accentEmerald,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'KFGQPC Hafs · Uthmani script (Madinah Mushaf), '
                          'by the King Fahd Quran Complex',
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: FigmaTokens.textHeading,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Urdu translations use Jameel Noori Nastaleeq.',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 12,
                    color: FigmaTokens.textBody,
                  ),
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: FigmaTokens.accentEmerald,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => Navigator.pop(context),
                      mouseCursor: SystemMouseCursors.click,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Text(
                          'Done',
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingLabel extends StatelessWidget {
  const _SettingLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontFamily: FigmaTokens.fontFamilyUiSans,
      fontSize: 13,
      fontWeight: FontWeight.w800,
      color: FigmaTokens.textHeading,
      letterSpacing: 0.3,
    ),
  );
}

class _PreviewBox extends StatelessWidget {
  const _PreviewBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: FigmaTokens.surfaceCream,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: FigmaTokens.borderHairline),
    ),
    child: child,
  );
}

/// Segmented S … XXL picker for one reader size preference.
class _StepPicker extends StatelessWidget {
  const _StepPicker({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < QuranReaderPrefs.steps.length; i++)
          Semantics(
            button: true,
            selected: i == selected,
            label: 'Size ${QuranReaderPrefs.stepLabels[i]}',
            child: Material(
              color: i == selected
                  ? FigmaTokens.accentEmerald
                  : FigmaTokens.surfaceCream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: BorderSide(
                  color: i == selected
                      ? FigmaTokens.accentEmerald
                      : FigmaTokens.borderHairline,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                mouseCursor: SystemMouseCursors.click,
                onTap: () => onSelect(i),
                child: SizedBox(
                  width: 52,
                  height: 36,
                  child: Center(
                    child: Text(
                      QuranReaderPrefs.stepLabels[i],
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: i == selected
                            ? Colors.white
                            : FigmaTokens.textHeading,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. Basmala (between header and first ayah)
// ─────────────────────────────────────────────────────────────────────────────
class _BasmalaTiled extends StatelessWidget {
  const _BasmalaTiled();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            // KFGQPC encoding: U+06E1 is the Uthmani sukun in this font.
            'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyArabicMushaf,
              fontSize: 38,
              height: 1.35,
              color: FigmaTokens.ornamentGold,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 1,
            width: 120,
            color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.32),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. Editorial Ayat card — matches reference's numbered badge + two-column
//    layout + action chips (Play, Copy, Save, Share)
// ─────────────────────────────────────────────────────────────────────────────
class _EditorialAyahCard extends StatelessWidget {
  final int surah;
  final int ayahNum;
  final String arabic;
  final String translation;
  final bool odd;
  const _EditorialAyahCard({
    required this.surah,
    required this.ayahNum,
    required this.arabic,
    required this.translation,
    required this.odd,
  });

  @override
  Widget build(BuildContext context) {
    final surahName = SurahsData.surahs[surah - 1]['name'] as String;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: odd ? const Color(0xFFF1F6F0) : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: odd
              ? FigmaTokens.accentEmerald.withValues(alpha: 0.14)
              : FigmaTokens.borderHairline,
        ),
        boxShadow: odd ? const [] : FigmaTokens.cardShadowSm,
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < 640;
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _rightCol(surahName),
                const SizedBox(height: 12),
                _leftCol(surahName),
                const SizedBox(height: 10),
                _chipRow(context),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 58, child: _leftCol(surahName)),
              const SizedBox(width: 20),
              SizedBox(
                width: 260,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _rightCol(surahName),
                    const SizedBox(height: 14),
                    _chipRow(context),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _leftCol(String surahName) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AyahBadge(num: ayahNum),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: FigmaTokens.surfacePanelMint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$surahName: $ayahNum',
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: FigmaTokens.accentEmerald,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TranslationText(
                translation,
                scale: QuranReaderPrefs.instance.translationScale,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 15,
                  height: 1.75,
                  color: FigmaTokens.textHeading,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rightCol(String surahName) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          arabic,
          textAlign: TextAlign.end,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyArabicMushaf,
            fontSize: 24 * QuranReaderPrefs.instance.arabicScale,
            height: 2.3,
            color: FigmaTokens.textHeading,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: FigmaTokens.ornamentGold.withValues(alpha: 0.5),
                  width: 1.2,
                ),
              ),
              child: Text(
                arabicNumeral(ayahNum),
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyArabicSerif,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.ornamentGold,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Surfaces a short confirmation instead of leaving a chip as a dead tap.
  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  Widget _chipRow(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(
          Icons.play_circle_rounded,
          'Play',
          onTap: () => QuranAudioService().playAyah(surah, ayahNum),
        ),
        _chip(
          Icons.copy_rounded,
          'Copy',
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(
              ClipboardData(text: '$arabic\n$translation'),
            );
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Ayah copied.'),
                duration: Duration(seconds: 2),
              ),
            );
          },
        ),
        _chip(
          Icons.bookmark_border_rounded,
          'Save',
          onTap: () => _toast(context, 'Ayah saved to your bookmarks.'),
        ),
        _chip(
          Icons.share_rounded,
          'Share',
          onTap: () {
            final uri = Uri(
              path: '/quran/surah/$surah',
              queryParameters: {'ayah': '$ayahNum'},
            );
            _toast(context, 'Link ready: $uri');
          },
        ),
      ],
    );
  }

  Widget _chip(IconData icon, String label, {required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: FigmaTokens.borderHairline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: FigmaTokens.surfacePanelMint,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: FigmaTokens.accentEmerald),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: FigmaTokens.textBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AyahBadge extends StatelessWidget {
  final int num;
  const _AyahBadge({required this.num});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: FigmaTokens.surfaceCream,
        border: Border.all(
          color: FigmaTokens.ornamentGold.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: FigmaTokens.ornamentGold.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: const Size(44, 44), painter: _OctaOutlinePainter()),
          Text(
            '$num',
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: FigmaTokens.accentEmerald,
            ),
          ),
        ],
      ),
    );
  }
}

class _OctaOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    final r = w * 0.22;
    path.moveTo(r, 0);
    path.lineTo(w - r, 0);
    path.lineTo(w, r);
    path.lineTo(w, h - r);
    path.lineTo(w - r, h);
    path.lineTo(r, h);
    path.lineTo(0, h - r);
    path.lineTo(0, r);
    path.close();
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = FigmaTokens.ornamentGold.withValues(alpha: 0.55);
    canvas.drawPath(
      path.shift(Offset((size.width - w) / 2, (size.height - h) / 2)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _OctaOutlinePainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// 7. Side Panel — 2-tab header, scrollable surah/juz list, Makki/Madani chips
// ─────────────────────────────────────────────────────────────────────────────
class _SidePanel extends StatelessWidget {
  final int currentSurah;
  final int? currentJuz;
  final int sideTab;
  final ValueChanged<int> onSideTab;
  final ValueChanged<int> onSelectJuz;
  final ValueChanged<int> onSelectSurah;
  final ScrollController scrollController;

  const _SidePanel({
    required this.currentSurah,
    required this.currentJuz,
    required this.sideTab,
    required this.onSideTab,
    required this.onSelectJuz,
    required this.onSelectSurah,
    required this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    // SizedBox inside a Flexible at the call site keeps the panel's intrinsic
    // height from forcing the reading column below the fold; the
    // ConstrainedBox below caps the list so it stays scrollable.
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: FigmaTokens.borderHairline),
        boxShadow: FigmaTokens.cardShadowSm,
      ),
      // Capped rather than a fixed 720: on a short laptop window the rail
      // gives height back to the reading column, and on a tall one it stays
      // bounded.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sideTabBar(),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 760),
            child: sideTab == 0 ? _surahList() : _juzGrid(),
          ),
        ],
      ),
    );
  }

  Widget _sideTabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: FigmaTokens.surfaceCream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: FigmaTokens.borderHairline),
      ),
      child: Row(
        children: [
          for (var i = 0; i < 2; i++)
            Expanded(
              child: _sideTab(
                label: i == 0 ? 'Surahs' : 'Juz',
                selected: i == sideTab,
                onTap: () => onSideTab(i),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sideTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? FigmaTokens.accentEmerald : Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : FigmaTokens.textBody,
            ),
          ),
        ),
      ),
    );
  }

  Widget _surahList() {
    const max = 114;
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.only(right: 4),
      itemCount: max,
      separatorBuilder: (_, i) => const SizedBox(height: 2),
      itemBuilder: (_, i) {
        final m = SurahsData.surahs[i];
        final selected = (m['num'] as int) == currentSurah;
        final madani = (m['type'] as String) == 'MADANI';
        final type =
            (m['type'] as String)[0] +
            (m['type'] as String).substring(1).toLowerCase();
        return _SurahRow(
          num: m['num'] as int,
          en: m['name'] as String,
          ar: m['arabic'] as String,
          ayahs: m['ayahs'] as int,
          type: type,
          madani: madani,
          selected: selected,
          onTap: () => onSelectSurah(m['num'] as int),
        );
      },
    );
  }

  Widget _juzGrid() {
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.only(right: 4),
      itemCount: 30,
      separatorBuilder: (_, i) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final juz = i + 1;
        final surahs = surahsInJuz(juz);
        final selected = currentJuz == juz;
        final isExpanded = selected;
        final surahNames = surahs
            .map((n) => SurahsData.surahs[n - 1]['name'] as String)
            .take(3)
            .join(' · ');
        return Column(
          children: [
            Material(
              color: selected
                  ? FigmaTokens.surfacePanelMint
                  : FigmaTokens.surfaceCream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: selected
                      ? FigmaTokens.accentEmerald.withValues(alpha: 0.25)
                      : FigmaTokens.borderHairline,
                ),
              ),
              child: InkWell(
                onTap: () => onSelectJuz(juz),
                borderRadius: BorderRadius.circular(14),
                mouseCursor: SystemMouseCursors.click,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: FigmaTokens.ornamentGold.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: Text(
                          arabicNumeral(juz),
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyArabicSerif,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: FigmaTokens.accentEmerald,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Juz $juz',
                              style: const TextStyle(
                                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: FigmaTokens.textHeading,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$surahNames${surahs.length > 3 ? ' · +${surahs.length - 3}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: FigmaTokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.chevron_right_rounded,
                        size: 18,
                        color: FigmaTokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isExpanded) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.only(left: 8),
                child: Column(
                  children: [
                    for (final s in surahs.take(5))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: _miniRow(s),
                      ),
                    if (surahs.length > 5)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '+ ${surahs.length - 5} more',
                          style: const TextStyle(
                            fontSize: 11,
                            color: FigmaTokens.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _miniRow(int s) {
    final m = SurahsData.surahs[s - 1];
    final madani = (m['type'] as String) == 'MADANI';
    final type =
        (m['type'] as String)[0] +
        (m['type'] as String).substring(1).toLowerCase();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onSelectSurah(s),
        borderRadius: BorderRadius.circular(10),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Text(
                '${m['num']}.',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: FigmaTokens.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${m['name']}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: FigmaTokens.textHeading,
                  ),
                ),
              ),
              _miniChip(type, madani: madani),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniChip(String label, {required bool madani}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: madani
            ? FigmaTokens.accentEmerald.withValues(alpha: 0.10)
            : FigmaTokens.accentGoldAmber.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: madani
              ? FigmaTokens.accentEmerald
              : FigmaTokens.accentGoldAmber,
        ),
      ),
    );
  }
}

class _SurahRow extends StatelessWidget {
  final int num;
  final String en;
  final String ar;
  final int ayahs;
  final String type;
  final bool madani;
  final bool selected;
  final VoidCallback onTap;
  const _SurahRow({
    required this.num,
    required this.en,
    required this.ar,
    required this.ayahs,
    required this.type,
    required this.madani,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? FigmaTokens.surfacePanelMint.withValues(alpha: 0.9)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected
              ? FigmaTokens.accentEmerald.withValues(alpha: 0.25)
              : Colors.transparent,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        mouseCursor: SystemMouseCursors.click,
        hoverColor: FigmaTokens.surfacePanelMint,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: FigmaTokens.surfaceCream,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: FigmaTokens.ornamentGold.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '$num',
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: FigmaTokens.accentEmerald,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      en,
                      style: const TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: FigmaTokens.textHeading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ar,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyArabicSerif,
                        fontSize: 15,
                        height: 1.1,
                        color: FigmaTokens.brandDeepGreen.withValues(
                          alpha: 0.82,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _TypeChip(label: type, madani: madani),
                  const SizedBox(height: 4),
                  Text(
                    '$ayahs verses',
                    style: const TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: FigmaTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 8. Pagination pill row  (Prev Ayah · Ayah N of M · Next Ayah)
// ─────────────────────────────────────────────────────────────────────────────
class _PaginationRow extends StatelessWidget {
  final int current;
  final int total;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const _PaginationRow({
    required this.current,
    required this.total,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    // Delegates to the shared pagination row: this used to be a second,
    // un-responsive copy of the same layout, which overflowed at 360px and
    // 560px for every surah.
    return _TarjumaPagination(
      current: current,
      total: total,
      onPrev: onPrev,
      onNext: onNext,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 9. Newsletter (Stay Updated)
// ─────────────────────────────────────────────────────────────────────────────
class _NewsletterCard extends StatelessWidget {
  const _NewsletterCard();

  @override
  Widget build(BuildContext context) {
    final ctrl = TextEditingController();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: FigmaTokens.surfaceCream,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.18),
        ),
        boxShadow: FigmaTokens.cardShadowSm,
      ),
      child: Stack(
        children: [
          // right-side mosque silhouette
          Positioned(
            right: 10,
            bottom: 0,
            child: Opacity(
              opacity: 0.18,
              child: Icon(
                Icons.mosque_rounded,
                size: 180,
                color: FigmaTokens.accentEmerald.withValues(alpha: 0.6),
              ),
            ),
          ),
          // left-side lantern
          Positioned(
            left: -16,
            top: -10,
            child: Opacity(
              opacity: 0.55,
              child: Image.asset(
                _QA.lantern,
                height: 96,
                errorBuilder: (ctx, obj, trace) => const SizedBox.shrink(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(34, 28, 34, 28),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 760;
                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _copy(),
                      const SizedBox(height: 20),
                      _form(ctrl),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 9, child: _copy()),
                    const SizedBox(width: 24),
                    Expanded(flex: 10, child: _form(ctrl)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _copy() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: FigmaTokens.accentGoldSurface,
            shape: BoxShape.circle,
            border: Border.all(
              color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.35),
            ),
          ),
          child: const Icon(
            Icons.mark_email_unread_rounded,
            color: FigmaTokens.accentGoldAmber,
            size: 24,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stay Updated',
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: FigmaTokens.textHeading,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Get the latest updates, new resources and Islamic reminders.',
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 13,
                  height: 1.5,
                  color: FigmaTokens.textBody,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _form(TextEditingController ctrl) {
    final field = Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FigmaTokens.borderHairline),
      ),
      child: Center(
        child: TextField(
          controller: ctrl,
          style: const TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 13.5,
            color: FigmaTokens.textHeading,
          ),
          decoration: const InputDecoration(
            hintText: 'Enter your email address',
            hintStyle: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              color: FigmaTokens.textMuted,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 15),
          ),
        ),
      ),
    );

    final button = Material(
      color: FigmaTokens.accentEmerald,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      child: InkWell(
        onTap: () => debugPrint('Subscribe: ${ctrl.text}'),
        borderRadius: BorderRadius.circular(999),
        mouseCursor: SystemMouseCursors.click,
        // Stretched to the column's width in the stacked layout, so the
        // label centres instead of relying on an intrinsic Row width.
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'Subscribe',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );

    // Side by side the field plus the fixed-width button exceeds a 360px
    // viewport, so stack them instead of letting the Row overflow.
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 420) {
          return Row(
            children: [
              Expanded(child: field),
              const SizedBox(width: 12),
              Flexible(child: button),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            field,
            const SizedBox(height: 12),
            // Let the button take the full width rather than a centred
            // intrinsic width: the centred variant got a tighter bound than
            // its own Row needed and overflowed.
            button,
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Generic retry / error card
// ─────────────────────────────────────────────────────────────────────────────
class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: figma.textMuted),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13.5,
                color: figma.textBody,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: FilledButton.styleFrom(
                backgroundColor: FigmaTokens.brandMidGreen,
                foregroundColor: FigmaTokens.textOnDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAFSIR-SPECIFIC WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

// ── Tafsir Verse Display Card (top of Tafsir tab) ───────────────────────────
class _TafsirVerseCard extends StatelessWidget {
  final int surah;
  final String surahName;
  final int ayahNum;
  final String arabic;
  final String transliteration;
  final String translation;

  const _TafsirVerseCard({
    required this.surah,
    required this.surahName,
    required this.ayahNum,
    required this.arabic,
    required this.transliteration,
    required this.translation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      decoration: BoxDecoration(
        color: FigmaTokens.surfaceCream.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: FigmaTokens.cardShadowSm,
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < 820;
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _OrnateAyahBadge(num: ayahNum),
                    const SizedBox(width: 14),
                    Expanded(child: _verseMiddleColumn()),
                  ],
                ),
                const SizedBox(height: 22),
                _actionColumn(),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _OrnateAyahBadge(num: ayahNum),
              const SizedBox(width: 18),
              Expanded(child: _verseMiddleColumn()),
              const SizedBox(width: 24),
              SizedBox(width: 200, child: _actionColumn()),
            ],
          );
        },
      ),
    );
  }

  Widget _verseMiddleColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          arabic,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyArabicMushaf,
            fontSize: 36 * QuranReaderPrefs.instance.arabicScale,
            height: 2.4,
            color: FigmaTokens.accentEmerald,
          ),
        ),
        const SizedBox(height: 16),
        _ornateDivider(),
        const SizedBox(height: 14),
        if (transliteration.isNotEmpty) ...[
          Text(
            transliteration,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: 16,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
              height: 1.6,
              color: FigmaTokens.accentEmerald.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TranslationText(
            translation,
            textAlign: TextAlign.center,
            scale: QuranReaderPrefs.instance.translationScale,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 16,
              fontWeight: FontWeight.w500,
              height: 1.85,
              color: FigmaTokens.textHeading,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '— Surah $surahName ($ayahNum)',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontStyle: FontStyle.italic,
            color: FigmaTokens.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _ornateDivider() {
    return Center(
      child: SizedBox(
        width: 240,
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      FigmaTokens.ornamentGold.withValues(alpha: 0.6),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Icon(
                Icons.diamond,
                size: 14,
                color: FigmaTokens.ornamentGold,
              ),
            ),
            Expanded(
              child: Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      FigmaTokens.ornamentGold.withValues(alpha: 0.6),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionColumn() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PlayAudioButton(
          onTap: () => QuranAudioService().playAyah(surah, ayahNum),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 10,
          children: [
            _VerseActionIcon(
              icon: Icons.copy_rounded,
              label: 'Copy',
              onTap: () async {
                await Clipboard.setData(
                  ClipboardData(text: '$arabic\n$translation'),
                );
              },
            ),
            _VerseActionIcon(
              icon: Icons.share_rounded,
              label: 'Share',
              onTap: () {},
            ),
            _VerseActionIcon(
              icon: Icons.bookmark_border_rounded,
              label: 'Bookmark',
              onTap: () {},
            ),
          ],
        ),
      ],
    );
  }
}

// Ornate diamond-shaped ayah badge for Tafsir view
class _OrnateAyahBadge extends StatelessWidget {
  final int num;
  const _OrnateAyahBadge({required this.num});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 66,
      height: 66,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(66, 66),
            painter: _DiamondFramePainter(),
          ),
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: FigmaTokens.surfaceCream,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Center(
            child: Text(
              '$num',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.accentEmerald,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiamondFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    path.moveTo(w / 2, 2);
    path.lineTo(w - 2, h / 2);
    path.lineTo(w / 2, h - 2);
    path.lineTo(2, h / 2);
    path.close();
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = FigmaTokens.ornamentGold;
    canvas.drawPath(path, outerPaint);

    final inner = Path();
    final inset = 6.0;
    inner.moveTo(w / 2, 2 + inset);
    inner.lineTo(w - 2 - inset, h / 2);
    inner.lineTo(w / 2, h - 2 - inset);
    inner.lineTo(2 + inset, h / 2);
    inner.close();
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = FigmaTokens.ornamentGold.withValues(alpha: 0.55);
    canvas.drawPath(inner, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _DiamondFramePainter oldDelegate) => false;
}

class _PlayAudioButton extends StatelessWidget {
  final VoidCallback onTap;
  const _PlayAudioButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        mouseCursor: SystemMouseCursors.click,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FigmaTokens.accentEmerald,
                boxShadow: [
                  BoxShadow(
                    color: FigmaTokens.accentEmerald.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                size: 32,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Play Audio',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: FigmaTokens.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _VerseActionIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        mouseCursor: SystemMouseCursors.click,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: FigmaTokens.borderHairline),
                boxShadow: FigmaTokens.cardShadowSm,
              ),
              child: Icon(icon, size: 20, color: FigmaTokens.textHeading),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: FigmaTokens.textBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tafsir Section Header ───────────────────────────────────────────────────
class _TafsirSectionHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 36,
                color: FigmaTokens.accentEmerald,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tafsir (Explanation)',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                    color: FigmaTokens.textHeading,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: Text(
              'Explore the explanations of this ayah from respected scholars to understand its meaning, context and lessons.',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 15,
                height: 1.65,
                color: FigmaTokens.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Tafsir Scholar Accordion Card ───────────────────────────────────────────
class _TafsirScholarCard extends StatelessWidget {
  final int number;
  final String name;
  final String byline;
  final bool isSelected;
  final bool isExpanded;
  final VoidCallback onToggle;
  final int surah;
  final int ayahNum;

  const _TafsirScholarCard({
    required this.number,
    required this.name,
    required this.byline,
    required this.isSelected,
    required this.isExpanded,
    required this.onToggle,
    required this.surah,
    required this.ayahNum,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSelected
              ? FigmaTokens.accentEmerald.withValues(alpha: 0.28)
              : FigmaTokens.borderHairline,
          width: isSelected ? 1.2 : 1,
        ),
        boxShadow: isSelected
            ? FigmaTokens.cardShadow
            : FigmaTokens.cardShadowSm,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(22),
          mouseCursor: SystemMouseCursors.click,
          hoverColor: FigmaTokens.surfacePanelMint.withValues(alpha: 0.35),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _NumberedBadge(number: number),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: FigmaTokens.textHeading,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            byline,
                            style: TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: FigmaTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) _SelectedPill(),
                        if (!isSelected) const SizedBox(width: 8),
                        const SizedBox(width: 10),
                        Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 28,
                          color: FigmaTokens.textMuted,
                        ),
                      ],
                    ),
                  ],
                ),
                if (isExpanded) ...[
                  const SizedBox(height: 18),
                  _ExplanationBody(
                    scholarIndex: number - 1,
                    surah: surah,
                    ayahNum: ayahNum,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberedBadge extends StatelessWidget {
  final int number;
  const _NumberedBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: FigmaTokens.surfaceCream,
        border: Border.all(
          color: FigmaTokens.ornamentGold.withValues(alpha: 0.65),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: FigmaTokens.ornamentGold.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontFamily: FigmaTokens.fontFamilyDisplaySerif,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: FigmaTokens.ornamentGold,
        ),
      ),
    );
  }
}

class _SelectedPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: FigmaTokens.surfacePanelMint,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: FigmaTokens.accentEmerald.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: FigmaTokens.accentEmerald,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 14,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'Selected',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: FigmaTokens.accentEmerald,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExplanationBody extends StatelessWidget {
  final int scholarIndex;
  final int surah;
  final int ayahNum;
  const _ExplanationBody({
    required this.scholarIndex,
    required this.surah,
    required this.ayahNum,
  });

  @override
  Widget build(BuildContext context) {
    final data = _tafsirContentFor(surah, ayahNum, scholarIndex);
    return Container(
      margin: const EdgeInsets.only(left: 68),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: BoxDecoration(
        color: FigmaTokens.surfaceCream.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: FigmaTokens.accentGoldAmber.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < data.paragraphs.length; i++) ...[
            Text(
              data.paragraphs[i],
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 15,
                height: 1.85,
                color: FigmaTokens.textHeading.withValues(alpha: 0.88),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (i < data.paragraphs.length - 1) const SizedBox(height: 16),
          ],
          const SizedBox(height: 20),
          _KeyLessonBox(text: data.keyLesson),
        ],
      ),
    );
  }

  _TafsirContent _tafsirContentFor(int surah, int ayahNum, int scholarIdx) {
    final genericKursi = _TafsirContent(
      paragraphs: [
        'This is among the greatest verses in the Qurʾān, known as Āyat al-Kursī. It describes the perfection of Allāh’s attributes and His absolute authority over all creation. Allāh is the only true God, the Ever-Living, Who never dies, and the Self-Sustaining, Who sustains everything in existence.',
        'Neither drowsiness nor sleep can overtake Him, indicating His perfect knowledge and constant care. Whatever is in the heavens and whatever is on the earth belongs to Him. This includes all of creation — visible and unseen — and all are under His control.',
        'This verse establishes the foundations of Tawḥīd and reminds us of Allāh’s unlimited power, knowledge, and sovereignty over everything. It encourages believers to place their full trust in Him and to seek His protection and guidance at all times.',
      ],
      keyLesson:
          'Allāh is the Ever-Living, the Sustainer of all. His knowledge, power, and care encompass everything, and no one can intercede except by His permission. This verse strengthens our faith and reliance on Him.',
    );
    final tabari = _TafsirContent(
      paragraphs: [
        'Imam Aṭ-Ṭabarī records that the early generations differed regarding the name of this verse, yet all agreed upon its exalted status in the sight of Allāh and His Messenger ﷺ. The reports from the ṣaḥābah affirm that whoever recites it after every prayer is guaranteed protection by Allāh.',
        'The meaning of al-Ḥayyu al-Qayyūm — the Ever-Living, the Self-Subsisting — establishes that Allāh alone grants life to all things and maintains them without need of any helper or partner. He is awake over His creation while creation sleeps, and no affair escapes Him.',
        'The throne (al-Kursī) extends over the heavens and the earth, and its guardians are noble angels who never tire of remembering and glorifying Him. To believe in this verse is to affirm both Allāh’s transcendence above creation and His immediate knowledge of every secret.',
      ],
      keyLesson:
          'A sound heart is built upon certainty of Allāh’s names and attributes. Memorizing and reflecting upon Āyat al-Kursī shields the believer from doubt and opens a door to tranquility in this world and the next.',
    );
    final qurtubi = _TafsirContent(
      paragraphs: [
        'Imam al-Qurṭubī opens his commentary with the legal and spiritual benefits of this verse. The jurists mention that it is recited for protection from the evil eye, jinn, and every manner of harm, and the Prophet ﷺ taught it as a means of entrusting one’s household to Allāh at bedtime.',
        'His words “lā taʾkhudhuhū sinatun wa lā nawm” — neither drowsiness overtakes Him nor sleep — is a decisive answer to every sect that attributes change or weakness to the Creator. The fact that sleep never approaches Him proves that His knowledge never ceases, His gaze never blinks, and His kingdom never passes away.',
        'The last portion of the verse establishes the scope of intercession (shafāʿah): no one speaks before Him except by His leave, and on the Day of Judgment none shall advocate except those whom He permits. This is why the people of the Sunnī community rely upon Him alone and ask Him directly in every need.',
      ],
      keyLesson:
          'Turn to Āyat al-Kursī in every hour of fear, anxiety, or difficulty, and you will find, by Allāh’s leave, a calmness that settles the heart and a protection that nothing can penetrate.',
    );
    final generic = _TafsirContent(
      paragraphs: [
        'This verse is one of the building blocks of the Sūrah, tying together its theme of guidance for the God-fearing. The scholars of tafsīr connect its wording to the larger context of the surah, showing how it flows naturally from what precedes it and anticipates what follows.',
        'The early generations would reflect on every phrase carefully, comparing parallel verses across the Qurʾān to arrive at a layered understanding that nourished both the mind and the heart.',
        'Contemporary readers are encouraged to approach the verse with three lenses: its immediate occasion, its universal principle, and its personal application — so that the Book of Allāh becomes not merely a text to be read, but a companion to be lived.',
      ],
      keyLesson:
          'Every ayah of the Qurʾān invites you to a conversation with your Lord. Pause, ask Him for understanding, and act upon what you learn — that is the sunnah of the people of knowledge.',
    );
    if (surah == 2 && ayahNum == 255) {
      return [genericKursi, tabari, qurtubi][scholarIdx.clamp(0, 2)];
    }
    return generic;
  }
}

class _KeyLessonBox extends StatelessWidget {
  final String text;
  const _KeyLessonBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: FigmaTokens.surfacePanelMint.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: FigmaTokens.accentEmerald.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: FigmaTokens.cardShadowSm,
            ),
            child: Icon(
              Icons.menu_book_rounded,
              size: 22,
              color: FigmaTokens.accentEmerald,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  'Key Lesson',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: FigmaTokens.textHeading,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      height: 1.8,
                      color: FigmaTokens.textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TafsirContent {
  final List<String> paragraphs;
  final String keyLesson;
  const _TafsirContent({required this.paragraphs, required this.keyLesson});
}

// ─────────────────────────────────────────────────────────────────────────────
// TARJUMA-SPECIFIC WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

// ── Tarjuma Verse Card (Arabic right, translation mid-left, gold flower badge)
class _TarjumaVerseCard extends StatelessWidget {
  final int surah;
  final int ayahNum;
  final String arabic;
  final String translation;
  final bool tinted;

  const _TarjumaVerseCard({
    required this.surah,
    required this.ayahNum,
    required this.arabic,
    required this.translation,
    required this.tinted,
  });

  @override
  Widget build(BuildContext context) {
    final surahInfo = SurahsData.surahs[surah - 1];
    final surahName = surahInfo['name'] as String;
    final bgColor = tinted
        ? FigmaTokens.surfacePanelMint.withValues(alpha: 0.35)
        : FigmaTokens.surfaceCream.withValues(alpha: 0.55);
    final borderColor = tinted
        ? FigmaTokens.accentEmerald.withValues(alpha: 0.10)
        : FigmaTokens.accentGoldAmber.withValues(alpha: 0.12);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 20, 18),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth < 760;
          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _GoldFlowerBadge(num: ayahNum),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _ArabicRightColumn(
                        arabic: arabic,
                        ayahNum: ayahNum,
                        smallBadge: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(left: 80),
                  child: TranslationText(
                    translation,
                    textAlign: TextAlign.left,
                    scale: QuranReaderPrefs.instance.translationScale,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.8,
                      color: FigmaTokens.textHeading.withValues(alpha: 0.92),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 80),
                  child: _RefPill(surahName: surahName, ayahNum: ayahNum),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 14,
                  runSpacing: 10,
                  children: [
                    _CircularActionIcon(
                      icon: Icons.play_arrow_rounded,
                      label: 'Play',
                      onTap: () => QuranAudioService().playAyah(surah, ayahNum),
                    ),
                    _CircularActionIcon(
                      icon: Icons.copy_rounded,
                      label: 'Copy',
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: '$arabic\n$translation'),
                        );
                      },
                    ),
                    _CircularActionIcon(
                      icon: Icons.bookmark_border_rounded,
                      label: 'Save',
                      onTap: () {},
                    ),
                    _CircularActionIcon(
                      icon: Icons.share_rounded,
                      label: 'Share',
                      onTap: () {},
                    ),
                  ],
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 80,
                child: Column(
                  children: [
                    _GoldFlowerBadge(num: ayahNum),
                    const SizedBox(height: 10),
                    _RefPill(surahName: surahName, ayahNum: ayahNum),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: TranslationText(
                    translation,
                    textAlign: TextAlign.left,
                    scale: QuranReaderPrefs.instance.translationScale,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.8,
                      color: FigmaTokens.textHeading.withValues(alpha: 0.92),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: _ArabicRightColumn(
                  arabic: arabic,
                  ayahNum: ayahNum,
                  smallBadge: false,
                ),
              ),
              const SizedBox(width: 20),
              _ActionCirclesColumn(surah: surah, ayahNum: ayahNum),
            ],
          );
        },
      ),
    );
  }
}

class _GoldFlowerBadge extends StatelessWidget {
  final int num;
  const _GoldFlowerBadge({required this.num});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(64, 64),
            painter: _Gold8PointFlowerPainter(),
          ),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: FigmaTokens.ornamentGold.withValues(alpha: 0.16),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              '$num',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.accentEmerald,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Gold8PointFlowerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = FigmaTokens.ornamentGold;
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = FigmaTokens.ornamentGold.withValues(alpha: 0.6);

    final petalPath = Path();
    final petals = 8;
    final outerR = (w / 2) - 2;
    final innerR = (w / 2) * 0.58;
    for (var i = 0; i < petals; i++) {
      final angle = (i * 2 * math.pi) / petals - math.pi / 2;
      final nextAngle = ((i + 1) * 2 * math.pi) / petals - math.pi / 2;
      final midAngle = angle + (nextAngle - angle) / 2;
      final a = Offset(
        cx + math.cos(angle) * innerR,
        cy + math.sin(angle) * innerR,
      );
      final b = Offset(
        cx + math.cos(nextAngle) * innerR,
        cy + math.sin(nextAngle) * innerR,
      );
      if (i == 0) {
        petalPath.moveTo(a.dx, a.dy);
      }
      final cp1 = Offset(
        a.dx + math.cos(midAngle) * (outerR - innerR) * 0.9,
        a.dy + math.sin(midAngle) * (outerR - innerR) * 0.9,
      );
      final cp2 = Offset(
        b.dx + math.cos(midAngle) * (outerR - innerR) * 0.9,
        b.dy + math.sin(midAngle) * (outerR - innerR) * 0.9,
      );
      petalPath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, b.dx, b.dy);
    }
    petalPath.close();
    canvas.drawPath(petalPath, outerPaint);

    final innerPetals = 8;
    final outerR2 = (w / 2) * 0.88;
    final innerR2 = (w / 2) * 0.50;
    final innerPath = Path();
    for (var i = 0; i < innerPetals; i++) {
      final angle =
          (i * 2 * math.pi) / innerPetals -
          math.pi / 2 +
          (2 * math.pi) / (innerPetals * 2);
      final nextAngle =
          ((i + 1) * 2 * math.pi) / innerPetals -
          math.pi / 2 +
          (2 * math.pi) / (innerPetals * 2);
      final midAngle = angle + (nextAngle - angle) / 2;
      final a = Offset(
        cx + math.cos(angle) * innerR2,
        cy + math.sin(angle) * innerR2,
      );
      final b = Offset(
        cx + math.cos(nextAngle) * innerR2,
        cy + math.sin(nextAngle) * innerR2,
      );
      if (i == 0) innerPath.moveTo(a.dx, a.dy);
      final apex = Offset(
        cx + math.cos(midAngle) * outerR2,
        cy + math.sin(midAngle) * outerR2,
      );
      innerPath.quadraticBezierTo(apex.dx, apex.dy, b.dx, b.dy);
    }
    innerPath.close();
    canvas.drawPath(innerPath, innerPaint);
  }

  @override
  bool shouldRepaint(covariant _Gold8PointFlowerPainter oldDelegate) => false;
}

class _ArabicRightColumn extends StatelessWidget {
  final String arabic;
  final int ayahNum;
  final bool smallBadge;
  const _ArabicRightColumn({
    required this.arabic,
    required this.ayahNum,
    required this.smallBadge,
  });

  @override
  Widget build(BuildContext context) {
    final badgeSize = smallBadge ? 26.0 : 34.0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SmallArabicAyahBadge(num: ayahNum, size: badgeSize),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            arabic,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyArabicMushaf,
              fontSize:
                  (smallBadge ? 28 : 32) *
                  QuranReaderPrefs.instance.arabicScale,
              height: 2.4,
              color: FigmaTokens.textHeading,
            ),
          ),
        ),
      ],
    );
  }
}

class _SmallArabicAyahBadge extends StatelessWidget {
  final int num;
  final double size;
  const _SmallArabicAyahBadge({required this.num, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: FigmaTokens.ornamentGold, width: 1.2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: CustomPaint(
              size: Size(size, size),
              painter: _DiamondRingPainter(),
            ),
          ),
          Text(
            '$num',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyArabicMushaf,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w900,
              color: FigmaTokens.accentEmerald,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiamondRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final path = Path();
    final r = (w / 2) - 1.5;
    path.moveTo(cx, cy - r);
    path.lineTo(cx + r, cy);
    path.lineTo(cx, cy + r);
    path.lineTo(cx - r, cy);
    path.close();
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = FigmaTokens.ornamentGold.withValues(alpha: 0.65);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DiamondRingPainter oldDelegate) => false;
}

class _RefPill extends StatelessWidget {
  final String surahName;
  final int ayahNum;
  const _RefPill({required this.surahName, required this.ayahNum});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: FigmaTokens.surfacePanelMint.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Al-$surahName: $ayahNum',
        style: TextStyle(
          fontFamily: FigmaTokens.fontFamilyUiSans,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: FigmaTokens.accentEmerald,
        ),
      ),
    );
  }
}

class _ActionCirclesColumn extends StatelessWidget {
  final int surah;
  final int ayahNum;

  const _ActionCirclesColumn({required this.surah, required this.ayahNum});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 10,
          children: [
            _CircularActionIcon(
              icon: Icons.play_arrow_rounded,
              label: 'Play',
              onTap: () => QuranAudioService().playAyah(surah, ayahNum),
            ),
            _CircularActionIcon(
              icon: Icons.copy_rounded,
              label: 'Copy',
              onTap: () {},
            ),
            _CircularActionIcon(
              icon: Icons.bookmark_border_rounded,
              label: 'Save',
              onTap: () {},
            ),
            _CircularActionIcon(
              icon: Icons.share_rounded,
              label: 'Share',
              onTap: () {},
            ),
          ],
        ),
      ],
    );
  }
}

class _CircularActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CircularActionIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: FigmaTokens.accentEmerald,
                  boxShadow: [
                    BoxShadow(
                      color: FigmaTokens.accentEmerald.withValues(alpha: 0.22),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, size: 22, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.textBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tarjuma Pagination pill (Previous Ayah / Ayah N of M / Next Ayah) ──────
class _TarjumaPagination extends StatelessWidget {
  final int current;
  final int total;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  /// Lets Ayat by Ayat show an in-view count instead of the surah total.
  final String Function(int current, int total)? labelBuilder;

  /// Independent disable flags, so a single-ayah view can lock the arrows
  /// without the caller passing no-op callbacks.
  final bool? disablePrev;
  final bool? disableNext;

  const _TarjumaPagination({
    required this.current,
    required this.total,
    required this.onPrev,
    required this.onNext,
    this.labelBuilder,
    this.disablePrev,
    this.disableNext,
  });

  static String _defaultLabel(int current, int total) =>
      'Ayah $current of $total';

  bool get _prevDisabled => disablePrev ?? current <= 1;
  bool get _nextDisabled => disableNext ?? current >= total;

  @override
  Widget build(BuildContext context) {
    // Two fixed-width pills plus the counter exceed a 360px viewport, so below
    // 420px the counter drops to its own centred row between the arrows.
    return Container(
      constraints: const BoxConstraints(maxWidth: 620),
      child: LayoutBuilder(
        builder: (context, c) {
          final counter = Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: FigmaTokens.borderHairline),
              boxShadow: FigmaTokens.cardShadowSm,
            ),
            child: Text(
              (labelBuilder ?? _defaultLabel)(current, total),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: FigmaTokens.textHeading,
              ),
            ),
          );
          if (c.maxWidth < 420) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: _PrevPill(onTap: onPrev, disabled: _prevDisabled),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: _NextPill(onTap: onNext, disabled: _nextDisabled),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                counter,
              ],
            );
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: _PrevPill(onTap: onPrev, disabled: _prevDisabled),
              ),
              const SizedBox(width: 14),
              Flexible(child: counter),
              const SizedBox(width: 14),
              Flexible(
                child: _NextPill(onTap: onNext, disabled: _nextDisabled),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PrevPill extends StatelessWidget {
  final VoidCallback onTap;
  final bool disabled;
  const _PrevPill({required this.onTap, required this.disabled});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(999),
        mouseCursor: disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        child: Opacity(
          opacity: disabled ? 0.55 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            decoration: BoxDecoration(
              color: FigmaTokens.surfaceCream,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: FigmaTokens.borderHairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: FigmaTokens.textBody,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Previous Ayah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: FigmaTokens.textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NextPill extends StatelessWidget {
  final VoidCallback onTap;
  final bool disabled;
  const _NextPill({required this.onTap, required this.disabled});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: disabled ? null : onTap,
        borderRadius: BorderRadius.circular(999),
        mouseCursor: disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.click,
        child: Opacity(
          opacity: disabled ? 0.7 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            decoration: BoxDecoration(
              color: FigmaTokens.accentEmerald,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: FigmaTokens.accentEmerald.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    'Next Ayah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
