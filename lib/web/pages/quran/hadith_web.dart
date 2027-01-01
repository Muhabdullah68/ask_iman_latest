// lib/web/pages/quran/hadith_web.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — QURAN · AHADITH LIBRARY
//
// Six-book authentic hadith library. /quran/hadith shows elegant stylized book
// covers; each cover opens /quran/hadith/:slug with the book's hadiths backed
// by AhadeesData (Bukhari, Muslim, Tirmidhi, Abu Dawud, Nasai, Ibn Majah).
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:go_router/go_router.dart';
import '../../../core/theme/figma_tokens.dart';
import '../../../core/utils/seo_meta.dart';
import '../../../features/quran/data/ahadees_data.dart';
import '../../widgets/web_footer.dart';
import '../../widgets/web_ornaments.dart';
import '../../widgets/web_tilt3d.dart';
import '../../widgets/web_widgets.dart';

const List<String> kHadithBookSlugs = [
  'bukhari',
  'muslim',
  'tirmidhi',
  'abu-dawud',
  'nasai',
  'ibn-majah',
];

const Map<String, String> _bookArabic = {
  'bukhari':
      '\u0635\u062d\u064a\u062d \u0627\u0644\u0628\u062e\u0627\u0631\u064a',
  'muslim': '\u0635\u062d\u064a\u062d \u0645\u0633\u0644\u0645',
  'tirmidhi':
      '\u062c\u0627\u0645\u0639 \u0627\u0644\u062a\u0631\u0645\u0630\u064a',
  'abu-dawud': '\u0633\u0646\u0646 \u0623\u0628\u064a \u062f\u0627\u0648\u062f',
  'nasai': '\u0633\u0646\u0646 \u0627\u0644\u0646\u0633\u0627\u0626\u064a',
  'ibn-majah': '\u0633\u0646\u0646 \u0627\u0628\u0646 \u0645\u0627\u062c\u0647',
};

const List<List<Color>> _coverPalettes = [
  [Color(0xFF14532D), Color(0xFF0B3D22)],
  [Color(0xFF0F3A5F), Color(0xFF0A2540)],
  [Color(0xFF7A4A12), Color(0xFF54310A)],
  [Color(0xFF5B1E3A), Color(0xFF3A1225)],
  [Color(0xFF374151), Color(0xFF1F2937)],
  [Color(0xFF275E3F), Color(0xFF17402A)],
];

String _bookName(String slug) {
  switch (slug) {
    case 'bukhari':
      return 'Sahih al-Bukhari';
    case 'muslim':
      return 'Sahih Muslim';
    case 'tirmidhi':
      return 'Jami at-Tirmidhi';
    case 'abu-dawud':
      return 'Sunan Abu Dawud';
    case 'nasai':
      return 'Sunan an-Nasai';
    case 'ibn-majah':
      return 'Sunan Ibn Majah';
    default:
      return 'Sahih al-Bukhari';
  }
}

String _bookBlurb(String slug) {
  switch (slug) {
    case 'bukhari':
      return 'The most authentic book after the Quran';
    case 'muslim':
      return 'Second of the six canonical collections';
    case 'tirmidhi':
      return 'Compiled by Abu Isa at-Tirmidhi';
    case 'abu-dawud':
      return 'Focused on jurisprudence and rulings';
    case 'nasai':
      return 'Known for precise chains of narration';
    case 'ibn-majah':
      return 'The final of the six sunan collections';
    default:
      return 'Authentic hadith collection';
  }
}

