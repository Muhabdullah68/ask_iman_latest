import 'dart:convert';

import 'package:ask_iman/core/l10n/app_localizations.dart';
import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:ask_iman/features/ask_iman_ai/ai_chat_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression suite for the chat UX polish (FIX 26):
///   * reopening a saved conversation must land pinned to the LAST message
///     instead of mid-conversation (the list is `reverse: true`, so item 0 is
///     the newest message and renders at the bottom);
///   * a user message must be copyable and — when it is the most recent one —
///     editable, so a typo can be fixed and re-answered instead of starting
///     over;
///   * editing replaces the question and drops the now-stale AI reply.

/// The stock [MockFirebaseApp] hands back a [DEFAULT] app without a storage
/// bucket, which makes `FirebaseStorage.instance` throw. The chat screen's
/// AppBar builds CommunityService (Firestore + Auth + Storage), so the mocked
/// default app needs a bucket for the widget tree to build at all.
class _StorageReadyFirebaseMock extends MockFirebaseApp {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async => [
    CoreInitializeResponse(
      name: defaultFirebaseAppName,
      options: CoreFirebaseOptions(
        apiKey: '123',
        projectId: '123',
        appId: '123',
        messagingSenderId: '123',
        storageBucket: 'ask-iman-test.appspot.com',
      ),
      pluginConstants: const {},
    ),
  ];
}

/// Hands the widget tree the strings that were read once in `setUpAll`. The
/// real delegate loads the `.arb` through `rootBundle`, an async asset read that
/// does not resolve reliably inside a test's fake-async zone.
class _PreloadedL10n extends LocalizationsDelegate<AppLocalizations> {
  _PreloadedL10n(this.instance);
  final AppLocalizations instance;
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(instance);
  @override
  bool shouldReload(_PreloadedL10n old) => false;
}

Iterable<TextSpan> _flattenSpans(
  InlineSpan? span, [
  TextStyle? inherited,
]) sync* {
  if (span == null) return;
  final style = inherited?.merge(span.style) ?? span.style;
  if (span is TextSpan) {
    if (span.text != null && span.text!.isNotEmpty) {
      yield TextSpan(text: span.text, style: style);
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      yield* _flattenSpans(child, style);
    }
  }
}

/// Markdown answers render through SelectableText.rich; legacy prose uses Text.
List<TextSpan> _answerSpans(WidgetTester tester, Finder bubble) {
  final selectables = tester.widgetList<SelectableText>(
    find.descendant(of: bubble, matching: find.byType(SelectableText)),
  );
  if (selectables.isNotEmpty) {
    return selectables
        .expand((w) => _flattenSpans(w.textSpan))
        .toList(growable: false);
  }
  return tester
      .widgetList<RichText>(
        find.descendant(of: bubble, matching: find.byType(RichText)),
      )
      .expand((w) => _flattenSpans(w.text))
      .toList(growable: false);
}

