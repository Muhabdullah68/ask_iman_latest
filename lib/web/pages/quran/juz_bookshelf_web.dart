// lib/web/pages/quran/juz_bookshelf_web.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — JUZ BOOKSHELF (30 SUPARA "3D" BOOKS)
//
// The 30 juz of the Qur'an presented as a shelf of stylised book covers with a
// genuine 3D presence (perspective tilt toward the cursor via Tilt3D). Each
// book carries the juz's Arabic ordinal, the Arabic name of the surah where it
// begins, and its start reference so Talawat / Tarjuma both open the right
// spot. A play affordance drives shared Juz audio when supplied.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import '../../../core/theme/figma_tokens.dart';
import '../../../core/theme/web_editorial_tokens.dart';
import '../../../features/quran/data/surahs_data.dart';
import '../../widgets/web_ornaments.dart';
import '../../widgets/web_tilt3d.dart';
import 'juz_data.dart';

/// Responsive bookshelf of the 30 juz. [onSelectJuz] is required; [onPlayJuz]
/// adds a per-book play button that starts the recitation of that juz.
/// [onIntent] fires on hover / pointer-down with the juz's opening surah so
/// the caller can warm its data before the tap navigates.
class JuzBookshelf extends StatelessWidget {
  final void Function(int juzNum, int surah, int ayah) onSelectJuz;
  final void Function(int juzNum)? onPlayJuz;
  final void Function(int surahNum)? onIntent;

  const JuzBookshelf({
    super.key,
    required this.onSelectJuz,
    this.onPlayJuz,
    this.onIntent,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Below 420px two columns left each tile around 127px, which is too
        // narrow for the cover's two chip rows, so phones get a single column.
        final cols = constraints.maxWidth >= 1180
            ? 6
            : constraints.maxWidth >= 1000
            ? 5
            : constraints.maxWidth >= 820
            ? 4
            : constraints.maxWidth >= 560
            ? 3
            : constraints.maxWidth >= 420
            ? 2
            : 1;
        const spacing = 18.0;

        // Wrap instead of a nested GridView: a shrinkWrap GridView creates a
        // second Scrollable whose position never scrolls, which also starves
        // any scroll-triggered animation inside the tiles.
        return LayoutBuilder(
          builder: (context, c) {
            final tileWidth = (c.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (var i = 0; i < 30; i++)
                  SizedBox(
                    width: tileWidth,
                    // Was width / 0.58: desktop covers were ~400px tall.
                    height: tileWidth / 0.85,
                    child: _JuzBook(
                      juzNum: i + 1,
                      onTap: () => onSelectJuz(
                        i + 1,
                        juzStartSurah(i + 1),
                        juzStartAyah(i + 1),
                      ),
                      onIntent: onIntent == null
                          ? null
                          : () => onIntent!(juzStartSurah(i + 1)),
                      onPlay: onPlayJuz == null
                          ? null
                          : () => onPlayJuz!(i + 1),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _JuzBook extends StatelessWidget {
  final int juzNum;
  final VoidCallback onTap;
  final VoidCallback? onPlay;

  /// Fires on hover and on pointer-down, ahead of [onTap].
  final VoidCallback? onIntent;

  const _JuzBook({
    required this.juzNum,
    required this.onTap,
    this.onPlay,
    this.onIntent,
  });

  /// Cover gradients, rotated so consecutive juz never repeat. Kept in the
  /// same emerald / teal / bronze / indigo / plum family as the rest of the
  /// editorial palette.
  static const _covers = <List<Color>>[
    [WebEditorialTokens.emerald, WebEditorialTokens.emeraldDark],
    [Color(0xFF0F3D4C), Color(0xFF0B2B34)],
    [Color(0xFF3D2B0F), Color(0xFF2A1E0A)],
    [Color(0xFF1B2A4A), Color(0xFF121F38)],
    [Color(0xFF431F24), Color(0xFF31161C)],
  ];

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final meta = SurahsData.surahs[juzStartSurah(juzNum) - 1];
    final nameEn = meta['name'] as String;
    final nameAr = meta['arabic'] as String;
    final cover = _covers[(juzNum - 1) % _covers.length];
    final radius = BorderRadius.circular(12);

    return Tilt3D(
      maxAngle: 10,
      perspective: 0.0012,
      glow: 0.22,
      borderRadius: radius,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        // Prefetch on hover so the surah is already cached by the time the
        // reader commits to the tap.
        onEnter: (_) => onIntent?.call(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onTapDown: (_) => onIntent?.call(),
            borderRadius: radius,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: cover,
                ),
                border: Border.all(
                  color: figma.accentGoldAmber.withValues(alpha: 0.55),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(3, 4),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.14,
                      child: CustomPaint(painter: _KhatamWatermark()),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: FigmaTokens.ornamentGold.withValues(
                              alpha: 0.5,
                            ),
                            width: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CrescentOrnament(size: 16, alpha: 0.95),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: FigmaTokens.ornamentGold.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'الجزء ${arabicNumeral(juzNum)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily:
                                          FigmaTokens.fontFamilyArabicSerif,
                                      fontSize: 11,
                                      height: 1.2,
                                      color: FigmaTokens.accentGoldLight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Center(
                          child: Text(
                            nameAr,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            softWrap: true,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: FigmaTokens.fontFamilyArabicSerif,
                              fontSize: 23,
                              height: 1.35,
                              color: FigmaTokens.textOnDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: Text(
                            nameEn,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: figma.accentGoldLight,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Center(
                          child: Text(
                            'Juz $juzNum',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontSize: 10.5,
                              color: Colors.white.withValues(alpha: 0.62),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${juzStartSurah(juzNum)}:${juzStartAyah(juzNum)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: FigmaTokens.fontFamilyUiSans,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (onPlay != null)
                              _PlayBadge(juzNum: juzNum, onPlay: onPlay!)
                            else
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 18,
                                color: figma.accentGoldAmber,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayBadge extends StatelessWidget {
  final int juzNum;
  final VoidCallback onPlay;
  const _PlayBadge({required this.juzNum, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: FigmaTokens.brandMidGreen,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPlay,
        child: Tooltip(
          message: 'Play Juz $juzNum',
          child: const Padding(
            padding: EdgeInsets.all(7),
            child: Icon(
              Icons.play_arrow_rounded,
              size: 18,
              color: FigmaTokens.textOnDark,
            ),
          ),
        ),
      ),
    );
  }
}

/// Faint 8-point khatam lattice watermark on each spine.
class _KhatamWatermark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = FigmaTokens.ornamentGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.34;
    for (var k = 0; k < 8; k++) {
      final start =
          center + Offset.fromDirection(k * 0.7853981633974483, r * 0.55);
      final end = center + Offset.fromDirection(k * 0.7853981633974483, r);
      canvas.drawLine(start, end, stroke);
    }
    final squarePath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: r));
    canvas.drawPath(squarePath, stroke);
  }

  @override
  bool shouldRepaint(covariant _KhatamWatermark oldDelegate) => false;
}
