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
                    // Content, then the footer: on short pages the footer
                    // sits at the bottom of the window.
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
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
                                  .fadeIn(
                                    duration: 180.ms,
                                    curve: Curves.easeOut,
                                  ),
                            ),
                            const SizedBox(height: 56),
                          ],
                        ),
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

// ── Quran Study Navigation header ───────────────────────────────────────────
// Compact two-row cream/white header (client request, Jan 2027) replacing the
// tall dark-green masthead and wide capsule:
//   Row 1: Home / Quran breadcrumb, small Bismillah seal, "Quran Explorer",
//          one-line subtitle; search field (wide) or search button (narrow)
//          and profile on the right.
//   Row 2: three equal tabs: Recitation (Talawat), Translation (Tarjuma),
//          Commentary (Tafseer) with a gold underline on the selected one.
// Behaviour is unchanged: Home goes to /, search opens /search (the query is
// passed as ?q=, which the search page already reads), profile opens
// /profile, and tabs call the page's _select (same URLs, prefetch, no
// playback change). Motion is 180ms and off when the OS asks for reduced
// motion.

/// The header on its own, for layout tests.
@visibleForTesting
Widget quranHeaderForTest({
  required int current,
  required ValueChanged<int> onSelect,
}) => _ExplorerHeader(current: current, onSelect: onSelect);

const Color _qDeepGreen = Color(0xFF0B4D3B);
const Color _qPaper = Color(0xFFFAF6EE);
const Color _qGold = Color(0xFFCAA84C);
const Color _qText = Color(0xFF20392E);

class _ExplorerHeader extends StatelessWidget {
  const _ExplorerHeader({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 600;
    final wideSearch = width >= 900;

    final seal = Container(
      width: narrow ? 36 : 42,
      height: narrow ? 36 : 42,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _qDeepGreen,
        border: Border.all(color: _qGold.withValues(alpha: 0.7)),
      ),
      child: const ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '﴿بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ﴾',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyArabicSerif,
              fontSize: 21,
              height: 1.3,
              color: Color(0xFFF1DFA6),
            ),
          ),
        ),
      ),
    );

    final breadcrumb = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          link: true,
          linkUrl: Uri.parse(WebRoutes.home),
          label: 'Home',
          excludeSemantics: true,
          child: InkWell(
            onTap: () => context.go(WebRoutes.home),
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Text(
                'Home',
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _qDeepGreen,
                  decoration: TextDecoration.underline,
                  decorationColor: Color(0x660B4D3B),
                ),
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '/',
            style: TextStyle(fontSize: 12.5, color: Color(0x9920392E)),
          ),
        ),
        const Text(
          'Quran',
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xCC20392E),
          ),
        ),
      ],
    );

    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'Quran Explorer',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: narrow ? 21 : 26,
              fontWeight: FontWeight.w900,
              height: 1.15,
              color: _qDeepGreen,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Recite, understand and reflect.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: narrow ? 12.5 : 13.5,
            color: _qText.withValues(alpha: 0.75),
          ),
        ),
      ],
    );

    Widget iconAction(IconData icon, String label, VoidCallback onTap) {
      return IconButton(
        onPressed: onTap,
        tooltip: label,
        icon: Icon(icon, size: 21, color: _qDeepGreen),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: _qDeepGreen.withValues(alpha: 0.14)),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _qPaper,
        border: Border(
          bottom: BorderSide(color: _qDeepGreen.withValues(alpha: 0.12)),
        ),
      ),
      padding: EdgeInsets.only(top: narrow ? 12 : 18),
      child: WebContentRail(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(alignment: Alignment.centerLeft, child: breadcrumb),
            SizedBox(height: narrow ? 8 : 10),
            Row(
              children: [
                seal,
                SizedBox(width: narrow ? 10 : 14),
                Expanded(child: title),
                const SizedBox(width: 10),
                if (wideSearch)
                  const _HeaderSearchField()
                else
                  iconAction(
                    Icons.search_rounded,
                    'Search the Quran, hadith and topics',
                    () => context.go(WebRoutes.search),
                  ),
                const SizedBox(width: 8),
                iconAction(
                  Icons.person_outline_rounded,
                  'Profile',
                  () => context.go(WebRoutes.profile),
                ),
              ],
            ),
            SizedBox(height: narrow ? 12 : 16),
            _StudyTabs(current: current, onSelect: onSelect),
          ],
        ),
      ),
    );
  }
}

