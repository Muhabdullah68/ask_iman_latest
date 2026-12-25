// lib/web/pages/ask_ai_page.dart
// Full-page Ask AI at /ask-ai: the same chat as the floating panel, centred
// in a readable column. Shares the in-tab conversation with the panel.

import 'package:flutter/material.dart';

import '../../core/utils/seo_meta.dart';
import '../widgets/ask_ai_panel.dart';

class AskAiPage extends StatelessWidget {
  const AskAiPage({super.key});

  @override
  Widget build(BuildContext context) {
    setPageTitle('Ask AI: Islamic answers with sources · Ask Iman');
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return ColoredBox(
      color: const Color(0xFFF3EEE2),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(wide ? 24 : 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Material(
              color: const Color(0xFFFBF8F1),
              elevation: wide ? 3 : 0,
              borderRadius: BorderRadius.circular(wide ? 20 : 0),
              clipBehavior: Clip.antiAlias,
              child: const AskAiChat(),
            ),
          ),
        ),
      ),
    );
  }
}