// ── Library ──────────────────────────────────────────────────────────────────
class HadithLibraryPage extends StatelessWidget {
  const HadithLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    setPageTitle('Authentic Hadith Library \u00b7 Ask Iman');
    return Container(
      color: figma.surfaceBackground,
      child: LayoutBuilder(
        builder: (context, viewport) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: viewport.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: webRailWidth(context),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 48,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _HadithLibraryHeader(),
                          const SizedBox(height: 36),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final cols = constraints.maxWidth >= 1020
                                  ? 3
                                  : constraints.maxWidth >= 720
                                  ? 2
                                  : 1;
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: kHadithBookSlugs.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: cols,
                                      mainAxisSpacing: 28,
                                      crossAxisSpacing: 28,
                                      childAspectRatio: cols == 1 ? 1.1 : 1.55,
                                    ),
                                itemBuilder: (context, i) => _BookCover(
                                  slug: kHadithBookSlugs[i],
                                  index: i,
                                  onTap: () => context.go(
                                    '/quran/hadith/${kHadithBookSlugs[i]}',
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 56),
                        ],
                      ),
                    ),
                  ),
                ),
                const WebFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookCover extends StatelessWidget {
  final String slug;
  final int index;
  final VoidCallback onTap;
  const _BookCover({
    required this.slug,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final palette = _coverPalettes[index % _coverPalettes.length];
    return Tilt3D(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: figma.accentGoldAmber.withValues(alpha: 0.55),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/web_assets/home_page/ahadees_book${index + 1}.png',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: palette,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            palette.first.withValues(alpha: 0.72),
                            palette.last.withValues(alpha: 0.88),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Expanded(child: _BookSpine()),
                            const Spacer(),
                            const CrescentOrnament(size: 16),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          _bookArabic[slug] ?? '',
                          textDirection: TextDirection.rtl,
                          textHeightBehavior: const TextHeightBehavior(
                            applyHeightToFirstAscent: false,
                            applyHeightToLastDescent: false,
                          ),
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyArabicSerif,
                            fontSize: 19,
                            height: 1.35,
                            color: figma.accentGoldLight,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _bookName(slug),
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: FigmaTokens.textOnDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _bookBlurb(slug),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontSize: 12.5,
                            height: 1.45,
                            color: FigmaTokens.textOnDark.withValues(
                              alpha: 0.88,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              'READ \u2022 FULL BOOK',
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                                color: figma.accentGoldAmber,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: figma.accentGoldAmber,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookSpine extends StatelessWidget {
  const _BookSpine();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                FigmaTokens.ornamentGold.withValues(alpha: 0.1),
                FigmaTokens.ornamentGold.withValues(alpha: 0.55),
                FigmaTokens.ornamentGold.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 28,
          height: 2,
          color: FigmaTokens.ornamentGold.withValues(alpha: 0.5),
        ),
      ],
    );
  }
}

// ── Book reader ──────────────────────────────────────────────────────────────
class HadithBookPage extends StatefulWidget {
  final String slug;
  const HadithBookPage({super.key, required this.slug});

  @override
  State<HadithBookPage> createState() => _HadithBookPageState();
}

class _HadithBookPageState extends State<HadithBookPage> {
  /// Total hadith in the book, from /hadith/<book>/meta.json.
  int? _count;
  int _pageSize = 50;
  bool _failed = false;

  /// Loaded pages of 50; a page is fetched the first time a row in it is
  /// built, so opening a book costs one small request, not the whole book.
  final Map<int, List<Map<String, String>>> _pages = {};
  final Set<int> _loading = {};

  /// Fallback when the split pages are missing (e.g. a local debug run):
  /// the whole bundled book, as before.
  List<Map<String, String>>? _all;

  String get _resolved =>
      kHadithBookSlugs.contains(widget.slug) ? widget.slug : 'bukhari';
  String get _name => _bookName(_resolved);

  @override
  void initState() {
    super.initState();
    _load();
  }

  static const _assetName = {
    'bukhari': 'bukhari',
    'muslim': 'muslim',
    'tirmidhi': 'tirmidhi',
    'abu-dawud': 'abudawud',
    'nasai': 'nasai',
    'ibn-majah': 'ibnmajah',
  };

  Uri _url(String file) =>
      Uri.base.resolve('/hadith/${_assetName[_resolved] ?? _resolved}/$file');

  /// The book index, with one quick retry: a single network blip used to
  /// send the reader to the whole-book download (about 6 s for Bukhari).
  Future<http.Response> _getMeta() async {
    try {
      return await http
          .get(_url('meta.json'))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return http.get(_url('meta.json')).timeout(const Duration(seconds: 8));
    }
  }

  Future<void> _load() async {
    try {
      final res = await _getMeta();
      if (res.statusCode != 200 || !res.body.trimLeft().startsWith('{')) {
        throw StateError('no split pages');
      }
      final meta = jsonDecode(res.body) as Map<String, dynamic>;
      _pageSize = (meta['pageSize'] as num?)?.toInt() ?? 50;
      final count = (meta['count'] as num).toInt();
      await _loadPage(0);
      if (!mounted) return;
      setState(() => _count = count);
    } catch (_) {
      final all = await AhadeesData.loadBookHadiths(widget.slug);
      if (!mounted) return;
      setState(() {
        _all = all;
        _count = all.length;
      });
    }
  }

  Future<void> _loadPage(int page) async {
    if (_pages.containsKey(page) || !_loading.add(page)) return;
    try {
      final res = await http
          .get(_url('$page.json'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw StateError('page $page');
      final rows = (jsonDecode(res.body) as List)
          .map(
            (r) => {
              'number': '${r['n']}',
              'arabic': '${r['a']}',
              'id': '${r['e']}',
            },
          )
          .toList();
      if (!mounted) return;
      setState(() => _pages[page] = rows);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _loading.remove(page);
    }
  }

  /// The hadith at [index], or null while its page is still loading.
  Map<String, String>? _at(int index) {
    if (_all != null) return _all![index];
    final page = index ~/ _pageSize;
    final rows = _pages[page];
    if (rows == null) {
      // Built during layout: schedule the fetch after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadPage(page));
      return null;
    }
    // Warm the next page a little before the reader reaches it.
    if (index % _pageSize > _pageSize - 15) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadPage(page + 1));
    }
    final i = index % _pageSize;
    return i < rows.length ? rows[i] : null;
  }

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    setPageTitle('$_name \u00b7 Ask Iman');
    return Container(
      color: figma.surfaceBackground,
      child: Column(
        children: [
          Container(
            color: FigmaTokens.brandDeepGreen,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: webRailWidth(context)),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => context.go('/quran/hadith'),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_rounded,
                              size: 17,
                              color: FigmaTokens.accentGoldLight,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Library',
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: FigmaTokens.accentGoldLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          _bookArabic[_resolved] ?? '',
                          textDirection: TextDirection.rtl,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyArabicSerif,
                            fontSize: 15,
                            color: FigmaTokens.textOnDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          _name,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: FigmaTokens.textOnDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _count == null
                ? const Center(
                    child: CircularProgressIndicator(
                      color: FigmaTokens.accentGoldAmber,
                    ),
                  )
                : _HadithList(
                    count: _count!,
                    hadithAt: _at,
                    failed: _failed,
                    onRetry: () => setState(() => _failed = false),
                    name: _name,
                    blurb: _bookBlurb(_resolved),
                    arabic: _bookArabic[_resolved] ?? '',
                    last: _count! > 0 ? _count! - 1 : 0,
                  ),
          ),
        ],
      ),
    );
  }
}

