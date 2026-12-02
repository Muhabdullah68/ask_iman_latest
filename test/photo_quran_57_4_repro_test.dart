import 'package:ask_iman/core/services/ask_iman_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

// Regression harness for section 34 of changes.txt.
//
// The pre-fix reproduction proved that a mixed-script OCR payload for Quran
// 57:4 returned no citation while single-script controls verified correctly.
// These tests now lock in the fixed behaviour and keep reference-only,
// wrong-text, and unrelated-text cases unverified.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const mixedOcr =
      'وَهُوَ مَعَكُمْ أَيْنَ مَا كُنْتُمْ\n'
      'And He is with you wherever you are\n'
      '57:4';
  const arabicOnly = 'وَهُوَ مَعَكُمْ أَيْنَ مَا كُنْتُمْ';
  const englishWithRef = 'And He is with you wherever you are\n57:4';
  const wrongRef =
      'وَهُوَ مَعَكُمْ أَيْنَ مَا كُنْتُمْ\n'
      'And He is with you wherever you are\n'
      '57:5';
  const referenceOnly = '57:4';
  const unrelatedWithRef = 'The sky is blue and the grass is green\n57:4';

  Future<void> printRefs(String label, String claim) async {
    final result = await AskImanAiService.photoVerifyForTest(claim);
    // ignore: avoid_print
    print(
      '$label => asHadith=${result?.asHadith}, '
      'refs=${result?.refs.map((r) => '${r.book} ${r.surahNumber}:${r.ayahNumber}').toList()}',
    );
  }

  test('corpus and claim parser establish 57:4 as valid evidence', () async {
    final eng = await AskImanAiService.corpusAssetForTest('quran_eng');
    expect(eng, isNotNull);
    final ayah = eng!.firstWhere((it) => it['number'] == 5079);
    expect(
      (ayah['text'] as String).toLowerCase(),
      contains('and he is with you wherever you are'),
    );

    final ara = await AskImanAiService.corpusAssetForTest('quran_ara');
    expect(ara, isNotNull);
    final idx = surahNameIndex(ara!);
    expect(parseQuranClaim(mixedOcr, idx), (57, 4));
    expect(AskImanAiService.looksLikeHadith(mixedOcr), isFalse);
  });

  test('mixed Arabic + English + 57:4 verifies Quran 57:4', () async {
    final result = await AskImanAiService.photoVerifyForTest(mixedOcr);
    expect(result, isNotNull);
    expect(result!.asHadith, isFalse);
    expect(result.refs, hasLength(1));
    expect(result.refs.first.kind, 'ayah');
    expect(result.refs.first.book, 'Quran');
    expect(result.refs.first.surahNumber, 57);
    expect(result.refs.first.ayahNumber, 4);
    expect(
      result.refs.first.text.toLowerCase(),
      contains('and he is with you wherever you are'),
    );
  });

  test('controls: single-script evidence still verifies 57:4', () async {
    await printRefs('mixed OCR', mixedOcr);

    final arabic = await AskImanAiService.photoVerifyForTest(arabicOnly);
    await printRefs('Arabic only', arabicOnly);
    expect(arabic, isNotNull);
    expect(arabic!.refs, isNotEmpty);
    expect(arabic.refs.first.surahNumber, 57);
    expect(arabic.refs.first.ayahNumber, 4);

    final english = await AskImanAiService.photoVerifyForTest(englishWithRef);
    await printRefs('English only + ref', englishWithRef);
    expect(english, isNotNull);
    expect(english!.refs, isNotEmpty);
    expect(english.refs.first.surahNumber, 57);
    expect(english.refs.first.ayahNumber, 4);

    final badRef = await AskImanAiService.photoVerifyForTest(wrongRef);
    await printRefs('Wrong ref', wrongRef);
    expect(badRef, isNotNull);
    expect(badRef!.refs, hasLength(1));
    expect(badRef.refs.first.surahNumber, 57);
    expect(badRef.refs.first.ayahNumber, 4);

    final refOnly = await AskImanAiService.photoVerifyForTest(referenceOnly);
    await printRefs('Reference only', referenceOnly);
    expect(refOnly, isNotNull);
    expect(
      refOnly!.refs,
      isEmpty,
      reason: 'A printed reference alone is never passage evidence.',
    );

    final unrelated = await AskImanAiService.photoVerifyForTest(
      unrelatedWithRef,
    );
    await printRefs('Unrelated text + ref', unrelatedWithRef);
    expect(unrelated, isNotNull);
    expect(unrelated!.refs, isEmpty);
  });
}
