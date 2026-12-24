// lib/web/pages/home_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — PAGE 1 · HOME (EDITORIAL)
//
// Faithful recreation of the homepage reconstruction spec in lib/changes.txt
// (the JSON `sections` block) using the spec's EXACT editorial tokens:
// warm ivory #F6F1E6, emerald #064D35, gold #B8923C, radius 12/24, serif
// display (Cormorant Garamond) + neutral UI sans (Inter) + Amiri Arabic.
//
// Sections (per the JSON):
//   1. Hero            — split composition: cream panel (~56%) + mosque photo
//                        with feathered blend; Al-Anbiya 21:107 verse card
//   2. Platform        — eyebrow + two-tone heading + 4x2 feature grid
//   3. Quran spotlight — rehal photo + two-tone heading + scalloped Baqarah
//                        plaque (#06452F, double gold border)
//   4. Tools           — 4 useful Islamic tools tiles on #F8F5EC
//   5. App banner      — full-bleed deep-emerald band with phone mockups
//   6. Stats + newsletter on #F6F2E8 with the rgba-white card
// Navbar (web_navbar.dart) and footer (web_footer.dart) carry the same tokens.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';
import '../../core/theme/web_editorial_tokens.dart';
import '../widgets/web_widgets.dart';
import '../widgets/web_animations.dart';
import '../widgets/web_ornaments.dart';
import '../widgets/web_tilt3d.dart';
import '../web_router.dart' show WebRoutes;

typedef _E = WebEditorialTokens;

// ── Asset path constants (one source of truth) ─────────────────────────────
class _A {
  static const String base = 'assets/web_assets/home_page';
  static const String mosque = '$base/arabic_Entrance.png';
  static const String quran = '$base/quran.png';
  static const String mosqueBacking = '$base/mosque.png';
  static const String treeBranch = '$base/tree_branch.png';
  static const String trees = '$base/trees.png';
  static const String lantern = '$base/lanten.png';
  static const String arabicDeco = '$base/arabic_dacoration.png';
  static const String flower = '$base/flower.png';
  static const String mobileScreens = '$base/mobile_screens.png';
}

// Top-level section band (rounded editorial panel with the spec's cards).
class _Band extends StatelessWidget {
  final Color color;
  final Widget child;
  final List<Widget>? backgroundDecorations;
  final EdgeInsetsGeometry padding;

  const _Band({
    required this.color,
    required this.child,
    this.backgroundDecorations,
    this.padding = const EdgeInsets.symmetric(vertical: 64, horizontal: 48),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(_E.radiusLarge),
        border: Border.all(color: _E.cardBorder),
      ),
      child: Stack(
        clipBehavior: Clip.antiAlias,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _KhatamLatticePainter(
                    tile: MediaQuery.sizeOf(context).width < 600 ? 108 : 132,
                    goldAlpha: 0.038,
                    emeraldAlpha: 0.022,
                  ),
                ),
              ),
            ),
          ),
          // The decorative image layers use Opacity, which forces an offscreen
          // buffer per layer. Isolating them behind one RepaintBoundary means
          // they rasterize once instead of on every scroll frame.
          if (backgroundDecorations != null)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: backgroundDecorations!,
                  ),
                ),
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Seamless tiling Islamic khatam (8-point star) lattice with interlocking
/// crosses at the tile joins. Pure vector, so it stays crisp at any viewport
/// and adds no asset weight. Painted behind each band to give the page an
/// Arabic-geometry surface instead of a flat fill.
class _KhatamLatticePainter extends CustomPainter {
  const _KhatamLatticePainter({
    required this.tile,
    required this.goldAlpha,
    required this.emeraldAlpha,
  });

  final double tile;
  final double goldAlpha;
  final double emeraldAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    if (tile <= 0 || size.isEmpty) return;

    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _E.gold.withValues(alpha: goldAlpha);
    final emerald = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _E.emerald.withValues(alpha: emeraldAlpha);

    final outer = tile * 0.26;
    final inner = outer * 0.541;
    final arm = tile * 0.055;
    final rows = (size.height / tile).ceil() + 1;
    final cols = (size.width / tile).ceil() + 1;

    for (var row = 0; row < rows; row++) {
      final dy = row * tile;
      // Alternate rows shift by half a tile so the crosses interlock.
      final shift = row.isOdd ? tile / 2 : 0.0;
      for (var col = 0; col < cols; col++) {
        final c = Offset(shift + col * tile, dy);

        // Khatam star as an {8/3} star polygon: eight outer points with
        // concave notches between them.
        final star = Path();
        for (var i = 0; i < 16; i++) {
          final angle = i * math.pi / 8 - math.pi / 2;
          final radius = i.isEven ? outer : inner;
          final p = Offset(
            c.dx + radius * math.cos(angle),
            c.dy + radius * math.sin(angle),
          );
          if (i == 0) {
            star.moveTo(p.dx, p.dy);
          } else {
            star.lineTo(p.dx, p.dy);
          }
        }
        star.close();
        canvas.drawPath(star, gold);

        // Interlocking cross on the tile join.
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - arm, c.dy)
            ..lineTo(c.dx + arm, c.dy)
            ..moveTo(c.dx, c.dy - arm)
            ..lineTo(c.dx, c.dy + arm),
          emerald,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KhatamLatticePainter oldDelegate) =>
      oldDelegate.tile != tile ||
      oldDelegate.goldAlpha != goldAlpha ||
      oldDelegate.emeraldAlpha != emeraldAlpha;
}

