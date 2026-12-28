// lib/web/widgets/ask_ai_panel.dart
// ─────────────────────────────────────────────────────────────────────────────
// Ask AI on the website.
//
// * [AskAiLauncher]: floating gold button shown on every page (WebShell).
// * [showAskAiPanel]: opens the chat as a right-hand panel on desktop and as
//   a full-screen sheet on phones. Esc or the close button dismisses it.
// * [AskAiChat]: the chat itself, also used by the /ask-ai page.
//
// It calls the same AskImanAiService.ask() pipeline as the mobile app
// (scope guard, offline FAQ, corpus verification, cited answers), so web and
// app answers come from one implementation. The conversation lives in memory
// for the browser tab only: nothing is written to localStorage or Firestore.
// Voice and photo questions stay app-only because they rely on on-device
// speech and text recognition.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../core/services/ask_iman_ai_service.dart';
import '../../core/theme/figma_tokens.dart';
import '../../core/utils/markdown_plain_text.dart';
import '../../core/utils/safe_markdown_link.dart';

const _kGreen = FigmaTokens.brandDeepGreen;
const _kGold = Color(0xFFE8C877);
const _kCream = Color(0xFFFBF8F1);
const _kInk = Color(0xFF1F2A24);
const _kMuted = Color(0xFF6B7570);

const kAskAiSuggestions = <String>[
  'What breaks the fast?',
  'How do I pray Witr?',
  'Is this a real hadith: "Seek knowledge even in China"?',
  'What does Surah Al-Asr teach?',
];

/// One chat turn. [toHistory] matches the map shape the mobile chat sends,
/// so follow-up questions get the same context handling.
class AskAiTurn {
  AskAiTurn.user(this.text)
    : role = 'user',
      verdict = '',
      type = '',
      errorCode = '',
      citations = const [],
      ts = DateTime.now().millisecondsSinceEpoch;

  AskAiTurn.ai(AskAIResponse r)
    : role = 'ai',
      text = r.answer,
      verdict = r.verdict,
      type = r.type,
      errorCode = r.errorCode ?? '',
      citations = r.citations,
      ts = DateTime.now().millisecondsSinceEpoch;

  final String role;
  final String text;
  final String verdict;
  final String type;
  final String errorCode;
  final List<AskAICitation> citations;
  final int ts;

  bool get isUser => role == 'user';

  Map<String, dynamic> toHistory() => {
    'role': role,
    'text': text,
    'verdict': verdict,
    'type': type,
    'errorCode': errorCode,
    'citations': citations.map((c) => c.toJson()).toList(),
    'ts': ts,
  };
}

/// Conversation for this browser tab, shared by the panel and /ask-ai so
/// closing the panel never loses the thread.
class AskAiSession extends ChangeNotifier {
  AskAiSession._();
  static final AskAiSession instance = AskAiSession._();

  final List<AskAiTurn> turns = [];
  bool busy = false;
  AiPhase? phase;

  /// 'auto' answers in the language of each question; 'en', 'ur' and
  /// 'roman' force that language.
  String lang = 'auto';
  String? lastQuestion;
  int _generation = 0;

