// lib/web/pages/quran/tafseer_web.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — QURAN · TAFSEER (LIST NAVIGATOR)
//
// Pick "By Juzz" or "By Surah" from the list, choose a tafseer book, and each
// ayah is shown with the scholar's commentary directly beneath it. Books and
// loading live in TafseerService, shared with the mobile app.
// ─────────────────────────────────────────────────────────────────────────────

import '../../data/quran_reader_prefs.dart';
import 'dart:async';
import '../../../features/quran/data/kfgqpc_text.dart';

import 'package:flutter/material.dart';
import '../../../core/theme/figma_tokens.dart';
import '../../../core/theme/web_editorial_tokens.dart';
import '../../../features/quran/data/quran_api_service.dart';
import '../../../features/quran/data/surahs_data.dart';
import '../../../features/quran/data/tafseer_service.dart';
import '../../widgets/translation_text.dart';
import '../../widgets/web_widgets.dart';
import 'juz_data.dart';
import 'quran_chunked_list.dart';
import 'quran_prefetcher.dart';
import 'quran_reading_state.dart';

class TafseerWeb extends StatefulWidget {
  const TafseerWeb({super.key});

  @override
  State<TafseerWeb> createState() => _TafseerWebState();
}

class _TafseerWebState extends State<TafseerWeb> {
  TafseerBook _book = TafseerService.defaultBook;
  bool _urdu = false;
  bool _byJuzz = true;
  int _selectedJuz = 1;
  int _surah = 1;
  List<TafseerEntry>? _entries;
  List<Map<String, String>>? _ayahs;
  bool _loading = false;
  bool _failed = false;
  int _loadToken = 0;
  final GlobalKey _readingKey = GlobalKey();

  TafseerEdition get _edition => _book.editionFor(preferUrdu: _urdu);

  @override
  void initState() {
    super.initState();
    _surah = QuranReadingState.instance.surahNum.clamp(1, 114);
    _load();
    unawaited(QuranPrefetcher.warmTafseer(_surah));
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    setState(() {
      _loading = true;
      _failed = false;
      _entries = null;
    });
    // Commentary and verses load in parallel; both are cache-first.
    final chapterFuture = TafseerService.chapter(_edition, _surah);
    final ayahFuture = QuranApiService.loadSurah(_surah, withUrdu: _urdu)
        .then((d) async => d ?? await QuranApiService.getLocalAyahs(_surah))
        .then((d) async => d == null ? null : KfgqpcText.apply(_surah, d));
    final chapter = await chapterFuture;
    final ayahData = await ayahFuture;
    // A newer selection started while this one was loading.
    if (!mounted || token != _loadToken) return;
    setState(() {
      _loading = false;
      _entries = chapter;
      _ayahs = ayahData;
      _failed = chapter == null;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _ensureReadingVisible(),
    );
  }

  void _setBook(TafseerBook b) {
    if (b.id == _book.id) return;
    setState(() => _book = b);
    _load();
  }

  void _setUrdu(bool v) {
    if (v == _urdu) return;
    setState(() => _urdu = v);
    _load();
  }

  void _setSurah(int n) {
    final changed = n != _surah;
    setState(() {
      _surah = n;
      _selectedJuz = _juzForSurah(n);
    });
    QuranReadingState.instance.setSurah(n);
    if (changed) {
      _load();
    } else {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _ensureReadingVisible(),
      );
    }
  }

  void _selectJuzz(int n) {
    final targetSurah = juzStartSurah(n);
    setState(() {
      _byJuzz = true;
      _selectedJuz = n;
    });
    _setSurah(targetSurah);
  }

  void _selectSurah(int n) {
    setState(() => _byJuzz = false);
    _setSurah(n);
  }

