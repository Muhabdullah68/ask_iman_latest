// lib/web/pages/quran_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — PAGE 2 · QURAN EXPLORER (DOCUMENT SCROLL)
//
// The Quran Explorer is a normal scrolling document, not a fixed app shell:
// the hero band, sub-nav and pill tab bar sit in-flow at the top and scroll
// away as you read, exactly like a web page. Three sub-tabs live under /quran
// — Talawat (recitation), Tarjuma (translation) and Tafseer (commentary) —
// each with its own dedicated UI. A sticky audio bar stays pinned at the
// bottom whenever recitation is playing.
//
// Layout rule: every pane is self-sizing content laid out in the page flow —
// no nested unbounded scrollables. The shared footer appears once at the end
// of the whole scroll.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/figma_tokens.dart';
import '../../core/theme/web_editorial_tokens.dart';
import '../../core/utils/seo_meta.dart';
import '../web_router.dart' show WebRoutes;
import '../widgets/web_animations.dart';
import '../widgets/web_footer.dart';
import '../widgets/web_widgets.dart' show WebContentRail;
import 'quran/audio_bar_web.dart';
import 'quran/quran_prefetcher.dart';
import 'quran/quran_tabs_web.dart';
import 'quran/tafseer_web.dart';
import 'quran/web_quran_tab.dart';

class QuranPage extends StatefulWidget {
  final int tab;
  const QuranPage({super.key, this.tab = 0});

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  late int _tabIndex = widget.tab.clamp(0, WebQuranTab.values.length - 1);
  final Map<int, Widget> _built = {};

  @override
  void didUpdateWidget(covariant QuranPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) {
      _tabIndex = widget.tab.clamp(0, WebQuranTab.values.length - 1);
    }
  }

  @override
  void initState() {
    super.initState();
    // Warm the cache in the background; never blocks the first frame.
    QuranPrefetcher.primeOnOpen();
  }

  void _select(int index) {
    if (index == _tabIndex) return;
    setState(() {
      // Drop the tab we are LEAVING, not the one we are landing on. The old
      // code discarded the destination, so returning to a tab threw away its
      // State and forced a fresh data fetch every single time.
      _built.remove(_tabIndex);
      _tabIndex = index;
    });
    context.go('${WebRoutes.quran}${WebQuranTab.values[index].path}');
    QuranPrefetcher.prefetchTab(index);
  }

  Widget _pane(int i) {
    return _built.putIfAbsent(i, () {
      switch (WebQuranTab.values[i]) {
        case WebQuranTab.talawat:
          return const TalawatTabWeb();
        case WebQuranTab.tarjuma:
          return const TarjumaTabWeb();
        case WebQuranTab.tafseer:
          return const TafseerWeb();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    setPageTitle('Quran Explorer: Talawat, Tarjuma, Tafseer · Ask Iman');
    return Stack(
      children: [
        SafeArea(
          top: true,
          bottom: false,
          child: Container(
            color: WebEditorialTokens.quranBackground,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: webScrollPhysics,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ExplorerHeader(
                          current: _tabIndex,
                          onSelect: _select,
                        ),
                        const SizedBox(height: 24),
                        WebContentRail(
                          child: _pane(_tabIndex)
                              .animate(key: ValueKey<int>(_tabIndex))
                              .fadeIn(duration: 300.ms, curve: Curves.easeOut),
                        ),
                        const SizedBox(height: 56),
                        const WebFooter(),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        // Juz bookshelf play badges start audio from the Quran Explorer tabs,
        // so the sticky player has to live here too or playback is invisible.
        const Positioned(left: 0, right: 0, bottom: 0, child: QuranAudioBar()),
      ],
    );
  }
}

// ── Explorer header ──────────────────────────────────────────────────────────
// One compact band replaces the former stack of hero (≈180px), sub-nav (54px)
// and a separate white pill bar. Back, title, search and profile share a row;
// the three tabs sit below as a segmented control in the same band, so the
// reading pane starts far higher on a laptop screen. Every control keeps its
// old behaviour: back goes home, search opens /search, profile opens
// /profile, and tabs call the page's _select (URL + prefetch).
class _ExplorerHeader extends StatelessWidget {
  const _ExplorerHeader({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 600;
    final tiny = width < 380;

    final medallion = Container(
      width: narrow ? 46 : 58,
      height: narrow ? 46 : 58,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: figma.accentGoldAmber.withValues(alpha: 0.6),
          width: 1.2,
        ),
        gradient: RadialGradient(
          colors: [
            figma.accentGoldAmber.withValues(alpha: 0.18),
            Colors.white.withValues(alpha: 0.03),
          ],
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '﴿بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ﴾',
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyArabicSerif,
            fontSize: 21,
            height: 1.3,
            color: figma.accentGoldLight,
          ),
        ),
      ),
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!tiny)
          Text(
            'AL-QUR\'ĀN AL-KARĪM',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.2,
              color: figma.accentGoldLight.withValues(alpha: 0.85),
            ),
          ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Quran Explorer',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: narrow ? 22 : 28,
              fontWeight: FontWeight.w900,
              height: 1.15,
              color: FigmaTokens.textOnDark,
            ),
          ),
        ),
        if (!narrow)
          Text(
            'Talawat · Tarjuma · Tafseer',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
      ],
    );

    Widget iconAction(IconData icon, String tip, VoidCallback onTap) {
      return IconButton(
        onPressed: onTap,
        tooltip: tip,
        icon: Icon(icon, size: 20, color: FigmaTokens.textOnDark),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: 0.08),
          minimumSize: const Size(40, 40),
          padding: EdgeInsets.zero,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: FigmaTokens.heroGradientDark,
        border: Border(
          bottom: BorderSide(
            color: figma.accentGoldAmber.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
      ),
      padding: EdgeInsets.only(top: narrow ? 10 : 16, bottom: 12),
      child: WebContentRail(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Tooltip(
                  message: 'Back to Home',
                  child: InkWell(
                    onTap: () => context.go(WebRoutes.home),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back_rounded,
                            size: 18,
                            color: figma.accentGoldLight,
                          ),
                          if (!narrow) ...[
                            const SizedBox(width: 6),
                            Text(
                              'Home',
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: figma.accentGoldLight,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(width: narrow ? 6 : 14),
                medallion,
                SizedBox(width: narrow ? 10 : 16),
                Expanded(child: titleBlock),
                const SizedBox(width: 8),
                iconAction(
                  Icons.search_rounded,
                  'Search',
                  () => context.go('/search'),
                ),
                const SizedBox(width: 6),
                iconAction(
                  Icons.person_outline_rounded,
                  'Profile',
                  () => context.go('/profile'),
                ),
              ],
            ),
            SizedBox(height: narrow ? 10 : 14),
            _SegmentedTabs(current: current, onSelect: onSelect),
          ],
        ),
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return Align(
      alignment: narrow ? Alignment.center : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Row(
            children: [
              for (var i = 0; i < WebQuranTab.values.length; i++)
                Expanded(
                  child: _Segment(
                    tab: WebQuranTab.values[i],
                    selected: i == current,
                    onTap: () => onSelect(i),
                    gold: figma.accentGoldLight,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.tab,
    required this.selected,
    required this.onTap,
    required this.gold,
  });

  final WebQuranTab tab;
  final bool selected;
  final VoidCallback onTap;
  final Color gold;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? FigmaTokens.brandDeepGreen : Colors.white;
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected ? gold : Colors.transparent,
          borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
            child: SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    tab.icon,
                    size: 17,
                    color: selected ? fg : fg.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 13.5,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: selected ? fg : fg.withValues(alpha: 0.85),
                      ),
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