  /// Test seam: replaces the network call.
  @visibleForTesting
  static Future<AskAIResponse> Function({
    required String text,
    required String lang,
    required List<Map<String, dynamic>> history,
    void Function(AiPhase)? onPhase,
  })?
  askOverride;

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || busy) return;
    final history = turns.map((t) => t.toHistory()).toList();
    turns.add(AskAiTurn.user(text));
    lastQuestion = text;
    busy = true;
    phase = null;
    final gen = ++_generation;
    notifyListeners();

    AskAIResponse resp;
    try {
      void onPhase(AiPhase p) {
        if (gen != _generation) return;
        phase = p;
        notifyListeners();
      }

      final o = askOverride;
      resp = o != null
          ? await o(text: text, lang: lang, history: history, onPhase: onPhase)
          : await AskImanAiService.ask(
              text: text,
              lang: lang,
              history: history,
              onPhase: onPhase,
            );
    } catch (_) {
      resp = const AskAIResponse(
        verdict: 'refused',
        type: 'general_qna',
        answer:
            'Something went wrong while answering. Please check your '
            'connection and try again.',
        errorCode: 'network',
      );
    }
    if (gen != _generation) return; // stopped or cleared meanwhile
    turns.add(AskAiTurn.ai(resp));
    busy = false;
    phase = null;
    notifyListeners();
  }

  /// Stops waiting for the current answer; a late reply is discarded.
  void stop() {
    if (!busy) return;
    _generation++;
    busy = false;
    phase = null;
    notifyListeners();
  }

  void retry() {
    final q = lastQuestion;
    if (q == null || busy) return;
    // Drop the failed answer and the question it answered, then ask again.
    if (turns.isNotEmpty && !turns.last.isUser) turns.removeLast();
    if (turns.isNotEmpty && turns.last.isUser) turns.removeLast();
    unawaited(send(q));
  }

  void clear() {
    _generation++;
    turns.clear();
    busy = false;
    phase = null;
    lastQuestion = null;
    notifyListeners();
  }

  void setLang(String value) {
    if (lang == value) return;
    lang = value;
    notifyListeners();
  }
}

String _phaseLabel(AiPhase? p) => switch (p) {
  AiPhase.reading => 'Reading your question…',
  AiPhase.transcribing => 'Listening…',
  AiPhase.corpus => 'Searching the Quran and hadith…',
  AiPhase.verifying => 'Checking the sources…',
  AiPhase.thinking => 'Writing the answer…',
  null => 'Thinking…',
};

// ── Launcher ────────────────────────────────────────────────────────────────

