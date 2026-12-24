// lib/web/widgets/web_animations.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Animation utilities
//
// Reusable animation widgets and extensions for the Islamic website.
// Custom widgets for scroll-triggered reveals, parallax, shimmer loading,
// and micro-interactions.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/theme/figma_tokens.dart';

// ══════════════════════════════════════════════════════════════════════════════
// SCROLL REVEAL — fades + slides up when scrolled into viewport
// ══════════════════════════════════════════════════════════════════════════════

/// Finds the scrollable that actually drives page scrolling.
///
/// [Scrollable.maybeOf] returns the *nearest* enclosing scrollable, which is
/// wrong whenever a reveal sits inside a nested viewport (a `GridView`, a
/// `ListView`, a `SingleChildScrollView`) — that inner position never emits
/// scroll activity, so reveal gates attached to it would never fire and the
/// content would stay stuck at zero opacity. Walking the ancestor chain and
/// preferring the first position with real scrollable extent keeps reveals
/// working even if a nested scrollable is reintroduced later.
ScrollPosition? revealScrollPosition(BuildContext context) {
  final nearest = Scrollable.maybeOf(context)?.position;
  if (nearest == null) return null;
  if (nearest.hasContentDimensions && nearest.maxScrollExtent > 0) {
    return nearest;
  }
  ScrollPosition? pagePosition;
  context.visitAncestorElements((element) {
    final state = element is StatefulElement ? element.state : null;
    if (state is ScrollableState) {
      final position = state.position;
      if (position.hasContentDimensions && position.maxScrollExtent > 0) {
        pagePosition = position;
        return false;
      }
      pagePosition ??= position;
    }
    return true;
  });
  return pagePosition;
}

class ScrollReveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset slideOffset;
  final bool autoStart;

  /// When true, listens to the enclosing [Scrollable]'s
  /// [ScrollPosition.isScrollingNotifier] so the reveal still fires for
  /// sections that start below the fold. Off by default so pages that rely on
  /// load-time-only reveals keep their exact behaviour.
  final bool scrollTriggered;

  const ScrollReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 500),
    this.slideOffset = const Offset(0, 30),
    this.autoStart = false,
    this.scrollTriggered = false,
  });

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasAnimated = false;
  ScrollPosition? _position;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    if (widget.autoStart) {
      _controller.forward();
      _hasAnimated = true;
      return;
    }
    if (widget.scrollTriggered) {
      // ScrollNotifications are dispatched upward from the scrollable, so a
      // NotificationListener nested inside the scroll view never receives
      // them. Listening to the position's isScrollingNotifier does work.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _position = revealScrollPosition(context);
        _position?.isScrollingNotifier.addListener(_onScrollActivity);
        _checkVisibility();
        if (!_hasAnimated) {
          // Safety net: never leave content stuck at zero opacity, even if no
          // scroll activity is ever observed.
          _delayTimer = Timer(const Duration(milliseconds: 1200), () {
            if (mounted) _startReveal();
          });
        }
      });
    }
  }

  void _onScrollActivity() {
    _checkVisibility();
  }

  @override
  void dispose() {
    _position?.isScrollingNotifier.removeListener(_onScrollActivity);
    _position = null;
    _delayTimer?.cancel();
    _delayTimer = null;
    _controller.dispose();
    super.dispose();
  }

  void _startReveal({Duration? delay}) {
    if (_hasAnimated || !mounted) return;
    _hasAnimated = true;
    _position?.isScrollingNotifier.removeListener(_onScrollActivity);
    _position = null;
    _delayTimer?.cancel();
    _delayTimer = null;
    if (delay == null || delay <= Duration.zero) {
      _controller.forward();
      return;
    }
    _delayTimer = Timer(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) return widget.child;
    if (_hasAnimated) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut),
        child: SlideTransition(
          position: Tween<Offset>(begin: widget.slideOffset, end: Offset.zero)
              .animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: Curves.easeOutCubic,
                ),
              ),
          child: widget.child,
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (_hasAnimated) return false;
        if (notification is ScrollUpdateNotification ||
            notification is ScrollEndNotification) {
          _checkVisibility();
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _checkVisibility();
          });
          return widget.child;
        },
      ),
    );
  }

  void _checkVisibility() {
    if (_hasAnimated || !mounted) return;
    final box = context.findRenderObject();
    if (box == null || box is! RenderBox) return;
    final size = box.size;
    final position = box.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.of(context).size.height;
    if (position.dy < screenHeight * 0.85 && position.dy + size.height > 0) {
      _startReveal(delay: widget.delay);
    }
  }
}

