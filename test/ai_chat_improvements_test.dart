import 'dart:convert';

import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Regression tests for the chatbot improvements: pre-call intent guard,
// offline curated FAQ, Q&A-level caching keys, and madhhab-aware prompts.
// All exercises are pure/offline — no network, no Gemini.
void main() {
  group('_scopeGuard (pre-call intent guard)', () {
    test('refuses code/dev requests', () {
      expect(
        AskImanAiService.outOfScopeForTest(
          'write flutter code to show a notification',
        ),
        isTrue,
      );
    });

    test('refuses medical self-diagnosis', () {
      expect(
        AskImanAiService.outOfScopeForTest('my blood pressure is high'),
        isTrue,
      );
    });

    test('refuses weather requests', () {
      expect(
        AskImanAiService.outOfScopeForTest(
          'what is the weather in new york today',
        ),
        isTrue,
      );
    });

    test('never blocks greetings', () {
      expect(AskImanAiService.outOfScopeForTest('assalamu alaikum'), isFalse);
      expect(
        AskImanAiService.outOfScopeForTest('hello brother, how are you'),
        isFalse,
      );
    });

    test(
      'never blocks Islamic-topic questions, even with an out-of-scope word',
      () {
        // "interest" appears in the out-of-scope patterns list, but zakat makes
        // this clearly Islamic-topic and it must pass through to the AI.
        expect(
          AskImanAiService.outOfScopeForTest('is zakat due on interest?'),
          isFalse,
        );
      },
    );
  });

  group('_faqMatch (offline curated FAQ)', () {
    test('one-key one-content-word question answers from FAQ', () {
      final a = AskImanAiService.offlineFaqForTest('what is wudu', 'en');
      expect(a, isNotNull);
      expect(a, contains('Wudu (ablution)'));
      expect(a, contains('General guidance:'));
    });

    test(
      'two keys on the same entry answer even a two-content-word question',
      () {
        final a = AskImanAiService.offlineFaqForTest(
          'what is ablution and wudu',
          'en',
        );
        expect(a, isNotNull);
      },
    );

    test('single-key rich question falls through to the pipeline', () {
      final a = AskImanAiService.offlineFaqForTest(
        'describe wudu in a poetic style please',
        'en',
      );
      expect(a, isNull);
    });

    test('non-FAQ question returns null', () {
      final a = AskImanAiService.offlineFaqForTest(
        'what happens to my prayers if i miss fajr by mistake and then pray',
        'en',
      );
      expect(a, isNull);
    });

    test('urdu question gets the urdu closer', () {
      final a = AskImanAiService.offlineFaqForTest('what is zakat', 'ur');
      expect(a, isNotNull);
      expect(a, contains('عام رہنمائی'));
    });

    test('pashto question gets the urdu closer', () {
      final a = AskImanAiService.offlineFaqForTest('what is zakat', 'ps');
      expect(a, isNotNull);
      expect(a, contains('عام رہنمائی'));
    });
  });

  group('_qnaIntent (Q&A cache gating)', () {
    test('madhhab is folded into the cache key', () {
      expect(AskImanAiService.qnaCacheIntentForTest('none'), 'qna|none');
      expect(AskImanAiService.qnaCacheIntentForTest('hanafi'), 'qna|hanafi');
      expect(
        AskImanAiService.qnaCacheIntentForTest('hanbali'),
        isNot(AskImanAiService.qnaCacheIntentForTest('none')),
      );
    });
  });

  group('madhhab preference (device-side)', () {
    test('defaults to none and round-trips', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await AskImanAiService.madhhab(), 'none');

      await AskImanAiService.setMadhhab('hanafi');
      expect(await AskImanAiService.madhhab(), 'hanafi');

      await AskImanAiService.setMadhhab('none');
      expect(await AskImanAiService.madhhab(), 'none');
    });
  });

  group('madhhab-aware system prompts', () {
    test('plain Q&A prompt keeps the prior defaults when none selected', () {
      final p = AskImanAiService.qnaSystemForTest();
      expect(p, contains('You are ASK Iman AI'));
      expect(p, contains('NEVER give medical'));
      expect(p, contains('separate short numbered step'));
      expect(p, contains('I cannot verify this from the available sources'));
      expect(p, isNot(contains('Preferred school of thought')));
    });

    test('plain Q&A prompt carries the requested school line', () {
      final p = AskImanAiService.qnaSystemForTest(madhhab: 'hanafi');
      expect(p, contains('Preferred school of thought: Hanafi.'));
    });

    test('sourced prompt carries the requested school line', () {
      final p = AskImanAiService.sourcedQnaSystemForTest(madhhab: 'shafi');
      expect(p, contains("Shafi'i"));
      expect(p, contains('separate numbered step'));
      expect(p, isNot(contains('Preferred school of thought: Hanafi')));
    });

    test('sourced prompt keeps prior defaults when none selected', () {
      final p = AskImanAiService.sourcedQnaSystemForTest();
      expect(p, contains('Respond with ONLY valid JSON'));
      expect(p, isNot(contains('Preferred school of thought')));
    });

    test('unknown madhhab is ignored (no line injected)', () {
      expect(
        AskImanAiService.qnaSystemForTest(madhhab: 'nonsense'),
        isNot(contains('Preferred school of thought')),
      );
    });
  });

  group('Phase 1: honest refusal', () {
    const refusal =
        'I cannot verify this from the available sources. Please consult a reliable source or a qualified scholar.';

    test('every local verification miss uses the exact honest refusal', () {
      expect(
        AskImanAiService.unverifiedAnswerForTest('quran_check', 'en'),
        refusal,
      );
      expect(
        AskImanAiService.unverifiedAnswerForTest('hadith_check', 'en'),
        refusal,
      );
      expect(
        AskImanAiService.unverifiedAnswerForTest('hadith_check', 'ps'),
        contains('تصدیق'),
      );
    });

    test('an off-topic grounded fallback also uses the exact refusal', () {
      expect(
        fallbackSourcedAnswerForTest(
          const [],
          'en',
          question: 'what is the importance of patience in Islam?',
        ),
        refusal,
      );
      expect(
        AskImanAiService.centralCitationsForTest(
          'what is the importance of patience in Islam?',
          const [],
        ),
        isEmpty,
      );
    });

    test('stale pre-v3 cached refusals are never served', () async {
      const claim =
          'This invented hadith claims the Prophet said cats forbid prayer';
      const intent = 'hadith_check';
      final entryKey = AskImanAiService.verifierEntryKeyForTest(intent, claim);

      expect(AskImanAiService.verifierCacheStoreForTest, 'ai_verify_cache_v3');
      SharedPreferences.setMockInitialValues({
        'ai_verify_cache_v2': jsonEncode({
          entryKey: {
            'verdict': 'unverified',
            'type': 'hadith',
            'answer': 'This is not in my knowledge.',
            'citations': <String>[],
            'lang': 'en',
            'errorCode': null,
          },
        }),
      });
      AskImanAiService.clearVerifierMemoryCacheForTest();

      expect(
        await AskImanAiService.readVerifierCacheForTest(intent, claim, 'en'),
        isNull,
      );
    });
  });

  group('Phase 1: share text', () {
    const citation = AskAICitation(
      kind: 'hadith',
      book: 'Sahih al-Bukhari',
      hadithNumber: 527,
      text: 'Actions are by intentions.',
    );

    test('includes question, answer, supplied citation, and disclaimer', () {
      final text = AskImanAiService.buildShareText(
        question: 'Are actions judged by intentions?',
        answer: 'Yes.',
        verdict: 'verified',
        citations: const [citation],
        disclaimer: 'AI answers are for guidance only.',
      );
      expect(text, contains('Q: Are actions judged by intentions?'));
      expect(text, contains('A: Yes.'));
      expect(text, contains('Verified against: Sahih al-Bukhari — #527'));
      expect(text, contains('AI answers are for guidance only.'));
      expect(text, contains('— ASK Iman AI'));
      // The hadith body is shown in the in-app citation card, not pasted into
      // the share text as an extra factual claim.
      expect(text, isNot(contains('Actions are by intentions.')));
    });

    test('unverified answer does not claim verification', () {
      final text = AskImanAiService.buildShareText(
        question: 'Is this made up?',
        answer: AskImanAiService.buildShareText(
          question: '',
          answer: 'I cannot verify this from the available sources.',
        ),
        verdict: 'unverified',
      );
      expect(
        text,
        contains('Status: Cannot verify from the available sources.'),
      );
      expect(text, isNot(contains('Verified against')));
    });
  });

  group('Phase 1: TTS locale mapping', () {
    test('maps each supported app language to a device locale', () {
      expect(AskImanAiService.ttsLocaleForLang('en'), 'en-US');
      expect(AskImanAiService.ttsLocaleForLang('ur'), 'ur-PK');
      expect(AskImanAiService.ttsLocaleForLang('ps'), 'ps-AF');
      expect(AskImanAiService.ttsLocaleForLang('anything'), 'en-US');
    });
  });

  group('Phase 1: configuration cleanup', () {
    test('rejects missing, plain-HTTP, and placeholder endpoints', () {
      expect(AskImanAiService.isEndpointConfiguredForTest(''), isFalse);
      expect(
        AskImanAiService.isEndpointConfiguredForTest('not a url'),
        isFalse,
      );
      expect(
        AskImanAiService.isEndpointConfiguredForTest('http://example.com'),
        isFalse,
      );
      expect(
        AskImanAiService.isEndpointConfiguredForTest(
          'https://askiman-model.askiman.workers.dev',
        ),
        isTrue,
      );
      expect(
        AskImanAiService.isEndpointConfiguredForTest('http://localhost:8787'),
        isTrue,
      );
    });

    test(
      'bootstrap derives isConfigured from the compiled Worker URL',
      () async {
        await AskImanAiService.bootstrap();
        expect(AskImanAiService.isConfigured, isTrue);
        expect(
          AskImanAiService.configEndpoint,
          contains('askiman-model.askiman.workers.dev'),
        );
      },
    );
  });

  group('Phase 1: saved answer persistence', () {
    test(
      'saves, replaces by id, and removes without touching history',
      () async {
        SharedPreferences.setMockInitialValues({});
        expect(await AskImanAiService.loadSavedAnswers(), isEmpty);

        await AskImanAiService.saveAnswer({
          'id': 'ai_1',
          'question': 'What is wudu?',
          'answer': 'Wudu is ablution.',
          'verdict': 'answer',
          'ts': 1000,
        });
        await AskImanAiService.saveAnswer({
          'id': 'ai_1',
          'question': 'What is wudu?',
          'answer': 'Wudu is ritual ablution.',
          'verdict': 'answer',
          'ts': 1000,
        });

        final saved = await AskImanAiService.loadSavedAnswers();
        expect(saved, hasLength(1));
        expect(saved.single['answer'], 'Wudu is ritual ablution.');
        expect(saved.single['question'], 'What is wudu?');

        await AskImanAiService.removeSavedAnswer('ai_1');
        expect(await AskImanAiService.loadSavedAnswers(), isEmpty);
      },
    );
  });
}
