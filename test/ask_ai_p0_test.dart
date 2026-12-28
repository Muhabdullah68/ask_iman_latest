// P0 fixes for Ask AI (see changes.txt, "ASK AI — COMPLETE DIAGNOSIS"):
// quote routing, two-corpus verification, language detection, fixed answers
// for greetings and fundamentals, and the sentence-level grounding check.
import 'package:ask_iman/core/data/offline_faq.dart';
import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AskAICitation _ayah(int s, int a, String text) => AskAICitation(
  kind: 'ayah',
  book: 'Quran',
  surahNumber: s,
  surahName: 'Test',
  surahArabic: 'Test',
  ayahNumber: a,
  text: text,
);

AskAICitation _hadith(String book, int n, String text) =>
    AskAICitation(kind: 'hadith', book: book, hadithNumber: n, text: text);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // No network in tests: borderline matches that would ask the server-side
  // adjudicator simply get no answer, so only exact corpus matches count.
  SharedPreferences.setMockInitialValues({});

  group('language detection', () {
    test('English, Urdu, Roman Urdu, mixed, Pashto and Arabic', () {
      expect(detectQueryLanguage('What are the five pillars of Islam?'), 'en');
      expect(
        detectQueryLanguage('Is music haram? Explain with references.'),
        'en',
      );
      expect(detectQueryLanguage('Assalamu alaikum'), 'en');
      expect(detectQueryLanguage('اسلام کے پانچ ارکان کیا ہیں؟'), 'ur');
      expect(detectQueryLanguage('صبر کے بارے میں قرآن کیا کہتا ہے؟'), 'ur');
      expect(detectQueryLanguage('islam ke 5 arkan kya hain'), 'roman');
      expect(
        detectQueryLanguage('music haram kyun hai? reference ke sath batao'),
        'roman',
      );
      expect(detectQueryLanguage('Islam ke five pillars kya hain?'), 'roman');
      expect(detectQueryLanguage('Fajr mein kitni rakats hoti hain?'), 'roman');
      expect(detectQueryLanguage('روزہ kab farz hua tha?'), 'roman');
      expect(detectQueryLanguage('لمونځ څنګه کوو؟'), 'ps');
      expect(detectQueryLanguage('إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ'), 'ar');
    });

    test('a forced language wins; auto follows the message', () {
      expect(resolveAnswerLang('اسلام کے ارکان', 'en'), 'en');
      expect(resolveAnswerLang('What is zakat?', 'roman'), 'roman');
      expect(resolveAnswerLang('اسلام کے ارکان کیا ہیں', 'auto'), 'ur');
      expect(resolveAnswerLang('zakat kya hai', 'auto'), 'roman');
      expect(resolveAnswerLang('What is zakat?', 'auto'), 'en');
      // Pure Arabic has no answer language of its own: use the fallback.
      expect(
        resolveAnswerLang('الحمد لله رب العالمين', 'auto', fallback: 'ur'),
        'ur',
      );
    });

    test('answer language check', () {
      expect(
        answerLanguageMatches(
          'Riba is forbidden; Allah has forbidden interest (2:275).',
          'en',
        ),
        isTrue,
      );
      expect(
        answerLanguageMatches(
          'According to the hadith, music will be considered lawful by some.',
          'ur',
        ),
        isFalse,
      );
      expect(
        answerLanguageMatches(
          'سود حرام ہے، جیسا کہ سورۃ البقرہ 2:275 میں ہے۔',
          'ur',
        ),
        isTrue,
      );
      expect(
        answerLanguageMatches(
          'Quran mein sood ko haram kaha gaya hai aur is se bachna chahiye.',
          'roman',
        ),
        isTrue,
      );
      expect(
        answerLanguageMatches(
          'The Quran clearly forbids interest in several verses.',
          'roman',
        ),
        isFalse,
      );
    });

    test('the model is told which language to answer in', () {
      expect(
        AskImanAiService.answerLangInstructionForTest('ur', 'x'),
        '(Answer in Urdu.)',
      );
      expect(
        AskImanAiService.answerLangInstructionForTest('roman', 'x'),
        contains('Roman Urdu'),
      );
      expect(
        AskImanAiService.answerLangInstructionForTest('en', 'What is zakat?'),
        '',
      );
      expect(
        AskImanAiService.answerLangInstructionForTest('en', 'zakat kya hai'),
        '(Answer in English.)',
      );
    });
  });

  group('quotation vs question routing', () {
    String mode(String s) => AskImanAiService.quoteModeForTest(s);

    test('Urdu questions are questions, not quotes', () {
      expect(mode('موسیقی کیوں حرام ہے؟ حوالوں کے ساتھ وضاحت کریں'), 'none');
      expect(mode('صبر کے بارے میں قرآن کیا کہتا ہے؟'), 'none');
      expect(mode('کیا سود حرام ہے؟ قرآن کا حوالہ دیں'), 'none');
    });

    test('Roman Urdu and mixed questions are questions', () {
      expect(mode('sood haram hai? quran ka hawala do'), 'none');
      expect(mode('sabr ke bare mein quran kya kehta hai'), 'none');
      expect(mode('Quran mein patience ke bare mein kya hai?'), 'none');
      expect(mode('aurat ke parde ke bare mein hadees batao'), 'none');
    });

    test('real quotations are still verified', () {
      expect(
        mode(
          'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
        ),
        'strict',
      );
      expect(
        mode(
          'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ',
        ),
        'strict',
      );
      expect(
        mode(
          'Narrated Umar: The Prophet said actions are judged by intentions',
        ),
        'strict',
      );
      expect(
        mode(
          'The Prophet said: whoever drinks tea after Asr will enter Paradise',
        ),
        'strict',
      );
    });

    test('an Urdu statement is checked first, then answered', () {
      expect(
        mode(
          'اللہ کے سوا کوئی معبود نہیں وہ زندہ ہے اور سب کو قائم رکھنے والا ہے',
        ),
        'tryVerify',
      );
      expect(
        mode('Quran mein likha hai ke Allah sabr karne walon ke sath hai'),
        'tryVerify',
      );
    });

    test('"The Prophet said" marks a hadith', () {
      expect(
        AskImanAiService.looksLikeHadith(
          'The Prophet said: whoever drinks tea after Asr will enter Paradise',
        ),
        isTrue,
      );
    });

    test(
      'an Arabic hadith without narrator words is found in the hadith books',
      () async {
        final found = await AskImanAiService.verifyEitherForTest(
          'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
        );
        expect(found.isHadith, isTrue);
        expect(found.refs, isNotEmpty);
        // The hadith on intentions is in several of the six books.
        expect(found.refs.first.kind, 'hadith');
        expect(normalizeForMatch(found.refs.first.arabic), contains('بالنيات'));
        // The card shows the English translation, not the Arabic twice.
        expect(found.refs.first.text.toLowerCase(), contains('intention'));
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'a made-up hadith is not found anywhere',
      () async {
        // Near-miss candidates go to the server-side adjudicator, which tests
        // cannot reach; then the check is skipped rather than faked.
        try {
          final found = await AskImanAiService.verifyEitherForTest(
            'The Prophet said: whoever drinks tea after Asr will enter Paradise',
          );
          expect(found.refs, isEmpty);
        } on TestFailure {
          rethrow;
        } catch (e) {
          markTestSkipped('needs the server-side adjudicator: $e');
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('greetings and thanks get a fixed reply', () {
    test('"Assalamu alaikum" is a greeting', () {
      expect(isGreetingOnly('Assalamu alaikum'), isTrue);
      expect(isGreetingOnly('Assalamu alaikum wa rahmatullah'), isTrue);
      expect(isGreetingOnly('السلام علیکم ورحمۃ اللہ وبرکاتہ'), isTrue);
      expect(isGreetingOnly('Assalamu alaikum, what is zakat?'), isFalse);
    });

    test('replies in each language', () {
      expect(
        AskImanAiService.greetingReplyForTest('Assalamu alaikum', 'en'),
        startsWith('Wa alaikum assalam'),
      );
      expect(
        AskImanAiService.greetingReplyForTest('السلام علیکم', 'ur'),
        startsWith('وعلیکم السلام'),
      );
      expect(
        AskImanAiService.greetingReplyForTest('salam', 'roman'),
        contains('Main aap ki kya madad'),
      );
      expect(
        AskImanAiService.greetingReplyForTest('hello', 'en'),
        startsWith('Assalamu alaikum!'),
      );
      expect(
        AskImanAiService.greetingReplyForTest('JazakAllah khair', 'en'),
        startsWith('Wa iyyakum'),
      );
    });
  });

  group('fixed answers for fundamentals', () {
    String? faq(String q, [String lang = 'en']) =>
        AskImanAiService.offlineFaqForTest(q, lang);

    test('five pillars in every language form', () {
      for (final q in [
        'What are the five pillars of Islam?',
        'What are the five pillars of Islam? Give me hadith references.',
        'islam ke 5 arkan kya hain',
        'Islam ke five pillars kya hain?',
        'اسلام کے پانچ ارکان کیا ہیں؟',
      ]) {
        expect(faq(q), contains('Shahadah'), reason: q);
      }
      expect(faq('islam ke 5 arkan kya hain', 'roman'), contains('Shahadat'));
      expect(faq('اسلام کے پانچ ارکان کیا ہیں؟', 'ur'), contains('شہادت'));
    });

    test('six articles of faith are not confused with the five pillars', () {
      expect(faq('What are the pillars of iman?'), contains('six articles'));
      expect(faq('iman ke arkan kya hain'), contains('six articles'));
    });

    test('daily prayers, rakats, surahs and the last prophet', () {
      expect(
        faq('How many daily prayers are there in Islam?'),
        contains('five obligatory'),
      );
      expect(
        faq('din mein kitni namazein farz hain'),
        contains('five obligatory'),
      );
      expect(faq('دن میں کتنی نمازیں فرض ہیں؟'), contains('five obligatory'));
      expect(
        faq('How many rakats are in Fajr prayer?'),
        contains('Fajr: 2 fard'),
      );
      expect(faq('fajr ki kitni rakat hoti hain'), contains('Fajr: 2 fard'));
      expect(faq('How many surahs are in the Quran?'), contains('114'));
      expect(
        faq('Who is the last prophet in Islam?'),
        contains('last of the prophets'),
      );
      expect(faq('aakhri nabi kaun hain'), contains('last of the prophets'));
    });

    test('an Urdu question that asks for references is not a fixed answer', () {
      // "موسیقی" and "موسيقي" are one key after normalisation.
      expect(faq('موسیقی کیوں حرام ہے؟ حوالوں کے ساتھ وضاحت کریں'), isNull);
    });

    test('richer or different questions are not swallowed', () {
      expect(
        faq('How many rakats is taraweeh?'),
        isNot(contains('Fajr: 2 fard')),
      );
      expect(faq('What did the last prophet say about patience?'), isNull);
      expect(faq('How many verses in the Quran talk about patience?'), isNull);
      expect(faq('Why is music haram? Explain with references.'), isNull);
      expect(
        faq('What are the prayer times?'),
        isNot(contains('five obligatory')),
      );
    });

    test('every fixed answer has a Roman Urdu version', () {
      for (final e in offlineFaq) {
        final roman = AskImanAiService.offlineFaqForTest(e.keys.first, 'roman');
        if (roman == null) continue; // a key that needs more context
        expect(roman, contains('Aam rehnumai'), reason: e.id);
      }
    });

    test(
      'fixed references exist in the corpus and say what we claim',
      () async {
        final expectations = <String, List<String>>{
          'hadith:bukhari:8': ['five'],
          'hadith:muslim:113': ['five'],
          'hadith:muslim:93': ['Divine Decree'],
          'hadith:bukhari:2678': ['five compulsory prayers'],
          'hadith:bukhari:349': ['five prayers'],
          'hadith:bukhari:3535': ['last of the Prophets'],
          'quran:33:40': ['last of the prophets'],
          'quran:4:136': ['angels', 'Last Day'],
          'quran:54:49': ['predestination'],
        };
        final used = {for (final e in offlineFaq) ...e.refs};
        expect(used, containsAll(expectations.keys));
        expect(expectations.keys, containsAll(used));
        for (final entry in expectations.entries) {
          final refs = await AskImanAiService.resolveFixedRefsForTest([
            entry.key,
          ]);
          expect(refs, hasLength(1), reason: entry.key);
          for (final phrase in entry.value) {
            expect(refs.single.text, contains(phrase), reason: entry.key);
          }
          if (entry.key.startsWith('hadith')) {
            expect(refs.single.arabic, isNotEmpty, reason: entry.key);
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('every sentence must be supported by the passages', () {
    final music = [
      _hadith(
        'Sahih al-Bukhari',
        5590,
        'Narrated Abu Amir: that he heard the Prophet saying, "From among my '
            'followers there will be some people who will consider illegal sexual '
            'intercourse, the wearing of silk, the drinking of alcoholic drinks and '
            'the use of musical instruments, as lawful."',
      ),
    ];
    final riba = [
      _ayah(
        2,
        275,
        'Those who consume interest cannot stand [on the Day of Resurrection] '
        'except as one stands who is being beaten by Satan into insanity. That '
        'is because they say, "Trade is [just] like interest." But Allah has '
        'permitted trade and has forbidden interest.',
      ),
    ];

    test('an unsupported conclusion is removed', () {
      final g = groundSourcedAnswer(
        verdict: 'It depends on the type of music and its context.',
        explanation:
            'According to Sahih al-Bukhari #5590, some followers will consider '
            'musical instruments, silk and alcoholic drinks as lawful. This '
            'indicates that the permissibility of music is not universally agreed '
            'upon in Islamic law. Consult a qualified scholar/imam for guidance '
            'specific to your situation.',
        refs: music,
        lang: 'en',
      );
      expect(g.verdict, isEmpty);
      expect(g.explanation, contains('#5590'));
      expect(g.explanation, isNot(contains('universally')));
      expect(g.explanation, contains('Consult a qualified scholar'));
      expect(g.dropped, 2);
    });

    test('a paraphrase that changes the verse is removed', () {
      final g = groundSourcedAnswer(
        verdict: 'Yes, Allah has forbidden interest.',
        explanation:
            'The verse states that those who engage in riba will not be accepted '
            'on the Day of Resurrection, likening it to a form of insanity '
            'inflicted by Satan. Surah 2:275 says that Allah has permitted trade '
            'and forbidden interest.',
        refs: riba,
        lang: 'en',
      );
      expect(g.verdict, 'Yes, Allah has forbidden interest.');
      expect(g.explanation, isNot(contains('accepted')));
      expect(g.explanation, contains('permitted trade'));
    });

    test('Urdu sentences must name their passage', () {
      final g = groundSourcedAnswer(
        verdict: 'جی ہاں، سود حرام ہے۔',
        explanation:
            'سورۃ البقرہ 2:275 میں اللہ نے سود کو حرام قرار دیا ہے۔ '
            'اس سے معلوم ہوتا ہے کہ علماء کا اس پر اختلاف ہے۔',
        refs: riba,
        lang: 'ur',
      );
      expect(g.verdict, isNotEmpty);
      expect(g.explanation, contains('2:275'));
      expect(g.explanation, isNot(contains('اختلاف')));
    });

    test('numbered steps are renumbered after removal', () {
      final g = groundSourcedAnswer(
        verdict: 'Yes.',
        explanation:
            '1. Those who consume interest cannot stand on the Day of '
            'Resurrection.\n2. Fly to the moon on Fridays.\n3. Allah has permitted '
            'trade and has forbidden interest.',
        refs: riba,
        lang: 'en',
      );
      expect(g.explanation, startsWith('1. Those who consume'));
      expect(g.explanation, contains('\n2. Allah has permitted trade'));
      expect(g.explanation, isNot(contains('moon')));
    });
  });

  test('Roman Urdu and Urdu words reach the right topic', () {
    expect(
      topicQueryTerms('sood haram hai? quran ka hawala do'),
      contains('riba'),
    );
    expect(
      topicQueryTerms('aurat ke parde ke bare mein hadees batao'),
      contains('hijab'),
    );
    expect(topicQueryTerms('موسیقی کیوں حرام ہے'), contains('music'));
    expect(
      topicQueryTerms('din mein kitni namazein farz hain'),
      contains('prayer'),
    );
    expect(
      topicQueryTerms('sood haram hai? quran ka hawala do'),
      isNot(contains('hawala')),
    );
  });

  test('a reply with nothing supported falls back to the source-only answer', () {
    final g = groundSourcedAnswer(
      verdict: 'It depends on the situation.',
      explanation:
          'Music is debated. Consult a qualified scholar/imam for guidance specific to your situation.',
      refs: [
        AskAICitation(
          kind: 'ayah',
          book: 'Quran',
          surahNumber: 2,
          surahName: 'Al-Baqara',
          ayahNumber: 275,
          text: 'Allah has permitted trade and has forbidden interest.',
        ),
      ],
      lang: 'en',
    );
    expect(g.verdict, isEmpty);
    expect(g.explanation, isEmpty);
  });

  test('Roman Urdu weather question is out of scope', () {
    expect(
      AskImanAiService.outOfScopeForTest('aaj lahore ka mausam kaisa hai'),
      isTrue,
    );
  });

  group('checked translation', () {
    const enV = 'Yes, interest is forbidden.';
    const enE =
        'Surah Al-Baqara 2:275 says Allah has permitted trade and has forbidden interest. '
        'Consult a qualified scholar/imam for guidance specific to your situation.';
    test(
      'a faithful Urdu translation is accepted and gets the Urdu reminder',
      () {
        final t = checkTranslation(
          englishVerdict: enV,
          englishExplanation: enE,
          verdict: 'جی ہاں، سود حرام ہے۔',
          explanation:
              'سورہ البقرہ 2:275 میں ہے کہ اللہ نے تجارت کو حلال اور سود کو حرام کیا ہے۔',
          lang: 'ur',
        );
        expect(t, isNotNull);
        expect(t!.explanation, contains('مشورہ'));
      },
    );
    test('a translation that drops the verse label is rejected', () {
      expect(
        checkTranslation(
          englishVerdict: enV,
          englishExplanation: enE,
          verdict: 'جی ہاں، سود حرام ہے۔',
          explanation:
              'قرآن میں ہے کہ اللہ نے تجارت کو حلال اور سود کو حرام کیا ہے۔',
          lang: 'ur',
        ),
        isNull,
      );
    });
    test('a translation that adds a new number is rejected', () {
      expect(
        checkTranslation(
          englishVerdict: enV,
          englishExplanation: enE,
          verdict: 'Ji haan, sood haram hai.',
          explanation:
              'Surah Al-Baqara 2:275 aur 3:130 mein hai ke Allah ne tijarat ko halal aur sood ko haram kiya hai.',
          lang: 'roman',
        ),
        isNull,
      );
    });
    test('an English "translation" is rejected for Roman Urdu', () {
      expect(
        checkTranslation(
          englishVerdict: enV,
          englishExplanation: enE,
          verdict: enV,
          explanation: enE,
          lang: 'roman',
        ),
        isNull,
      );
    });
    test('Urdu digits count as the same label', () {
      final t = checkTranslation(
        englishVerdict: enV,
        englishExplanation: enE,
        verdict: 'جی ہاں، سود حرام ہے۔',
        explanation:
            'سورہ البقرہ ۲:۲۷۵ میں ہے کہ اللہ نے تجارت کو حلال اور سود کو حرام کیا ہے۔',
        lang: 'ur',
      );
      expect(t, isNotNull);
    });
  });
}
