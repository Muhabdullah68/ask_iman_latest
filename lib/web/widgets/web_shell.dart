// lib/web/widgets/web_shell.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Shared page shell
//
// Fixed sticky top navbar + scrollable page body + optional mobile drawer.
// Each route renders its page inside this shell so the site chrome stays
// consistent across every page. The site footer is NOT pinned here — it lives
// at the bottom of each page's own scrollable content (see WebPageScaffold and
// the per-page sticky-footer wrappers) so it only appears once the user scrolls
// to the end of the page.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/figma_tokens.dart';
import 'web_navbar.dart';
import '../web_router.dart' show WebRoutes;
import 'ask_ai_panel.dart';

bool _hideAskAi(String path) =>
    path == WebRoutes.askAi ||
    path == WebRoutes.signIn ||
    path == WebRoutes.signUp ||
    path == WebRoutes.adminDashboard;

class WebShell extends StatelessWidget {
  final Widget child;
  final bool wideBackground;

  const WebShell({super.key, required this.child, this.wideBackground = false});

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    return Scaffold(
      backgroundColor: wideBackground
          ? FigmaTokens.brandDeepGreen
          : Theme.of(context).scaffoldBackgroundColor,
      endDrawer: const WebNavDrawer(),
      body: Stack(
        children: [
          Column(
            children: [
              WebNavbar(currentPath: path),
              Expanded(child: child),
            ],
          ),
          // Ask AI is one tap away on every page except its own and the
          // sign-in flow. On the Quran pages it sits above the audio bar.
          if (!_hideAskAi(path))
            Positioned(
              right: 20,
              bottom: path.startsWith(WebRoutes.quran) ? 96 : 20,
              child: const SafeArea(child: AskAiLauncher()),
            ),
        ],
      ),
    );
  }
}
