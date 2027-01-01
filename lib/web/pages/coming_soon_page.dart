// lib/web/pages/coming_soon_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE: page-not-found (404).
//
// The old "Under Construction" placeholder is retired: every feature it stood
// in for now has a real page, and /coming-soon redirects home.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/figma_tokens.dart';
import '../web_router.dart' show WebRoutes;
import '../widgets/web_widgets.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final links = <({String label, String route})>[
      (label: 'Home', route: WebRoutes.home),
      (label: 'Quran', route: WebRoutes.quran),
      (label: 'Hadith', route: '${WebRoutes.quran}/hadith'),
      (label: 'Prayer Times', route: WebRoutes.prayerTimes),
      (label: 'Ask AI', route: WebRoutes.askAi),
      (label: 'Help & FAQ', route: WebRoutes.help),
    ];
    return WebPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 32),
            decoration: BoxDecoration(
              gradient: figma.heroGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Text(
                  '404',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: figma.accentGoldAmber,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Page not found',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: figma.textHeading,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The link may be old or mistyped. Try one of these:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 14.5,
                    color: figma.textBody,
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final l in links)
                      WebButton(
                        label: l.label,
                        outlined: l.route != WebRoutes.home,
                        onPressed: () => context.go(l.route),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