  void _ensureReadingVisible() {
    final ctx = _readingKey.currentContext;
    if (ctx != null && mounted) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        alignment: 0.15,
      );
    }
  }

  int _juzForSurah(int n) {
    for (var i = juzStartAyat.length - 1; i >= 0; i--) {
      if (n >= juzStartSurah(i + 1)) return i + 1;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final meta = SurahsData.surahs[_surah - 1];

    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ModeToggle(
          byJuzz: _byJuzz,
          onChanged: (byJuzz) {
            setState(() => _byJuzz = byJuzz);
          },
        ),
        const SizedBox(height: 16),
        _TafseerList(
          byJuzz: _byJuzz,
          selectedJuz: _selectedJuz,
          selectedSurah: _surah,
          onSelectJuzz: _selectJuzz,
          onSelectSurah: _selectSurah,
        ),
      ],
    );

    final reading = Column(
      key: _readingKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ReadingHeader(
          title: _byJuzz
              ? 'Juz $_selectedJuz — ${meta['name']}'
              : 'Surah ${meta['name']}',
          subtitle:
              '${meta['arabic']} · ${meta['meaning']} · '
              '${meta['type']} · ${meta['ayahs']} āyāt',
          book: _book,
          edition: _edition,
          urdu: _urdu,
          onBook: _setBook,
          onUrdu: _setUrdu,
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: _loading
              ? const _TafseerSkeleton(key: ValueKey('loading'))
              : _failed
              ? _TafseerEmpty(key: const ValueKey('failed'), onRetry: _load)
              : _TafseerContent(
                  key: ValueKey('${_edition.key}-$_surah'),
                  entries: _entries!,
                  ayahs: _ayahs,
                  surahNum: _surah,
                  edition: _edition,
                  urdu: _urdu,
                ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const WebSectionHeader(
              eyebrow: 'Tafseer',
              title: 'Commentary at a Glance',
              subtitle:
                  "Browse the Qur'an by juz or by surah and read the classical "
                  'commentary of trusted scholars beneath every verse.',
            ),
            const SizedBox(height: 26),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 340, child: list),
                  const SizedBox(width: 24),
                  Expanded(child: reading),
                ],
              )
            else ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [list, const SizedBox(height: 28), reading],
              ),
            ],
          ],
        );
      },
    );
  }
}

// ── Header: surah title, book selector, language switch ──────────────────────
class _ReadingHeader extends StatelessWidget {
  const _ReadingHeader({
    required this.title,
    required this.subtitle,
    required this.book,
    required this.edition,
    required this.urdu,
    required this.onBook,
    required this.onUrdu,
  });

  final String title;
  final String subtitle;
  final TafseerBook book;
  final TafseerEdition edition;
  final bool urdu;
  final ValueChanged<TafseerBook> onBook;
  final ValueChanged<bool> onUrdu;

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final note = book.fallbackNote(preferUrdu: urdu);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: figma.surfaceCard,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
        border: Border.all(color: figma.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: figma.textHeading,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 13,
                        color: figma.textBody,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _LangSwitch(urdu: urdu, onChanged: onUrdu),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final b in TafseerService.books)
                _SourcePill(
                  label: b.shortName,
                  caption: b.languageCodes,
                  selected: b.id == book.id,
                  onTap: () => onBook(b),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: WebEditorialTokens.quranBackground,
              borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
              border: Border(
                left: BorderSide(color: figma.accentGoldAmber, width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${book.name} · ${book.author} (${book.lifespan})',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: figma.textHeading,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        book.arabicTitle,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyArabicSerif,
                          fontSize: 17,
                          color: figma.accentGoldAmber,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  book.summary,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 12.5,
                    height: 1.5,
                    color: figma.textBody,
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    note,
                    textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: urdu
                          ? 'Jameel'
                          : FigmaTokens.fontFamilyUiSans,
                      fontSize: urdu ? 14 : 12,
                      fontStyle: urdu ? FontStyle.normal : FontStyle.italic,
                      color: figma.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LangSwitch extends StatelessWidget {
  const _LangSwitch({required this.urdu, required this.onChanged});
  final bool urdu;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    Widget pill(String label, bool selected, VoidCallback onTap) => Material(
      color: selected ? FigmaTokens.brandMidGreen : Colors.transparent,
      borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: label == 'اردو'
                  ? 'Jameel'
                  : FigmaTokens.fontFamilyUiSans,
              fontSize: label == 'اردو' ? 14 : 12,
              fontWeight: FontWeight.w800,
              color: selected ? FigmaTokens.textOnDark : figma.textBody,
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: WebEditorialTokens.quranBackground,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
        border: Border.all(color: figma.borderHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          pill('English', !urdu, () => onChanged(false)),
          pill('اردو', urdu, () => onChanged(true)),
        ],
      ),
    );
  }
}

// ── By Juzz / By Surah segmented toggle ──────────────────────────────────────
class _ModeToggle extends StatelessWidget {
  final bool byJuzz;
  final ValueChanged<bool> onChanged;
  const _ModeToggle({required this.byJuzz, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Container(
      decoration: BoxDecoration(
        color: WebEditorialTokens.quranBackground,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
        border: Border.all(color: figma.borderHairline),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModePill(
            label: 'By Juzz',
            selected: byJuzz,
            onTap: () => onChanged(true),
          ),
          _ModePill(
            label: 'By Surah',
            selected: !byJuzz,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? FigmaTokens.brandMidGreen : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? FigmaTokens.textOnDark : FigmaTokens.textBody,
            ),
          ),
        ),
      ),
    );
  }
}

// ── List of 30 juzz or 114 surahs ────────────────────────────────────────────
class _TafseerList extends StatelessWidget {
  final bool byJuzz;
  final int selectedJuz;
  final int selectedSurah;
  final ValueChanged<int> onSelectJuzz;
  final ValueChanged<int> onSelectSurah;

