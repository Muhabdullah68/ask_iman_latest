import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression suite for the conversational follow-up / evidence-transparency
/// polish (FIX 26). Covers the three conversation-level gaps users reported:
///   1. a pronoun-short follow-up ("why?", "how is that proven?") used to go
///      card-free because it carried no topic of its own — it must now reuse
///      the most recent topic question so the same relevant ayahs/hadiths
///      attach to the follow-up answer;
///   2. greetings and genuinely fresh questions must NOT be treated as
///      follow-ups (that would drag an unrelated earlier topic into retrieval);
///   3. when only one evidence type survives the relevance floors, the answer
///      must say which type is missing instead of implying both are covered.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> user(String text) => {
    'role': 'user',
    'text': text,
    'ts': 1000,
  };
  Map<String, dynamic> ai(String text) => {
    'role': 'ai',
    'text': text,
    'ts': 2000,
  };

  const ayah = AskAICitation(
    kind: 'ayah',
    book: 'Quran',
    surahNumber: 2,
    surahName: 'Al-Baqarah',
    ayahNumber: 255,
    text: 'Allah - there is no deity except Him, the Ever-Living.',
  );
  const hadith = AskAICitation(
    kind: 'hadith',
    book: 'Sahih al-Bukhari',
    hadithNumber: 91,
    text:
        'Whoever believes in Allah and the Last Day should say good or stay silent.',
  );

  group('follow-up detection', () {
    test('"why" after a music question resolves to the music topic', () {
      final ctx = AskImanAiService.followUpContextForTest('why?', [
        user('is music halal or haram'),
        ai('Music is debated among the scholars.'),
      ]);
      expect(ctx.isFollowUp, isTrue);
      expect(ctx.prior, 'is music halal or haram');
      expect(ctx.retrievalInput, contains('is music halal or haram'));
      expect(ctx.retrievalInput, contains('why?'));
    });

    test('a longer follow-up like "how is that proven?" is a follow-up', () {
      final ctx = AskImanAiService.followUpContextForTest(
        'how is that proven?',
        [user('is music halal or haram'), ai('...')],
      );
      expect(ctx.isFollowUp, isTrue);
      expect(ctx.prior, 'is music halal or haram');
    });

    test('photo and voice placeholders are skipped as prior topics', () {
      final ctx = AskImanAiService.followUpContextForTest('why?', [
        user('is music halal or haram'),
        ai('...'),
        user('[Photo]'),
      ]);
      expect(ctx.prior, 'is music halal or haram');
      expect(ctx.isFollowUp, isTrue);
    });

    test('a greeting after a topic question is NOT a follow-up', () {
      final ctx = AskImanAiService.followUpContextForTest('salam', [
        user('is music halal or haram'),
        ai('...'),
      ]);
      expect(ctx.isFollowUp, isFalse);
      expect(ctx.retrievalInput, 'salam');
    });

    test('a bare "thanks" after a topic question is NOT a follow-up', () {
      final ctx = AskImanAiService.followUpContextForTest('thanks', [
        user('is music halal or haram'),
        ai('...'),
      ]);
      expect(ctx.isFollowUp, isFalse);
      expect(ctx.retrievalInput, 'thanks');
    });

    test('"thank you brother" is an acknowledgement, not a follow-up', () {
      final ctx = AskImanAiService.followUpContextForTest('thank you brother', [
        user('is music halal or haram'),
        ai('...'),
      ]);
      expect(ctx.isFollowUp, isFalse);
      expect(ctx.retrievalInput, isNot(contains('is music halal')));
      expect(ctx.retrievalInput, contains('thank you'));
    });

    test('a fresh topic question is NOT a follow-up', () {
      final ctx = AskImanAiService.followUpContextForTest(
        'what does the quran say about zakat',
        [user('is music halal or haram'), ai('...')],
      );
      expect(ctx.isFollowUp, isFalse);
      expect(ctx.retrievalInput, 'what does the quran say about zakat');
    });

    test('with no prior topic there is nothing to follow up on', () {
      final ctx = AskImanAiService.followUpContextForTest('why?', []);
      expect(ctx.prior, isNull);
      expect(ctx.isFollowUp, isFalse);
      expect(ctx.retrievalInput, 'why?');
    });

    test(
      'a follow-up works even when the prior question was several turns back',
      () {
        final ctx = AskImanAiService.followUpContextForTest('why is that?', [
          user('is music halal or haram'),
          ai('...'),
          user('thanks'),
          ai('...'),
          user('and what about singing in the car'),
          ai('...'),
        ]);
        expect(ctx.prior, 'and what about singing in the car');
        expect(ctx.isFollowUp, isTrue);
      },
    );
  });

  group('follow-up retrieval reuses the topic sources', () {
    test(
      'a "why?" follow-up on music still surfaces relevant hadith cards',
      () async {
        final ctx = AskImanAiService.followUpContextForTest('why?', [
          user('is music halal or haram'),
          ai('...'),
        ]);
        expect(ctx.isFollowUp, isTrue);
        final refs = await AskImanAiService.retrieveTopicSourcesForTest(
          ctx.retrievalInput,
        );
        if (refs == null) {
          markTestSkipped('bundled corpus unavailable');
          return;
        }
        expect(refs, isNotEmpty);
        expect(
          refs.where((r) => r.kind == 'hadith'),
          isNotEmpty,
          reason: 'a "why?" follow-up on music must keep the hadith cards',
        );
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('evidence coverage transparency', () {
    test('both evidence types present → no coverage note', () {
      expect(
        AskImanAiService.evidenceCoverageNoteForTest([ayah, hadith]),
        isEmpty,
      );
    });

    test('hadith-only → the note explains the missing Quran ayah', () {
      final note = AskImanAiService.evidenceCoverageNoteForTest([hadith]);
      expect(note, contains('NO Quran ayah'));
      expect(note, contains('one short sentence'));
    });

    test('ayah-only → the note explains the missing hadith', () {
      final note = AskImanAiService.evidenceCoverageNoteForTest([ayah]);
      expect(note, contains('NO hadith'));
      expect(note, contains('one short sentence'));
    });

    test('no citations → no note', () {
      expect(AskImanAiService.evidenceCoverageNoteForTest(const []), isEmpty);
    });
  });

  group('conversational answer contract', () {
    test('plain Q&A prompt demands a complete 5-6 sentence answer', () {
      final sys = AskImanAiService.qnaSystemForTest();
      expect(sys, contains('5 to 6 sentences'));
      expect(sys, contains('half-answered'));
    });

    test(
      'sourced prompt demands completeness + explains a missing evidence type',
      () {
        final sys = AskImanAiService.sourcedQnaSystemForTest();
        expect(sys, contains('5 to 6 sentences'));
        expect(sys, contains('half-answered'));
        expect(
          sys,
          contains('Evidence note'),
          reason: 'the model must be told to explain an absent evidence type',
        );
        expect(
          sys,
          contains('only one type is provided'),
          reason: 'never overclaim Quran+hadith when only one is cited',
        );
      },
    );
  });
}
