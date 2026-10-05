// lib/web/widgets/web_navbar.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Sticky top navigation bar
//
// Cream/ivory surface bar that turns to a tinted glass on scroll. Renders the
// 7 primary site links (per redesign reference), an inline "Coming Soon" pill
// for Ask AI, search and language (globe) icons, and a rounded emerald
// "Login / Sign Up" CTA pill.
// Collapses into a drawer on mobile/tablet viewports.
// Logo stays 100% identical to the current Ask Iman brand mark.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/web_editorial_tokens.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/providers/locale_provider.dart';
import '../web_firebase.dart' show webAuthStateChanges;
import '../web_router.dart' show WebRoutes;

typedef _E = WebEditorialTokens;

class WebNavbar extends StatelessWidget {
  final String currentPath;

  const WebNavbar({super.key, required this.currentPath});

  @override
  Widget build(BuildContext context) {
    return const _NavbarInner();
  }
}

class _NavbarInner extends StatelessWidget {
  const _NavbarInner();

  static const List<({String label, String route, String? comingSoon})> _links =
      [
        (label: 'Home', route: '/', comingSoon: null),
        (label: 'Quran', route: WebRoutes.quran, comingSoon: null),
        (label: 'Hadith', route: '${WebRoutes.quran}/hadith', comingSoon: null),
        (label: 'Islamic Studies', route: '/coming-soon', comingSoon: null),
        (label: 'Tools', route: WebRoutes.calendarTools, comingSoon: null),
        (label: 'Charity', route: WebRoutes.charity, comingSoon: null),
        (label: 'Ask AI', route: '/coming-soon', comingSoon: 'Coming Soon'),
      ];

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();

    final barColor = _E.navbarBackground;

    return Material(
          color: barColor,
          elevation: 2,
          shadowColor: Colors.black12,
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: _E.gold.withValues(alpha: 0.18),
                  width: 1,
                ),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                if (w < 900) return _buildMobile(context, path, localeProvider);
                if (w < 1180) {
                  return _buildCompact(
                    context,
                    path,
                    themeProvider,
                    localeProvider,
                  );
                }
                return _buildDesktop(
                  context,
                  path,
                  themeProvider,
                  localeProvider,
                );
              },
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, curve: Curves.easeOut)
        .slideY(begin: -0.08, end: 0, duration: 400.ms, curve: Curves.easeOut);
  }

  // ── Desktop (≥1180) — full chrome ───────────────────────────────────────
  Widget _buildDesktop(
    BuildContext context,
    String path,
    ThemeProvider themeProvider,
    LocaleProvider localeProvider,
  ) {
    return Row(
      children: [
        Flexible(child: _BrandLogo(onTap: () => context.go('/'))),
        const SizedBox(width: 36),
        Expanded(
          // Horizontally scrollable so the link strip can never overflow the
          // bar when the available width shrinks (or a fallback font is wider
          // than expected).
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final l in _links)
                  _NavLink(
                    label: l.label,
                    route: l.route,
                    currentPath: path,
                    comingSoon: l.comingSoon,
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Search',
          onPressed: () => context.go('/search'),
          icon: const Icon(Icons.search_rounded, color: _E.ink, size: 22),
        ),
        const SizedBox(width: 4),
        _GlobeLangSwitcher(localeProvider: localeProvider),
        const SizedBox(width: 4),
        _ThemeButton(themeProvider: themeProvider),
        const SizedBox(width: 8),
        _AuthArea(),
      ],
    );
  }

  // ── Compact (900–1179) — logo + scrollable links + search + menu ──────
  Widget _buildCompact(
    BuildContext context,
    String path,
    ThemeProvider themeProvider,
    LocaleProvider localeProvider,
  ) {
    return Row(
      children: [
        Flexible(child: _BrandLogo(onTap: () => context.go('/'))),
        const SizedBox(width: 18),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final l in _links)
                  _NavLink(
                    label: l.label,
                    route: l.route,
                    currentPath: path,
                    compact: true,
                    comingSoon: l.comingSoon,
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: () => context.go('/search'),
          icon: const Icon(Icons.search_rounded, color: _E.ink),
        ),
        Consumer<ThemeProvider>(
          builder: (_, tp, _) => _ThemeButton(themeProvider: tp),
        ),
        IconButton(
          icon: const Icon(Icons.menu_rounded, color: _E.ink),
          onPressed: () => _openDrawer(context),
        ),
      ],
    );
  }

  // ── Mobile / tablet (<900) ──────────────────────────────────────────────
  Widget _buildMobile(
    BuildContext context,
    String path,
    LocaleProvider localeProvider,
  ) {
    return LayoutBuilder(
      builder: (context, c) => Row(
        children: [
          // The tagline is the widest part of the lockup. Below ~460px there is
          // not enough room for it beside the language, theme and menu
          // controls, so narrow viewports keep only the wordmark.
          Flexible(
            child: _BrandLogo(
              onTap: () => context.go('/'),
              showTagline: c.maxWidth >= 460,
            ),
          ),
          const Spacer(),
          _GlobeLangSwitcher(localeProvider: localeProvider),
          const SizedBox(width: 2),
          Consumer<ThemeProvider>(
            builder: (_, tp, _) => _ThemeButton(themeProvider: tp),
          ),
          IconButton(
            icon: const Icon(Icons.menu_rounded, color: _E.ink),
            onPressed: () => _openDrawer(context),
          ),
        ],
      ),
    );
  }

  void _openDrawer(BuildContext context) {
    Scaffold.of(context).openEndDrawer();
  }
}