/// Visible search field for wide screens. Submitting opens the existing
/// search page with the text (it reads ?q=); an empty submit just opens it.
class _HeaderSearchField extends StatefulWidget {
  const _HeaderSearchField();

  @override
  State<_HeaderSearchField> createState() => _HeaderSearchFieldState();
}

class _HeaderSearchFieldState extends State<_HeaderSearchField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final q = _controller.text.trim();
    context.go(
      q.isEmpty
          ? WebRoutes.search
          : '${WebRoutes.search}?q=${Uri.encodeQueryComponent(q)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return AnimatedContainer(
      duration: still ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: _focus.hasFocus ? 340 : 260,
      child: _field(),
    );
  }

  Widget _field() {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      onSubmitted: (_) => _submit(),
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        fontFamily: FigmaTokens.fontFamilyUiSans,
        fontSize: 14,
        color: _qText,
      ),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search Quran, surah, hadith…',
        hintStyle: TextStyle(
          fontFamily: FigmaTokens.fontFamilyUiSans,
          fontSize: 13.5,
          color: _qText.withValues(alpha: 0.55),
        ),
        filled: true,
        fillColor: Colors.white,
        prefixIcon: IconButton(
          tooltip: 'Search',
          onPressed: _submit,
          icon: const Icon(Icons.search_rounded, size: 20, color: _qDeepGreen),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _qDeepGreen.withValues(alpha: 0.16)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _qDeepGreen, width: 1.4),
        ),
      ),
    );
  }
}

const Map<WebQuranTab, String> _tabEnglish = {
  WebQuranTab.talawat: 'Recitation',
  WebQuranTab.tarjuma: 'Translation',
  WebQuranTab.tafseer: 'Commentary',
};

class _StudyTabs extends StatelessWidget {
  const _StudyTabs({required this.current, required this.onSelect});

  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    const n = 3;
    // IntrinsicHeight: equal-height tabs inside the page's scroll view,
    // which gives the row unbounded height. One gold indicator glides under
    // the selected tab (200ms, none under reduced motion).
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth / n;
        return Stack(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < WebQuranTab.values.length; i++)
                    Expanded(
                      child: _StudyTab(
                        tab: WebQuranTab.values[i],
                        selected: i == current,
                        onTap: () => onSelect(i),
                      ),
                    ),
                ],
              ),
            ),
            AnimatedPositioned(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              left: w * current + 12,
              width: w - 24,
              bottom: 0,
              height: 3,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: _qGold,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StudyTab extends StatelessWidget {
  const _StudyTab({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final WebQuranTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final still = MediaQuery.of(context).disableAnimations;
    final dur = still ? Duration.zero : const Duration(milliseconds: 180);
    final english = _tabEnglish[tab] ?? tab.label;
    final fg = selected ? _qDeepGreen : _qText.withValues(alpha: 0.72);
    return Semantics(
      link: true,
      linkUrl: Uri.parse('${WebRoutes.quran}${tab.path}'),
      selected: selected,
      label: '$english (${tab.label})',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: dur,
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 52),
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 4 : 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? _qDeepGreen.withValues(alpha: 0.06)
                  : Colors.transparent,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(10),
              ),
            ),
            child: Flex(
              direction: narrow ? Axis.vertical : Axis.horizontal,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab.icon, size: 18, color: fg),
                SizedBox(width: narrow ? 0 : 8, height: narrow ? 3 : 0),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: english,
                          style: TextStyle(
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: narrow ? '\n${tab.label}' : '  ${tab.label}',
                          style: TextStyle(
                            fontSize: narrow ? 11 : 12.5,
                            fontWeight: FontWeight.w500,
                            color: fg.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    maxLines: narrow ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: narrow ? 12.5 : 14,
                      color: fg,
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
