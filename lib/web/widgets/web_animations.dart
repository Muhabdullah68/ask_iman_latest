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
export '../../shared/widgets/scroll_scene.dart';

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
    this.duration = const Duration(milliseconds: 380),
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
          // 500ms (was 1200ms): sections stayed blank too long on navigation.
          _delayTimer = Timer(const Duration(milliseconds: 500), () {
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

class _WaterSurfaceState extends _AmbientState<WaterSurface> {
  @override
  Duration get period => widget.period;

  AnimationController get _controller => controller;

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
        final y =
            base +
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

// ══════════════════════════════════════════════════════════════════════════════
// HERO MOTION — entrance choreography and calm ambient movement
// ══════════════════════════════════════════════════════════════════════════════

/// Base class for looping ambient motion that stops under reduced motion.
abstract class _AmbientState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin {
  Duration get period;
  bool get reverse => false;

  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: period,
  );

  bool get reduced => MediaQuery.of(context).disableAnimations;

  ScrollPosition? _position;
  bool _onScreen = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = Scrollable.maybeOf(context)?.position;
    if (!identical(pos, _position)) {
      _position?.removeListener(_checkVisible);
      _position = pos?..addListener(_checkVisible);
    }
    _sync();
  }

  /// Pauses the loop while the widget is scrolled out of view, so ambient
  /// motion costs nothing once the reader has moved on.
  void _checkVisible() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final h = MediaQuery.sizeOf(context).height;
    final visible = top < h && top + box.size.height > 0;
    if (visible != _onScreen) {
      _onScreen = visible;
      _sync();
    }
  }

  void _sync() {
    if (reduced || !_onScreen) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat(reverse: reverse);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_checkVisible);
    controller.dispose();
    super.dispose();
  }
}

/// Fades and lifts [child] into place once, [delay] after first build.
class HeroEntrance extends StatefulWidget {
  const HeroEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 560),
    this.rise = 16,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double rise;

  @override
  State<HeroEntrance> createState() => _HeroEntranceState();
}

class _HeroEntranceState extends State<HeroEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutCubic,
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.value = 1;
    } else if (_timer == null && _c.value == 0) {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, widget.rise * (1 - _t.value)),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// A band of light sweeping slowly across [child] (e.g. gold lettering).
class LightSweep extends StatefulWidget {
  const LightSweep({
    super.key,
    required this.child,
    this.period = const Duration(seconds: 7),
    this.highlight = const Color(0xFFFFF4D6),
  });

  final Widget child;
  final Duration period;
  final Color highlight;

  @override
  State<LightSweep> createState() => _LightSweepState();
}

class _LightSweepState extends _AmbientState<LightSweep> {
  @override
  Duration get period => widget.period;

  @override
  Widget build(BuildContext context) {
    if (reduced) return widget.child;
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) {
        // The sweep crosses during the first 30% of each loop, then rests.
        final p = (controller.value / 0.3).clamp(0.0, 1.0);
        final x = -1.5 + 3.0 * p;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(x - 0.5, -0.3),
            end: Alignment(x + 0.5, 0.3),
            colors: [
              Colors.transparent,
              widget.highlight.withValues(alpha: 0.85),
              Colors.transparent,
            ],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

/// Very slow zoom in and out ("Ken Burns") for a background photograph.
class SlowZoom extends StatefulWidget {
  const SlowZoom({
    super.key,
    required this.child,
    this.scale = 1.06,
    this.period = const Duration(seconds: 26),
    this.alignment = Alignment.centerRight,
  });

  final Widget child;
  final double scale;
  final Duration period;
  final Alignment alignment;

  @override
  State<SlowZoom> createState() => _SlowZoomState();
}

class _SlowZoomState extends _AmbientState<SlowZoom> {
  @override
  Duration get period => widget.period;
  @override
  bool get reverse => true;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) => Transform.scale(
        scale:
            1 +
            (widget.scale - 1) * Curves.easeInOut.transform(controller.value),
        alignment: widget.alignment,
        child: child,
      ),
    );
  }
}

/// Gentle pendulum sway for a hanging object, pivoting at its top.
class HangingSway extends StatefulWidget {
  const HangingSway({
    super.key,
    required this.child,
    this.degrees = 2.2,
    this.period = const Duration(seconds: 5),
  });

  final Widget child;
  final double degrees;
  final Duration period;

  @override
  State<HangingSway> createState() => _HangingSwayState();
}

class _HangingSwayState extends _AmbientState<HangingSway> {
  @override
  Duration get period => widget.period;
  @override
  bool get reverse => true;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(controller.value) * 2 - 1;
        return Transform.rotate(
          angle: t * widget.degrees * math.pi / 180,
          alignment: Alignment.topCenter,
          child: child,
        );
      },
    );
  }
}

