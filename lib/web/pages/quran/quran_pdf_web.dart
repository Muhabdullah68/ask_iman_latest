import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../core/theme/figma_tokens.dart';
import '../../../core/theme/web_editorial_tokens.dart';
import '../../../core/utils/seo_meta.dart';
import '../../data/surah_pdf_slugs.dart';
import '../../widgets/web_footer.dart';
import 'package:ask_iman/features/quran/data/surahs_data.dart';

/// Web PDF reader for a single surah, served from the bundled assets at
/// `/quran/pdf?surah=N`.
///
/// Deliberately not built on `PdfViewerScreen`: that screen downloads via
/// `path_provider`, which is unavailable on web.
class QuranPdfWeb extends StatelessWidget {
  final int surah;

  const QuranPdfWeb({super.key, required this.surah});

  @override
  Widget build(BuildContext context) {
    final meta = SurahsData.surahs[surah - 1];
    final assetPath = surahPdfAssetPath(surah);
    setPageTitle('Surah ${meta['name']} PDF · Ask Iman');
    return Container(
      color: WebEditorialTokens.quranBackground,
      child: Column(
        children: [
          Expanded(child: _body(context, meta, assetPath)),
          const WebFooter(),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    Map<String, dynamic> meta,
    String? assetPath,
  ) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Surah ${meta['name']}',
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.textHeading,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${meta['arabic']}  ·  ${meta['ayahs']} ayahs  ·  '
              '${(meta['type'] as String).toLowerCase()}',
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13,
                color: FigmaTokens.textBody,
              ),
            ),
            const SizedBox(height: 20),
            if (assetPath == null)
              _missing(context)
            else
              SizedBox(
                // A fixed tall viewport keeps the viewer usable without
                // nesting it inside the page's own scroll view.
                height: 1100,
                child: _Viewer(assetPath: assetPath),
              ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _missing(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: FigmaTokens.borderHairline),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            size: 34,
            color: FigmaTokens.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            'No PDF is bundled for this surah yet.',
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: FigmaTokens.textHeading,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Read it on screen instead.',
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              color: FigmaTokens.textBody,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).canPop()
                ? Navigator.of(context).pop()
                : null,
            child: const Text('Go back'),
          ),
        ],
      ),
    );
  }
}

/// Keeps the Syncfusion error surface out of the build method so a failed
/// asset load renders a message instead of a grey box.
class _Viewer extends StatefulWidget {
  final String assetPath;
  const _Viewer({required this.assetPath});

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  String? _error;
  bool _loading = true;

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(
        child: Text(
          'Could not load the PDF: $_error',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 13,
            color: FigmaTokens.textBody,
          ),
        ),
      );
    }
    return Stack(
      children: [
        SfPdfViewer.asset(
          widget.assetPath,
          canShowScrollHead: true,
          canShowScrollStatus: false,
          onDocumentLoaded: (details) {
            if (!mounted) return;
            setState(() => _loading = false);
          },
          onDocumentLoadFailed: (details) {
            if (!mounted) return;
            setState(() {
              _loading = false;
              _error = details.description;
            });
          },
        ),
        if (_loading)
          const Center(
            child: SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ),
      ],
    );
  }
}
