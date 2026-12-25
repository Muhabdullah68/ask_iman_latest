// lib/web/pages/community_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — PAGE 4 · COMMUNITY & CHARITY
//
// Web-native community experience: the shared Community screen (compact
// header, pinned tabs for Streaks, Classes, Family & Friends, Groups and
// Charity) on one scroll. The charity sub-page
// gets matching ornament treatment.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../web_firebase.dart' show webAuthStateChanges;
import 'package:go_router/go_router.dart';
import '../../core/theme/figma_tokens.dart';
import '../web_router.dart' show WebRoutes;
import '../widgets/web_animations.dart';
import '../widgets/web_footer.dart';
import '../widgets/web_ornaments.dart';
import '../widgets/web_widgets.dart';
import '../../core/utils/seo_meta.dart';
import '../../features/community/community_screen.dart';
import '../../features/charity/charity_list_screen.dart';

class CommunityPage extends StatelessWidget {
  const CommunityPage({super.key});

  @override
  Widget build(BuildContext context) {
    setPageTitle('Community: Classes, Groups & Charity · Ask Iman');
    return StreamBuilder<User?>(
      stream: webAuthStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: FigmaTokens.accentGoldAmber
            ),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(WebRoutes.signIn);
          });
          return const SizedBox.shrink();
        }
        // The community screen brings its own compact header, which scrolls
        // away with the content. The former 400px hero sat above it and left
        // the tabs a narrow strip on laptop screens.
        return const CommunityScreen(embedded: true);
      },
    );
  }
}



/// Charity sub-page — full charity campaign list with footer.
class CharityPage extends StatelessWidget {
  const CharityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    setPageTitle('Charity: Support the Community · Ask Iman');
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: webScrollPhysics,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: kWebContentMaxWidth,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 32,
                                  vertical: 26,
                                ),
                                decoration: BoxDecoration(
                                  gradient: figma.heroGradient,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        KhatamOrnament(
                                          size: 12,
                                          alpha: 0.9,
                                          strokeWidth: 1.2,
                                          color: figma.accentGoldAmber,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'SADAQAH · ZAKAT · RELIEF',
                                          style: TextStyle(
                                            fontFamily:
                                                FigmaTokens.fontFamilyUiSans,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 2.2,
                                            color: figma.accentGoldAmber,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Charity',
                                      style: TextStyle(
                                        fontFamily:
                                            FigmaTokens.fontFamilyDisplaySerif,
                                        fontSize: 30,
                                        fontWeight: FontWeight.w900,
                                        color: FigmaTokens.textHeading,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Support active campaigns, mosques and relief projects.',
                                      style: TextStyle(
                                        fontFamily:
                                            FigmaTokens.fontFamilyUiSans,
                                        fontSize: 14,
                                        color: figma.textBody,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    const GoldRule(
                                      height: 1.5,
                                      alpha: 0.35,
                                      khatamSize: 18,
                                    ),
                                  ],
                                ),
                              ),
                              // `embedded: true` renders the campaign lists as
                              // inline (shrink-wrapped) blocks, so this page's
                              // SingleChildScrollView is the only vertical
                              // scroller — no nested scrollbars to trap the
                              // mouse or touch.
                              const CharityListScreen(
                                showScaffold: false,
                                embedded: true,
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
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
      ],
    );
  }
}
