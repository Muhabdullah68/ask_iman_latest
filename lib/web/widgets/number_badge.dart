// lib/web/widgets/number_badge.dart
// ─────────────────────────────────────────────────────────────────────────────
// One plain, consistent number marker for Quran ayahs, juz and hadith
// numbers on the website, replacing the ornamental sunburst / flower /
// diamond badges. Presentation only: the numbers themselves (canonical ayah
// and hadith numbers) are unchanged.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../../core/theme/figma_tokens.dart';

/// Converts Arabic-Indic (٠-٩) and Eastern Arabic-Indic (۰-۹) digits to
/// Western digits (0-9). Other characters are kept as they are. Use it for
/// numbering labels only, never on Quran or hadith text.
String westernDigits(String s) => s.replaceAllMapped(
  RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'),
  (m) {
    final c = m[0]!.codeUnitAt(0);
    return String.fromCharCode(0x30 + (c >= 0x06F0 ? c - 0x06F0 : c - 0x0660));
  },
);

/// A simple circle with a Western numeral.
class NumberBadge extends StatelessWidget {
  final String number;
  final double size;
  final Color? color;

  NumberBadge({super.key, required Object number, this.size = 34, this.color})
    : number = westernDigits('$number');

  @override
  Widget build(BuildContext context) {
    final c = color ?? FigmaTokens.accentEmerald;
    final digits = number.length;
    final font =
        size *
        (digits >= 4
            ? 0.3
            : digits == 3
            ? 0.36
            : 0.42);
    return Semantics(
      label: number,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.withValues(alpha: 0.06),
          border: Border.all(color: c.withValues(alpha: 0.45), width: 1.2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              number,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: font,
                fontWeight: FontWeight.w800,
                color: c,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
