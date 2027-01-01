// lib/web/widgets/web_widgets.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Reusable page primitives
//
// Small building blocks shared across the website pages: mint page background,
// section headers with eyebrow chips, feature tiles, pill stats, primary /
// outline buttons, hover-lift cards and a scroll-to-top CTA.
// All colors use context.figma (ThemeExtension) for proper dark/light mode.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import '../../core/theme/figma_tokens.dart';
import 'web_animations.dart';
import 'web_footer.dart';

// ── Canonical content rail ────────────────────────────────────────────────
// Single source of truth for the website's reading column. Home pinned its
// sections to 1240 while the Quran section used 1180 and the footer 1200, so
// the same page could visibly jog by 60px as the reader scrolled. Everything
// now resolves against this one constant.
const double kWebContentMaxWidth = 1240;

/// Content width for the current window: the classic 1240px up to a 1400px
/// window, then 88% of the window up to 1920px, so large, ultrawide and
/// zoomed-out screens use their space instead of a narrow centred column.
/// Reading text keeps its own narrower measure where a page sets one.
double webRailWidth(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  if (w <= 1400) return kWebContentMaxWidth;
  return (w * 0.88).clamp(kWebContentMaxWidth, 1920.0);
}

/// Centres its child inside the canonical reading column and keeps a safe
/// gutter on narrow viewports. Use for any section that should line up with
/// the footer and the homepage sections.
class WebContentRail extends StatelessWidget {
  final Widget child;

  /// Null = the responsive [webRailWidth].
  final double? maxWidth;

  /// Horizontal breathing room applied outside the rail on every viewport.
  /// Set to 0 for bands that manage their own inner padding.
  final double gutter;

  const WebContentRail({
    super.key,
    required this.child,
    this.maxWidth,
    this.gutter = 24,
  });

  @override
  Widget build(BuildContext context) {
    final inner = gutter <= 0
        ? child
        : Padding(
            padding: EdgeInsets.symmetric(horizontal: gutter),
            child: child,
          );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? webRailWidth(context),
        ),
        child: inner,
      ),
    );
  }
}

// ── Mint page background ──────────────────────────────────────────────────
class WebPageScaffold extends StatelessWidget {
  final Widget child;
  final Widget? top;

  /// Null = the responsive [webRailWidth].
  final double? maxWidth;
  final Color? backgroundColor;

  const WebPageScaffold({
    super.key,
    required this.child,
    this.top,
    this.maxWidth,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor ?? context.figma.surfaceBackground,
      alignment: Alignment.topCenter,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              physics: webScrollPhysics,
              dragDevices: {
                PointerDeviceKind.mouse,
                PointerDeviceKind.touch,
                PointerDeviceKind.trackpad,
                PointerDeviceKind.stylus,
              },
            ),
            child: SingleChildScrollView(
              physics: webScrollPhysics,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ?top,
                        WebContentRail(child: child, maxWidth: maxWidth),
                      ],
                    ),
                    const SizedBox(height: 56),
                    const WebFooter(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────
class WebSectionHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const WebSectionHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: figma.accentGoldSurface,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            eyebrow.toUpperCase(),
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              color: figma.accentGoldAmber,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  color: figma.textHeading,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 16),
              InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel!,
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: figma.accentGoldAmber,
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: figma.accentGoldAmber,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 8),
          Text(
            subtitle!,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 14.5,
              height: 1.55,
              color: figma.textBody,
            ),
          ),
        ],
        const SizedBox(height: 12),
        GoldReveal(
          width: 56,
          height: 3,
          delay: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}

// ── Feature tile (white card + mint circular icon) ────────────────────────
class WebFeatureTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? iconColor;

  const WebFeatureTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return HoverLift(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: figma.surfaceCard,
          borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
          border: Border.all(color: figma.borderHairline),
          boxShadow: figma.cardShadows,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: iconColor ?? figma.surfacePanelMint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: FigmaTokens.brandDeepGreen, size: 26),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: figma.textHeading,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 11.5,
                  color: figma.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Primary / outline buttons ─────────────────────────────────────────────
class WebButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool outlined;
  final bool fullWidth;
  final bool loading;

  const WebButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
    this.fullWidth = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;

    if (loading) {
      return ElevatedButton(
        onPressed: null,
        style: ElevatedButton.styleFrom(
          backgroundColor: FigmaTokens.brandDeepGreen,
          foregroundColor: FigmaTokens.textOnDark,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
          ),
        ),
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: FigmaTokens.textOnDark,
          ),
        ),
      );
    }

    final child = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: fullWidth
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );

    if (outlined) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: figma.brandDeepGreen,
          side: BorderSide(color: figma.brandMidGreen, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
          ),
          overlayColor: FigmaTokens.accentGoldAmber.withOpacity(0.1),
        ),
        child: child,
      );
    }
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: FigmaTokens.brandDeepGreen,
        foregroundColor: FigmaTokens.textOnDark,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
        ),
        overlayColor: Colors.white.withOpacity(0.12),
      ),
      child: child,
    );
  }
}

// ── Pill stat ─────────────────────────────────────────────────────────────
class WebStatPill extends StatelessWidget {
  final String value;
  final String label;

  const WebStatPill({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: figma.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: figma.cardShadows,
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: figma.brandDeepGreen,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: figma.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hover lift (desktop pointer only) ─────────────────────────────────────
class HoverLift extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double lift;
  final ValueChanged<bool>? onHoverChanged;

  /// Optional gold glow applied while hovered. Defaults to null, which keeps
  /// the plain scale + ink-splash behaviour for callers that pass nothing.
  final Color? glowColor;
  final double glowBlur;
  final double glowSpread;

  const HoverLift({
    super.key,
    required this.child,
    this.onTap,
    this.lift = 1.02,
    this.onHoverChanged,
    this.glowColor,
    this.glowBlur = 22,
    this.glowSpread = 1,
  });

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
    widget.onHoverChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: AnimatedScale(
        scale: _hovered ? widget.lift : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
            boxShadow: _hovered && widget.glowColor != null
                ? [
                    BoxShadow(
                      color: widget.glowColor!,
                      blurRadius: widget.glowBlur,
                      spreadRadius: widget.glowSpread,
                    ),
                  ]
                : const [],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
              splashColor: FigmaTokens.accentGoldAmber.withOpacity(0.08),
              highlightColor: FigmaTokens.accentGoldAmber.withOpacity(0.03),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Dark section band ─────────────────────────────────────────────────────
class WebDarkBand extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const WebDarkBand({
    super.key,
    required this.child,
    this.maxWidth = kWebContentMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: FigmaTokens.darkBandGradient),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: WebContentRail(child: child, maxWidth: maxWidth),
      ),
    );
  }
}
