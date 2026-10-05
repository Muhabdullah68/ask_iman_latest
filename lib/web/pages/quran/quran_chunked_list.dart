// lib/web/pages/quran/quran_chunked_list.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — Chunked list for long Quran content
//
// A `ListView.separated(shrinkWrap: true, physics:
// NeverScrollableScrollPhysics())` inside a page scroll looks virtualised but
// is not: it builds every child on frame one. For Al-Baqarah that meant 286
// ayah cards × 3 columns constructed before anything could paint.
//
// [QuranChunkedList] keeps the same visual result (one continuous page scroll,
// no nested scrollbars) while only building a window of children. It extends
// that window automatically as the sentinel approaches the bottom of the
// viewport, and exposes a "Continue" button as a manual fallback.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../../widgets/web_animations.dart' show revealScrollPosition;

class QuranChunkedList<T> extends StatefulWidget {
  final List<T> items;
  final IndexedWidgetBuilder itemBuilder;
  final Widget Function(BuildContext, int)? separatorBuilder;

  /// Items built on the first frame, and added per extension.
  final int chunkSize;

  final String continueLabel;
  final EdgeInsetsGeometry padding;

  const QuranChunkedList({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.separatorBuilder,
    this.chunkSize = 24,
    this.continueLabel = 'Continue reading',
    this.padding = EdgeInsets.zero,
  });

  @override
  State<QuranChunkedList<T>> createState() => _QuranChunkedListState<T>();
}

class _QuranChunkedListState<T> extends State<QuranChunkedList<T>> {
  final GlobalKey _sentinelKey = GlobalKey();
  int _revealed = 0;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    _revealed = widget.chunkSize;
  }

  @override
  void didUpdateWidget(covariant QuranChunkedList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new surah means a new list: reset the window rather than keeping a
    // stale count that could exceed the new length.
    if (!identical(oldWidget.items, widget.items)) {
      _revealed = widget.chunkSize;
    }
  }

  void _extend() {
    if (!mounted) return;
    final next = (_revealed + widget.chunkSize).clamp(0, widget.items.length);
    if (next == _revealed) return;
    setState(() => _revealed = next);
  }

  void _probe() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || _revealed >= widget.items.length) return;

      final position = revealScrollPosition(context);
      final sentinel =
          _sentinelKey.currentContext?.findRenderObject() as RenderBox?;
      if (position == null || sentinel == null) return;
      if (!position.hasContentDimensions || !sentinel.hasSize) return;

      final viewport =
          position.context.notificationContext?.findRenderObject()
              as RenderBox?;
      if (viewport == null || !viewport.hasSize) return;

      // Extend when the sentinel is within one viewport height of the bottom,
      // so the next window is always ready before the reader arrives.
      final gap =
          sentinel.localToGlobal(Offset.zero).dy -
          viewport.localToGlobal(Offset.zero).dy -
          viewport.size.height;
      if (gap < viewport.size.height) _extend();
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _revealed.clamp(0, widget.items.length);
    final children = <Widget>[];

    for (var i = 0; i < visible; i++) {
      if (i > 0 && widget.separatorBuilder != null) {
        children.add(widget.separatorBuilder!(context, i));
      }
      children.add(widget.itemBuilder(context, i));
    }

    if (visible < widget.items.length) {
      children.add(_sentinel());
    }

    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _sentinel() {
    _probe();
    return Padding(
      key: _sentinelKey,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: _extend,
          icon: const Icon(Icons.expand_more_rounded, size: 18),
          label: Text(widget.continueLabel),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          ),
        ),
      ),
    );
  }
}
