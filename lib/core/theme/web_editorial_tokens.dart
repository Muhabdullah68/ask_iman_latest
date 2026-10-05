// lib/core/theme/web_editorial_tokens.dart
//
// Editorial token set replicating the authoritative homepage reconstruction
// spec kept in lib/changes.txt (the detailed second JSON document, lines
// 715-1497: design_system + page_structure). All values are taken from that
// spec's `design_system` block and per-section backgrounds, verbatim.

import 'package:flutter/material.dart';

class WebEditorialTokens {
  WebEditorialTokens._();

  // ── design_system.colors ────────────────────────────────────────────────
  static const Color pageIvory = Color(0xFFFAF7EF); // page background (ref: cream-white seamless)
  static const Color sectionIvory = Color(0xFFFAF7EF);
  static const Color cream = Color(0xFFF7F2E8);
  static const Color whiteSoft = Color(0xFFFFFDF8);
  static const Color emerald = Color(0xFF0B5A3F);
  static const Color emeraldDark = Color(0xFF06452F);
  static const Color emeraldDeep = Color(0xFF043526);
  static const Color mint = Color(0xFFDDEAE1);
  static const Color mintSoft = Color(0xFFE8F0E9);
  static const Color gold = Color(0xFFC89A3A);
  static const Color goldDark = Color(0xFFAD7C24);
  static const Color goldSoft = Color(0xFFD7BA71);
  static const Color ink = Color(0xFF173F32);
  static const Color mutedText = Color(0xFF6A6D67);

  /// rgba(85,72,48,0.10) — quiet warm card border.
  static const Color cardBorder = Color(0x1A544830);

  /// 0 8px 20px rgba(55,50,30,0.05) — soft warm card shadow (effects rule).
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0D37321E), blurRadius: 20, offset: Offset(0, 8)),
  ];

  // ── design_system.radii / spacing ───────────────────────────────────────
  static const double radiusSmall = 12;
  static const double radiusMedium = 16;
  static const double radiusLarge = 22;
  static const double pillRadius = 999;

  static const double desktopContentWidth = 930;
  static const double desktopSideMargin = 45;

  // ── Navbar ──────────────────────────────────────────────────────────────
  /// rgba(250,248,242,0.97) — warm ivory bar over the hero.
  static const Color navbarBackground = Color(0xF7FAF8F2);

  // ── Hero (header_and_hero) ──────────────────────────────────────────────
  static const Color heroBackground = Color(0xFFF4EFE4);
  static const Color heroTitle = Color(0xFF0B4B37); // main "Ask Iman"
  static const Color heroSubtitle = Color(0xFF173F32);
  static const Color heroBody = Color(0xFF23493B);
  static const Color heroCtaFill = Color(0xFF0B5A3F); // solid emerald pill
  static const Color heroOutlineFill = Color(
    0x94FFFFFF,
  ); // rgba(255,255,255,0.58)
  static const Color heroOutlineBorder = Color(
    0x29234B3B,
  ); // rgba(35,73,59,0.16)
  static const Color heroQuoteText = Color(0xFF234036);

  // ── Login pill / CTA ────────────────────────────────────────────────────
  static const Color loginFill = Color(0xFF0B5A3F);

  // ── Platform overview (platform_overview) ───────────────────────────────
  static const Color platformBackground = Color(0xFFF8F4EB);
  static const Color platformCardFill = Color(
    0x70FFFFFF,
  ); // rgba(255,255,255,0.44)
  static const Color platformCardBorder = Color(
    0x14955B2D,
  ); // rgba(95,75,45,0.08)
  static const Color platformHeadingGreen = Color(0xFF0B4D38);
  static const Color platformGold = Color(0xFFC89A3A);

  // Per-card accents used across the 8-tile grid (emerald / gold / mint)
  static const Color accentEmerald = Color(0xFF0B5A3F);
  static const Color accentGold = Color(0xFFC89A3A);
  static const Color accentMint = Color(0xFFDDEAE1);
  static const Color accentMintDeep = Color(0xFF06452F);

  // ── Quran spotlight (quran_feature) ─────────────────────────────────────
  static const Color quranBackground = Color(0xFFF8F5ED);
  static const Color plaqueGreen = Color(
    0xFF06492F,
  ); // scalloped medallion fill
  static const Color quranHeadingGreen = Color(0xFF0B4B37);
  static const Color quranHeadingGold = Color(0xFFC89A3A);

  // ── Tools (islamic_tools) ───────────────────────────────────────────────
  static const Color toolsBackground = Color(0xFFF8F5ED);
  static const Color toolsCardFill = Color(
    0x7AFFFFFF,
  ); // rgba(255,255,255,0.48)

  // ── App banner (mobile_app_banner) ──────────────────────────────────────
  static const Color bannerBackground = Color(0xFF06452F);

  // ── Stats + newsletter (stats_and_newsletter) ───────────────────────────
  static const Color statsBackground = Color(0xFFF8F4EB);
  static const Color statsValueColor = Color(0xFF0B4937);

  /// rgba(255,255,255,0.62) — the newsletter strip fill over the stats band.
  static const Color newsletterFill = Color(0x9EFFFFFF);

  // ── Footer ──────────────────────────────────────────────────────────────
  static const Color footerBackground = Color(0xFF043526); // emerald_deep
  static const Color footerLine = Color(0x1AFFFFFF); // rgba(255,255,255,0.10)

  // ── Typography (design_system.typography) ───────────────────────────────
  /// Elegant high-contrast serif (spec: Cormorant Garamond / Libre Baskerville)
  /// — bundled as Cormorant Garamond, registered once in pubspec.
  static const String fontDisplaySerif = 'CormorantGaramond';

  /// Clean neutral sans (spec: Inter / Manrope) — bundled as Inter.
  static const String fontUiSans = 'Inter';

  /// Traditional Naskh-style Arabic calligraphic serif (already bundled).
  static const String fontArabicNaskh = 'Amiri';

  // ── Legacy aliases (pre-detail-JSON names → new values) ─────────────────
  // Kept so existing `_E.*` call sites keep resolving to the exact values
  // above without a mass rename.
  static const Color pageBackground = pageIvory;
  static const Color primaryGreen = emerald;
  static const Color deepGreen = emeraldDark;
  static const Color softGold = goldSoft;
  static const Color cardFill = whiteSoft;
  static const Color platformGoldDark = goldDark;
  static const Color heroOutlineText = Color(0xFF173F32);
}