class AskAiLauncher extends StatelessWidget {
  const AskAiLauncher({super.key});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Semantics(
      button: true,
      label: 'Ask AI',
      excludeSemantics: true,
      child: Material(
        color: _kGreen,
        elevation: 6,
        shadowColor: Colors.black38,
        shape: StadiumBorder(
          side: BorderSide(color: _kGold.withValues(alpha: 0.7), width: 1.2),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => showAskAiPanel(context),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 18,
              vertical: compact ? 12 : 13,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.auto_awesome_rounded, color: _kGold, size: 20),
                if (!compact) ...[
                  const SizedBox(width: 8),
                  const Text(
                    'Ask AI',
                    style: TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the chat panel (right side on desktop, full screen on phones).
Future<void> showAskAiPanel(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Ask AI',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, _, _) {
      final size = MediaQuery.sizeOf(ctx);
      final full = size.width < 720;
      final panel = Material(
        color: _kCream,
        elevation: 12,
        borderRadius: full
            ? BorderRadius.zero
            : const BorderRadius.horizontal(left: Radius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          left: false,
          child: AskAiChat(onClose: () => Navigator.of(ctx).pop()),
        ),
      );
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(ctx).pop(),
        },
        child: Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: full ? size.width : 440,
            height: size.height,
            child: panel,
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween(
          begin: const Offset(0.12, 0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

// ── Chat ────────────────────────────────────────────────────────────────────

class AskAiChat extends StatefulWidget {
  const AskAiChat({super.key, this.onClose});

  /// Shown as a close button when the chat sits in the panel.
  final VoidCallback? onClose;

  @override
  State<AskAiChat> createState() => _AskAiChatState();
}

class _AskAiChatState extends State<AskAiChat> {
  final _session = AskAiSession.instance;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSession);
    _input.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
      _toBottom(jump: true);
    });
  }

  @override
  void dispose() {
    _session.removeListener(_onSession);
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onSession() {
    if (!mounted) return;
    setState(() {});
    _toBottom();
  }

  void _toBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final end = _scroll.position.maxScrollExtent;
      if (jump) {
        _scroll.jumpTo(end);
      } else {
        _scroll.animateTo(
          end,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _submit([String? preset]) {
    final text = preset ?? _input.text;
    if (text.trim().isEmpty || _session.busy) return;
    _input.clear();
    unawaited(_session.send(text));
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final turns = _session.turns;
    return Column(
      children: [
        _Header(
          lang: _session.lang,
          onLang: _session.setLang,
          canClear: turns.isNotEmpty || _session.busy,
          onClear: _session.clear,
          onClose: widget.onClose,
        ),
        Expanded(
          child: turns.isEmpty && !_session.busy
              ? _Welcome(onPick: _submit)
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: turns.length + (_session.busy ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == turns.length) {
                      return _Typing(label: _phaseLabel(_session.phase));
                    }
                    final t = turns[i];
                    final isLast = i == turns.length - 1;
                    return t.isUser
                        ? _UserBubble(text: t.text)
                        : _AiBubble(
                            turn: t,
                            onRetry: isLast && t.errorCode.isNotEmpty
                                ? _session.retry
                                : null,
                          );
                  },
                ),
        ),
        _Composer(
          controller: _input,
          focusNode: _focus,
          busy: _session.busy,
          onSend: _submit,
          onStop: _session.stop,
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.lang,
    required this.onLang,
    required this.canClear,
    required this.onClear,
    this.onClose,
  });

  final String lang;
  final ValueChanged<String> onLang;
  final bool canClear;
  final VoidCallback onClear;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kGreen, Color(0xFF16523D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
              border: Border.all(color: _kGold.withValues(alpha: 0.6)),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: _kGold,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ask Iman AI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Answers with Quran and hadith sources',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 11.5,
                    color: Color(0xCCFFFFFF),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Answer language',
            initialValue: lang,
            onSelected: onLang,
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'auto',
                child: Text('Auto (same as my question)'),
              ),
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'ur', child: Text('اردو (Urdu)')),
              PopupMenuItem(value: 'roman', child: Text('Roman Urdu')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language_rounded, color: _kGold, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    switch (lang) {
                      'en' => 'EN',
                      'ur' => 'UR',
                      'roman' => 'ROMAN',
                      _ => 'AUTO',
                    },
                    style: const TextStyle(
                      fontFamily: FigmaTokens.fontFamilyUiSans,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'New conversation',
            onPressed: canClear ? onClear : null,
            icon: const Icon(Icons.add_comment_outlined),
            color: Colors.white,
            disabledColor: Colors.white38,
          ),
          if (onClose != null)
            IconButton(
              tooltip: 'Close',
              onPressed: onClose,
              icon: const Icon(Icons.close_rounded),
              color: Colors.white,
            ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onPick});
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Assalamu alaikum',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: _kInk,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ask about worship, the Quran, hadith or daily life. Answers '
            'quote their sources, and a quote you paste can be checked '
            'against the Quran and the major hadith collections.',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 14,
              height: 1.5,
              color: _kMuted,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'TRY ASKING',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 11,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w800,
              color: Color(0xFFA9822F),
            ),
          ),
          const SizedBox(height: 8),
          for (final s in kAskAiSuggestions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onPick(s),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE6DFCC)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            s,
                            style: const TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _kInk,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.north_east_rounded,
                          size: 16,
                          color: _kMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          const _Disclaimer(),
        ],
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 15, color: _kMuted),
        SizedBox(width: 6),
        Expanded(
          child: Text(
            'AI answers can be wrong. For a fatwa or a personal ruling, '
            'please ask a qualified scholar.',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 12,
              height: 1.45,
              color: _kMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          color: _kGreen,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: SelectableText(
          text,
          style: const TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 14.5,
            height: 1.45,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _AiBubble extends StatelessWidget {
  const _AiBubble({required this.turn, this.onRetry});
  final AskAiTurn turn;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final rtl =
        RegExp(r'[\u0600-\u06FF]').hasMatch(turn.text) &&
        !RegExp(r'[A-Za-z]{12,}').hasMatch(turn.text);
    final verified = turn.verdict == 'verified';
    final failed = turn.errorCode.isNotEmpty;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14, right: 24),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(
            color: failed ? const Color(0xFFE9C9C0) : const Color(0xFFE6DFCC),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (verified || turn.verdict == 'unverified')
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _Badge(verified: verified),
              ),
            Directionality(
              textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
              child: MarkdownBody(
                data: turn.text,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  p: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 14.5,
                    height: 1.55,
                    color: _kInk,
                  ),
                  strong: const TextStyle(fontWeight: FontWeight.w800),
                  listBullet: const TextStyle(color: _kInk),
                  a: const TextStyle(
                    color: Color(0xFF1E6B4E),
                    decoration: TextDecoration.underline,
                  ),
                ),
                onTapLink: (_, href, _) =>
                    unawaited(SafeMarkdownLink.open(href)),
                sizedImageBuilder: (_) => const SizedBox.shrink(),
              ),
            ),
            if (turn.citations.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final c in turn.citations) _CitationTile(c: c),
            ],
            Row(
              children: [
                if (onRetry != null)
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text('Try again'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF1E6B4E),
                    ),
                  ),
                const Spacer(),
                IconButton(
                  tooltip: 'Copy answer',
                  iconSize: 17,
                  color: _kMuted,
                  onPressed: () async {
                    final buf = StringBuffer(MarkdownPlainText.from(turn.text));
                    for (final c in turn.citations) {
                      buf.write('\n\n${c.shortLabel}');
                      if (c.text.isNotEmpty) buf.write('\n${c.text}');
                    }
                    await Clipboard.setData(ClipboardData(text: '$buf'));
                    if (context.mounted) {
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        const SnackBar(
                          content: Text('Answer copied'),
                          duration: Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.verified});
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final color = verified ? const Color(0xFF1E6B4E) : const Color(0xFF9A6A12);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            verified ? Icons.verified_rounded : Icons.help_outline_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            verified ? 'Verified against sources' : 'Could not verify',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _CitationTile extends StatelessWidget {
  const _CitationTile({required this.c});
  final AskAICitation c;

  @override
  Widget build(BuildContext context) {
    final isAyah = c.kind == 'ayah';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _kCream,
        borderRadius: BorderRadius.circular(12),
        border: const Border(left: BorderSide(color: _kGold, width: 3)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          dense: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          leading: Icon(
            isAyah ? Icons.menu_book_rounded : Icons.format_quote_rounded,
            size: 18,
            color: const Color(0xFFA9822F),
          ),
          title: Text(
            c.shortLabel,
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _kInk,
            ),
          ),
          subtitle: c.grade == null || c.grade!.isEmpty
              ? null
              : Text(
                  'Grade: ${c.grade}',
                  style: const TextStyle(fontSize: 11.5, color: _kMuted),
                ),
          children: [
            if (c.arabic.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  c.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyArabicSerif,
                    fontSize: 19,
                    height: 1.9,
                    color: _kInk,
                  ),
                ),
              ),
            if (c.text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                c.text,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 13,
                  height: 1.5,
                  color: _kInk,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE6DFCC)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFA9822F),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 13,
                  color: _kMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.busy,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool busy;
  final void Function([String?]) onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final canSend = controller.text.trim().isNotEmpty && !busy;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE6DFCC))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: CallbackShortcuts(
              // Enter sends; Shift+Enter keeps a new line.
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): () {
                  if (canSend) onSend();
                },
              },
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                minLines: 1,
                maxLines: 5,
                maxLength: 1000,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: 'Ask a question or paste a quote to check',
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: _kCream,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE6DFCC)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE6DFCC)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _kGreen, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 46,
            height: 46,
            child: busy
                ? IconButton.filled(
                    tooltip: 'Stop',
                    onPressed: onStop,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF8A3B2E),
                    ),
                    icon: const Icon(Icons.stop_rounded, color: Colors.white),
                  )
                : IconButton.filled(
                    tooltip: 'Send',
                    onPressed: canSend ? () => onSend() : null,
                    style: IconButton.styleFrom(
                      backgroundColor: _kGreen,
                      disabledBackgroundColor: const Color(0xFFD9D4C6),
                    ),
                    icon: const Icon(Icons.send_rounded, color: _kGold),
                  ),
          ),
        ],
      ),
    );
  }
}