/// Scroll-triggered fade + slide reveal for a single grid tile, offset by its
/// [index] so a row of cards cascades in. Unlike [ScrollReveal] this is meant
/// to wrap items produced by a builder (grids), where each tile needs its
/// own reveal gate rather than one gate around the whole section.
class StaggeredReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration stagger;
  final Duration duration;
  final Offset slideOffset;

  const StaggeredReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.stagger = const Duration(milliseconds: 55),
    this.duration = const Duration(milliseconds: 420),
    this.slideOffset = const Offset(0, 18),
  });

  @override
  State<StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<StaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  ScrollPosition? _position;
  Timer? _delayTimer;
  Timer? _fallbackTimer;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _position = revealScrollPosition(context);
      _position?.isScrollingNotifier.addListener(_checkVisibility);
      _checkVisibility();
      if (!_revealed) {
        // Safety net: never leave a tile stuck at zero opacity, even if no
        // scroll activity is ever observed.
        _fallbackTimer = Timer(const Duration(milliseconds: 1200), () {
          if (mounted) _reveal();
        });
      }
    });
  }

  @override
  void dispose() {
    _position?.isScrollingNotifier.removeListener(_checkVisibility);
    _position = null;
    _delayTimer?.cancel();
    _delayTimer = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    _controller.dispose();
    super.dispose();
  }

  void _checkVisibility() {
    if (_revealed || !mounted) return;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _reveal();
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final screenHeight = MediaQuery.maybeOf(context)?.size.height ?? 0.0;
    if (screenHeight <= 0) return;
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < screenHeight * 0.9 && y + box.size.height > 0) {
      _reveal();
    }
  }

  void _reveal() {
    if (_revealed) return;
    _revealed = true;
    _position?.isScrollingNotifier.removeListener(_checkVisibility);
    _position = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    _delayTimer?.cancel();
    _delayTimer = Timer(widget.stagger * widget.index, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _controller.value.clamp(0.0, 1.0),
          child: FractionalTranslation(
            translation: Offset(0, widget.slideOffset.dy * (1.0 - curve.value)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PARALLAX SCROLL — child drifts slower than the page as it scrolls
// ══════════════════════════════════════════════════════════════════════════════

class ParallaxScroll extends StatefulWidget {
  final Widget child;

  /// Drift strength (0 = static, ~0.2–0.35 = subtle, 0.5+ = strong).
  final double factor;

  /// Max travel, in fraction of the viewport height, applied on each side.
  final double maxTravel;

  const ParallaxScroll({
    super.key,
    required this.child,
    this.factor = 0.2,
    this.maxTravel = 1.0,
  });

  @override
  State<ParallaxScroll> createState() => _ParallaxScrollState();
}

class _ParallaxScrollState extends State<ParallaxScroll> {
  double _progress = 0;
  bool _init = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) return widget.child;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollUpdateNotification ||
            notification is ScrollEndNotification) {
          _update();
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (!_init) {
            _init = true;
            WidgetsBinding.instance.addPostFrameCallback((_) => _update());
          }
          return ClipRect(
            child: Transform.translate(
              offset: Offset(0, _offset),
              child: widget.child,
            ),
          );
        },
      ),
    );
  }

  double get _offset {
    final screenHeight = MediaQuery.of(context).size.height;
    final travel = screenHeight * widget.factor;
    return -_progress * travel * widget.maxTravel;
  }

  void _update() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box == null || box is! RenderBox) return;
    final position = box.localToGlobal(Offset.zero);
    final height = box.size.height;
    final screenHeight = MediaQuery.of(context).size.height;
    if (screenHeight <= 0) return;
    final center = position.dy + height / 2;
    final progress = ((screenHeight / 2 - center) / (screenHeight / 2)).clamp(
      -1.0,
      1.0,
    );
    if ((progress - _progress).abs() < 0.001) return;
    setState(() => _progress = progress);
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// STAGGERED GRID — children entrance with incremental delays
// ══════════════════════════════════════════════════════════════════════════════

class StaggeredEntrance extends StatelessWidget {
  final List<Widget> children;
  final Duration staggerDelay;
  final Duration childDuration;
  final Offset slideOffset;
  final Axis direction;

  const StaggeredEntrance({
    super.key,
    required this.children,
    this.staggerDelay = const Duration(milliseconds: 80),
    this.childDuration = const Duration(milliseconds: 450),
    this.slideOffset = const Offset(0, 25),
    this.direction = Axis.vertical,
  });

