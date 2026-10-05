// lib/features/quran/tabs/translation_tab.dart
// TARJUMA TAB — Arabic + English translation (Sahih International)
// Sub-tabs: Surah | Juzz → tap → ArabicReadScreen(showTranslation: true)
//
// NOTE: All Bismillah-duplication fixes and Mushaf-style layout are handled
// inside ArabicReadScreen in talawat_tab.dart. No changes needed here beyond
// reusing those widgets.

import 'package:flutter/material.dart';
import 'talawat_tab.dart'; // To reuse Surah/Juz list components

// ══════════════════════════════════════════════════════════════════════════════
// TRANSLATION TAB
// ══════════════════════════════════════════════════════════════════════════════
class TranslationTab extends StatefulWidget {
  final String searchQuery;
  final bool useUrduFont;
  final String? arabicFont;
  final ValueNotifier<int>? subTabSync;
  const TranslationTab({
    super.key,
    this.searchQuery = '',
    this.useUrduFont = false,
    this.arabicFont,
    this.subTabSync,
  });

  @override
  State<TranslationTab> createState() => _TranslationTabState();
}

class _TranslationTabState extends State<TranslationTab>
    with SingleTickerProviderStateMixin {
  late TabController _sub;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _sub = TabController(length: 2, vsync: this);
    _sub.addListener(() {
      if (_isUpdating) return;
      _isUpdating = true;
      widget.subTabSync?.value = _sub.index;
      _isUpdating = false;
    });
    widget.subTabSync?.addListener(_onSync);
  }

  @override
  void didUpdateWidget(covariant TranslationTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.subTabSync?.removeListener(_onSync);
    widget.subTabSync?.addListener(_onSync);
  }

  void _onSync() {
    if (_isUpdating || !mounted) return;
    final target = widget.subTabSync?.value ?? 0;
    if (_sub.index != target) {
      _isUpdating = true;
      _sub.animateTo(target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _isUpdating = false;
        }
      });
    }
  }

  @override
  void dispose() {
    widget.subTabSync?.removeListener(_onSync);
    _sub.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          SharedSubTabBar(controller: _sub),
          Expanded(
            child: TabBarView(
              controller: _sub,
              children: [
                TalawatSubListView(
                  mode: ReadMode.tarjuma,
                  searchQuery: widget.searchQuery,
                  useUrduFont: widget.useUrduFont,
                  arabicFont: widget.arabicFont,
                  isJuz: false,
                ),
                TalawatSubListView(
                  mode: ReadMode.tarjuma,
                  searchQuery: widget.searchQuery,
                  useUrduFont: widget.useUrduFont,
                  arabicFont: widget.arabicFont,
                  isJuz: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
