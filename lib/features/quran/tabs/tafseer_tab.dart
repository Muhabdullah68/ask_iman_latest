import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/ask_iman_app_bar.dart';
import '../data/curated_data.dart';
import '../data/surahs_data.dart';
import '../data/kfgqpc_text.dart';
import '../data/tafseer_service.dart';
import '../data/quran_fonts.dart';

class TafseerTab extends StatefulWidget {
  final String searchQuery;
  final bool useUrduFont;
  final String? arabicFont;
  const TafseerTab({
    super.key,
    this.searchQuery = '',
    this.useUrduFont = false,
    this.arabicFont,
  });

  @override
  State<TafseerTab> createState() => _TafseerTabState();
}

class _TafseerTabState extends State<TafseerTab>
    with SingleTickerProviderStateMixin {
  late TabController _sub;
  bool _isUrdu = false;
  final _sources = [
    for (final b in TafseerService.books)
      {'id': b.id, 'name': b.shortName, 'arabic': b.arabicTitle},
  ];
  final String _selectedTopic = 'Character';

  @override
  void initState() {
    super.initState();
    _sub = TabController(length: 2, vsync: this);
    _isUrdu = widget.useUrduFont;
  }

  @override
  void dispose() {
    _sub.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          _buildLanguageToggle(),
          _buildSubTabBar(),
          Expanded(
            child: TabBarView(
              controller: _sub,
              children: [
                _buildBooksHome(),
                _TopicContent(
                  topic: _selectedTopic,
                  useUrduFont: _isUrdu,
                  arabicFont: widget.arabicFont,
                  showTafseer: true,
                  source: 'Ibn Kathir',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageToggle() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          _toggleBtn(
            'ENGLISH',
            !_isUrdu,
            () => setState(() => _isUrdu = false),
          ),
          const SizedBox(width: 8),
          _toggleBtn('اردو', _isUrdu, () => setState(() => _isUrdu = true)),
        ],
      ),
    );
  }

  Widget _toggleBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.gold : AppColors.bgCream,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.gold : AppColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: active ? AppColors.primaryDarkest : AppColors.textGrey,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildSubTabBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: TabBar(
        controller: _sub,
        indicator: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(24),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: const [
          Tab(text: 'Books'),
          Tab(text: 'Topics'),
        ],
        labelStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textGrey,
        dividerColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
    );
  }

  Widget _buildBooksHome() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDailyBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Text(
              _isUrdu ? 'مستند کتبِ تفسیر' : 'Authentic Tafseer Books',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (var i = 0; i < _sources.length; i++)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 320 + i * 90),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, child) => Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, 14 * (1 - t)),
                        child: child,
                      ),
                    ),
                    child: _buildBookCard(_sources[i]),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildBookCard(Map<String, String> book) {
    final info = TafseerService.byName(book['id']);
    final isNew = info.id == 'as-saadi';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TafseerVolumePicker(
                  book: book,
                  isUrdu: _isUrdu,
                  arabicFont: widget.arabicFont,
                ),
              ),
            );
          },
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDark, AppColors.primaryDarkest],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: _isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              _isUrdu ? info.urduTitle : info.name,
                              textDirection: _isUrdu
                                  ? TextDirection.rtl
                                  : TextDirection.ltr,
                              style: TextStyle(
                                fontFamily: _isUrdu ? 'Jameel' : 'Cairo',
                                fontSize: _isUrdu ? 19 : 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          if (isNew) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'NEW',
                                style: TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.primaryDarkest,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${info.author} · ${info.lifespan}',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.gold.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isUrdu ? info.urduSummary : info.summary,
                        textDirection: _isUrdu
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: _isUrdu ? 'Jameel' : 'Cairo',
                          fontSize: _isUrdu ? 13.5 : 12,
                          height: _isUrdu ? 1.9 : 1.45,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          info.languageCodes,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: AppColors.gold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    Text(
                      info.arabicTitle,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: 'Amiri', // book title, not Quran text
                        fontSize: 20,
                        color: AppColors.gold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.gold,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDailyBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TafseerReaderScreen(
              surah: SurahsData.surahs[67],
              book: _sources.first,
              isUrdu: _isUrdu,
              arabicFont: widget.arabicFont,
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              image: const DecorationImage(
                image: AssetImage('assets/images/mosque interior.png'),
                fit: BoxFit.cover,
                opacity: 0.15,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 20,
                  left: 20,
                  child: Text(
                    _isUrdu ? 'آج کی تفسیر' : 'TAFSEER OF THE DAY',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.gold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Text(
                        _isUrdu
                            ? '”اور بے شک آپ اخلاق کے بڑے درجے پر ہیں۔“'
                            : '“And indeed, you are of a great moral character.”',
                        textDirection: _isUrdu
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: _isUrdu ? 'Jameel' : 'Cairo',
                          fontFamilyFallback: _isUrdu
                              ? const ['NotoNastaliq']
                              : null,
                          fontSize: _isUrdu ? 14 : 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          fontStyle: _isUrdu
                              ? FontStyle.normal
                              : FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: _isUrdu
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.menu_book_rounded,
                            color: AppColors.gold,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isUrdu
                                ? 'ابنِ کثیر • القلم 68:4 — تفسیر پڑھیں'
                                : 'Ibn Kathir • Al-Qalam 68:4 — read commentary',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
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
    );
  }
}

class TafseerVolumePicker extends StatelessWidget {
  final Map<String, String> book;
  final bool isUrdu;
  final String? arabicFont;

  const TafseerVolumePicker({
    super.key,
    required this.book,
    required this.isUrdu,
    this.arabicFont,
  });

  @override
  Widget build(BuildContext context) {
    final volumes = _getVolumes(book['name'] ?? '', isUrdu);
    final themeColor = AppColors.primaryDark;

    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AskImanAppBar(
        showBackButton: true,
        title: isUrdu ? _urduBookName(book['name'] ?? '') : book['name'],
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/mosque interior.png'),
            fit: BoxFit.cover,
            opacity: 0.02,
          ),
        ),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isUrdu ? 'جلد منتخب کریں' : 'Select Volume',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isUrdu
                          ? 'مطالعہ شروع کرنے کے لیے کسی بھی جلد پر کلک کریں۔'
                          : 'Select a volume to begin continuous scholarly reading of this complete work.',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 13,
                        color: AppColors.textGrey,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildVolumeCard(context, volumes[i], themeColor),
                  childCount: volumes.length,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _buildVolumeCard(
    BuildContext context,
    Map<String, dynamic> vol,
    Color color,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TafseerVolumeReader(
              book: book,
              volume: vol,
              isUrdu: isUrdu,
              arabicFont: arabicFont,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.auto_stories_rounded, color: color, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    vol['name'],
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    vol['range'],
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12,
                      color: AppColors.textGrey,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.gold,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  String _urduBookName(String name) => TafseerService.byName(name).urduTitle;

  List<Map<String, dynamic>> _getVolumes(String bookName, bool isUrdu) {
    if (bookName.contains('Kathir')) {
      return List.generate(
        10,
        (i) => {
          'name': isUrdu ? 'جلد ${i + 1}' : 'Volume ${i + 1}',
          'id': i + 1,
          'range': _getRangeForKathir(i + 1),
        },
      );
    }
    if (bookName.contains('Ma\'ariful')) {
      return List.generate(
        8,
        (i) => {
          'name': isUrdu ? 'جلد ${i + 1}' : 'Volume ${i + 1}',
          'id': i + 1,
          'range': _getRangeForMaariful(i + 1),
        },
      );
    }
    return [
      {
        'name': isUrdu ? 'مکمل جلد' : 'Complete Work',
        'id': 1,
        'range': 'Surah 1 - 114',
      },
    ];
  }

  String _getRangeForKathir(int vol) {
    final ranges = [
      'Surah 1 - 2',
      'Surah 3 - 4',
      'Surah 5 - 7',
      'Surah 8 - 12',
      'Surah 13 - 18',
      'Surah 19 - 25',
      'Surah 26 - 33',
      'Surah 34 - 45',
      'Surah 46 - 66',
      'Surah 67 - 114',
    ];
    return ranges[vol - 1];
  }

  String _getRangeForMaariful(int vol) {
    final ranges = [
      'Surah 1 - 2',
      'Surah 3 - 4',
      'Surah 5 - 8',
      'Surah 9 - 16',
      'Surah 17 - 25',
      'Surah 26 - 37',
      'Surah 38 - 56',
      'Surah 57 - 114',
    ];
    return ranges[vol - 1];
  }
}

class TafseerVolumeReader extends StatefulWidget {
  final Map<String, String> book;
  final Map<String, dynamic> volume;
  final bool isUrdu;
  final String? arabicFont;

  const TafseerVolumeReader({
    super.key,
    required this.book,
    required this.volume,
    required this.isUrdu,
    this.arabicFont,
  });

  @override
  State<TafseerVolumeReader> createState() => _TafseerVolumeReaderState();
}

class _TafseerVolumeReaderState extends State<TafseerVolumeReader> {
  final List<Map<String, dynamic>> _loadedSurahs = [];
  final Map<int, GlobalKey> _surahKeys = {};
  bool _isLoading = true;
  String? _error;
  late List<Map<String, dynamic>> _surahsInVolume;
  final ScrollController _scrollController = ScrollController();
  int _currentSurahIndex = 0;

  late final TafseerBook _book = TafseerService.byName(
    widget.book['id'] ?? widget.book['name'],
  );
  late final TafseerEdition _edition = _book.editionFor(
    preferUrdu: widget.isUrdu,
  );

  @override
  void initState() {
    super.initState();
    _parseVolumeRange();
    _loadNextSurah();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _parseVolumeRange() {
    final range = widget.volume['range'] as String;
    final match = RegExp(r'Surah (\d+) - (\d+)').firstMatch(range);
    final start = int.tryParse(match?.group(1) ?? '1') ?? 1;
    final end = int.tryParse(match?.group(2) ?? '114') ?? 114;

    _surahsInVolume = SurahsData.surahs.where((s) {
      final n = s['num'] as int;
      return n >= start && n <= end;
    }).toList();
  }

  Future<void> _loadNextSurah() async {
    if (_currentSurahIndex >= _surahsInVolume.length) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    final surah = _surahsInVolume[_currentSurahIndex];
    final num = surah['num'] as int;

    try {
      final results = await Future.wait<Object?>([
        TafseerService.chapter(_edition, num),
        KfgqpcText.surah(num),
      ]);
      final entries = results[0] as List<TafseerEntry>?;
      final arabic = results[1] as List<String>?;
      if (!mounted) return;
      setState(() {
        if (entries != null) {
          _loadedSurahs.add({
            'info': surah,
            'entries': entries,
            'arabic': arabic ?? const <String>[],
          });
          _currentSurahIndex++;
        } else {
          _error = widget.isUrdu
              ? 'تفسیر لوڈ نہیں ہو سکی۔ انٹرنیٹ کنکشن چیک کریں۔'
              : 'Could not load the tafseer for ${surah['name']}. '
                    'Check your connection and try again.';
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 800) {
      if (!_isLoading &&
          _error == null &&
          _currentSurahIndex < _surahsInVolume.length) {
        _loadNextSurah();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AskImanAppBar(
        showBackButton: true,
        title: widget.isUrdu ? _book.urduTitle : _book.shortName,
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt_rounded, color: AppColors.gold),
            tooltip: widget.isUrdu ? 'فہرست' : 'Contents',
            onPressed: _showTableOfContents,
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _loadedSurahs.isEmpty && _isLoading
            ? const _ReaderSkeleton(key: ValueKey('loading'))
            : _error != null && _loadedSurahs.isEmpty
            ? _buildError()
            : _buildReaderList(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      key: const ValueKey('error'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: AppColors.textGrey,
              size: 44,
            ),
            const SizedBox(height: 16),
            Text(
              _error ?? 'An error occurred',
              textAlign: TextAlign.center,
              textDirection: widget.isUrdu
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: TextStyle(
                fontFamily: widget.isUrdu ? 'Jameel' : 'Cairo',
                fontSize: 14,
                height: 1.6,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadNextSurah,
              icon: const Icon(Icons.refresh_rounded),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: AppColors.gold,
              ),
              label: Text(widget.isUrdu ? 'دوبارہ کوشش کریں' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReaderList() {
    final note = _book.fallbackNote(preferUrdu: widget.isUrdu);
    final more = _currentSurahIndex < _surahsInVolume.length;
    return ListView.builder(
      key: const ValueKey('list'),
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 16, bottom: 32),
      itemCount: _loadedSurahs.length + 1 + (more ? 1 : 0),
      itemBuilder: (ctx, index) {
        if (index == 0) return _buildBookIntro(note);
        final i = index - 1;
        if (i == _loadedSurahs.length) {
          if (_error != null) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: TextButton.icon(
                  onPressed: _loadNextSurah,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(widget.isUrdu ? 'دوبارہ کوشش کریں' : 'Retry'),
                ),
              ),
            );
          }
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          );
        }

        final surahData = _loadedSurahs[i];
        final info = surahData['info'] as Map<String, dynamic>;
        final entries = surahData['entries'] as List<TafseerEntry>;
        final arabic = surahData['arabic'] as List<String>;
        final surahNum = info['num'] as int;
        return Column(
          key: _surahKeys.putIfAbsent(surahNum, GlobalKey.new),
          children: [
            _buildSurahHeader(info),
            for (final e in entries)
              _TafseerAyahCard(
                surah: surahNum,
                entry: e,
                arabic: e.ayah - 1 < arabic.length ? arabic[e.ayah - 1] : '',
                edition: _edition,
                isUrdu: widget.isUrdu,
              ),
            const SizedBox(height: 28),
          ],
        );
      },
    );
  }

  Widget _buildBookIntro(String? note) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _book.name,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(
                      '${_book.author} · ${_book.lifespan} · '
                      '${_edition.languageName}',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 11.5,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _book.arabicTitle,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 18,
                  color: AppColors.goldDark,
                ),
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.bgCream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                note,
                textDirection: widget.isUrdu
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: TextStyle(
                  fontFamily: widget.isUrdu ? 'Jameel' : 'Cairo',
                  fontSize: widget.isUrdu ? 14 : 12,
                  height: widget.isUrdu ? 1.9 : 1.4,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSurahHeader(Map<String, dynamic> surah) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primaryDarkest],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            surah['arabic'],
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              fontFamily: 'Amiri', // surah name, not Quran text
              fontSize: 30,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${surah['num']}. ${surah['name']}',
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${surah['meaning'] ?? ''} · ${surah['type']} · '
            '${surah['ayahs']} ${widget.isUrdu ? 'آیات' : 'ayahs'}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.gold.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _jumpToSurah(int index) async {
    while (mounted && _currentSurahIndex <= index && _error == null) {
      await _loadNextSurah();
    }
    final num = _surahsInVolume[index]['num'] as int;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _surahKeys[num]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _showTableOfContents() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bgCream,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (ctx, controller) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.isUrdu ? 'فہرستِ سورہ' : 'Surahs in this volume',
                style: TextStyle(
                  fontFamily: widget.isUrdu ? 'Jameel' : 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemCount: _surahsInVolume.length,
                  itemBuilder: (ctx, i) {
                    final surah = _surahsInVolume[i];
                    final isLoaded = i < _currentSurahIndex;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: isLoaded
                            ? AppColors.primaryDark
                            : AppColors.borderLight,
                        child: Text(
                          '${surah['num']}',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isLoaded
                                ? AppColors.gold
                                : AppColors.textGrey,
                          ),
                        ),
                      ),
                      title: Text(
                        surah['name'],
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      trailing: Text(
                        surah['arabic'],
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 16,
                          color: AppColors.goldDark,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _jumpToSurah(i);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One ayah: its Quran text, then the scholar's commentary.
class _TafseerAyahCard extends StatelessWidget {
  const _TafseerAyahCard({
    required this.surah,
    required this.entry,
    required this.arabic,
    required this.edition,
    required this.isUrdu,
  });

  final int surah;
  final TafseerEntry entry;
  final String arabic;
  final TafseerEdition edition;
  final bool isUrdu;

  @override
  Widget build(BuildContext context) {
    final rtl = edition.isRtl;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Quran text panel
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            decoration: BoxDecoration(
              color: AppColors.quranBgLightGreen.withValues(alpha: 0.45),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
            ),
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
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$surah:${entry.ayah}',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.gold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
                if (arabic.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: 'KfgqpcHafs',
                      fontSize: 23,
                      height: 1.9,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: entry.isShared
                ? _sharedNote()
                : entry.text.isEmpty
                ? Text(
                    isUrdu
                        ? 'اس تفسیر میں اس آیت کی الگ وضاحت نہیں دی گئی۔'
                        : 'No separate commentary is given for this ayah.',
                    textDirection: isUrdu
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: isUrdu ? 'Jameel' : 'Cairo',
                      fontSize: isUrdu ? 15 : 13,
                      color: AppColors.textGrey,
                    ),
                  )
                : _CollapsibleParagraphs(
                    paragraphs: entry.paragraphs,
                    rtl: rtl,
                    isUrdu: isUrdu,
                    build: (p) => TafseerService.isHeading(p)
                        ? _heading(TafseerService.headingText(p), rtl)
                        : _paragraph(p, rtl),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sharedNote() {
    final text = isUrdu
        ? 'اس آیت کی تفسیر اوپر آیت ${entry.sharedWith} کے ساتھ بیان کی گئی ہے۔'
        : 'Explained together with ayah ${entry.sharedWith} above.';
    return Row(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      children: [
        const Icon(Icons.north_rounded, size: 16, color: AppColors.goldDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: isUrdu ? 'Jameel' : 'Cairo',
              fontSize: isUrdu ? 15 : 13,
              height: isUrdu ? 2 : 1.5,
              fontStyle: isUrdu ? FontStyle.normal : FontStyle.italic,
              color: AppColors.textGrey,
            ),
          ),
        ),
      ],
    );
  }

  Widget _heading(String text, bool rtl) => Text(
    text,
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    textAlign: rtl ? TextAlign.right : TextAlign.left,
    style: TextStyle(
      fontFamily: _family,
      fontSize: edition.lang == TafseerLang.english ? 15 : 17,
      fontWeight: FontWeight.w800,
      height: edition.lang == TafseerLang.urdu ? 2 : 1.5,
      color: AppColors.primaryDark,
    ),
  );

  String get _family => switch (edition.lang) {
    TafseerLang.urdu => 'Jameel',
    TafseerLang.arabic => 'Amiri',
    TafseerLang.english => 'Cairo',
  };

  Widget _paragraph(String text, bool rtl) {
    if (edition.lang == TafseerLang.english) {
      // English commentary quotes hadith and ayahs in Arabic: set those runs
      // in Amiri so the harakat render cleanly.
      return _renderMixedText(
        text,
        false,
        fontSize: 15,
        height: 1.75,
        color: AppColors.textDark,
        arabicFont: 'Amiri',
      );
    }
    final urdu = edition.lang == TafseerLang.urdu;
    return Text(
      text,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontFamily: urdu ? 'Jameel' : 'Amiri',
        fontFamilyFallback: urdu ? const ['NotoNastaliq'] : null,
        fontSize: urdu ? 18 : 18,
        height: urdu ? 2.25 : 1.95,
        color: AppColors.textDark,
      ),
    );
  }
}

class _CollapsibleParagraphs extends StatefulWidget {
  const _CollapsibleParagraphs({
    required this.paragraphs,
    required this.rtl,
    required this.isUrdu,
    required this.build,
  });

  final List<String> paragraphs;
  final bool rtl;
  final bool isUrdu;
  final Widget Function(String) build;

  @override
  State<_CollapsibleParagraphs> createState() => _CollapsibleParagraphsState();
}

class _CollapsibleParagraphsState extends State<_CollapsibleParagraphs> {
  static const _collapsed = 4;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final hidden = widget.paragraphs.length - _collapsed;
    final shown = _open || hidden <= 1
        ? widget.paragraphs
        : widget.paragraphs.take(_collapsed);
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: widget.rtl
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          for (final p in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: widget.build(p),
            ),
          if (hidden > 1)
            TextButton.icon(
              onPressed: () => setState(() => _open = !_open),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                padding: EdgeInsets.zero,
              ),
              icon: Icon(
                _open
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
              ),
              label: Text(
                widget.isUrdu
                    ? (_open ? 'کم دکھائیں' : 'مکمل تفسیر پڑھیں')
                    : (_open
                          ? 'Show less'
                          : 'Show full commentary ($hidden more)'),
                style: TextStyle(
                  fontFamily: widget.isUrdu ? 'Jameel' : 'Cairo',
                  fontWeight: FontWeight.w700,
                  fontSize: widget.isUrdu ? 15 : 13,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReaderSkeleton extends StatelessWidget {
  const _ReaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.borderLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        Container(
          height: 120,
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            color: AppColors.primaryDark.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        for (var i = 0; i < 3; i++)
          Container(
            padding: const EdgeInsets.all(18),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(54, 18),
                bar(double.infinity, 22),
                bar(double.infinity, 12),
                bar(220, 12),
              ],
            ),
          ),
      ],
    );
  }
}

// Backward compatibility for single surah access from other tabs
class TafseerReaderScreen extends StatelessWidget {
  final Map<String, dynamic> surah;
  final Map<String, String> book;
  final bool isUrdu;
  final String? arabicFont;

  const TafseerReaderScreen({
    super.key,
    required this.surah,
    required this.book,
    required this.isUrdu,
    this.arabicFont,
  });

  @override
  Widget build(BuildContext context) {
    return TafseerVolumeReader(
      book: book,
      volume: {
        'name': surah['name'],
        'range': 'Surah ${surah['num']} - ${surah['num']}',
      },
      isUrdu: isUrdu,
      arabicFont: arabicFont,
    );
  }
}

class _TopicContent extends StatelessWidget {
  final String topic;
  final bool useUrduFont;
  final String? arabicFont;
  final bool showTafseer;
  final String source;
  const _TopicContent({
    required this.topic,
    required this.useUrduFont,
    this.arabicFont,
    required this.showTafseer,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final ayats = CuratedData.topicAyats[topic] ?? [];
    if (ayats.isEmpty) {
      return const Center(
        child: Text('Coming Soon...', style: TextStyle(fontFamily: 'Cairo')),
      );
    }
    final daily = CuratedData.getDailyAyat(topic);
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (daily.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: AppColors.gold, size: 18),
                const SizedBox(width: 8),
                const Text(
                  'DAILY INSPIRATION',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          _AyahTafseerCard(
            item: daily,
            useUrduFont: useUrduFont,
            arabicFont: arabicFont,
            showTafseer: showTafseer,
            isDaily: true,
            source: source,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppColors.gold, thickness: 0.5),
          ),
        ],
        ...ayats.map(
          (item) => _AyahTafseerCard(
            item: item,
            useUrduFont: useUrduFont,
            arabicFont: arabicFont,
            showTafseer: showTafseer,
            source: source,
          ),
        ),
      ],
    );
  }
}

class _AyahTafseerCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool useUrduFont;
  final String? arabicFont;
  final bool showTafseer;
  final bool isDaily;
  final String source;
  const _AyahTafseerCard({
    required this.item,
    required this.useUrduFont,
    this.arabicFont,
    required this.showTafseer,
    this.isDaily = false,
    required this.source,
  });

  @override
  Widget build(BuildContext context) {
    final aFont = arabicFont ?? 'KfgqpcHafs'; // Quran text, never Nastaliq
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDaily
            ? AppColors.primaryDark.withValues(alpha: 0.02)
            : AppColors.bgWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDaily
              ? AppColors.gold.withValues(alpha: 0.5)
              : AppColors.gold.withValues(alpha: 0.2),
          width: isDaily ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item['ref']?.toString() ?? '',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldDark,
                  letterSpacing: 0.5,
                ),
              ),
              if (isDaily)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    'TODAY',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDarkest,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            quranTextFor(item['arabic']?.toString() ?? '', aFont),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: aFont,
              fontFamilyFallback: quranFontFallback(aFont),
              fontSize: useUrduFont ? 18 : 24,
              color: AppColors.textDark,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 16),
          if (!useUrduFont)
            _buildLangSection(
              'English',
              item['english_trans']?.toString() ?? '',
              item['english_tafseer']?.toString(),
              source,
            ),
          if (useUrduFont)
            _buildLangSection(
              'Urdu',
              item['urdu_trans']?.toString() ?? '',
              item['urdu_tafseer']?.toString(),
              source,
            ),
        ],
      ),
    );
  }

  Widget _buildLangSection(
    String lang,
    String trans,
    String? tafseer,
    String source,
  ) {
    final isU = lang == 'Urdu';
    return Column(
      crossAxisAlignment: isU
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          lang,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 4),
        _renderMixedText(
          trans,
          isU,
          fontSize: isU ? 13 : 14,
          color: AppColors.textDark,
          height: 1.5,
          arabicFont: arabicFont,
        ),
        if (showTafseer && tafseer != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.quranBgLightGreen.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: isU
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.menu_book_rounded,
                      size: 12,
                      color: AppColors.goldDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Tafseer: $source',
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _renderMixedText(
                  tafseer,
                  isU,
                  fontSize: isU ? 12 : 13,
                  color: AppColors.textGrey,
                  height: 1.6,
                  arabicFont: arabicFont,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

Widget _renderMixedText(
  String text,
  bool isUrdu, {
  double? fontSize,
  Color? color,
  double? height,
  String? arabicFont,
}) {
  // Regex for Arabic characters including vowels and markers
  final arabicRegex = RegExp(
    r'([\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]+)',
  );

  final parts = text.split(arabicRegex);
  final matches = arabicRegex.allMatches(text).map((m) => m.group(0)).toList();

  List<TextSpan> spans = [];

  for (int i = 0; i < parts.length; i++) {
    if (parts[i].isNotEmpty) {
      spans.add(
        TextSpan(
          text: parts[i],
          style: TextStyle(
            fontFamily: isUrdu ? 'Jameel' : 'Cairo',
            fontFamilyFallback: isUrdu ? const ['NotoNastaliq'] : null,
            fontSize: fontSize ?? (isUrdu ? 17 : 16),
            color: color ?? AppColors.primaryDarkest,
            height: height ?? 2.2,
          ),
        ),
      );
    }
    if (i < matches.length) {
      spans.add(
        TextSpan(
          text: quranTextFor(matches[i] ?? '', arabicFont),
          style: TextStyle(
            fontFamily: arabicFont ?? 'KfgqpcHafs',
            fontFamilyFallback: quranFontFallback(arabicFont),
            fontSize:
                (fontSize ?? (isUrdu ? 17 : 16)) *
                1.3, // Arabic usually needs to be slightly larger
            color: color ?? AppColors.primaryDarkest,
            height: height ?? 2.2,
          ),
        ),
      );
    }
  }

  return RichText(
    textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
    textAlign: isUrdu ? TextAlign.right : TextAlign.left,
    text: TextSpan(children: spans),
  );
}
