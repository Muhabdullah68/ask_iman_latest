import 'dart:async';

import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:ask_iman/web/widgets/ask_ai_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _cited = AskAIResponse(
  verdict: 'verified',
  type: 'quran',
  answer: 'Time is a witness: people are in loss except those who believe.',
  citations: [
    AskAICitation(
      kind: 'ayah',
      book: 'Quran',
      surahNumber: 103,
      surahName: 'Al-Asr',
      surahArabic: 'العصر',
      ayahNumber: 1,
      text: 'By time,',
    ),
  ],
);

Future<void> _pump(WidgetTester t, Size size, {bool panel = false}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: panel
            ? Builder(
                builder: (c) => Center(
                  child: TextButton(
                    onPressed: () => showAskAiPanel(c),
                    child: const Text('open'),
                  ),
                ),
              )
            : const AskAiChat(),
      ),
    ),
  );
  if (panel) {
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }
}

void main() {
  late List<List<Map<String, dynamic>>> histories;
  Completer<AskAIResponse>? gate;

  setUp(() {
    histories = [];
    gate = null;
    AskAiSession.instance.clear();
    AskAiSession.askOverride =
        ({required text, required lang, required history, onPhase}) async {
          histories.add(history);
          onPhase?.call(AiPhase.corpus);
          if (gate != null) return gate!.future;
          return _cited;
        };
  });
  tearDown(() => AskAiSession.askOverride = null);

  testWidgets('suggestion sends a question and shows the cited answer', (
    t,
  ) async {
    await _pump(t, const Size(420, 800));
    expect(find.text('TRY ASKING'), findsOneWidget);
    await t.tap(find.text(kAskAiSuggestions[3]));
    await t.pumpAndSettle();
    expect(find.text(kAskAiSuggestions[3]), findsOneWidget); // user bubble
    expect(find.text('Verified against sources'), findsOneWidget);
    expect(find.textContaining('Al-Asr (العصر) 103:1'), findsOneWidget);
  });

  testWidgets('follow-up carries the earlier turns as history', (t) async {
    await _pump(t, const Size(420, 800));
    await t.enterText(find.byType(TextField), 'What does Surah Al-Asr teach?');
    await t.pump();
    await t.tap(find.byTooltip('Send'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'And why?');
    await t.pump();
    await t.tap(find.byTooltip('Send'));
    await t.pumpAndSettle();
    expect(histories.first, isEmpty);
    expect(histories.last.map((m) => m['role']), ['user', 'ai']);
  });

  testWidgets('stop shows nothing from a late reply; new chat clears', (
    t,
  ) async {
    gate = Completer();
    await _pump(t, const Size(420, 800));
    await t.enterText(find.byType(TextField), 'Question');
    await t.pump();
    await t.tap(find.byTooltip('Send'));
    await t.pump();
    expect(find.text('Searching the Quran and hadith…'), findsOneWidget);
    await t.tap(find.byTooltip('Stop'));
    gate!.complete(_cited);
    await t.pumpAndSettle();
    expect(find.text('Verified against sources'), findsNothing);
    await t.tap(find.byTooltip('New conversation'));
    await t.pumpAndSettle();
    expect(find.text('TRY ASKING'), findsOneWidget);
  });

  testWidgets('send is disabled for empty input; Enter sends', (t) async {
    await _pump(t, const Size(420, 800));
    final send = t.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.send_rounded),
        matching: find.byType(IconButton),
      ),
    );
    expect(send.onPressed, isNull);
    await t.enterText(find.byType(TextField), 'Hello');
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(histories, hasLength(1));
  });

  testWidgets('panel fits at phone and desktop widths and closes', (t) async {
    for (final s in const [Size(320, 640), Size(375, 812), Size(1440, 900)]) {
      await _pump(t, s, panel: true);
      expect(t.takeException(), isNull, reason: 'at ${s.width}');
      expect(find.text('Ask Iman AI'), findsOneWidget);
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      expect(find.text('Ask Iman AI'), findsNothing);
    }
  });

  testWidgets('failed answer offers Try again', (t) async {
    AskAiSession.askOverride =
        ({required text, required lang, required history, onPhase}) async =>
            const AskAIResponse(
              verdict: 'refused',
              type: 'general_qna',
              answer: 'Network problem.',
              errorCode: 'network',
            );
    await _pump(t, const Size(420, 800));
    await t.enterText(find.byType(TextField), 'Q');
    await t.pump();
    await t.tap(find.byTooltip('Send'));
    await t.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    AskAiSession.askOverride =
        ({required text, required lang, required history, onPhase}) async =>
            _cited;
    await t.tap(find.text('Try again'));
    await t.pumpAndSettle();
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Verified against sources'), findsOneWidget);
    expect(find.text('Q'), findsOneWidget); // question not duplicated
  });
}