  const _TafseerList({
    required this.byJuzz,
    required this.selectedJuz,
    required this.selectedSurah,
    required this.onSelectJuzz,
    required this.onSelectSurah,
  });

  @override
  Widget build(BuildContext context) {
    if (byJuzz) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var n = 1; n <= 30; n++)
            _RowListItem(
              key: ValueKey('juz-$n'),
              leading: arabicNumeral(n),
              title: 'Juz $n',
              subtitle: _juzLabel(n),
              subtitleMaxLines: 2,
              selected: n == selectedJuz,
              onTap: () => onSelectJuzz(n),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final s in SurahsData.surahs)
          _RowListItem(
            key: ValueKey<String>('surah-${s['num']}'),
            leading: '${s['num']}',
            title: s['name'] as String,
            subtitle:
                '${s['arabic']} · ${s['meaning']} — '
                '${s['ayahs']} āyāt',
            subtitleMaxLines: 2,
            selected: (s['num'] as int) == selectedSurah,
            onTap: () => onSelectSurah(s['num'] as int),
          ),
      ],
    );
  }

  String _juzLabel(int n) {
    final meta = SurahsData.surahs[juzStartSurah(n) - 1];
    final r = juzRange(n);
    final endMeta = SurahsData.surahs[r.endSurah - 1];
    return '${meta['arabic']} · ${r.startSurah}:${r.startAyah}'
        '–${r.endSurah}:${r.endAyah} · through ${endMeta['name']}';
  }
}

class _RowListItem extends StatelessWidget {
  final String leading;
  final String title;
  final String subtitle;
  final bool selected;

  /// The surah list packs Arabic name, meaning and ayah count into one line,
  /// which ellipsised the meaning away entirely at narrow widths.
  final int subtitleMaxLines;
  final VoidCallback onTap;

