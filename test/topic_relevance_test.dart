import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression suite for the topic-relevance overhaul (FIX 25): synonym-group
/// expansion for phantom anchors like "music", subject vs domain-anchor
/// classification, and the subject-aware corpus floors that stop off-topic
/// citations (Qiblah verses, wealth/marriage hadiths) from attaching to a
/// question they do not actually answer.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const musicFamily = <String>{
    'music',
    'musical',
    'singing',
    'sing',
    'sings',
    'singer',
    'singers',
    'song',
    'songs',
    'instrument',
    'instruments',
    'flute',
    'pipe',
    'drum',
    'entertainment',
    'amusement',
  };

  const patienceFamily = <String>{
    'patience',
    'patient',
    'patiently',
    'sabr',
    'sabir',
    'sabirin',
    'steadfast',
    'steadfastness',
    'endurance',
    'endure',
    'enduring',
    'صبر',
    'صابر',
    'صابرين',
    'الصابرين',
  };

  const jihadFamily = <String>{
    'jihad',
    'jihaad',
    'jehad',
    'jehaad',
    'qital',
    'fight',
    'fighting',
    'fights',
    'fought',
    'fighter',
    'strive',
    'striving',
    'strives',
    'struggle',
    'struggling',
    'struggles',
    'effort',
    'جہاد',
    'جهاد',
    'قتال',
    'جہد',
    'جهد',
  };

  const ribaFamily = <String>{
    'interest',
    'usury',
    'usurious',
    'riba',
    'ربا',
    'سود',
  };

  const prayerFamily = <String>{
    'pray',
    'prays',
    'prayed',
    'praying',
    'prayer',
    'prayers',
    'salah',
    'salaah',
    'salat',
    'namaz',
    'نماز',
    'صلاۃ',
    'صلوۃ',
  };

  const fastingFamily = <String>{
    'fast',
    'fasts',
    'fasted',
    'fasting',
    'roza',
    'روزہ',
    'روزه',
    'صوم',
    'صيام',
  };

  const ablutionFamily = <String>{'wudu', 'wudhu', 'ablution', 'وضو'};

  List<String> tokensOf(String s) =>
      s.toLowerCase().split(RegExp(r'[^a-z\u0600-\u06FF]+'));

  group('topicQueryTerms synset expansion (music phantom anchor)', () {
    test('"music" expands to the corpus-realized synonym family', () {
      final terms = topicQueryTerms('is music halal or haram');
      expect(terms, contains('music'));
      expect(terms, contains('musical'));
      expect(terms, contains('singing'));
      expect(terms, contains('song'));
      expect(terms, contains('songs'));
      expect(terms, contains('instrument'));
      expect(terms, contains('instruments'));
      expect(terms, contains('flute'));
      expect(terms, contains('pipe'));
      expect(terms, contains('amusement'));
      expect(terms, containsAllInOrder(['music', 'halal', 'haram']));
      expect(terms.length, greaterThanOrEqualTo(17));
    });

    test('expansion keeps anchors before content for other topics', () {
      final terms = topicQueryTerms('is namaz necessary in islam');
      expect(terms.indexOf('namaz'), lessThan(terms.indexOf('necessary')));
      expect(terms, isNot(contains('musical')));
    });

    test('phantom anchors fold onto a corpus-realized synonym family', () {
      final terms = topicQueryTerms('what does the quran say about jihad');
      expect(terms, contains('jihad'));
      expect(terms, contains('fight'));
      expect(terms, contains('strive'));
      expect(terms, contains('striving'));
      expect(terms, contains('qital'));
      final jehad = topicQueryTerms('is jehad allowed in islam');
      expect(jehad, contains('jihad'));
      expect(jehad, contains('fight'));
      final jh = topicQueryTerms('جہاد کیا ہے');
      expect(jh, contains('جہاد'));
      expect(jh, contains('قتال'));
    });
  });

  group('querySubjectTerms (subject vs domain anchors)', () {
    test('verdict words like halal/haram are NOT subjects', () {
      expect(
        querySubjectTerms(['halal', 'haram', 'music', 'singing']),
        musicFamily,
      );
      expect(querySubjectTerms(['halal', 'haram']), isEmpty);
    });

    test('domain words collapse but real subjects survive', () {
      expect(querySubjectTerms(['music', 'ruling', 'fatwa', 'zakat']), {
        ...musicFamily,
        'zakat',
      });
      expect(querySubjectTerms(['hajj', 'banned', 'law', 'laws']), {'hajj'});
    });

    test('spelling variants fold onto their synset family', () {
      expect(querySubjectTerms(['jehad', 'جہاد']), jihadFamily);
      expect(querySubjectTerms(['usury', 'interest', 'halal']), {
        'interest',
        'usury',
        'usurious',
        'riba',
        'ربا',
        'سود',
      });
      expect(querySubjectTerms(['wine', 'haram']), {
        'wine',
        'alcohol',
        'intoxicant',
        'intoxicants',
        'intoxication',
        'intoxicated',
        'khamr',
        'خمر',
      });
      // Urdu/Pashto loanwords bridge onto English corpus wording.
      expect(querySubjectTerms(['namaz', 'salaah']), prayerFamily);
      expect(querySubjectTerms(['روزہ']), fastingFamily);
      expect(querySubjectTerms(['wudu']), ablutionFamily);
    });
  });

  group('issue reporter: "is music halal or haram?" retrieval', () {
    test(
      'every citation is genuinely music-related; qiblah/wealth/hijab cards absent',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'can you tell me if music is halal or haram',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(
          refs,
          isNotEmpty,
          reason: 'a music-topic query must surface real corpus passages',
        );

        for (final c in refs) {
          final toks = {...tokensOf(c.arabic), ...tokensOf(c.text)};
          expect(
            toks.where(musicFamily.contains),
            isNotEmpty,
            reason: 'off-topic card should never attach: ${c.text}',
          );
        }

        // The classic off-topic candidates the old pipeline attached.
        final qiblah = refs.where(
          (c) =>
              c.kind == 'ayah' &&
              c.surahNumber == 2 &&
              (c.ayahNumber == 144 || c.ayahNumber == 149),
        );
        expect(
          qiblah,
          isEmpty,
          reason: 'Qiblah verses (2:144/2:149) are not about music',
        );
        for (final (book, num) in [
          ("Sunan an-Nasa'i", 4454),
          ('Sunan Ibn Majah', 2015),
        ]) {
          expect(
            refs.where(
              (c) =>
                  c.kind == 'hadith' && c.book == book && c.hadithNumber == num,
            ),
            isEmpty,
            reason: '$book #$num is not about music',
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('fast path unaffected (literal subject anchors)', () {
    test(
      'hajj still yields >=2 ayah + >=1 hadith',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'what does the quran and hadith say about hajj',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        final ayahs = refs.where((r) => r.kind == 'ayah').toList();
        final hadiths = refs.where((r) => r.kind == 'hadith').toList();
        expect(ayahs.length, greaterThanOrEqualTo(2));
        expect(hadiths.length, greaterThanOrEqualTo(1));
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });

  group('hadith subject-aware floor', () {
    test(
      'music-family synset terms find an on-topic Bukhari narration',
      () async {
        final r = await AskImanAiService.hadithTopicMatchedForTest(
          'bukhari',
          musicFamily.toList(),
        );
        expect(
          r,
          isNotNull,
          reason: 'Bukhari contains "musical instruments" narrations',
        );
        expect(r!.matched, greaterThanOrEqualTo(1));
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  });

  group('issue reporter: jihad / riba retrieval (aliases + synsets)', () {
    test('Urdu transliteration reads through the same synset', () {
      final subjects = querySubjectTerms(['جہاد', 'حکم']);
      expect(subjects, isNot(isEmpty));
      expect(subjects.intersection(jihadFamily), isNotEmpty);
    });

    test(
      'jihad query returns on-topic ayahs AND hadiths',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'what does the quran and hadith say about jihad',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(
          refs,
          isNotEmpty,
          reason: 'a jihad-topic query must surface real corpus passages',
        );
        final ayahs = refs.where((r) => r.kind == 'ayah').toList();
        final hadiths = refs.where((r) => r.kind == 'hadith').toList();
        expect(
          ayahs,
          isNotEmpty,
          reason: 'the Quran speaks directly on jihad (fight/strive)',
        );
        expect(hadiths, isNotEmpty, reason: 'hadith collections cover jihad');
        for (final c in refs) {
          final toks = {...tokensOf(c.arabic), ...tokensOf(c.text)};
          expect(
            toks.where(jihadFamily.contains),
            isNotEmpty,
            reason: 'off-topic card should never attach: ${c.text}',
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'riba/interest query returns on-topic ayahs',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'is getting interest and riba allowed or haram in islam',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(
          refs,
          isNotEmpty,
          reason: 'a riba-topic query must surface real corpus passages',
        );
        final ayahs = refs.where((r) => r.kind == 'ayah').toList();
        expect(
          ayahs,
          isNotEmpty,
          reason: 'the Quran forbids interest/usury (al-Baqarah 275-276)',
        );
        for (final c in refs) {
          final toks = {...tokensOf(c.arabic), ...tokensOf(c.text)};
          expect(
            toks.where(ribaFamily.contains),
            isNotEmpty,
            reason: 'off-topic card should never attach: ${c.text}',
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('issue reporter: namaz/roza bridging (Urdu -> corpus)', () {
    test(
      'namaz query returns on-topic ayahs AND hadiths',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'what does the quran and hadith say about namaz',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(
          refs,
          isNotEmpty,
          reason: 'a namaz-topic query must surface real corpus passages',
        );
        final ayahs = refs.where((r) => r.kind == 'ayah').toList();
        final hadiths = refs.where((r) => r.kind == 'hadith').toList();
        expect(
          ayahs,
          isNotEmpty,
          reason: 'the Quran commands prayer (salah) directly',
        );
        expect(
          hadiths,
          isNotEmpty,
          reason: 'hadith collections teach the timings/importance of prayer',
        );
        for (final c in refs) {
          final toks = {...tokensOf(c.arabic), ...tokensOf(c.text)};
          expect(
            toks.where(prayerFamily.contains),
            isNotEmpty,
            reason: 'off-topic card should never attach: ${c.text}',
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );

    test(
      'roza/fasting query returns on-topic ayahs',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'what does islam say about roza and fasting',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(
          refs,
          isNotEmpty,
          reason: 'a fasting-topic query must surface real corpus passages',
        );
        final ayahs = refs.where((r) => r.kind == 'ayah').toList();
        expect(
          ayahs,
          isNotEmpty,
          reason: 'the Quran prescribes fasting (Ramadan) directly',
        );
        for (final c in refs) {
          final toks = {...tokensOf(c.arabic), ...tokensOf(c.text)};
          expect(
            toks.where(fastingFamily.contains),
            isNotEmpty,
            reason: 'off-topic card should never attach: ${c.text}',
          );
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('issue reporter: patience question answers patience', () {
    test('sabr/صبر fold onto the corpus-realized patience synset', () {
      expect(
        querySubjectTerms(['importance', 'patience', 'islam']),
        patienceFamily,
      );
      expect(querySubjectTerms(['sabr']), patienceFamily);
      expect(querySubjectTerms(['صبر']), patienceFamily);
    });

    test('generic framing words are dropped from retrieval terms', () {
      final terms = topicQueryTerms(
        'what is the importance and significance of patience in Islam?',
      );
      expect(terms, isNot(contains('importance')));
      expect(terms, isNot(contains('significance')));
      expect(terms, contains('patience'));
    });

    test('a hadith that only mentions patience in passing is gated out', () {
      const question = 'what is the importance of patience in Islam?';
      const incidental = AskAICitation(
        kind: 'hadith',
        book: 'Sahih al-Bukhari',
        hadithNumber: 999,
        text:
            'The Prophet spoke about intercession on the Day of Resurrection '
            'and described how the angels will stand in rows, how the people '
            'will gather, how the scales will be set, how the records will be '
            'opened, and how each nation will be called to account before its '
            'Lord. In that long description, a believer who shows patience '
            'will be honoured, but the subject of this narration is '
            'intercession.',
      );
      const central = AskAICitation(
        kind: 'ayah',
        book: 'Quran',
        surahNumber: 2,
        surahName: 'Al-Baqarah',
        ayahNumber: 153,
        text: 'Seek help through patience and prayer.',
      );
      final gated = AskImanAiService.centralCitationsForTest(question, const [
        incidental,
        central,
      ]);
      expect(gated, [central]);
    });

    test(
      'deterministic fallback names patience instead of a generic lead-in',
      () {
        const central = AskAICitation(
          kind: 'ayah',
          book: 'Quran',
          surahNumber: 2,
          surahName: 'Al-Baqarah',
          ayahNumber: 153,
          text: 'Seek help through patience and prayer.',
        );
        final answer = fallbackSourcedAnswerForTest(
          const [central],
          'en',
          question: 'what is the importance of patience in Islam?',
        );
        expect(answer.toLowerCase(), contains('patience'));
        expect(answer, contains('qualified scholar or imam'));
        expect(
          answer,
          isNot(
            contains(
              'Here are the most relevant Quran ayahs for your question',
            ),
          ),
        );
      },
    );

    test(
      'retrieved sources are all subject-centric for a patience question',
      () async {
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          'what is the importance of patience in Islam?',
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(refs, isNotEmpty);
        final central = AskImanAiService.centralCitationsForTest(
          'what is the importance of patience in Islam?',
          refs,
        );
        expect(
          central.length,
          refs.length,
          reason: 'every retained card must be about patience',
        );
        expect(
          refs.where((c) => tokensOf(c.text).contains('intercession')),
          isEmpty,
          reason: 'an incidental intercession narration must not be retained',
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });
}
