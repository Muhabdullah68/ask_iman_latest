// lib/features/ask_iman_ai/my_questions_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/services/ask_iman_ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/ask_iman_app_bar.dart';

class MyQuestionsScreen extends StatefulWidget {
  const MyQuestionsScreen({super.key});

  @override
  State<MyQuestionsScreen> createState() => _MyQuestionsScreenState();
}

class _MyQuestionsScreenState extends State<MyQuestionsScreen> {
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _savedAnswers = [];
  final Set<String> _savedIds = <String>{};
  bool _showSavedOnly = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final historyFuture = AskImanAiService.loadHistory();
    final savedFuture = AskImanAiService.loadSavedAnswers();
    final history = await historyFuture;
    final saved = await savedFuture;
    if (!mounted) return;
    setState(() {
      _messages = history ?? [];
      _savedAnswers = saved;
      _savedIds
        ..clear()
        ..addAll(saved.map((e) => e['id'] as String).whereType<String>());
      _loading = false;
    });
  }

  Future<void> _clear() async {
    final loc = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          loc.translate('aiClearHistoryTitle'),
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          loc.translate('aiClearHistoryBody'),
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(loc.translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              loc.translate('clear'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AskImanAiService.clearHistory();
    setState(() => _messages = []);
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    _toast(AppLocalizations.of(context).translate('aiCopied'));
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: AppColors.primaryDarkest,
          duration: const Duration(milliseconds: 900),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _idOf(Map<String, dynamic> message) =>
      (message['_savedId'] as String?) ??
      '${message['role'] ?? 'ai'}_${message['ts'] ?? 0}';

  String _questionBefore(List<Map<String, dynamic>> items, int index) {
    for (var i = index - 1; i >= 0; i--) {
      if (items[i]['role'] == 'user') {
        return items[i]['text'] as String? ?? '';
      }
    }
    return '';
  }

  /// Saved answers are their own records, so they remain visible even after
  /// the conversation history is cleared.
  List<Map<String, dynamic>> _savedTiles() {
    final tiles = <Map<String, dynamic>>[];
    for (final saved in _savedAnswers) {
      final question = (saved['question'] as String?)?.trim() ?? '';
      final ts = saved['ts'] ?? 0;
      if (question.isNotEmpty) {
        tiles.add({'role': 'user', 'text': question, 'ts': ts});
      }
      tiles.add({
        'role': 'ai',
        'text': saved['answer'] ?? '',
        'verdict': saved['verdict'] ?? '',
        'type': saved['type'] ?? '',
        'citations': saved['citations'] ?? [],
        'ts': ts,
        '_savedId': saved['id'],
      });
    }
    return tiles;
  }

  List<Map<String, dynamic>> get _visibleMessages =>
      _showSavedOnly ? _savedTiles() : _messages;

  Future<void> _toggleSave(List<Map<String, dynamic>> source, int index) async {
    if (index < 0 || index >= source.length) return;
    final message = source[index];
    if (message['role'] != 'ai') return;
    final loc = AppLocalizations.of(context);
    final id = _idOf(message);
    if (_savedIds.contains(id)) {
      await AskImanAiService.removeSavedAnswer(id);
      if (!mounted) return;
      await _load();
      _toast(loc.translate('aiAnswerRemoved'));
      return;
    }
    await AskImanAiService.saveAnswer({
      'id': id,
      'question': _questionBefore(source, index),
      'answer': message['text'] as String? ?? '',
      'verdict': message['verdict'] as String? ?? '',
      'type': message['type'] as String? ?? '',
      'citations': message['citations'] ?? [],
      'ts': message['ts'] ?? 0,
    });
    if (!mounted) return;
    await _load();
    _toast(loc.translate('aiAnswerSaved'));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      appBar: AskImanAppBar(
        title: loc.translate('aiMyQuestions'),
        showBackButton: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Text(loc.translate('aiAllAnswers')),
                          selected: !_showSavedOnly,
                          onSelected: (_) =>
                              setState(() => _showSavedOnly = false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: Text(
                            '${loc.translate('aiSavedAnswers')} (${_savedAnswers.length})',
                          ),
                          selected: _showSavedOnly,
                          onSelected: (_) =>
                              setState(() => _showSavedOnly = true),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _visibleMessages.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _showSavedOnly
                                    ? Icons.bookmark_border
                                    : Icons.history_rounded,
                                color: AppColors.textLightGrey,
                                size: 48,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                loc.translate(
                                  _showSavedOnly
                                      ? 'aiNoSavedAnswers'
                                      : 'aiNoHistory',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Cairo',
                                  fontSize: 14,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: _visibleMessages.length,
                          itemBuilder: (context, i) {
                            final visible = _visibleMessages;
                            return _HistoryTile(
                              message: visible[i],
                              isSaved: _savedIds.contains(_idOf(visible[i])),
                              onCopy: _copy,
                              onToggleSave: () => _toggleSave(visible, i),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: (_showSavedOnly || _messages.isEmpty)
          ? null
          : FloatingActionButton.extended(
              onPressed: _clear,
              backgroundColor: AppColors.bgWhite,
              foregroundColor: AppColors.error,
              elevation: 2,
              icon: const Icon(Icons.delete_outline, size: 20),
              label: Text(
                loc.translate('aiClearHistory'),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final Map<String, dynamic> message;
  final void Function(String) onCopy;
  final bool isSaved;
  final VoidCallback onToggleSave;

  const _HistoryTile({
    required this.message,
    required this.onCopy,
    required this.isSaved,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final role = message['role'] as String? ?? 'ai';
    if (role == 'user') {
      return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.person_outline,
              color: AppColors.textWhite,
              size: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message['text'] as String? ?? '',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final verdict = message['verdict'] as String? ?? '';
    final text = message['text'] as String? ?? '';
    final loc = AppLocalizations.of(context);
    final citations = ((message['citations'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => AskAICitation.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.gold, size: 16),
              const SizedBox(width: 8),
              Text(
                verdict == 'verified'
                    ? '✓ ${loc.translate('aiVerified')}'
                    : (verdict == 'unverified'
                          ? loc.translate('aiCannotVerify')
                          : loc.translate('aiAnswerLabel')),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: verdict == 'verified'
                      ? const Color(0xFF15803D)
                      : (verdict == 'unverified'
                            ? const Color(0xFFB45309)
                            : AppColors.primaryMid),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onToggleSave,
                tooltip: loc.translate(
                  isSaved ? 'aiRemoveSavedAnswer' : 'aiSaveAnswer',
                ),
                icon: Icon(
                  isSaved ? Icons.bookmark : Icons.bookmark_outline,
                  size: 16,
                  color: isSaved ? AppColors.goldDark : AppColors.textGrey,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                visualDensity: VisualDensity.compact,
              ),
              GestureDetector(
                onTap: () => onCopy(text),
                child: const Icon(
                  Icons.copy_rounded,
                  size: 16,
                  color: AppColors.textGrey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (citations.isNotEmpty) ...[
            for (final c in citations.take(1))
              Text(
                c.shortLabel,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldDark,
                ),
              ),
            const SizedBox(height: 6),
          ],
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: AppColors.textDark,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