  const _RowListItem({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.subtitleMaxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Material(
      color: selected ? FigmaTokens.brandMidGreen : Colors.transparent,
      borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusButton),
        hoverColor: selected
            ? FigmaTokens.brandMidGreen
            : figma.surfacePanelMint,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? figma.accentGoldAmber
                      : figma.accentGoldSurface,
                ),
                child: Text(
                  leading,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? FigmaTokens.textOnDark
                        : figma.accentGoldAmber,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? FigmaTokens.textOnDark
                            : figma.textHeading,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: subtitleMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontSize: 11,
                        color: selected
                            ? FigmaTokens.accentGoldLight.withValues(alpha: 0.9)
                            : figma.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Tafseer reading content: each ayah followed by its commentary ───────────
class _TafseerContent extends StatelessWidget {
  final List<TafseerEntry> entries;
  final List<Map<String, String>>? ayahs;
  final int surahNum;
  final TafseerEdition edition;
  final bool urdu;
  const _TafseerContent({
    super.key,
    required this.entries,
    required this.ayahs,
    required this.surahNum,
    required this.edition,
    required this.urdu,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const _TafseerEmpty();
    final byNum = <int, Map<String, String>>{
      for (final a in ayahs ?? const <Map<String, String>>[])
        if (int.tryParse(a['num'] ?? '') != null) int.parse(a['num']!): a,
    };
    return QuranChunkedList<TafseerEntry>(
      items: entries,
      chunkSize: 12,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, i) {
        final e = entries[i];
        return _AyahCommentaryCard(
          surahNum: surahNum,
          entry: e,
          ayah: byNum[e.ayah],
          edition: edition,
          urdu: urdu,
        );
      },
    );
  }
}

class _AyahCommentaryCard extends StatelessWidget {
  const _AyahCommentaryCard({
    required this.surahNum,
    required this.entry,
    required this.ayah,
    required this.edition,
    required this.urdu,
  });

  final int surahNum;
  final TafseerEntry entry;
  final Map<String, String>? ayah;
  final TafseerEdition edition;
  final bool urdu;

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    final translation = urdu
        ? (ayah?['tu'] ?? ayah?['t'] ?? '')
        : (ayah?['t'] ?? '');
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: figma.surfaceCard,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
        border: Border.all(color: figma.borderHairline),
        boxShadow: FigmaTokens.cardShadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            color: WebEditorialTokens.quranBackground,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: FigmaTokens.brandMidGreen,
                        borderRadius: BorderRadius.circular(
                          FigmaTokens.radiusPill,
                        ),
                      ),
                      child: Text(
                        '\u0100yah $surahNum:${entry.ayah}',
                        style: const TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: FigmaTokens.textOnDark,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((ayah?['a'] ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    ayah!['a']!,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyArabicMushaf,
                      fontSize: 25,
                      height: 1.95,
                      color: figma.textHeading,
                    ),
                  ),
                ],
                if (translation.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  TranslationText(
                    translation,
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 14,
                      height: 1.6,
                      color: figma.textBody,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: entry.isShared
                ? Text(
                    urdu
                        ? 'اس آیت کی تفسیر اوپر آیت ${entry.sharedWith} کے ساتھ بیان کی گئی ہے۔'
                        : 'Explained together with ayah ${entry.sharedWith} above.',
                    textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: urdu
                          ? 'Jameel'
                          : FigmaTokens.fontFamilyUiSans,
                      fontSize: urdu ? 15 : 13,
                      fontStyle: urdu ? FontStyle.normal : FontStyle.italic,
                      color: figma.textMuted,
                    ),
                  )
                : entry.text.isEmpty
                ? Text(
                    'No separate commentary is given for this ayah.',
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 13,
                      color: figma.textMuted,
                    ),
                  )
                : TafseerParagraphs(
                    entry: entry,
                    edition: edition,
                    color: figma.textBody,
                    headingColor: FigmaTokens.brandMidGreen,
                  ),
          ),
        ],
      ),
    );
  }
}

/// The scholar's paragraphs in the right script, size and direction. Long
/// commentary opens collapsed to its first paragraphs.
class TafseerParagraphs extends StatefulWidget {
  const TafseerParagraphs({
    super.key,
    required this.entry,
    required this.edition,
    required this.color,
    required this.headingColor,
    this.collapsedCount = 4,
  });

  final TafseerEntry entry;
  final TafseerEdition edition;
  final Color color;
  final Color headingColor;
  final int collapsedCount;

  @override
  State<TafseerParagraphs> createState() => _TafseerParagraphsState();
}

class _TafseerParagraphsState extends State<TafseerParagraphs> {
  bool _expanded = false;