void main() {
  // Same key the service persists to (AskImanAiService._historyKey).
  const historyKey = 'ai_chat_history_v1';
  final base = DateTime(2026, 3, 1, 10, 0).millisecondsSinceEpoch;

  late AppLocalizations l10n;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestFirebaseCoreHostApi.setUp(_StorageReadyFirebaseMock());
    await Firebase.initializeApp();
    l10n = AppLocalizations(const Locale('en'));
    await l10n.load();
  });

  Widget harness() => MaterialApp(
    debugShowCheckedModeBanner: false,
    localizationsDelegates: [
      _PreloadedL10n(l10n),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    home: const AiChatScreen(),
  );

  Map<String, dynamic> msg(String role, String text, int i) => {
    'role': role,
    'text': text,
    'ts': base + i * 60000,
  };

  void seed(List<Map<String, dynamic>> messages) {
    SharedPreferences.setMockInitialValues({historyKey: jsonEncode(messages)});
  }

  /// Bubbles are keyed by their position in the conversation, so a test can
  /// target one specific message without relying on layout order.
  Finder bubble(int index) => find.byKey(ValueKey('bubble_$index'));
  Finder copyIconIn(int index) => find.descendant(
    of: bubble(index),
    matching: find.byIcon(Icons.copy_rounded),
  );

  /// The edit dialog's field — scoped because the composer also has a TextField.
  Finder dialogField() => find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextField),
  );

  setUp(() {
    seed([
      msg('user', 'Is music halal or haram?', 0),
      msg('ai', 'Music is debated among the scholars.', 1),
      msg('user', 'why?', 2),
      msg('ai', 'The Quran does not name instruments outright.', 3),
    ]);
  });

  Future<void> pumpChat(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();
  }

  group('copy', () {
    testWidgets('every user bubble and the AI bubble expose a copy icon', (
      tester,
    ) async {
      await pumpChat(tester);

      expect(find.text('Is music halal or haram?'), findsOneWidget);
      expect(find.text('why?'), findsOneWidget);
      for (final i in [0, 1, 2, 3]) {
        expect(copyIconIn(i), findsOneWidget, reason: 'message $i is copyable');
      }
    });

    testWidgets('tapping a user bubble copy icon copies that message', (
      tester,
    ) async {
      final copied = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await pumpChat(tester);

      await tester.tap(copyIconIn(2));
      await tester.pump();

      expect(find.text('Copied!'), findsOneWidget);
      expect(copied, ['why?']);
    });
  });

  group('edit', () {
    testWidgets('long-press on the latest user message offers Copy and Edit', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.longPress(find.text('why?'));
      await tester.pumpAndSettle();

      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
    });

    testWidgets('long-press on an older user message is Copy only', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.longPress(find.text('Is music halal or haram?'));
      await tester.pumpAndSettle();

      expect(find.text('Copy'), findsOneWidget);
      expect(
        find.text('Edit'),
        findsNothing,
        reason: 'only the most recent user message stays editable',
      );
    });

    testWidgets('editing replaces the question and drops the stale answer', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.longPress(find.text('why?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      // The dialog is prefilled with the current question.
      expect(find.text('Edit message'), findsOneWidget);
      expect(tester.widget<TextField>(dialogField()).controller!.text, 'why?');

      await tester.enterText(dialogField(), 'why exactly?');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('why exactly?'), findsOneWidget);
      expect(
        find.text('The Quran does not name instruments outright.'),
        findsNothing,
        reason: 'the answer to the previous wording must not linger',
      );
    });

    testWidgets('cancelling the edit dialog leaves the message untouched', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.longPress(find.text('why?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      await tester.enterText(dialogField(), 'discarded');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('why?'), findsOneWidget);
      expect(find.text('discarded'), findsNothing);
      expect(
        find.text('The Quran does not name instruments outright.'),
        findsOneWidget,
        reason: 'the existing answer must survive a cancelled edit',
      );
    });
  });

  group('resume position', () {
    testWidgets('a long saved conversation opens pinned to the last message', (
      tester,
    ) async {
      final long = <Map<String, dynamic>>[];
      for (var i = 0; i < 40; i++) {
        long
          ..add(msg('user', 'Question number $i', i * 2))
          ..add(msg('ai', 'Answer number $i', i * 2 + 1));
      }
      seed(long);

      await pumpChat(tester);

      expect(
        find.text('Question number 39'),
        findsOneWidget,
        reason: 'the newest message must be the one on screen',
      );
      expect(
        find.text('Question number 0'),
        findsNothing,
        reason: 'the conversation must not open at the oldest message',
      );
    });
  });

  group('Phase 1 answer actions', () {
    Finder iconIn(int index, IconData icon) =>
        find.descendant(of: bubble(index), matching: find.byIcon(icon));

    testWidgets('every AI bubble exposes save, share, speak and copy', (
      tester,
    ) async {
      await pumpChat(tester);

      for (final i in [1, 3]) {
        expect(iconIn(i, Icons.bookmark_outline), findsOneWidget);
        expect(iconIn(i, Icons.share_outlined), findsOneWidget);
        expect(iconIn(i, Icons.volume_up_outlined), findsOneWidget);
        expect(copyIconIn(i), findsOneWidget);
      }
    });

    testWidgets('bookmarking saves the answer with its question', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.tap(iconIn(3, Icons.bookmark_outline));
      await tester.pumpAndSettle();

      final saved = await AskImanAiService.loadSavedAnswers();
      expect(saved, hasLength(1));
      expect(saved.single['question'], 'why?');
      expect(
        saved.single['answer'],
        'The Quran does not name instruments outright.',
      );
      expect(iconIn(3, Icons.bookmark), findsOneWidget);
    });
  });

  group('Phase 2 markdown rendering', () {
    testWidgets('renders bold, links and bullet lists', (tester) async {
      const answer =
          '**Important**: read [the source](https://quran.com/2/152).\n\n'
          '- First point\n- Second point';
      seed([msg('user', 'Show me the source', 0), msg('ai', answer, 1)]);

      await pumpChat(tester);

      final spans = _answerSpans(tester, bubble(1));
      bool has(String text) => spans.any((s) => (s.text ?? '').contains(text));
      expect(has('Important'), isTrue);
      expect(has('the source'), isTrue);
      expect(has('First point'), isTrue);
      expect(has('Second point'), isTrue);

      final bold = spans.firstWhere(
        (s) => (s.text ?? '').contains('Important'),
      );
      expect(bold.style?.fontWeight, FontWeight.bold);

      // Regression: selectable markdown exercised RenderEditable and triggered
      // repeated Flutter semantics assertions on a real device. The Copy action
      // is the supported way to copy an answer.
      expect(find.byType(SelectableText), findsNothing);
    });

    testWidgets('plain numbered steps keep the legacy gold badges', (
      tester,
    ) async {
      seed([
        msg('user', 'How do I perform wudu?', 0),
        msg('ai', '1. Make intention\n2. Wash your face', 1),
      ]);

      await pumpChat(tester);

      final spans = _answerSpans(tester, bubble(1));
      bool has(String text) => spans.any((s) => (s.text ?? '').contains(text));
      expect(has('1'), isTrue);
      expect(has('2'), isTrue);
      expect(has('Make intention'), isTrue);
      expect(has('Wash your face'), isTrue);
      expect(find.byType(SelectableText), findsNothing);
    });
  });
}