/// Soft motes of light rising slowly, like dust in lamplight.
class NoorParticles extends StatefulWidget {
  const NoorParticles({
    super.key,
    this.count = 34,
    this.color = const Color(0xFFF3D58A),
    this.period = const Duration(seconds: 30),
  });

  final int count;
  final Color color;
  final Duration period;

  @override
  State<NoorParticles> createState() => _NoorParticlesState();
}

class _NoorParticlesState extends _AmbientState<NoorParticles> {
  @override
  Duration get period => widget.period;

  late final List<_Mote> _motes = () {
    final r = math.Random(7);
    return List.generate(
      widget.count,
      (_) => _Mote(
        x: r.nextDouble(),
        y: r.nextDouble(),
        size: 1.2 + r.nextDouble() * 2.6,
        speed: 0.5 + r.nextDouble(),
        drift: r.nextDouble() * 2 * math.pi,
        alpha: 0.25 + r.nextDouble() * 0.45,
      ),
    );
  }();

  @override
  Widget build(BuildContext context) {
    if (reduced) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _NoorPainter(controller, _motes, widget.color),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Mote {
  const _Mote({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.drift,
    required this.alpha,
  });
  final double x, y, size, speed, drift, alpha;
}

class _NoorPainter extends CustomPainter {
  _NoorPainter(this.t, this.motes, this.color) : super(repaint: t);
  final Animation<double> t;
  final List<_Mote> motes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    for (final m in motes) {
      // Rise one full height per loop (speed is an integer multiple so the
      // loop is seamless), with a small sideways waver.
      final cycles = m.speed > 1 ? 2 : 1;
      final yy = (m.y - t.value * cycles) % 1.0;
      final xx =
          m.x + 0.012 * math.sin(2 * math.pi * t.value * cycles * 2 + m.drift);
      // Fade in near the bottom and out near the top.
      final edge = math.min(yy, 1 - yy).clamp(0.0, 0.2) / 0.2;
      final c = Offset(xx * size.width, yy * size.height);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: m.alpha * edge),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: m.size * 3));
      canvas.drawCircle(c, m.size * 3, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _NoorPainter old) => false;
}

/// A thin eight-point star (khatam) outline turning very slowly.
class TurningRosette extends StatefulWidget {
  const TurningRosette({
    super.key,
    required this.color,
    this.period = const Duration(seconds: 90),
    this.strokeWidth = 1,
  });

  final Color color;
  final Duration period;
  final double strokeWidth;

  @override
  State<TurningRosette> createState() => _TurningRosetteState();
}

class _TurningRosetteState extends _AmbientState<TurningRosette> {
  @override
  Duration get period => widget.period;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => Transform.rotate(
            angle: controller.value * 2 * math.pi,
            child: CustomPaint(
              painter: _RosettePainter(widget.color, widget.strokeWidth),
              size: Size.infinite,
            ),
          ),
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  const _RosettePainter(this.color, this.strokeWidth);
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    // Two overlapping squares make the eight-point star; rings frame it.
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = rot + i * math.pi / 2;
        final pt = c + Offset(math.cos(a), math.sin(a)) * r * 0.86;
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, p);
    }
    canvas.drawCircle(c, r * 0.98, p);
    canvas.drawCircle(
      c,
      r * 0.6,
      p..color = color.withValues(alpha: color.a * 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant _RosettePainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

/// A static tiled eight-point-star lattice, drawn once and cached. Keep the
/// colour at 3–8% alpha so it never competes with text.
class GeometricPattern extends StatelessWidget {
  const GeometricPattern({super.key, required this.color, this.tile = 64});

  final Color color;
  final double tile;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _LatticePainter(color, tile),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _LatticePainter extends CustomPainter {
  const _LatticePainter(this.color, this.tile);
  final Color color;
  final double tile;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    final r = tile * 0.42;
    for (var y = 0.0; y < size.height + tile; y += tile) {
      for (var x = 0.0; x < size.width + tile; x += tile) {
        final c = Offset(x, y);
        for (final rot in [0.0, math.pi / 4]) {
          final path = Path();
          for (var i = 0; i < 4; i++) {
            final a = rot + i * math.pi / 2;
            final pt = c + Offset(math.cos(a), math.sin(a)) * r;
            i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
          }
          path.close();
          canvas.drawPath(path, p);
        }
        // Small diamond linking neighbouring stars.
        final d = Offset(x + tile / 2, y + tile / 2);
        final k = tile * 0.12;
        canvas.drawPath(
          Path()
            ..moveTo(d.dx, d.dy - k)
            ..lineTo(d.dx + k, d.dy)
            ..lineTo(d.dx, d.dy + k)
            ..lineTo(d.dx - k, d.dy)
            ..close(),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LatticePainter old) =>
      old.color != color || old.tile != tile;
}