  static final RegExp _arabicRun = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]'
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF\s«»{}().,:،]*',
  );

  /// English commentary quotes ayahs and hadith in Arabic (and uses ﷺ),
  /// which the UI font cannot shape well: set those runs in Amiri.
  InlineSpan _mixed(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in _arabicRun.allMatches(text)) {
      if (m.start > last)
        spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(
        TextSpan(
          text: m[0],
          style: base.copyWith(
            fontFamily: FigmaTokens.fontFamilyArabicSerif,
            fontSize: (base.fontSize ?? 15) * 1.2,
          ),
        ),
      );
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: base, children: spans);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: QuranReaderPrefs.instance,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    // Follows the reader's text size (the A-/A+ buttons).
    final k = QuranReaderPrefs.instance.translationScale;
    final edition = widget.edition;
    final rtl = edition.isRtl;
    final urdu = edition.lang == TafseerLang.urdu;
    final family = switch (edition.lang) {
      TafseerLang.urdu => 'Jameel',
      TafseerLang.arabic => FigmaTokens.fontFamilyArabicSerif,
      TafseerLang.english => FigmaTokens.fontFamilyUiSans,
    };
    final base = TextStyle(
      fontFamily: family,
      fontFamilyFallback: urdu ? const ['NotoNastaliq'] : null,
      fontSize: (rtl ? 18 : 15) * k,
      height: urdu ? 2.2 : (rtl ? 1.95 : 1.8),
      color: widget.color,
    );
    final all = widget.entry.paragraphs;
    final hidden = all.length - widget.collapsedCount;
    final shown = _expanded || hidden <= 1
        ? all
        : all.take(widget.collapsedCount).toList();
    return Column(
      crossAxisAlignment: rtl
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        for (final p in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TafseerService.isHeading(p)
                ? Text(
                    TafseerService.headingText(p),
                    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                    textAlign: rtl ? TextAlign.right : TextAlign.left,
                    style: base.copyWith(
                      fontWeight: FontWeight.w800,
                      color: widget.headingColor,
                      fontSize: (rtl ? 19 : 16) * k,
                    ),
                  )
                : rtl
                ? Text(
                    p,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: base,
                  )
                : Text.rich(_mixed(p, base)),
          ),
        if (hidden > 1)
          TextButton.icon(
            onPressed: () => setState(() => _expanded = !_expanded),
            icon: Icon(
              _expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 18,
            ),
            label: Text(
              _expanded
                  ? 'Show less'
                  : 'Show full commentary ($hidden more paragraphs)',
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: widget.headingColor,
              padding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}

class _SourcePill extends StatelessWidget {
  final String label;
  final String caption;
  final bool selected;
  final VoidCallback onTap;
  const _SourcePill({
    required this.label,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? FigmaTokens.brandMidGreen
              : WebEditorialTokens.quranBackground,
          borderRadius: BorderRadius.circular(FigmaTokens.radiusPill),
          border: Border.all(
            color: selected ? FigmaTokens.brandMidGreen : figma.borderHairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? FigmaTokens.textOnDark : figma.textBody,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                caption,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? FigmaTokens.accentGoldLight
                      : figma.accentGoldAmber,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TafseerSkeleton extends StatelessWidget {
  const _TafseerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    Widget bar(double? w, double h) => Container(
      width: w,
      height: h,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: figma.borderHairline.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: figma.surfaceCard,
              borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
              border: Border.all(color: figma.borderHairline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(70, 20),
                bar(null, 26),
                bar(null, 12),
                bar(260, 12),
              ],
            ),
          ),
      ],
    );
  }
}

class _TafseerEmpty extends StatelessWidget {
  const _TafseerEmpty({super.key, this.onRetry});
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final figma = context.figma;
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: figma.surfaceCard,
        borderRadius: BorderRadius.circular(FigmaTokens.radiusCard),
        border: Border.all(color: figma.borderHairline),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 40, color: figma.textMuted),
          const SizedBox(height: 12),
          Text(
            'The commentary could not be loaded. Check your connection and '
            'try again.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 14,
              color: figma.textBody,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    );
  }
}