  @override
  Widget build(BuildContext context) {
    return ScrollReveal(
      duration: Duration(
        milliseconds:
            childDuration.inMilliseconds +
            children.length * staggerDelay.inMilliseconds,
      ),
      slideOffset: Offset.zero,
      child: _StaggeredBody(
        children: children,
        staggerDelay: staggerDelay,
        childDuration: childDuration,
        slideOffset: slideOffset,
        direction: direction,
      ),
    );
  }
}

class _StaggeredBody extends StatefulWidget {
  final List<Widget> children;
  final Duration staggerDelay;
  final Duration childDuration;
  final Offset slideOffset;
  final Axis direction;

  const _StaggeredBody({
    required this.children,
    required this.staggerDelay,
    required this.childDuration,
    required this.slideOffset,
    required this.direction,
  });

  @override
  State<_StaggeredBody> createState() => _StaggeredBodyState();
}

class _StaggeredBodyState extends State<_StaggeredBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasAnimated = false;

  @override
  void initState() {
    super.initState();
    final totalDuration =
        widget.children.length * widget.staggerDelay.inMilliseconds;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: totalDuration + widget.childDuration.inMilliseconds,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasAnimated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
    }
    return widget.direction == Axis.vertical
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(widget.children.length, (i) {
              return _buildAnimatedChild(i, widget.children[i]);
            }),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(widget.children.length, (i) {
              return Expanded(
                child: _buildAnimatedChild(i, widget.children[i]),
              );
            }),
          );
  }

  Widget _buildAnimatedChild(int index, Widget child) {
    final start =
        index *
        widget.staggerDelay.inMilliseconds /
        _controller.duration!.inMilliseconds;
    final end = math.min(
      (index * widget.staggerDelay.inMilliseconds +
              widget.childDuration.inMilliseconds) /
          _controller.duration!.inMilliseconds,
      1.0,
    );
    final interval = Interval(
      start,
      end.clamp(0.0, 1.0),
      curve: Curves.easeOut,
    );
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: interval),
      child: SlideTransition(
        position: Tween<Offset>(begin: widget.slideOffset, end: Offset.zero)
            .animate(
              CurvedAnimation(
                parent: _controller,
                curve: Interval(
                  start,
                  end.clamp(0.0, 1.0),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ),
        child: child,
      ),
    );
  }

  void _checkVisibility() {
    if (_hasAnimated || !mounted) return;
    final box = context.findRenderObject();
    if (box == null || box is! RenderBox) return;
    final position = box.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.of(context).size.height;
    if (position.dy < screenHeight * 0.85 &&
        position.dy + box.size.height > 0) {
      _hasAnimated = true;
      _controller.forward();
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SHIMMER BOX — skeleton loading placeholder
// ══════════════════════════════════════════════════════════════════════════════

class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? FigmaTokens.darkCard
        : FigmaTokens.surfacePanelMint;
    final highlightColor = isDark
        ? FigmaTokens.darkSurface
        : FigmaTokens.surfaceBackgroundAlt;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

/// Multiple shimmer lines stacked
class ShimmerLines extends StatelessWidget {
  final int lineCount;
  final double lineHeight;
  final double spacing;
  final List<double>? widths;

  const ShimmerLines({
    super.key,
    this.lineCount = 3,
    this.lineHeight = 14,
    this.spacing = 10,
    this.widths,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(lineCount, (i) {
        final w = widths != null && i < widths!.length
            ? widths![i]
            : double.infinity;
        return Padding(
          padding: EdgeInsets.only(bottom: i < lineCount - 1 ? spacing : 0),
          child: ShimmerBox(width: w, height: lineHeight),
        );
      }),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// GOLD REVEAL — accent bar that animates width from 0 to target
// ══════════════════════════════════════════════════════════════════════════════

class GoldReveal extends StatefulWidget {
  final double width;
  final double height;
  final Duration duration;
  final Duration delay;

  const GoldReveal({
    super.key,
    this.width = 72,
    this.height = 3,
    this.duration = const Duration(milliseconds: 600),
    this.delay = Duration.zero,
  });

  @override
  State<GoldReveal> createState() => _GoldRevealState();
}

class _GoldRevealState extends State<GoldReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _hasAnimated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!_hasAnimated) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _checkVisibility(),
          );
        }
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Container(
              width: widget.width * _controller.value,
              height: widget.height,
              decoration: BoxDecoration(
                gradient: FigmaTokens.progressGradient,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          },
        );
      },
    );
  }

  void _checkVisibility() {
    if (_hasAnimated || !mounted) return;
    final box = context.findRenderObject();
    if (box == null || box is! RenderBox) return;
    final position = box.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.of(context).size.height;
    if (position.dy < screenHeight * 0.9) {
      _hasAnimated = true;
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// ANIMATED COUNTER — counts up from 0 to target
// ══════════════════════════════════════════════════════════════════════════════

class AnimatedCounter extends StatefulWidget {
  final int target;
  final Duration duration;
  final TextStyle? style;
  final String suffix;

  const AnimatedCounter({
    super.key,
    required this.target,
    this.duration = const Duration(milliseconds: 1200),
    this.style,
    this.suffix = '',
  });

  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  bool _hasAnimated = false;
  ScrollPosition? _position;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = Tween<double>(
      begin: 0,
      end: widget.target.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _position = revealScrollPosition(context);
      _position?.isScrollingNotifier.addListener(_checkVisibility);
      if (!_hasAnimated) {
        // Safety net: never leave the counter showing 0 if no scroll activity
        // is ever observed.
        _fallbackTimer = Timer(const Duration(milliseconds: 1200), () {
          if (mounted) _startCounting();
        });
      }
    });
  }

  @override
  void dispose() {
    _position?.isScrollingNotifier.removeListener(_checkVisibility);
    _position = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    _controller.dispose();
    super.dispose();
  }

  void _startCounting() {
    if (_hasAnimated || !mounted) return;
    _hasAnimated = true;
    _position?.isScrollingNotifier.removeListener(_checkVisibility);
    _position = null;
    _fallbackTimer?.cancel();
    _fallbackTimer = null;
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasAnimated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
    }
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Text(
          '${_animation.value.round()}${widget.suffix}',
          style: widget.style,
        );
      },
    );
  }

  void _checkVisibility() {
    if (_hasAnimated || !mounted) return;
    final box = context.findRenderObject();
    if (box == null || box is! RenderBox) return;
    final position = box.localToGlobal(Offset.zero);
    final screenHeight = MediaQuery.of(context).size.height;
    if (position.dy < screenHeight * 0.9) {
      _startCounting();
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// HOVER GLOW — Enhanced HoverLift with gold glow shadow on hover
// ══════════════════════════════════════════════════════════════════════════════

class HoverGlow extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double lift;
  final Color glowColor;

  const HoverGlow({
    super.key,
    required this.child,
    this.onTap,
    this.lift = 1.015,
    this.glowColor = const Color(0x1AC9962C),
  });

  @override
  State<HoverGlow> createState() => _HoverGlowState();
}

class _HoverGlowState extends State<HoverGlow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? widget.lift : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: widget.glowColor,
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
              splashColor: FigmaTokens.accentGoldAmber.withOpacity(0.1),
              highlightColor: FigmaTokens.accentGoldAmber.withOpacity(0.04),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PULSE GLOW — gold glow ring that expands and fades on tap
// ══════════════════════════════════════════════════════════════════════════════

class PulseGlow extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Duration duration;

  const PulseGlow({
    super.key,
    required this.child,
    this.onTap,
    this.duration = const Duration(milliseconds: 400),
  });

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _glowOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.08,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
    _glowOpacity = Tween<double>(
      begin: 0.5,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pulse() {
    _controller.forward(from: 0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
              boxShadow: [
                BoxShadow(
                  color: FigmaTokens.accentGoldAmber.withOpacity(
                    _glowOpacity.value,
                  ),
                  blurRadius: 16 * _glowOpacity.value + 4,
                  spreadRadius: 2 * _glowOpacity.value,
                ),
              ],
            ),
            child: widget.child,
          ),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// PAGE TRANSITIONS — smooth fade + slide for route navigation
// ══════════════════════════════════════════════════════════════════════════════

class WebPageTransition {
  static PageRouteBuilder<T> slideFade<T>({
    required Widget page,
    Duration? duration,
  }) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionDuration: duration ?? const Duration(milliseconds: 250),
      reverseTransitionDuration: duration ?? const Duration(milliseconds: 200),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// RESPONSIVE SCROLL PHYSICS — platform-aware scroll behavior
// ══════════════════════════════════════════════════════════════════════════════

ScrollPhysics get webScrollPhysics {
  if (kIsWeb) {
    return const ClampingScrollPhysics();
  }
  return const BouncingScrollPhysics();
}

// ══════════════════════════════════════════════════════════════════════════════
// SECTION FADE-IN — wraps a section with scroll-triggered fade
// ══════════════════════════════════════════════════════════════════════════════

class SectionFadeIn extends StatelessWidget {
  final Widget child;
  final Duration delay;
  final double slideDistance;

  const SectionFadeIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.slideDistance = 20,
  });

  @override
  Widget build(BuildContext context) {
    return ScrollReveal(
      delay: delay,
      duration: const Duration(milliseconds: 500),
      slideOffset: Offset(0, slideDistance),
      child: child,
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// WATER SURFACE — slow, layered ripples, like a courtyard reflecting pool
// ══════════════════════════════════════════════════════════════════════════════

/// One ripple line or filled layer of a [WaterSurface].
class WaterLayer {
  const WaterLayer({
    required this.color,
    this.amplitude = 4,
    this.wavelength = 280,
    this.baseline = 0.5,
    this.cycles = 1,
    this.phase = 0,
    this.fill = false,
    this.strokeWidth = 1,
  });

  final Color color;

  /// Wave height in logical pixels.
  final double amplitude;

  /// Distance between crests in logical pixels.
  final double wavelength;

  /// Vertical rest position as a fraction of the height (0 = top).
  final double baseline;

  /// Whole wave periods travelled per animation loop. Integers keep the loop
  /// seamless; the sign sets the drift direction.
  final int cycles;
  final double phase;

  /// Fill from the wave down to the bottom instead of stroking a line.
  final bool fill;
  final double strokeWidth;
}

/// Decorative animated water: a few sine layers drifting at different speeds
/// so the surface reads as gently moving water rather than a looping pattern.
/// Static under reduced motion; never takes pointer events.
class WaterSurface extends StatefulWidget {
  const WaterSurface({
    super.key,
    required this.layers,
    this.period = const Duration(seconds: 16),
  });

  final List<WaterLayer> layers;
  final Duration period;

  @override
  State<WaterSurface> createState() => _WaterSurfaceState();
}

class _WaterSurfaceState extends State<WaterSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _WaterPainter(_controller, widget.layers),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _WaterPainter extends CustomPainter {
  _WaterPainter(this.t, this.layers) : super(repaint: t);

  final Animation<double> t;
  final List<WaterLayer> layers;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const step = 6.0;
    for (final layer in layers) {
      final shift = 2 * math.pi * (t.value * layer.cycles) + layer.phase;
      final base = size.height * layer.baseline;
      final path = Path();
      for (var x = 0.0; x <= size.width + step; x += step) {
        // Two summed sines give an irregular, natural-looking crest.
        final k = 2 * math.pi * x / layer.wavelength;
        final y = base +
            layer.amplitude * math.sin(k + shift) +
            layer.amplitude * 0.35 * math.sin(k * 2.3 - shift * 0.5);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final paint = Paint()
        ..color = layer.color
        ..isAntiAlias = true;
      if (layer.fill) {
        path
          ..lineTo(size.width + step, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(path, paint..style = PaintingStyle.fill);
      } else {
        canvas.drawPath(
          path,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = layer.strokeWidth,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaterPainter oldDelegate) =>
      oldDelegate.layers != layers;
}

// ══════════════════════════════════════════════════════════════════════════════
// SCROLL DEPTH — background that drifts slower than the page (true parallax)
// ══════════════════════════════════════════════════════════════════════════════

/// Moves [child] down by `scrollOffset * factor` (capped at [maxShift]) so it
/// appears to sit deeper than the content above it. The child should be
/// laid out [maxShift] taller than its slot so no gap ever shows.
///
/// Unlike a NotificationListener (which only hears scrollables *inside* it),
/// this listens to the page's own scroll position.
class ScrollDepth extends StatefulWidget {
  const ScrollDepth({
    super.key,
    required this.child,
    this.factor = 0.25,
    this.maxShift = 60,
  });

  final Widget child;
  final double factor;
  final double maxShift;

  @override
  State<ScrollDepth> createState() => _ScrollDepthState();
}

class _ScrollDepthState extends State<ScrollDepth> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
  }

  @override
  Widget build(BuildContext context) {
    final position = _position;
    if (position == null || MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: position,
      builder: (context, child) {
        final px = position.hasPixels ? position.pixels : 0.0;
        final dy = (px * widget.factor).clamp(0.0, widget.maxShift);
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: widget.child,
    );
  }
}
