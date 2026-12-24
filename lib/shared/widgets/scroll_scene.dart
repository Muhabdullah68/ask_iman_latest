// Shared by the website and the app: a scroll-linked entrance for sections.

import 'package:flutter/material.dart';

/// Scroll-linked entrance: as [child] travels up from the bottom of the
/// viewport it rises, fades in and scales to full size, tracking the scroll
/// position (scroll back up and it eases back). [from] picks the direction:
/// Offset(0, 1) rises from below, Offset(-1, 0) slides in from the left.
/// Static under reduced motion.
class ScrollScene extends StatefulWidget {
  const ScrollScene({
    super.key,
    required this.child,
    this.from = const Offset(0, 1),
    this.distance = 56,
    this.minScale = 0.96,
    this.span = 0.38,
  });

  final Widget child;
  final Offset from;
  final double distance;
  final double minScale;

  /// Fraction of the viewport height over which the entrance plays.
  final double span;

  @override
  State<ScrollScene> createState() => _ScrollSceneState();
}

class _ScrollSceneState extends State<ScrollScene> {
  ScrollPosition? _position;
  // Starts hidden; the first layout pass sets the real value, so a section
  // already on screen animates in rather than popping.
  double _t = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pos = Scrollable.maybeOf(context)?.position;
    if (!identical(pos, _position)) {
      _position?.removeListener(_update);
      _position = pos?..addListener(_update);
      WidgetsBinding.instance.addPostFrameCallback((_) => _update());
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_update);
    super.dispose();
  }

  void _update() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final vh = MediaQuery.sizeOf(context).height;
    final top = box.localToGlobal(Offset.zero).dy;
    // 0 when the top edge is at the bottom of the screen, 1 once it has
    // climbed [span] of the viewport.
    final t = ((vh - top) / (vh * widget.span)).clamp(0.0, 1.0);
    if ((t - _t).abs() > 0.004) setState(() => _t = t);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    // A short tween smooths jumps (first layout, fast flicks) while still
    // following the scroll.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _t),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      child: widget.child,
      builder: (context, t, child) {
        final shift = widget.from * (widget.distance * (1 - t));
        final scale = widget.minScale + (1 - widget.minScale) * t;
        return Opacity(
          opacity: (0.1 + 0.9 * t).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: shift,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}