// ── Brand logo (unchanged) ─────────────────────────────────────────────────
class _BrandLogo extends StatelessWidget {
  final VoidCallback onTap;

  /// The tagline is the widest thing in the wordmark (~220px). At 360px it no
  /// longer fits beside the language, theme and menu controls, so narrow
  /// viewports drop it rather than overflow.
  final bool showTagline;

  const _BrandLogo({required this.onTap, this.showTagline = true});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/applogo.png',
              height: 40,
              width: 40,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.mosque_rounded, color: _E.gold, size: 34),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Ask ',
                          style: TextStyle(
                            fontFamily: _E.fontDisplaySerif,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: _E.primaryGreen,
                            letterSpacing: 0.4,
                          ),
                        ),
                        TextSpan(
                          text: 'Iman',
                          style: TextStyle(
                            fontFamily: _E.fontDisplaySerif,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: _E.gold,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showTagline) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Quran · Knowledge · Practice · A Better You',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: _E.fontUiSans,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: _E.gold,
                        letterSpacing: 0.15,
                      ),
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

// ── Nav link ───────────────────────────────────────────────────────────────
class _NavLink extends StatefulWidget {
  final String label;
  final String route;
  final String currentPath;
  final bool compact;
  final String? comingSoon;

  const _NavLink({
    required this.label,
    required this.route,
    required this.currentPath,
    this.compact = false,
    this.comingSoon,
  });

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.route == '/'
        ? widget.currentPath == '/'
        : widget.currentPath.startsWith(widget.route);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 2 : 4),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: InkWell(
          onTap: () => context.go(widget.route),
          borderRadius: BorderRadius.circular(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.compact ? 10 : 13,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? _E.primaryGreen.withValues(alpha: 0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontFamily: _E.fontUiSans,
                    fontSize: widget.compact ? 13.5 : 14.5,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active
                        ? _E.primaryGreen
                        : _hovered
                        ? _E.primaryGreen
                        : _E.ink.withValues(alpha: 0.85),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.label),
                      if (widget.comingSoon != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _E.gold,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _E.gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            widget.comingSoon!,
                            style: const TextStyle(
                              fontFamily: _E.fontUiSans,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                              color: _E.gold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                height: 2.5,
                width: active ? (widget.compact ? 20 : 24) : 0,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_E.primaryGreen, _E.gold]),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Globe language switcher ────────────────────────────────────────────────
class _GlobeLangSwitcher extends StatelessWidget {
  final LocaleProvider localeProvider;
  const _GlobeLangSwitcher({required this.localeProvider});

  static const _langs = [
    (code: 'en', label: 'English'),
    (code: 'ur', label: 'اردو'),
    (code: 'ps', label: 'پڑنتو'),
  ];

  @override
  Widget build(BuildContext context) {
    final current = localeProvider.locale.languageCode;
    return PopupMenuButton<String>(
      offset: const Offset(0, 44),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (code) => localeProvider.setLocale(Locale(code)),
      itemBuilder: (_) => [
        for (final l in _langs)
          PopupMenuItem(
            value: l.code,
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text(
                    l.label,
                    style: TextStyle(
                      fontFamily: _E.fontUiSans,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: l.code == current ? _E.primaryGreen : _E.ink,
                    ),
                  ),
                ),
                if (l.code == current)
                  const Icon(Icons.check_rounded, size: 16, color: _E.gold),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: _E.primaryGreen.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _E.primaryGreen.withValues(alpha: 0.15)),
        ),
        child: const Icon(
          Icons.public_rounded,
          color: _E.primaryGreen,
          size: 20,
        ),
      ),
    );
  }
}

