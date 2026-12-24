// lib/web/widgets/translation_text.dart
// A translation line that styles itself for its script: English keeps the
// caller's style; Urdu (Arabic script) switches to Jameel Noori Nastaleeq,
// right-to-left, with the taller line height Nastaleeq needs so ascenders and
// descenders are never clipped.

import 'package:flutter/material.dart';

import '../../core/theme/lazy_fonts.dart';

class TranslationText extends StatelessWidget {
  const TranslationText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
    this.scale = 1.0,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  /// Extra multiplier from the reader's translation-size setting.
  final double scale;

  static final RegExp _arabicScript = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
  );

  /// True when [text] is written in Arabic script (Urdu translations).
  static bool isUrdu(String text) => _arabicScript.hasMatch(text);

  /// Urdu translation style built from an English [base] style.
  static TextStyle urduStyle(TextStyle base, {double scale = 1.0}) {
    LazyFonts.ensureJameel();
    return base.copyWith(
      fontFamily: 'Jameel',
      // Shown while the Jameel font is still downloading.
      fontFamilyFallback: const ['NotoNastaliq'],
      fontSize: (base.fontSize ?? 16) * 1.3 * scale,
      height: 2.2,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!isUrdu(text)) {
      return Text(
        text,
        textAlign: textAlign,
        style: style.copyWith(fontSize: (style.fontSize ?? 16) * scale),
      );
    }
    return Text(
      text,
      textDirection: TextDirection.rtl,
      // Centred lines stay centred; everything else aligns to the reading
      // start, which is the right edge in RTL.
      textAlign: textAlign == TextAlign.center
          ? TextAlign.center
          : TextAlign.start,
      style: urduStyle(style, scale: scale),
    );
  }
}
