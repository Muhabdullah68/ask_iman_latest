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
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/web_editorial_tokens.dart';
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

/// Whether the nav link for [route] should show as active on [path].
///
/// "/" matches only the home page, a route matches itself and its
/// sub-pages, and the most specific link wins, so "/quran/hadith" lights up
/// Hadith but not Quran.
bool navLinkActive(String route, String path) {
  bool matches(String r) =>
      r == '/' ? path == '/' : (path == r || path.startsWith('$r/'));
  if (!matches(route)) return false;
  return !_NavbarInner._links.any(
    (l) => l.route.length > route.length && matches(l.route),
  );
}

class _NavbarInner extends StatelessWidget {
  const _NavbarInner();

  static const List<({String label, String route, String? comingSoon})> _links =
      [
        (label: 'Home', route: '/', comingSoon: null),
        (label: 'Quran', route: WebRoutes.quran, comingSoon: null),
        (label: 'Hadith', route: '${WebRoutes.quran}/hadith', comingSoon: null),
        (
          label: 'Islamic Studies',
          route: WebRoutes.islamicStudies,
          comingSoon: null,
        ),
        (label: 'Tools', route: WebRoutes.calendarTools, comingSoon: null),
        (label: 'Charity', route: WebRoutes.charity, comingSoon: null),
        (label: 'Community', route: WebRoutes.community, comingSoon: null),
      ];

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;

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
                // Layout is chosen from the width the links actually need
                // (measured with the real font), not fixed breakpoints, so
                // links can never slide under the Sign In / Sign Up buttons
                // or get clipped (Community used to be cut off at ~1200px).
                final w = constraints.maxWidth;
                final full = _linksWidth(compact: false);
                final tight = _linksWidth(compact: true);
                final logoWide = _logoWidth(tagline: true);
                final logoNarrow = _logoWidth(tagline: false);
                final auth = _authWidth();
                if (w >= logoWide + 36 + full + auth) {
                  return _buildDesktop(context, path, tagline: true);
                }
                if (w >= logoNarrow + 20 + full + auth) {
                  return _buildDesktop(context, path, tagline: false);
                }
                if (w >= logoNarrow + 18 + tight + 56) {
                  return _buildCompact(context, path);
                }
                return _buildMobile(context, path);
              },
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 400.ms, curve: Curves.easeOut)
        .slideY(begin: -0.08, end: 0, duration: 400.ms, curve: Curves.easeOut);
  }

  static double _textWidth(
    String text,
    String family,
    double size,
    FontWeight weight, {
    double letterSpacing = 0,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: family,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: letterSpacing,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final w = tp.width;
    tp.dispose();
    return w;
  }

  /// Logo lockup: 40px mark + 10px gap + wordmark (or tagline, if wider),
  /// plus its 4px padding each side.
  static double _logoWidth({required bool tagline}) {
    final word = _textWidth(
      'Ask Iman',
      _E.fontDisplaySerif,
      22,
      FontWeight.w900,
      letterSpacing: 0.4,
    );
    final tag = tagline
        ? _textWidth(
            _kTagline,
            _E.fontUiSans,
            9.5,
            FontWeight.w500,
            letterSpacing: 0.15,
          )
        : 0.0;
    return (58 + (word > tag ? word : tag)) * 1.06;
  }

  /// Signed-out auth area: Sign In pill (18px padding, 17px icon, 8px gap),
  /// 10px gap, Sign Up pill (20px padding). Wider than the signed-in avatar
  /// menu, so it is the width to reserve.
  static double _authWidth() {
    final signIn = _textWidth('Sign In', _E.fontUiSans, 13.5, FontWeight.w800);
    final signUp = _textWidth('Sign Up', _E.fontUiSans, 13.5, FontWeight.w800);
    return (36 + 25 + signIn + 10 + 40 + 25 + signUp) * 1.06 + 8;
  }

  /// Width of the whole link strip: text measured in the link font plus
  /// each link's padding (outer 4/2 + inner 13/10 per side) and a 6%
  /// safety margin for font fallback.
  static double _linksWidth({required bool compact}) {
    var total = 0.0;
    for (final l in _links) {
      final tp = TextPainter(
        text: TextSpan(
          text: l.label,
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: compact ? 13.5 : 14.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      total += tp.width + (compact ? 24 : 34);
      tp.dispose();
    }
    return total * 1.06;
  }

  // ── Desktop: logo, every link, Sign In / Sign Up ─────────────────────────
  Widget _buildDesktop(
    BuildContext context,
    String path, {
    required bool tagline,
  }) {
    return Row(
      children: [
        // Natural width, not Flexible: a Flexible logo beside the Expanded
        // link strip split the spare space 50/50, so the links only got
        // half the room they needed and Community was clipped. The layout
        // choice above already guarantees everything fits.
        _BrandLogo(onTap: () => context.go('/'), showTagline: tagline),
        SizedBox(width: tagline ? 36 : 20),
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
        _AuthArea(),
      ],
    );
  }

  // ── Compact: logo + links + menu (account actions move to the menu) ────
  Widget _buildCompact(BuildContext context, String path) {
    return Row(
      children: [
        _BrandLogo(onTap: () => context.go('/'), showTagline: false),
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
          icon: const Icon(Icons.menu_rounded, color: _E.ink),
          onPressed: () => _openDrawer(context),
        ),
      ],
    );
  }

  // ── Mobile / tablet (<900) ──────────────────────────────────────────────
  Widget _buildMobile(BuildContext context, String path) {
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
const String _kTagline = 'Quran · Knowledge · Practice · A Better You';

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
                      _kTagline,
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
    final active = navLinkActive(widget.route, widget.currentPath);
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
                              color: _E.ink,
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

// ── Auth area + Login/SignUp pill CTA ──────────────────────────────────────
class _AuthArea extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: webAuthStateChanges(),
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: _E.primaryGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => context.go(WebRoutes.signIn),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.login_rounded,
                          color: _E.primaryGreen,
                          size: 17,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Sign In',
                          style: TextStyle(
                            fontFamily: _E.fontUiSans,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: _E.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: _E.primaryGreen,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => context.go(WebRoutes.signUp),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_add_alt_1_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Sign Up',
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
              ),
            ],
          );
        }

        final initial = (user.email?.isNotEmpty ?? false)
            ? user.email!.substring(0, 1).toUpperCase()
            : 'U';
        return PopupMenuButton<_ProfileMenuAction>(
          tooltip: 'Profile',
          position: PopupMenuPosition.under,
          offset: const Offset(0, 10),
          color: const Color(0xFFFFFFFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE6DDC5)),
          ),
          onSelected: (action) {
            switch (action) {
              case _ProfileMenuAction.profile:
                context.go(WebRoutes.profile);
              case _ProfileMenuAction.charity:
                context.go(WebRoutes.charity);
              case _ProfileMenuAction.signOut:
                FirebaseAuth.instance.signOut();
                context.go(WebRoutes.home);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _ProfileMenuAction.profile,
              height: 46,
              child: _ProfileMenuItem(
                icon: Icons.person_outline_rounded,
                label: 'My Profile',
              ),
            ),
            PopupMenuItem(
              value: _ProfileMenuAction.charity,
              height: 46,
              child: _ProfileMenuItem(
                icon: Icons.volunteer_activism_outlined,
                label: 'My Charity',
              ),
            ),
            PopupMenuDivider(),
            PopupMenuItem(
              value: _ProfileMenuAction.signOut,
              height: 46,
              child: _ProfileMenuItem(
                icon: Icons.logout_rounded,
                label: 'Sign Out',
                danger: true,
              ),
            ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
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
              const SizedBox(width: 6),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _E.ink,
              ),
            ],
          ),
        );
      },
    );
  }
}

enum _ProfileMenuAction { profile, charity, signOut }

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool danger;
  const _ProfileMenuItem({
    required this.icon,
    required this.label,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final ink = danger ? const Color(0xFFB4382E) : _E.ink;
    return Row(
      children: [
        Icon(icon, size: 20, color: ink),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
      ],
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
                        fontWeight: navLinkActive(l.route, path)
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: navLinkActive(l.route, path)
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
                            color: _E.ink,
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
            StreamBuilder<User?>(
              stream: webAuthStateChanges(),
              builder: (context, snap) {
                if (snap.data == null) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.login_rounded,
                          color: _E.gold,
                        ),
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
                    ],
                  );
                }
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.person_outline_rounded,
                        color: _E.gold,
                      ),
                      title: const Text(
                        'My Profile',
                        style: TextStyle(
                          fontFamily: _E.fontUiSans,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _E.primaryGreen,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        context.go(WebRoutes.profile);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.logout_rounded, color: _E.gold),
                      title: const Text(
                        'Sign Out',
                        style: TextStyle(
                          fontFamily: _E.fontUiSans,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _E.ink,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        FirebaseAuth.instance.signOut();
                        context.go(WebRoutes.home);
                      },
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

  static void _noop() {}
}