// ── Theme button ───────────────────────────────────────────────────────────
class _ThemeButton extends StatelessWidget {
  final ThemeProvider themeProvider;
  const _ThemeButton({required this.themeProvider});

  @override
  Widget build(BuildContext context) {
    final isDark = themeProvider.isDarkMode;
    return IconButton(
      onPressed: themeProvider.toggleTheme,
      tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      icon: Icon(
        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        color: _E.primaryGreen,
        size: 22,
      ),
    );
  }
}

// ── Auth area + Login/SignUp pill CTA ──────────────────────────────────────
class _AuthArea extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: webAuthStateChanges(),
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) {
          return Material(
            color: _E.primaryGreen,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => context.go(WebRoutes.signUp),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.login_rounded,
                      color: Colors.white,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Login / Sign Up',
                      style: TextStyle(
                        fontFamily: _E.fontUiSans,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final initial = (user.email?.isNotEmpty ?? false)
            ? user.email!.substring(0, 1).toUpperCase()
            : 'U';
        return InkWell(
          onTap: () => context.go(WebRoutes.profile),
          borderRadius: BorderRadius.circular(999),
          child: CircleAvatar(
            radius: 20,
            backgroundColor: _E.gold,
            child: Text(
              initial,
              style: const TextStyle(
                fontFamily: _E.fontUiSans,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Drawer (mobile) ────────────────────────────────────────────────────────
class WebNavDrawer extends StatelessWidget {
  const WebNavDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    return Drawer(
      backgroundColor: _E.navbarBackground,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: _BrandLogo(onTap: _noop),
            ),
            const Divider(color: Color(0xFFE6DDC5), height: 1),
            for (final l in _NavbarInner._links)
              ListTile(
                leading: const Icon(
                  Icons.chevron_right_rounded,
                  color: _E.gold,
                ),
                title: Row(
                  children: [
                    Text(
                      l.label,
                      style: TextStyle(
                        fontFamily: _E.fontUiSans,
                        fontSize: 15,
                        fontWeight: path.startsWith(l.route)
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: path.startsWith(l.route)
                            ? _E.primaryGreen
                            : _E.ink,
                      ),
                    ),
                    if (l.comingSoon != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _E.gold,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l.comingSoon!,
                          style: const TextStyle(
                            fontFamily: _E.fontUiSans,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: _E.gold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  context.go(l.route);
                },
              ),
            const Divider(color: Color(0xFFE6DDC5), height: 1),
            ListTile(
              leading: const Icon(Icons.login_rounded, color: _E.gold),
              title: const Text(
                'Sign In',
                style: TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _E.ink,
                ),
              ),
              onTap: () {
                Navigator.of(context).pop();
                context.go(WebRoutes.signIn);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.person_add_alt_1_rounded,
                color: _E.gold,
              ),
              title: const Text(
                'Join Free',
                style: TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _E.primaryGreen,
                ),
              ),
              onTap: () {
                Navigator.of(context).pop();
                context.go(WebRoutes.signUp);
              },
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: _GlobeLangSwitcher(
                localeProvider: context.watch<LocaleProvider>(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Consumer<ThemeProvider>(
                builder: (_, tp, _) => OutlinedButton.icon(
                  onPressed: tp.toggleTheme,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _E.primaryGreen,
                    side: const BorderSide(color: Color(0xFFBDD3C6)),
                  ),
                  icon: Icon(
                    tp.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    size: 18,
                  ),
                  label: Text(tp.isDarkMode ? 'Light mode' : 'Dark mode'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _noop() {}
}