// Content-width guard used by every non-Hero section so the site reads as a
// proper editorial website (full-bleed decorative bands but inner content
// pinned to a canonical max-width and horizontally centered).
class _ContentRails extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const _ContentRails({required this.child, this.maxWidth = 1240});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const double _siteMax = 1240;

  @override
  Widget build(BuildContext context) {
    return WebPageScaffold(
      backgroundColor: _E.pageBackground,
      top: const _HeroSection(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          _ContentRails(
            maxWidth: _siteMax,
            child: const ScrollReveal(
              delay: Duration(milliseconds: 60),
              duration: Duration(milliseconds: 600),
              slideOffset: Offset(0, 24),
              scrollTriggered: true,
              child: _PlatformSection(),
            ),
          ),
          const SizedBox(height: 24),
          _ContentRails(
            maxWidth: _siteMax,
            child: const ScrollReveal(
              delay: Duration(milliseconds: 120),
              duration: Duration(milliseconds: 600),
              slideOffset: Offset(0, 24),
              scrollTriggered: true,
              child: _QuranSpotlightSection(),
            ),
          ),
          const SizedBox(height: 24),
          _ContentRails(
            maxWidth: _siteMax,
            child: const ScrollReveal(
              delay: Duration(milliseconds: 180),
              duration: Duration(milliseconds: 600),
              slideOffset: Offset(0, 24),
              scrollTriggered: true,
              child: _ToolsSection(),
            ),
          ),
          const SizedBox(height: 24),
          _ContentRails(
            maxWidth: _siteMax,
            child: const ScrollReveal(
              delay: Duration(milliseconds: 200),
              duration: Duration(milliseconds: 600),
              slideOffset: Offset(0, 24),
              scrollTriggered: true,
              child: _AppBannerSection(),
            ),
          ),
          const SizedBox(height: 24),
          _ContentRails(
            maxWidth: _siteMax,
            child: const ScrollReveal(
              delay: Duration(milliseconds: 240),
              duration: Duration(milliseconds: 600),
              slideOffset: Offset(0, 24),
              scrollTriggered: true,
              child: _StatsSection(),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
// 1. HERO — full-bleed mosque photo with left-side cream tint overlay
//    Layout (top→bottom, layers from 0→9):
//      0. mosque photo cover (full width)
//      1. left→right horizontal cream-tint gradient bleed (0.0→0.55 coverage)
//      2. faint Arabic calligraphy stencil over the photo-right center
//      3. left-edge hanging lanterns (2 stacked, half off-screen)
//      4. right-edge hanging lanterns (2 stacked, half off-screen)
//      5. bottom-left palm foliage (partially off-screen)
//      6. Al-Anbiya 21:107 verse text w/ soft glow directly over the photo
//      7. left-aligned copy column (welcome → Ask Iman → subtitle → para → CTAs → trusted)
//      8. bottom soft edge: white gradient so hero fades into the next section
// ─────────────────────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  const _HeroSection();

  static const _anbiyaArabic =
      'وَمَا أَرْسَلْنَاكَ إِلَّا رَحْمَةً لِّلْعَالَمِينَ';
  static const _anbiyaTrans =
      '"And We have not sent you, [O Muhammad],\nexcept as a mercy to the worlds."';
  static const _anbiyaRef = '(Al-Anbiya 21:107)';

  // Bismillah: the opening line, in place of earlier placeholder Arabic.
  static const _heroDecorArabic = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final wide = w >= 1080;
        final veryWide = w >= 1600;
        final heroHeight = wide ? (veryWide ? 760.0 : 700.0) : 820.0;
        final headline = veryWide ? 90.0 : (wide ? 84.0 : 64.0);

        return SizedBox(
          width: double.infinity,
          height: heroHeight,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                // ── Layer 0: Mosque courtyard background (mosque.png) ────
                // Laid out 60px taller and drifted down as the page scrolls,
                // so the courtyard reads as sitting behind the copy.
                Positioned(
                  top: -60,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ScrollDepth(
                    factor: 0.3,
                    maxShift: 60,
                    child: Image.asset(
                      _A.mosqueBacking,
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      errorBuilder: (_, __, ___) => Container(
                        color: _E.primaryGreen,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.mosque_rounded,
                          color: _E.softGold,
                          size: 140,
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Layer 1: Left→right cream tint gradient (reveals
                //    mosque.png on the right, fades to cream under copy)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          _E.cream.withValues(alpha: 0.98),
                          _E.cream.withValues(alpha: 0.95),
                          _E.cream.withValues(alpha: 0.82),
                          _E.cream.withValues(alpha: 0.50),
                          _E.cream.withValues(alpha: 0.14),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.26, 0.42, 0.56, 0.70, 0.85],
                      ),
                    ),
                  ),
                ),

                // ── Layer 3: Left-edge hanging lanterns ─────────────────
                Positioned(
                  top: 10,
                  left: -42,
                  child: Image.asset(
                    _A.lantern,
                    height: 158,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                Positioned(
                  top: 138,
                  left: -12,
                  child: Image.asset(
                    _A.lantern,
                    height: 128,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),

                // ── Layer 4: Right-edge hanging lanterns ────────────────
                Positioned(
                  top: 18,
                  right: -46,
                  child: Image.asset(
                    _A.lantern,
                    height: 166,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                Positioned(
                  top: 168,
                  right: -16,
                  child: Image.asset(
                    _A.lantern,
                    height: 130,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),

                // ── Layer 5: Bottom-left palm foliage ───────────────────
                Positioned(
                  left: -30,
                  bottom: -12,
                  child: Opacity(
                    opacity: 0.95,
                    child: Image.asset(
                      _A.treeBranch,
                      width: 180,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  bottom: -6,
                  child: Opacity(
                    opacity: 0.8,
                    child: Transform.flip(
                      flipX: true,
                      child: Image.asset(
                        _A.flower,
                        height: 110,
                        errorBuilder: (_, ___, ____) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),

                // ── Layer 6: Al-Anbiya 21:107 verse card top-right ─────
                if (wide)
                  Positioned(
                    top: 48,
                    right: 48,
                    width: 400,
                    child: _translucentVerseCard(context),
                  ),

                // ── Layer 7: Left copy column ───────────────────────────
                Positioned(
                  left: wide ? 80 : 24,
                  right: wide ? w * 0.46 : 24,
                  top: wide ? 72 : 48,
                  child: _heroCopy(context, headline),
                ),

                // If narrow: show the verse card under the copy (stacks vertically)
                if (!wide)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 28,
                    child: _translucentVerseCard(context),
                  ),

                // ── Layer 8: Bottom soft fade to white ──────────────────
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 80,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            _E.pageBackground.withValues(alpha: 0.82),
                            _E.pageBackground,
                          ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Layer 9: Reflecting-pool ripples on the hero's edge ─
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 64,
                  child: WaterSurface(
                    layers: [
                      WaterLayer(
                        color: _E.gold.withValues(alpha: 0.30),
                        amplitude: 3,
                        wavelength: 340,
                        baseline: 0.42,
                        cycles: 1,
                      ),
                      WaterLayer(
                        color: _E.emerald.withValues(alpha: 0.14),
                        amplitude: 4,
                        wavelength: 460,
                        baseline: 0.62,
                        cycles: -1,
                        phase: 1.3,
                      ),
                      WaterLayer(
                        color: _E.gold.withValues(alpha: 0.16),
                        amplitude: 2.5,
                        wavelength: 250,
                        baseline: 0.82,
                        cycles: 2,
                        phase: 2.1,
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

  // ── Decorative arabic line + copy column ─────────────────────────────────
  Widget _heroCopy(BuildContext context, double headline) {
    final wide = MediaQuery.sizeOf(context).width >= 1080;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _heroDecorArabic,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: _E.fontArabicNaskh,
              fontSize: wide ? 22 : 19,
              color: _E.primaryGreen.withValues(alpha: 0.92),
              height: 1.1,
            ),
          ),
        ),
        SizedBox(height: wide ? 18 : 14),
        const Text(
          'Welcome to',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: _E.ink,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Ask ',
                  style: TextStyle(
                    fontFamily: _E.fontDisplaySerif,
                    fontSize: headline,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: _E.primaryGreen,
                    letterSpacing: 0.2,
                  ),
                ),
                TextSpan(
                  text: 'Iman',
                  style: TextStyle(
                    fontFamily: _E.fontDisplaySerif,
                    fontSize: headline,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: _E.gold,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: wide ? 16 : 12),
        Text(
          'Your Companion in Faith, Knowledge & Goodness',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: wide ? 22 : 19,
            fontWeight: FontWeight.w600,
            height: 1.2,
            color: _E.ink,
          ),
        ),
        SizedBox(height: wide ? 18 : 14),
        Text(
          'Explore the Quran, Hadith, Islamic knowledge, powerful tools and a community built for a better tomorrow.',
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: wide ? 17 : 15.5,
            height: 1.75,
            color: _E.mutedText,
          ),
        ),
        SizedBox(height: wide ? 32 : 26),
        Wrap(
          spacing: 16,
          runSpacing: 14,
          children: [
            _heroSolidCta(
              label: 'Explore Now',
              onTap: () => context.go(WebRoutes.quran),
              icon: Icons.arrow_forward_rounded,
            ),
            _heroWatchCta(
              label: 'Watch Video',
              onTap: () => context.go(WebRoutes.about),
            ),
          ],
        ),
        SizedBox(height: wide ? 30 : 24),
        _trustedAvatarsRow(),
      ],
    );
  }

  // ── Verse directly over the mosque image (no card, per spec) ────────────
  Widget _translucentVerseCard(BuildContext context) {
    const glow = [
      Shadow(color: Color(0x770A1C15), blurRadius: 18),
      Shadow(color: Color(0xAA0A1C15), blurRadius: 6),
    ];
    // Cream translation needs a stronger shadow than the gold Arabic so it
    // stays readable over the bright upper areas of the mosque photo.
    const softGlow = [
      Shadow(color: Color(0x990A1C15), blurRadius: 20),
      Shadow(color: Color(0xCC0A1C15), blurRadius: 8),
      Shadow(color: Color(0xE60A1C15), blurRadius: 3),
    ];
    final compact = MediaQuery.sizeOf(context).width < 420;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 20 : 30,
        vertical: compact ? 18 : 24,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_E.radiusLarge),
        gradient: RadialGradient(
          radius: 0.95,
          colors: [
            // Deep enough that the gold Arabic stays legible over the
            // bright minaret behind it.
            _E.emeraldDeep.withValues(alpha: 0.86),
            _E.emeraldDeep.withValues(alpha: 0.72),
            _E.emeraldDeep.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.7, 1.0],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KhatamOrnament(
            size: compact ? 18 : 20,
            alpha: 0.95,
            strokeWidth: 1.2,
          ),
          SizedBox(height: compact ? 8 : 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _anbiyaArabic,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: _E.fontArabicNaskh,
                fontSize: compact ? 20 : 23,
                height: 2.0,
                color: _E.gold,
                shadows: glow,
              ),
            ),
          ),
          SizedBox(height: compact ? 8 : 10),
          Container(
            height: 1,
            width: 44,
            color: _E.gold.withValues(alpha: 0.9),
          ),
          SizedBox(height: compact ? 8 : 10),
          Text(
            _anbiyaTrans,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: _E.fontUiSans,
              fontSize: compact ? 12.5 : 13.5,
              height: 1.55,
              color: _E.whiteSoft.withValues(alpha: 0.97),
              shadows: softGlow,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _anbiyaRef,
              style: TextStyle(
                fontFamily: _E.fontUiSans,
                fontSize: compact ? 11 : 11.5,
                fontWeight: FontWeight.w800,
                color: _E.softGold,
                shadows: softGlow,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Trusted avatars row: 5 photos + 2-line label ────────────────────────
  Widget _trustedAvatarsRow() {
    const avatarSeedCount = 5;
    const bgPalette = [
      Color(0xFF0F5132),
      Color(0xFFC9A24C),
      Color(0xFF1A7A4B),
      Color(0xFF8A6A20),
      Color(0xFF165C3B),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 150,
          height: 44,
          child: Stack(
            children: [
              for (var i = 0; i < avatarSeedCount; i++)
                Positioned(
                  left: i * 24.5,
                  top: 2,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      'https://picsum.photos/seed/askiman${i + 101}/120',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: bgPalette[i],
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.person_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Text(
            'Trusted by thousands\nof seekers worldwide',
            style: TextStyle(
              fontFamily: _E.fontUiSans,
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: Color(0xFF727272),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Hero CTAs (rebuilt for the screenshot proportions / styles)
// ─────────────────────────────────────────────────────────────────────────────
Widget _heroSolidCta({
  required String label,
  required VoidCallback onTap,
  required IconData icon,
}) {
  return LayoutBuilder(
    builder: (context, c) {
      // The pill sits inside a hero column that is only ~208px wide on a
      // 320px phone. Fixed 32px side padding plus a 17px label overflowed
      // there, so padding and type step down on narrow viewports.
      final tight = c.maxWidth < 340;
      final pad = tight ? 18.0 : 32.0;
      return Material(
        color: _E.accentEmerald,
        borderRadius: BorderRadius.circular(999),
        elevation: 3,
        shadowColor: _E.accentEmerald.withValues(alpha: 0.35),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 60,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: _E.fontUiSans,
                        fontSize: tight ? 15 : 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(icon, color: Colors.white, size: tight ? 18 : 20),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

Widget _heroWatchCta({required String label, required VoidCallback onTap}) {
  return LayoutBuilder(
    builder: (context, c) {
      // Same narrow-viewport step-down as _heroSolidCta so both hero pills fit
      // side by side inside a Wrap at 320px.
      final tight = c.maxWidth < 340;
      final pad = tight ? 16.0 : 28.0;
      final dot = tight ? 30.0 : 36.0;
      return Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 60,
            padding: EdgeInsets.symmetric(horizontal: pad),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFC9C9C9), width: 1.2),
              color: Colors.transparent,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _E.accentEmerald,
                    boxShadow: [
                      BoxShadow(
                        color: _E.accentEmerald.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: tight ? 17 : 20,
                  ),
                ),
                SizedBox(width: tight ? 8 : 12),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: _E.fontUiSans,
                      fontSize: tight ? 15 : 17,
                      fontWeight: FontWeight.w600,
                      color: _E.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// Shared general-purpose editorial CTAs (reused by other sections below hero:
// Quran Spotlight Explore-Quran and Stats/Newsletter Subscribe).
Widget _solidCta({
  required String label,
  required VoidCallback onTap,
  required IconData icon,
}) {
  return Material(
    color: _E.heroCtaFill,
    borderRadius: BorderRadius.circular(999),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: Colors.white, size: 18),
            ],
          ),
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// 2. PLATFORM — 8-tile feature grid on #F7F4EB
// ─────────────────────────────────────────────────────────────────────────────
class _PlatformSection extends StatelessWidget {
  const _PlatformSection();

  static const List<_TileSpec> _tiles = [
    _TileSpec(
      icon: Icons.menu_book_rounded,
      title: 'Quran',
      subtitle: 'Read, Listen, Translation,\nTafsir, Multiple Fonts, PDFs',
      bg: Color(0xFFE9F1EC),
      color: _E.accentEmerald,
      route: WebRoutes.quran,
    ),
    _TileSpec(
      icon: Icons.collections_bookmark_rounded,
      title: 'Hadith',
      subtitle: '6 Authentic Books,\nRead & Download',
      bg: Color(0xFFF4E8CB),
      color: _E.accentGold,
      route: '${WebRoutes.quran}/hadith',
    ),
    _TileSpec(
      icon: Icons.mosque_rounded,
      title: 'Islamic Studies',
      subtitle: 'Blogs, Books, PDFs\nSeerah, History & More',
      bg: Color(0xFFE3EFE7),
      color: _E.accentMintDeep,
      route: WebRoutes.islamicStudies,
    ),
    _TileSpec(
      icon: Icons.tips_and_updates_rounded,
      title: 'Islamic Tools',
      subtitle: 'Islamic Calendar, Digital\nTasbih, Qibla & More',
      bg: Color(0xFFF6EDD8),
      color: _E.accentGold,
      route: WebRoutes.calendarTools,
    ),
    _TileSpec(
      icon: Icons.favorite_rounded,
      title: 'Charity',
      subtitle: 'Give Sadaqah, Support\nProjects, Make a Difference',
      bg: Color(0xFFF7E7DE),
      color: _E.accentGold,
      route: WebRoutes.charity,
    ),
    _TileSpec(
      icon: Icons.auto_awesome_rounded,
      title: 'Ask AI',
      subtitle: 'Get Islamic answers\nwith authentic references',
      badge: 'Coming Soon',
      bg: Color(0xFFE3EFE7),
      color: _E.accentMintDeep,
      route: '/coming-soon',
    ),
    _TileSpec(
      icon: Icons.format_quote_rounded,
      title: 'Ayat & Hadith',
      subtitle: 'Common Ayat & Hadith\nwith beautiful references',
      bg: Color(0xFFE9F1EC),
      color: _E.accentEmerald,
      route: WebRoutes.quranTalawat,
    ),
    _TileSpec(
      icon: Icons.smartphone_rounded,
      title: 'Our App',
      subtitle: 'Access Ask Iman on\nyour mobile device',
      bg: Color(0xFFF4E8CB),
      color: _E.accentGold,
      route: '/coming-soon',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _Band(
      color: _E.platformBackground,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 48),
      backgroundDecorations: [
        // ── subtle left-side faded mosque silhouette ─────────────
        Positioned(
          left: -20,
          top: -10,
          child: Opacity(
            opacity: 0.05,
            child: Image.asset(
              _A.mosqueBacking,
              width: 300,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        // ── right-side faded arabesque decorative calligraphy ────
        Positioned(
          right: -40,
          bottom: -20,
          child: Opacity(
            opacity: 0.05,
            child: Image.asset(
              _A.arabicDeco,
              width: 260,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ],
      child: Column(
        children: [
          const Text(
            'EVERYTHING YOU NEED IN ONE PLACE',
            style: TextStyle(
              fontFamily: _E.fontUiSans,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
              color: _E.platformGoldDark,
            ),
          ),
          const SizedBox(height: 12),
          const Text.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: _E.fontDisplaySerif,
                fontSize: 40,
                fontWeight: FontWeight.w900,
                height: 1.1,
                color: _E.platformHeadingGreen,
              ),
              children: [
                TextSpan(text: 'A Complete Islamic '),
                TextSpan(
                  text: 'Platform',
                  style: TextStyle(color: _E.platformGold),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Read, Listen, Learn, Practice and Give \u2014 All with the beauty of Imaan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: _E.fontUiSans,
                fontSize: 15,
                color: _E.mutedText,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 40),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              const gap = 18.0;
              final cols = w >= 880 ? 4 : 2;
              final tileW = (w - gap * (cols - 1)) / cols;
              final tileH = cols >= 4 ? 104.0 : 134.0;
              return RepaintBoundary(
                child: Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (var i = 0; i < _tiles.length; i++)
                      SizedBox(
                        width: tileW,
                        height: tileH,
                        child: _PlatformTile(spec: _tiles[i], index: i),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TileSpec {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color bg;
  final Color color;
  final String route;
  final String? badge;
  const _TileSpec({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bg,
    required this.color,
    required this.route,
    this.badge,
  });
}

class _PlatformTile extends StatefulWidget {
  final _TileSpec spec;
  final int index;
  const _PlatformTile({required this.spec, required this.index});

  @override
  State<_PlatformTile> createState() => _PlatformTileState();
}

class _PlatformTileState extends State<_PlatformTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.spec;
    return StaggeredReveal(
      index: widget.index,
      child: HoverLift(
        onTap: () => context.go(t.route),
        lift: 1.03,
        onHoverChanged: (v) => setState(() => _hover = v),
        glowColor: _E.gold.withValues(alpha: 0.30),
        glowBlur: 22,
        glowSpread: 1,
        child: LayoutBuilder(
          builder: (context, c) {
            final small = c.maxWidth < 150;
            return Container(
              padding: EdgeInsets.all(small ? 12 : 14),
              decoration: BoxDecoration(
                color: _E.platformCardFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _E.platformCardBorder),
                boxShadow: _E.cardShadow,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: small ? 40 : 48,
                    height: small ? 40 : 48,
                    decoration: BoxDecoration(
                      color: t.bg,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.color.withValues(alpha: 0.2)),
                    ),
                    child: Icon(t.icon, color: t.color, size: small ? 20 : 24),
                  ),
                  SizedBox(width: small ? 10 : 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: _E.fontDisplaySerif,
                                  fontSize: small ? 15 : 16,
                                  fontWeight: FontWeight.w900,
                                  color: _E.ink,
                                ),
                              ),
                            ),
                            if (t.badge != null && !small) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: _E.accentMintDeep,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  t.badge!,
                                  style: const TextStyle(
                                    fontFamily: _E.fontUiSans,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: _E.fontUiSans,
                            fontSize: small ? 11 : 11,
                            height: 1.4,
                            color: _E.mutedText,
                          ),
                        ),
                        if (!small) ...[
                          const Spacer(),
                          AnimatedOpacity(
                            opacity: _hover ? 1 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Row(
                              children: [
                                Text(
                                  'Explore',
                                  style: TextStyle(
                                    fontFamily: _E.fontUiSans,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: t.color,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 13,
                                  color: t.color,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. QURAN SPOTLIGHT — rehal photo + two-tone heading + scalloped plaque
// ─────────────────────────────────────────────────────────────────────────────
class _QuranSpotlightSection extends StatelessWidget {
  const _QuranSpotlightSection();

  static const _baqarahArabic =
      'هَٰذَا ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ';
  static const _baqarahTrans =
      '"This is the Book about which\nthere is no doubt, a guidance\nfor those conscious of Allah."';
  static const _baqarahRef = '(Al-Baqarah 2:2)';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1100;
        return _Band(
          color: const Color(0xFFFBF8F0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 42, child: _quranImage()),
                    const SizedBox(width: 32),
                    Expanded(flex: 32, child: _quranCopy(context)),
                    const SizedBox(width: 22),
                    _scallopedVerseCard(),
                  ],
                )
              else ...[
                _quranImage(),
                const SizedBox(height: 32),
                _quranCopy(context),
                const SizedBox(height: 24),
                Center(child: _scallopedVerseCard()),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _quranImage() {
    return SizedBox(
      height: 400,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: Image.asset(
                _A.mosque,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFEADFB9),
                        const Color(0xFFD7B97A),
                        const Color(0xFF8BA791),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      const Color(0xFFFBF8F0).withValues(alpha: 0.0),
                      const Color(0xFFFBF8F0).withValues(alpha: 0.92),
                    ],
                    stops: const [0.0, 0.55, 0.80, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -30,
              bottom: -36,
              child: Opacity(
                opacity: 0.96,
                child: Image.asset(
                  _A.treeBranch,
                  width: 230,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
            Positioned.fill(
              child: Center(
                child: Tilt3D(
                  maxAngle: 8,
                  perspective: 0.0016,
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    _A.quran,
                    width: 540,
                    errorBuilder: (_, __, ___) => Container(
                      width: 500,
                      height: 300,
                      decoration: BoxDecoration(
                        color: _E.cardFill,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _E.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        size: 100,
                        color: _E.gold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quranCopy(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'THE QURAN',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.6,
            color: _E.platformGoldDark,
          ),
        ),
        const SizedBox(height: 14),
        const Text.rich(
          TextSpan(
            style: TextStyle(
              fontFamily: _E.fontDisplaySerif,
              fontSize: 42,
              fontWeight: FontWeight.w800,
              height: 1.12,
              color: _E.quranHeadingGreen,
            ),
            children: [
              TextSpan(text: 'Read. Listen. Understand.\n'),
              TextSpan(
                text: 'Live.',
                style: TextStyle(color: _E.quranHeadingGold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Explore the Quran with translations, audio recitations, beautiful fonts and easy-to-read PDFs. Deepen your connection with the words of Allah, anytime, anywhere.',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 16,
            height: 1.75,
            color: _E.mutedText,
          ),
        ),
        const SizedBox(height: 30),
        _solidCta(
          label: 'Explore Quran',
          icon: Icons.arrow_forward_rounded,
          onTap: () => context.go(WebRoutes.quran),
        ),
      ],
    );
  }

  // Large scalloped Islamic plaque — #06452F with a double muted-gold border.
  Widget _scallopedVerseCard() {
    const width = 384.0;
    return SizedBox(
      width: width,
      child: CustomPaint(
        painter: _OrnateOctagramPlaquePainter(
          fill: _E.plaqueGreen,
          outerGold: _E.gold.withValues(alpha: 0.95),
          innerGold: _E.softGold.withValues(alpha: 0.72),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(34, 30, 34, 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: const Text(
                  'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _E.fontArabicNaskh,
                    fontSize: 26,
                    height: 1.35,
                    color: _E.gold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _baqarahArabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: _E.fontArabicNaskh,
                    fontSize: 21,
                    height: 1.95,
                    color: _E.gold,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                height: 1,
                width: 70,
                color: _E.gold.withValues(alpha: 0.85),
              ),
              const SizedBox(height: 16),
              Text(
                _baqarahTrans,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 15,
                  height: 1.65,
                  color: _E.whiteSoft,
                ),
              ),
              const SizedBox(height: 16),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _baqarahRef,
                  style: const TextStyle(
                    fontFamily: _E.fontUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _E.gold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrnateOctagramPlaquePainter extends CustomPainter {
  final Color fill;
  final Color outerGold;
  final Color innerGold;

  _OrnateOctagramPlaquePainter({
    required this.fill,
    required this.outerGold,
    required this.innerGold,
  });

  // Scalloped mihrab arch: a broad pointed dome above a spring line, gently
  // bowed sides (no waist pinch) and two shallow scallops across the base.
  // The previous 4-cusp astroid tapered to a point at the top and bottom,
  // which clipped the basmala and the verse reference.
  Path _scallopedPath(Rect rect) {
    final w = rect.width;
    final h = rect.height;
    final cx = rect.left + w / 2;
    final springY = rect.top + h * 0.16;
    final baseY = rect.bottom - h * 0.035;
    final lft = rect.left + w * 0.015;
    final rgt = rect.right - w * 0.015;
    final bow = w * 0.012;
    final bodyH = baseY - springY;
    if (bodyH <= 0) {
      return Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(w * 0.08)));
    }

    final path = Path();

    // Left side, spring line down to the base.
    path.moveTo(lft, springY);
    path.cubicTo(
      lft - bow,
      springY + bodyH * 0.34,
      lft - bow,
      springY + bodyH * 0.68,
      lft,
      baseY,
    );

    // Base: two shallow scallops sweeping up toward the centre.
    path.quadraticBezierTo(
      cx - w * 0.26,
      baseY + h * 0.045,
      cx,
      baseY - h * 0.012,
    );
    path.quadraticBezierTo(cx + w * 0.26, baseY + h * 0.045, rgt, baseY);

    // Right side, base back up to the spring line.
    path.cubicTo(
      rgt + bow,
      springY + bodyH * 0.68,
      rgt + bow,
      springY + bodyH * 0.34,
      rgt,
      springY,
    );

    // Dome: pointed ogee arch rising from the right shoulder over the centre.
    path.cubicTo(
      rgt - w * 0.03,
      rect.top + h * 0.015,
      cx + w * 0.23,
      rect.top + h * 0.002,
      cx,
      rect.top,
    );
    path.cubicTo(
      cx - w * 0.23,
      rect.top + h * 0.002,
      lft + w * 0.03,
      rect.top + h * 0.015,
      lft,
      springY,
    );

    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final outer = _scallopedPath(rect);
    final inner = _scallopedPath(
      Rect.fromLTWH(
        rect.left + 8,
        rect.top + 8,
        rect.width - 16,
        rect.height - 16,
      ),
    );
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.fill
        ..color = fill,
    );
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = outerGold,
    );
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeJoin = StrokeJoin.round
        ..color = innerGold,
    );
  }

  @override
  bool shouldRepaint(covariant _OrnateOctagramPlaquePainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.outerGold != outerGold ||
      oldDelegate.innerGold != innerGold;
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. TOOLS — 4 useful Islamic tools tiles on #F8F5EC
// ─────────────────────────────────────────────────────────────────────────────
class _ToolsSection extends StatelessWidget {
  const _ToolsSection();

  static const _tools = [
    (
      icon: Icons.calendar_month_rounded,
      title: 'Islamic Calendar',
      sub: 'Hijri dates, important events\nand Islamic reminders.',
      bg: Color(0xFFE9F1EC),
      color: _E.accentEmerald,
      route: WebRoutes.calendarTools,
    ),
    (
      icon: Icons.loop_rounded,
      title: 'Digital Tasbih',
      sub: 'Keep track of your dhikr\nbeautifully.',
      bg: Color(0xFFF6EDD8),
      color: _E.accentGold,
      // Was a bare '/tasbeeh', which is not a registered route and fell
      // through to the soft-404 page. Tasbeeh lives under calendar-tools.
      route: '${WebRoutes.calendarTools}/tasbeeh',
    ),
    (
      icon: Icons.explore_rounded,
      title: 'Qibla Finder',
      sub: 'Find the accurate Qibla\ndirection, anywhere.',
      bg: Color(0xFFE3EFE7),
      color: _E.accentMintDeep,
      route: '/coming-soon',
    ),
    (
      icon: Icons.mosque_outlined,
      title: 'Prayer Times',
      sub: 'Get accurate prayer times\nfor your location.',
      bg: Color(0xFFF7EDD6),
      color: _E.platformGold,
      route: '/coming-soon',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _Band(
      color: _E.toolsBackground,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 48),
      backgroundDecorations: [
        Positioned(
          right: -30,
          top: -20,
          child: Opacity(
            opacity: 0.06,
            child: Image.asset(
              _A.trees,
              height: 220,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        Positioned(
          left: -24,
          bottom: -18,
          child: Opacity(
            opacity: 0.06,
            child: Image.asset(
              _A.arabicDeco,
              width: 220,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ],
      child: Column(
        children: [
          const Text(
            'PRACTICE YOUR FAITH DAILY',
            style: TextStyle(
              fontFamily: _E.fontUiSans,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
              color: _E.platformGoldDark,
            ),
          ),
          const SizedBox(height: 10),
          const Text.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: _E.fontDisplaySerif,
                fontSize: 40,
                fontWeight: FontWeight.w900,
                height: 1.1,
                color: _E.ink,
              ),
              children: [
                TextSpan(text: 'Useful Islamic '),
                TextSpan(
                  text: 'Tools',
                  style: TextStyle(color: _E.quranHeadingGold),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),
          LayoutBuilder(
            builder: (context, c) {
              const gap = 18.0;
              final cols = c.maxWidth >= 700 ? 4 : (c.maxWidth >= 420 ? 2 : 1);
              final tileW = (c.maxWidth - gap * (cols - 1)) / cols;
              final tileH = cols == 4 ? 88.0 : 118.0;
              return RepaintBoundary(
                child: Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (var i = 0; i < _tools.length; i++)
                      SizedBox(
                        width: tileW,
                        height: tileH,
                        child: Builder(
                          builder: (context) {
                            final t = _tools[i];
                            return StaggeredReveal(
                              index: i,
                              child: HoverLift(
                                onTap: () => context.go(t.route),
                                lift: 1.03,
                                glowColor: _E.gold.withValues(alpha: 0.26),
                                glowBlur: 20,
                                glowSpread: 1,
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: _E.toolsCardFill,
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(color: _E.cardBorder),
                                    boxShadow: _E.cardShadow,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          color: t.bg,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          t.icon,
                                          color: t.color,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              t.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: _E.fontDisplaySerif,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900,
                                                color: _E.ink,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              t.sub,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: _E.fontUiSans,
                                                fontSize: 11,
                                                height: 1.4,
                                                color: _E.mutedText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. APP BANNER — deep-emerald #06432F band with phone mockups + store badges
// ─────────────────────────────────────────────────────────────────────────────
class _AppBannerSection extends StatelessWidget {
  const _AppBannerSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_E.bannerBackground, _E.footerBackground],
        ),
        borderRadius: BorderRadius.circular(_E.radiusLarge),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Still water along the band's foot, drifting slowly behind the
          // phone mockups like a courtyard pool.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 96,
            child: WaterSurface(
              period: const Duration(seconds: 20),
              layers: [
                WaterLayer(
                  color: Colors.white.withValues(alpha: 0.035),
                  amplitude: 5,
                  wavelength: 520,
                  baseline: 0.30,
                  cycles: 1,
                  fill: true,
                ),
                WaterLayer(
                  color: _E.gold.withValues(alpha: 0.05),
                  amplitude: 4,
                  wavelength: 380,
                  baseline: 0.52,
                  cycles: -1,
                  phase: 0.8,
                  fill: true,
                ),
                WaterLayer(
                  color: _E.gold.withValues(alpha: 0.22),
                  amplitude: 5,
                  wavelength: 520,
                  baseline: 0.30,
                  cycles: 1,
                ),
              ],
            ),
          ),
          Positioned(
            left: -40,
            top: -30,
            child: Opacity(
              opacity: 0.08,
              child: Transform.rotate(
                angle: -0.15,
                child: const MihrabOrnament(size: 260),
              ),
            ),
          ),
          Positioned(
            right: -40,
            bottom: -30,
            child: Opacity(
              opacity: 0.07,
              child: Transform.rotate(
                angle: 0.15,
                child: const MihrabOrnament(size: 260),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(48, 60, 48, 60),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 1080;
                if (!wide) {
                  return Column(
                    children: [
                      _bannerCopy(context, withBadges: true),
                      const SizedBox(height: 32),
                      _bannerPhones(),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 38,
                      child: _bannerCopy(context, withBadges: false),
                    ),
                    Expanded(
                      flex: 32,
                      child: Transform.translate(
                        offset: const Offset(0, -10),
                        child: _bannerPhones(),
                      ),
                    ),
                    Expanded(
                      flex: 30,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _badges(context),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerCopy(BuildContext context, {required bool withBadges}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _E.gold.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text(
            'OUR MOBILE APP',
            style: TextStyle(
              fontFamily: _E.fontUiSans,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.8,
              color: _E.softGold,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Take Ask Iman\nWith You Everywhere',
          style: TextStyle(
            fontFamily: _E.fontDisplaySerif,
            fontSize: 44,
            fontWeight: FontWeight.w900,
            height: 1.05,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Access all features on the go.\nAvailable now on Android and iOS.',
          style: TextStyle(
            fontFamily: _E.fontUiSans,
            fontSize: 15,
            height: 1.6,
            color: Color(0xFFCFE3D7),
          ),
        ),
        if (withBadges) ...[const SizedBox(height: 26), _badges(context)],
      ],
    );
  }

  Widget _badges(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: [
        _storeBadge(
          icon: Icons.apple_rounded,
          title: 'Download on the',
          subtitle: 'App Store',
          onTap: () => context.go('/coming-soon'),
        ),
        _storeBadge(
          icon: Icons.play_circle_fill_rounded,
          title: 'GET IT ON',
          subtitle: 'Google Play',
          onTap: () => context.go('/coming-soon'),
        ),
      ],
    );
  }

  Widget _storeBadge({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 28),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: _E.fontUiSans,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: _E.fontUiSans,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bannerPhones() {
    return SizedBox(
      height: 520,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Center(
              child: Container(
                width: 470,
                height: 470,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Image.asset(
                    _A.mobileScreens,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(
                        Icons.phone_iphone_rounded,
                        size: 100,
                        color: Colors.white12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. STATS + NEWSLETTER on #F6F2E8
// ─────────────────────────────────────────────────────────────────────────────
class _StatsSection extends StatelessWidget {
  const _StatsSection();

  static const _stats = [
    (
      icon: Icons.record_voice_over_rounded,
      count: 100,
      suffix: '+',
      label: 'Quran Reciters',
    ),
    (
      icon: Icons.translate_rounded,
      count: 50,
      suffix: '+',
      label: 'Translations',
    ),
    (
      icon: Icons.menu_book_rounded,
      count: 6,
      suffix: '',
      label: 'Authentic Hadith Books',
    ),
    (
      icon: Icons.mosque_rounded,
      count: 1000,
      suffix: '+',
      label: 'Islamic Resources',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _Band(
      color: _E.statsBackground,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 48),
      backgroundDecorations: [
        // left-side faded decorative tree
        Positioned(
          left: -10,
          bottom: -10,
          child: Opacity(
            opacity: 0.08,
            child: Image.asset(
              _A.trees,
              height: 260,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        // right-side mosque silhouette
        Positioned(
          right: -20,
          bottom: -20,
          child: Opacity(
            opacity: 0.10,
            child: Image.asset(
              _A.mosqueBacking,
              width: 340,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        // hanging lantern accent
        Positioned(
          right: 60,
          top: -20,
          child: Opacity(
            opacity: 0.14,
            child: Image.asset(
              _A.lantern,
              height: 120,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ],
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, c) {
              const gap = 16.0;
              const rowGap = 28.0;
              final cols = c.maxWidth >= 960 ? 4 : 2;
              final tileW = (c.maxWidth - gap * (cols - 1)) / cols;
              final tileH = cols == 4 ? 108.0 : 124.0;
              return RepaintBoundary(
                child: Wrap(
                  spacing: gap,
                  runSpacing: rowGap,
                  children: [
                    for (var i = 0; i < _stats.length; i++)
                      SizedBox(
                        width: tileW,
                        height: tileH,
                        child: _statTile(_stats[i], i, cols),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 36),
          _newsletterCard(),
        ],
      ),
    );
  }

  Widget _statTile(
    ({IconData icon, int count, String suffix, String label}) s,
    int i,
    int cols,
  ) {
    {
      final tile = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(s.icon, size: 22, color: _E.platformGoldDark),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedCounter(
                    target: s.count,
                    suffix: s.suffix,
                    duration: const Duration(milliseconds: 1100),
                    style: const TextStyle(
                      fontFamily: _E.fontDisplaySerif,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: _E.statsValueColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: _E.fontUiSans,
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: _E.mutedText,
            ),
          ),
        ],
      );
      final row = cols == 4 && i > 0
          ? Row(
              children: [
                Container(width: 1, height: 56, color: _E.cardBorder),
                const SizedBox(width: 24),
                Expanded(child: tile),
              ],
            )
          : tile;
      return StaggeredReveal(index: i, child: row);
    }
  }

  // Newsletter card — rgba(255,255,255,0.52) fill over the stats band.
  Widget _newsletterCard() {
    final ctrl = TextEditingController();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _E.newsletterFill,
        borderRadius: BorderRadius.circular(_E.radiusLarge),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 24,
            bottom: 4,
            child: Opacity(
              opacity: 0.24,
              child: Image.asset(
                _A.mosqueBacking,
                width: 170,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 820;
                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _newsletterCopyRow(),
                      const SizedBox(height: 24),
                      _newsletterFormRow(ctrl),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 8, child: _newsletterCopyRow()),
                    const SizedBox(width: 24),
                    Expanded(flex: 9, child: _newsletterFormRow(ctrl)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _newsletterCopyRow() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFF6EDD8),
            shape: BoxShape.circle,
            border: Border.all(color: _E.gold.withValues(alpha: 0.35)),
          ),
          child: const Icon(
            Icons.mark_email_unread_rounded,
            color: _E.platformGoldDark,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stay Updated',
                style: TextStyle(
                  fontFamily: _E.fontDisplaySerif,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _E.ink,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Get the latest updates, new resources and Islamic reminders.',
                style: TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 12,
                  height: 1.4,
                  color: _E.mutedText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _newsletterFormRow(TextEditingController ctrl) {
    return Row(
      children: [
        Expanded(
          flex: 8,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _E.cardBorder),
            ),
            child: Center(
              child: TextField(
                controller: ctrl,
                style: const TextStyle(
                  fontFamily: _E.fontUiSans,
                  fontSize: 13.5,
                  color: _E.ink,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your email address',
                  hintStyle: const TextStyle(
                    fontFamily: _E.fontUiSans,
                    fontSize: 13,
                    color: _E.mutedText,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Flexible(
          flex: 5,
          child: SizedBox(
            height: 46,
            child: _solidCta(
              label: 'Subscribe',
              icon: Icons.arrow_forward_rounded,
              onTap: () {
                debugPrint('Subscribe: ${ctrl.text}');
              },
            ),
          ),
        ),
      ],
    );
  }
}
