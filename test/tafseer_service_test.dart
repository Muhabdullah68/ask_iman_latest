import 'package:flutter_test/flutter_test.dart';
import 'package:ask_iman/features/quran/data/tafseer_service.dart';

void main() {
  test('cleanHtml keeps paragraphs and marks headings', () {
    final text = TafseerService.cleanHtml(
      '<h2>Virtues</h2><p>First &amp; foremost.</p><p>Second&nbsp;line.</p>',
    );
    final paras = TafseerService.paragraphs(text);
    expect(paras, ['§Virtues', 'First & foremost.', 'Second line.']);
    expect(TafseerService.isHeading(paras.first), isTrue);
    expect(TafseerService.headingText(paras.first), 'Virtues');
  });

  test('grouped or missing ayahs point at the ayah carrying the text', () {
    // Al-Fatihah has 7 ayahs; the source explains 2–3 with 2, skips 5.
    final list = TafseerService.withSharing([
      (1, 'one'),
      (2, 'two and three'),
      (3, ''),
      (4, 'four'),
      (6, 'six'),
      (7, 'seven'),
    ], 1);
    expect(list.length, 7);
    expect(list[2].isShared, isTrue);
    expect(list[2].sharedWith, 2);
    expect(list[4].ayah, 5);
    expect(list[4].sharedWith, 4);
    expect(list[5].text, 'six');
  });

  test('older book names still resolve, and every book has an edition', () {
    expect(TafseerService.byName('Ibn Kathir').id, 'ibn-kathir');
    expect(TafseerService.byName("Ma'ariful Quran").id, 'maariful-quran');
    expect(TafseerService.byName('Al-Jalalayn').id, 'al-jalalayn');
    expect(TafseerService.byName("As-Sa'di").id, 'as-saadi');
    for (final b in TafseerService.books) {
      expect(b.editionFor().key, isNotEmpty);
      expect(b.editionFor(preferUrdu: true).key, isNotEmpty);
    }
    // Ibn Kathir is the only book with an Urdu edition from these sources.
    expect(
      TafseerService.byName('Ibn Kathir').editionFor(preferUrdu: true).lang,
      TafseerLang.urdu,
    );
  });
}
