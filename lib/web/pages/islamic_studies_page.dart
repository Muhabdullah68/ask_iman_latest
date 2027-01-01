import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/figma_tokens.dart';
import '../../core/utils/seo_meta.dart';
import '../data/islamic_articles.dart';
import '../web_router.dart' show WebRoutes;
import 'article_page.dart' show articlePath, articlesPath;
import '../widgets/web_animations.dart';
import '../widgets/web_footer.dart';
import '../widgets/web_widgets.dart';

class IslamicStudiesPage extends StatelessWidget {
  const IslamicStudiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    setPageTitle('Islamic Studies: Learn, Reflect, Apply · Ask Iman');
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: webScrollPhysics,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Hero(),
                  _BrowseCategories(),
                  _FeaturedArticles(),
                  _LatestArticles(),
                  SizedBox(height: 56),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_DecorativeFooterBanner(), WebFooter()],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// HERO
// ═══════════════════════════════════════════════════════════════════════════

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFBF7EB),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final hw = bounds.maxWidth;
          final heroHeight = hw >= 1240
              ? 660.0
              : hw >= 900
              ? 560.0
              : hw >= 560
              ? 560.0
              : 680.0;
          return Stack(
            children: [
              Positioned.fill(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: Opacity(
                        opacity: 0.06,
                        child: Image.asset(
                          'assets/web_assets/home_page/arabic_dacoration.png',
                          fit: BoxFit.cover,
                          repeat: ImageRepeat.repeat,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          flex: 11,
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  Color(0xFFFFFBF2),
                                  Color(0xFFFAF4E4),
                                  Color(0xF2F3ECDA),
                                  Color(0xDDEBDFCB),
                                  Color(0xB3DDEFC7),
                                  Color(0x80D1E1C3),
                                  Color(0x33E0E9D4),
                                  Color(0x00FBF7EB),
                                ],
                                stops: [
                                  0.0,
                                  0.35,
                                  0.5,
                                  0.6,
                                  0.68,
                                  0.75,
                                  0.88,
                                  1.0,
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                'assets/web_assets/home_page/mosque.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, err, stack) => Image.asset(
                                  'assets/web_assets/home_page/arabic_Entrance.png',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color(0xEBFBF7EB),
                                      Color(0x88FBF7EB),
                                      Color(0x22FBF7EB),
                                      Color(0x00FBF7EB),
                                    ],
                                    stops: [0.0, 0.25, 0.6, 1.0],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.center,
                heightFactor: 1.0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 64),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (heroHeight - 88).clamp(0.0, double.infinity),
                      maxWidth: kWebContentMaxWidth,
                    ),
                    child: LayoutBuilder(
                      builder: (context, heroBox) {
                        final hw = heroBox.maxWidth;
                        final headingSize = hw >= 1240
                            ? 72.0
                            : hw >= 900
                            ? 60.0
                            : hw >= 560
                            ? 44.0
                            : 34.0;
                        final titleWidth = hw >= 760 ? 760.0 : hw;
                        final subWidth = hw >= 700 ? 620.0 : hw;
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _Breadcrumb(),
                            const SizedBox(height: 36),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 60),
                              slideOffset: const Offset(0, 18),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF0D0),
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: FigmaTokens.cardShadowSm,
                                ),
                                child: Text(
                                  'ISLAMIC STUDIES',
                                  style: TextStyle(
                                    fontFamily: FigmaTokens.fontFamilyUiSans,
                                    fontFamilyFallback: ['Amiri'],
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2.2,
                                    color: const Color(0xFFC68F2E),
                                    height: 1,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 140),
                              slideOffset: const Offset(0, 22),
                              child: SizedBox(
                                width: titleWidth,
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Learn. Reflect. ',
                                        style: TextStyle(
                                          fontFamily: FigmaTokens
                                              .fontFamilyDisplaySerif,
                                          fontSize: headingSize,
                                          height: 1.05,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFF0B3A28),
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'Apply.',
                                        style: TextStyle(
                                          fontFamily: FigmaTokens
                                              .fontFamilyDisplaySerif,
                                          fontSize: headingSize,
                                          height: 1.05,
                                          fontWeight: FontWeight.w900,
                                          color: const Color(0xFFC68F2E),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 220),
                              slideOffset: const Offset(0, 22),
                              child: SizedBox(
                                width: subWidth,
                                child: Text(
                                  'Explore Islamic knowledge through articles, lessons and insights to strengthen your faith and live a better, more conscious Muslim life.',
                                  style: TextStyle(
                                    fontFamily: FigmaTokens.fontFamilyUiSans,
                                    fontFamilyFallback: ['Amiri'],
                                    fontSize: 16.5,
                                    height: 1.6,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF354739),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            ScrollReveal(
                              delay: const Duration(milliseconds: 300),
                              slideOffset: const Offset(0, 22),
                              child: const _SearchBar(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => context.go(WebRoutes.home),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.home_rounded,
                    size: 17,
                    color: Color(0xFF0F5132),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Home',
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontFamilyFallback: ['Amiri'],
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: FigmaTokens.brandAccentSageEnd,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Icon(
          Icons.chevron_right_rounded,
          size: 17,
          color: FigmaTokens.textMuted.withValues(alpha: 0.65),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            'Islamic Studies',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontFamilyFallback: ['Amiri'],
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: FigmaTokens.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _hovered = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF0F5132);
    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _focused
                  ? emerald.withValues(alpha: 0.55)
                  : _hovered
                  ? emerald.withValues(alpha: 0.22)
                  : const Color(0xFFE5DCC7),
              width: _focused ? 1.6 : 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A3A4A30),
                blurRadius: 26,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: FocusScope(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF5B6B60),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        onSubmitted: (q) {
                          if (q.trim().isNotEmpty) {
                            context.go(
                              '${articlesPath()}?q=${Uri.encodeComponent(q.trim())}',
                            );
                          }
                        },
                        onTap: () => setState(() => _focused = true),
                        onEditingComplete: () =>
                            setState(() => _focused = false),
                        focusNode: _focusNode,
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Search articles, topics, or keywords...',
                          hintStyle: TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontFamilyFallback: ['Amiri'],
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: FigmaTokens.textMuted,
                          ),
                        ),
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontFamilyFallback: ['Amiri'],
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: FigmaTokens.textHeading,
                        ),
                        textInputAction: TextInputAction.search,
                      ),
                    ),
                    const SizedBox(width: 12),
                    _SearchPillButton(
                      onTap: () {
                        final q = _controller.text.trim();
                        if (q.isNotEmpty) {
                          context.go(
                            '${articlesPath()}?q=${Uri.encodeComponent(q)}',
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchPillButton extends StatefulWidget {
  final VoidCallback onTap;
  const _SearchPillButton({required this.onTap});

  @override
  State<_SearchPillButton> createState() => _SearchPillButtonState();
}

class _SearchPillButtonState extends State<_SearchPillButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF0F5132);
    final hoverEmerald = _hovered
        ? Color.lerp(emerald, Colors.white, 0.08)!
        : emerald;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          transform: Matrix4.diagonal3Values(
            _pressed ? 0.97 : 1.0,
            _pressed ? 0.97 : 1.0,
            1.0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 15),
          decoration: BoxDecoration(
            color: hoverEmerald,
            borderRadius: BorderRadius.circular(999),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: emerald.withValues(alpha: 0.32),
                      blurRadius: 16,
                      spreadRadius: 1,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Text(
            'Search',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontFamilyFallback: ['Amiri'],
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// BROWSE BY CATEGORY
// ═══════════════════════════════════════════════════════════════════════════

class _BrowseCategories extends StatelessWidget {
  const _BrowseCategories();

  static const _cats = <_CatDef>[
    _CatDef(
      icon: Icons.description_outlined,
      label: 'All Articles',
      subtitle: null,
      selected: true,
    ),
    _CatDef(
      icon: Icons.mosque_rounded,
      label: 'Aqeedah',
      subtitle: '(Beliefs)',
      selected: false,
    ),
    _CatDef(
      icon: Icons.menu_book_outlined,
      label: 'Seerah',
      subtitle: "(Prophet's Life)",
      selected: false,
    ),
    _CatDef(
      icon: Icons.balance,
      label: 'Fiqh',
      subtitle: '(Islamic Law)',
      selected: false,
    ),
    _CatDef(
      icon: Icons.favorite_border_rounded,
      label: 'Akhlaq',
      subtitle: '(Character)',
      selected: false,
    ),
    _CatDef(
      icon: Icons.group_outlined,
      label: 'Family & Society',
      subtitle: null,
      selected: false,
    ),
    _CatDef(
      icon: Icons.schedule_outlined,
      label: 'Islamic History',
      subtitle: null,
      selected: false,
    ),
    _CatDef(
      icon: Icons.auto_stories_outlined,
      label: 'Quranic Reflections',
      subtitle: null,
      selected: false,
    ),
    _CatDef(
      icon: Icons.public_rounded,
      label: 'Contemporary Issues',
      subtitle: null,
      selected: false,
    ),
    _CatDef(
      icon: Icons.menu_book_rounded,
      label: 'Dr. Israr Ahmed',
      subtitle: '(Books)',
      selected: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFAF7EF),
      padding: const EdgeInsets.fromLTRB(0, 56, 0, 48),
      child: WebContentRail(
        gutter: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionFadeIn(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Text(
                    'Browse by Category',
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                      fontFamilyFallback: ['Amiri'],
                      fontSize: 32,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      color: FigmaTokens.textHeading,
                    ),
                  ),
                  const _ViewAllCategoriesLink(),
                ],
              ),
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                int cross;
                double spacing;
                if (w >= 1040) {
                  cross = 5;
                  spacing = 16;
                } else if (w >= 820) {
                  cross = 5;
                  spacing = 16;
                } else if (w >= 620) {
                  cross = 4;
                  spacing = 14;
                } else if (w >= 420) {
                  cross = 2;
                  spacing = 14;
                } else {
                  cross = 1;
                  spacing = 14;
                }
                return GridView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _cats.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cross,
                    mainAxisExtent: 172,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                  ),
                  itemBuilder: (context, i) => StaggeredReveal(
                    index: i,
                    stagger: const Duration(milliseconds: 55),
                    child: _CatCard(def: _cats[i]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewAllCategoriesLink extends StatefulWidget {
  const _ViewAllCategoriesLink();

  @override
  State<_ViewAllCategoriesLink> createState() => _ViewAllCategoriesLinkState();
}

class _ViewAllCategoriesLinkState extends State<_ViewAllCategoriesLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go(articlesPath()),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 160),
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontFamilyFallback: ['Amiri'],
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F5132),
                    decoration: _hovered
                        ? TextDecoration.underline
                        : TextDecoration.none,
                    decorationColor: const Color(0xFF0F5132),
                    decorationThickness: 1.5,
                  ),
                  child: const Text(
                    'View All Categories',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: Color(0xFF0F5132),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatDef {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool selected;
  const _CatDef({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.selected,
  });
}

class _CatCard extends StatefulWidget {
  final _CatDef def;
  const _CatCard({required this.def});

  @override
  State<_CatCard> createState() => _CatCardState();
}

class _CatCardState extends State<_CatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final def = widget.def;
    final active = def.selected || _hovered;
    final borderColor = active
        ? (def.selected ? const Color(0xFFBFD5C4) : const Color(0xFFD9E4DA))
        : const Color(0xFFECE6D5);
    final bgColor = def.selected
        ? const Color(0xFFF3F7F3)
        : _hovered
        ? const Color(0xFFFCFAF2)
        : const Color(0xFFFFFFFF);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.diagonal3Values(
          _hovered ? 1.025 : 1.0,
          _hovered ? 1.025 : 1.0,
          1.0,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: def.selected ? 1.5 : 1.0,
          ),
          boxShadow: _hovered
              ? const [
                  BoxShadow(
                    color: Color(0x143B4530),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.go(
              def.label == 'All Articles'
                  ? articlesPath()
                  : articlesPath(def.label),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: active
                          ? (def.selected
                                ? const Color(0xFFE6F0E6)
                                : const Color(0xFFF6EFD8))
                          : const Color(0xFFF4F8F3),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: def.selected
                            ? const Color(0xFFC7D6CA)
                            : const Color(0xFFEFE8D3),
                      ),
                    ),
                    child: Icon(
                      def.icon,
                      size: 24,
                      color: def.selected
                          ? const Color(0xFF115635)
                          : FigmaTokens.textHeading,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _HoverUnderlineText(
                    label: def.label,
                    hovered: _hovered,
                    color: def.selected
                        ? const Color(0xFF0F3D2E)
                        : FigmaTokens.textHeading,
                  ),
                  if (def.subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      def.subtitle!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontFamilyFallback: ['Amiri'],
                        fontSize: 11.5,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: FigmaTokens.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HoverUnderlineText extends StatelessWidget {
  final String label;
  final bool hovered;
  final Color color;
  const _HoverUnderlineText({
    required this.label,
    required this.hovered,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 160),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: FigmaTokens.fontFamilyUiSans,
        fontFamilyFallback: ['Amiri'],
        fontSize: 13.5,
        height: 1.25,
        fontWeight: FontWeight.w800,
        color: color,
        decoration: hovered ? TextDecoration.underline : TextDecoration.none,
        decorationColor: color,
        decorationThickness: 1.2,
      ),
      child: Text(label),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// FEATURED ARTICLES
// ═══════════════════════════════════════════════════════════════════════════

class _FeaturedArticles extends StatelessWidget {
  const _FeaturedArticles();

  // 'views' carries the article slug (the card shows "Read article").
  static final _articles = <_ArticleDef>[
    for (final a in IslamicArticles.featured)
      _ArticleDef(
        category: a.category,
        categoryColor: _catBg(a.category),
        categoryText: _catFg(a.category),
        title: a.title,
        excerpt: a.excerpt,
        minRead: a.minutes,
        views: a.slug,
        imageAsset: a.image,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFAF7EF),
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 48),
      child: WebContentRail(
        gutter: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionFadeIn(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Featured Articles',
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                          fontFamilyFallback: ['Amiri'],
                          fontSize: 32,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                          color: FigmaTokens.textHeading,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Handpicked articles to inspire, educate and strengthen your connection with Islam.',
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontFamilyFallback: ['Amiri'],
                          fontSize: 14.5,
                          height: 1.55,
                          fontWeight: FontWeight.w500,
                          color: FigmaTokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.go(articlesPath()),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFFE3ECE6)),
                          boxShadow: FigmaTokens.cardShadowSm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'View All Articles',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: FigmaTokens.fontFamilyUiSans,
                                  fontFamilyFallback: ['Amiri'],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F5132),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: Color(0xFF0F5132),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                if (w >= 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < _articles.length; i++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: i < _articles.length - 1 ? 18 : 0,
                            ),
                            child: StaggeredReveal(
                              index: i,
                              stagger: const Duration(milliseconds: 90),
                              child: _FeaturedCard(def: _articles[i]),
                            ),
                          ),
                        ),
                    ],
                  );
                }
                return Column(
                  children: [
                    for (int i = 0; i < _articles.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: i < _articles.length - 1 ? 18 : 0,
                        ),
                        child: StaggeredReveal(
                          index: i,
                          child: _FeaturedCard(def: _articles[i]),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleDef {
  final String category;
  final Color categoryColor;
  final Color categoryText;
  final String title;
  final String excerpt;
  final int minRead;
  final String views;
  final String imageAsset;
  const _ArticleDef({
    required this.category,
    required this.categoryColor,
    required this.categoryText,
    required this.title,
    required this.excerpt,
    required this.minRead,
    required this.views,
    required this.imageAsset,
  });
}

class _FeaturedCard extends StatefulWidget {
  final _ArticleDef def;
  const _FeaturedCard({required this.def});

  @override
  State<_FeaturedCard> createState() => _FeaturedCardState();
}

class _FeaturedCardState extends State<_FeaturedCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final def = widget.def;
    final isSeerah = def.category == 'Seerah';
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.diagonal3Values(
          _hovered ? 1.015 : 1.0,
          _hovered ? 1.015 : 1.0,
          1.0,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFECE6D5)),
          boxShadow: _hovered
              ? const [
                  BoxShadow(
                    color: Color(0x1A3B4530),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ]
              : FigmaTokens.cardShadowSm,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () =>
                context.go(articlePath(IslamicArticles.bySlug(def.views)!)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (isSeerah)
                          ColorFiltered(
                            colorFilter: const ColorFilter.mode(
                              Color(0xB3C2B28E),
                              BlendMode.srcATop,
                            ),
                            child: Image.asset(
                              def.imageAsset,
                              fit: BoxFit.cover,
                              errorBuilder: (_, err, stack) =>
                                  Container(color: const Color(0xFFDCE4DD)),
                            ),
                          )
                        else
                          Image.asset(
                            def.imageAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, err, stack) =>
                                Container(color: const Color(0xFFDCE4DD)),
                          ),
                        Positioned(
                          left: 16,
                          top: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: def.categoryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              def.category,
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontFamilyFallback: ['Amiri'],
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                                color: def.categoryText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        def.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                          fontFamilyFallback: ['Amiri'],
                          fontSize: 21,
                          height: 1.25,
                          fontWeight: FontWeight.w900,
                          color: FigmaTokens.textHeading,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        def.excerpt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontFamilyFallback: ['Amiri'],
                          fontSize: 13.5,
                          height: 1.55,
                          fontWeight: FontWeight.w500,
                          color: FigmaTokens.textBody,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Icon(
                            Icons.menu_book_outlined,
                            size: 16,
                            color: FigmaTokens.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            flex: 2,
                            child: Text(
                              '${def.minRead} min read',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontFamilyFallback: ['Amiri'],
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: FigmaTokens.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Icon(
                            Icons.menu_book_outlined,
                            size: 16,
                            color: FigmaTokens.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            flex: 2,
                            child: Text(
                              'Read article',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontFamilyFallback: ['Amiri'],
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: FigmaTokens.textMuted,
                              ),
                            ),
                          ),
                          const Spacer(),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: _hovered
                                  ? const Color(0xFF0F5132)
                                  : const Color(0xFFF4F8F3),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: _hovered
                                  ? Colors.white
                                  : const Color(0xFF0F5132),
                            ),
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
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LATEST ARTICLES
// ═══════════════════════════════════════════════════════════════════════════

class _LatestArticles extends StatelessWidget {
  const _LatestArticles();

  static final _rows = <_LatestDef>[
    for (final a in IslamicArticles.latest.take(6))
      _LatestDef(
        category: a.category,
        categoryColor: _catBg(a.category),
        categoryText: _catFg(a.category),
        title: a.title,
        minRead: a.minutes,
        views: a.slug,
        imageAsset: a.image,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFAF7EF),
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      child: WebContentRail(
        gutter: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionFadeIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Latest Articles',
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                      fontFamilyFallback: ['Amiri'],
                      fontSize: 32,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      color: FigmaTokens.textHeading,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Stay updated with the latest Islamic knowledge and insights.',
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontFamilyFallback: ['Amiri'],
                      fontSize: 14.5,
                      height: 1.55,
                      fontWeight: FontWeight.w500,
                      color: FigmaTokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFECE6D5)),
                boxShadow: FigmaTokens.cardShadowSm,
              ),
              child: Column(
                children: [
                  for (int i = 0; i < _rows.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Divider(
                          color: const Color(0xFFEFE9D8),
                          height: 1,
                          thickness: 1,
                        ),
                      ),
                    StaggeredReveal(
                      index: i,
                      stagger: const Duration(milliseconds: 70),
                      child: _LatestRow(def: _rows[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestDef {
  final String category;
  final Color categoryColor;
  final Color categoryText;
  final String title;
  final int minRead;
  final String views;
  final String imageAsset;
  const _LatestDef({
    required this.category,
    required this.categoryColor,
    required this.categoryText,
    required this.title,
    required this.minRead,
    required this.views,
    required this.imageAsset,
  });
}

class _LatestRow extends StatefulWidget {
  final _LatestDef def;
  const _LatestRow({required this.def});

  @override
  State<_LatestRow> createState() => _LatestRowState();
}

class _LatestRowState extends State<_LatestRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final def = widget.def;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () =>
              context.go(articlePath(IslamicArticles.bySlug(def.views)!)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < 620;
                final thumbW = narrow ? 88 : 150;
                final thumbH = narrow ? 74 : 110;
                final titleSize = narrow ? 16.0 : 19.0;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: thumbW.toDouble(),
                        height: thumbH.toDouble(),
                        child: Image.asset(
                          def.imageAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (_, err, stack) =>
                              Container(color: const Color(0xFFDCE4DD)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: def.categoryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              def.category,
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontFamilyFallback: ['Amiri'],
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                                color: def.categoryText,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            def.title,
                            maxLines: narrow ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                              fontFamilyFallback: ['Amiri'],
                              fontSize: titleSize,
                              height: 1.25,
                              fontWeight: FontWeight.w900,
                              color: FigmaTokens.textHeading,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 15,
                                color: FigmaTokens.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                flex: 2,
                                child: Text(
                                  '${def.minRead} min read',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FigmaTokens.fontFamilyUiSans,
                                    fontFamilyFallback: ['Amiri'],
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: FigmaTokens.textMuted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 18),
                              Icon(
                                Icons.menu_book_outlined,
                                size: 15,
                                color: FigmaTokens.textMuted,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                flex: 2,
                                child: Text(
                                  'Read article',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FigmaTokens.fontFamilyUiSans,
                                    fontFamilyFallback: ['Amiri'],
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: FigmaTokens.textMuted,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _hovered
                                      ? const Color(0xFF0F5132)
                                      : const Color(0xFFF4F8F3),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 17,
                                  color: _hovered
                                      ? Colors.white
                                      : const Color(0xFF0F5132),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// DECORATIVE FOOTER BANNER — MOSQUE SILHOUETTE TAPESTRY
// ═══════════════════════════════════════════════════════════════════════════

class _DecorativeFooterBanner extends StatelessWidget {
  const _DecorativeFooterBanner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99FAF7EF),
                  Color(0x33114A35),
                  Color(0xFF0B3A28),
                ],
                stops: [0.0, 0.12, 0.55],
              ),
            ),
          ),
          Positioned(
            right: 0,
            left: 0,
            bottom: 0,
            top: 0,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xFF0B3A28),
                          Color(0xFF0B3A28),
                          Color(0x000B3A28),
                        ],
                        stops: [0.0, 0.4, 0.75],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Opacity(
                    opacity: 0.10,
                    child: Image.asset(
                      'assets/web_assets/home_page/mosque.png',
                      fit: BoxFit.fitHeight,
                      alignment: Alignment.bottomRight,
                      color: Colors.black,
                      colorBlendMode: BlendMode.srcIn,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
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

Color _catBg(String c) => switch (c) {
  'Aqeedah' || 'Akhlaq' => const Color(0xFFF8EED8),
  'Seerah' || 'Islamic History' => const Color(0xFFFBE8D2),
  'Contemporary Issues' => const Color(0xFFEFE5F2),
  _ => const Color(0xFFE8F0E9),
};

Color _catFg(String c) => switch (c) {
  'Aqeedah' || 'Akhlaq' => const Color(0xFF8A6A1C),
  'Seerah' || 'Islamic History' => const Color(0xFF915A1E),
  'Contemporary Issues' => const Color(0xFF5B3579),
  _ => const Color(0xFF205B37),
};
