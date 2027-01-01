// lib/web/widgets/web_footer.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Site-wide footer
//
// Deep-emerald 4-column footer matching the redesign reference:
//   1. Brand + tagline + 5 social icons (YT / IG / FB / X / WhatsApp)
//   2. Quick Links (Home, Quran, Hadith, Islamic Studies, Charity, Tools)
//   3. Support       (About Us, Contact Us, Privacy, Terms, Help & FAQ)
//   4. Our Mission   (mission paragraph + social)
//
// Bottom row: copyright + "A step towards a brighter Ummah \u2661" tagline.
// All internal links navigate via the router.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/web_editorial_tokens.dart';
import '../pages/about_page.dart' show AboutPage;
import 'web_animations.dart';
import 'web_widgets.dart' show HoverLift, webRailWidth;
import '../web_router.dart' show WebRoutes;

typedef _E = WebEditorialTokens;

class WebFooter extends StatelessWidget {
  const WebFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _E.footerBackground,
      child: Stack(
        children: [
          Positioned.fill(
            child: GeometricPattern(color: _E.softGold.withValues(alpha: 0.05)),
          ),
          // Fine gold separator along the top edge.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 1.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _E.gold.withValues(alpha: 0),
                    _E.gold.withValues(alpha: 0.85),
                    _E.gold.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            left: false,
            right: false,
            bottom: false,
            child: Padding(
              // 84 at the bottom (was 24 plus a blank 72px strip on some
              // pages): the floating Ask AI button never covers the last
              // line, and there is no empty band below the footer.
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 84),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: webRailWidth(context)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 960;
                          if (!wide) return _buildStacked(context);
                          return _buildColumns(context);
                        },
                      ),
                      const SizedBox(height: 32),
                      Divider(color: _E.footerLine),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final copyright = InkWell(
                            onTap: () async {
                              final uri = Uri.https(
                                'www.askwebsolutions.com',
                                '/',
                              );
                              try {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.platformDefault,
                                  webOnlyWindowName: '_blank',
                                );
                              } catch (_) {
                                await launchUrl(
                                  Uri.parse('https://www.askwebsolutions.com/'),
                                  webOnlyWindowName: '_blank',
                                );
                              }
                            },
                            borderRadius: BorderRadius.circular(4),
                            child: Text(
                              '© ${DateTime.now().year} Ask Iman. All rights reserved.',
                              style: TextStyle(
                                fontFamily: _E.fontUiSans,
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          );
                          final brighter = Text(
                            'A step towards a brighter Ummah \u2661',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontFamily: _E.fontUiSans,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _E.softGold.withValues(alpha: 0.9),
                            ),
                          );
                          if (constraints.maxWidth < 560) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                copyright,
                                const SizedBox(height: 10),
                                brighter,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: copyright),
                              brighter,
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColumns(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: ScrollReveal(
            delay: Duration.zero,
            child: _brandBlock(context),
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          flex: 3,
          child: ScrollReveal(
            delay: const Duration(milliseconds: 80),
            child: _linkColumn('Quick Links', _quickLinks, context),
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          flex: 3,
          child: ScrollReveal(
            delay: const Duration(milliseconds: 160),
            child: _linkColumn('Support', _supportLinks, context),
          ),
        ),
        const SizedBox(width: 28),
        Expanded(
          flex: 5,
          child: ScrollReveal(
            delay: const Duration(milliseconds: 240),
            child: _missionBlock(context),
          ),
        ),
      ],
    );
  }

  Widget _buildStacked(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _brandBlock(context),
        const SizedBox(height: 28),
        _linkColumn('Quick Links', _quickLinks, context),
        const SizedBox(height: 24),
        _linkColumn('Support', _supportLinks, context),
        const SizedBox(height: 28),
        _missionBlock(context),
      ],
    );
  }

  // ── Column 1: Brand + tagline + socials ─────────────────────────────────
  Widget _brandBlock(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/applogo.png',
              height: 32,
              width: 32,
              errorBuilder: (_, err, stack) =>
                  const Icon(Icons.mosque_rounded, color: _E.gold, size: 28),
            ),
            const SizedBox(width: 10),
            const Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Ask ',
                    style: TextStyle(
                      fontFamily: _E.fontDisplaySerif,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: _E.gold,
                    ),
                  ),
                  TextSpan(
                    text: 'Iman',
                    style: TextStyle(
                      fontFamily: _E.fontDisplaySerif,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Quran \u00b7 Knowledge \u00b7 Practice \u00b7 A Better You',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 11.5,
            color: _E.softGold.withValues(alpha: 0.7),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'A platform to help you read, learn, practice and live Islam with ease, beauty and authenticity.',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 13,
            height: 1.6,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            _socialIcon(Icons.smart_display_rounded),
            const SizedBox(width: 8),
            _socialIcon(Icons.camera_alt_outlined),
            const SizedBox(width: 8),
            _socialIcon(Icons.facebook_rounded),
            const SizedBox(width: 8),
            _socialIcon(Icons.close_rounded),
            const SizedBox(width: 8),
            _socialIcon(Icons.chat_rounded),
          ],
        ),
      ],
    );
  }

  Widget _socialIcon(IconData icon) {
    return HoverLift(
      lift: 1.08,
      glowColor: _E.gold,
      glowBlur: 12,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Icon(icon, color: _E.softGold, size: 16),
      ),
    );
  }

  // ── Reference link sets ─────────────────────────────────────────────────
  static const List<({String label, String route})> _quickLinks = [
    (label: 'Home', route: '/'),
    (label: 'Quran', route: WebRoutes.quran),
    (label: 'Hadith', route: '${WebRoutes.quran}/hadith'),
    (label: 'Islamic Studies', route: WebRoutes.islamicStudies),
    (label: 'Community', route: WebRoutes.community),
    (label: 'Charity', route: WebRoutes.charity),
    (label: 'Islamic Tools', route: WebRoutes.calendarTools),
  ];

  static const List<({String label, String route})> _supportLinks = [
    (label: 'About Us', route: WebRoutes.about),
    (label: 'Contact Us', route: '${WebRoutes.about}#contact'),
    (label: 'Privacy Policy', route: WebRoutes.privacy),
    (label: 'Terms of Service', route: WebRoutes.terms),
    (label: 'Help & FAQ', route: WebRoutes.help),
  ];

  /// Navigates to a footer link, scrolling to the anchor when the route
  /// carries a `#fragment` (e.g. `/about#contact`).
  void _navigate(BuildContext context, ({String label, String route}) link) {
    final parts = link.route.split('#');
    final base = parts.first;
    final anchor = parts.length > 1 ? parts[1] : null;
    context.go(base);
    if (anchor != 'contact') return;
    Future.delayed(const Duration(milliseconds: 400), () {
      final ctx = AboutPage.contactKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          alignment: 0.2,
        );
      }
    });
  }

  Widget _linkColumn(
    String title,
    List<({String label, String route})> links,
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        for (final l in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () => _navigate(context, l),
              borderRadius: BorderRadius.circular(6),
              child: Text(
                l.label,
                style: TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.65),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ── Column 4: Our Mission ───────────────────────────────────────────────
  Widget _missionBlock(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Our Mission',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'To make authentic Islamic knowledge accessible to everyone and help build a better, more conscious Muslim Ummah.',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 13,
            height: 1.7,
            color: Colors.white.withValues(alpha: 0.68),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_city_outlined,
                      color: _E.gold.withValues(alpha: 0.9),
                      size: 22,
                    ),
                    const Spacer(),
                    Icon(
                      Icons.mosque_rounded,
                      color: Colors.white.withValues(alpha: 0.4),
                      size: 24,
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.mosque_outlined,
                      color: Colors.white.withValues(alpha: 0.25),
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