class _HadithList extends StatelessWidget {
  final int count;
  final Map<String, String>? Function(int index) hadithAt;
  final bool failed;
  final VoidCallback onRetry;
  final String name;
  final String blurb;
  final String arabic;
  final int last;
  const _HadithList({
    required this.count,
    required this.hadithAt,
    required this.failed,
    required this.onRetry,
    required this.name,
    required this.blurb,
    required this.arabic,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: count + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: webRailWidth(context)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
                child: _BookHero(
                  name: name,
                  blurb: '$count hadiths \u00b7 $blurb',
                  arabic: arabic,
                ),
              ),
            ),
          );
        }
        if (i == count + 1) {
          return const Column(
            mainAxisSize: MainAxisSize.min,
            children: [WebFooter()],
          );
        }
        final h = hadithAt(i - 1);
        if (h == null) {
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: webRailWidth(context)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: failed
                    ? Center(
                        child: TextButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Could not load. Tap to retry'),
                        ),
                      )
                    : const _HadithSkeleton(),
              ),
            ),
          );
        }
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: webRailWidth(context)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              child: _HadithCard(
                number: h['number'] ?? '$i',
                arabic: h['arabic'] ?? '',
                english: h['id'] ?? '',
                last: i - 1 == last,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BookHero extends StatelessWidget {
  final String name;
  final String blurb;
  final String arabic;
  const _BookHero({
    required this.name,
    required this.blurb,
    required this.arabic,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        gradient: FigmaTokens.heroGradientLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: figma.borderHairline),
      ),
      child: Row(
        children: [
          GoldIconBadge(icon: Icons.menu_book_rounded, size: 54, iconSize: 26),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: figma.textHeading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  blurb,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    color: figma.textBody,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              arabic,
              textDirection: TextDirection.rtl,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyArabicSerif,
                fontSize: 20,
                height: 1.4,
                color: FigmaTokens.brandDeepGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HadithCard extends StatelessWidget {
  final String number;
  final String arabic;
  final String english;
  final bool last;
  const _HadithCard({
    required this.number,
    required this.arabic,
    required this.english,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(
        color: figma.surfaceBackground,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusCardSm),
        border: Border.all(color: figma.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: figma.accentGoldSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Hadith $number',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: figma.accentGoldAmber,
                  ),
                ),
              ),
              const Spacer(),
              const CrescentOrnament(size: 16),
            ],
          ),
          const SizedBox(height: 14),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              arabic,
              textAlign: TextAlign.right,
              softWrap: true,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyArabicMushaf,
                fontSize: 21,
                height: 1.9,
                color: figma.textHeading,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              height: 1,
              thickness: 1,
              color: figma.borderHairline,
            ),
          ),
          Text(
            english,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 14.5,
              height: 1.65,
              color: figma.textBody,
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder card while a page of hadith is on its way.
class _HadithSkeleton extends StatelessWidget {
  const _HadithSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE7D8),
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECE6D5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          bar(60, 18),
          bar(double.infinity, 16),
          bar(420, 16),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: bar(500, 12)),
          Align(alignment: Alignment.centerLeft, child: bar(340, 12)),
        ],
      ),
    );
  }
}

/// Library header with an Islamic book (the Sahih al-Bukhari cover art that
/// the book cards already use) behind the heading, on the brand deep green.
/// The book sits on the right and fades behind the text on phones so the
/// heading always stays readable.
class _HadithLibraryHeader extends StatelessWidget {
  const _HadithLibraryHeader();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 640;
        return ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Container(
            constraints: BoxConstraints(minHeight: narrow ? 220 : 250),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xFF063B2C),
                  Color(0xFF0B4D3B),
                  Color(0xFF125C45),
                ],
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: narrow ? -40 : 24,
                  top: narrow ? 10 : -20,
                  bottom: narrow ? 10 : -20,
                  child: Opacity(
                    opacity: narrow ? 0.28 : 0.9,
                    child: Image.asset(
                      'assets/web_assets/home_page/ahadees_book1.png',
                      fit: BoxFit.contain,
                      cacheHeight: 600,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    narrow ? 22 : 36,
                    narrow ? 26 : 38,
                    narrow ? 22 : 260,
                    narrow ? 26 : 38,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'AHADITH',
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          color: Color(0xFFE9D08A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        headingLevel: 1,
                        child: Text(
                          'Authentic Hadith Library',
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                            fontSize: narrow ? 26 : 34,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Text(
                          "Six canonical collections of the Prophet's "
                          'traditions \u2014 Sahih al-Bukhari, Sahih Muslim, '
                          'Jami at-Tirmidhi, Sunan Abu Dawud, Sunan an-Nasai '
                          'and Sunan Ibn Majah.',
                          style: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontSize: narrow ? 14 : 15.5,
                            height: 1.6,
                            color: Colors.white.withValues(alpha: 0.86),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
