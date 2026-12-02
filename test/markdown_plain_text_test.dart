import 'package:ask_iman/core/utils/markdown_plain_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MarkdownPlainText', () {
    test('removes markup but keeps the answer wording', () {
      const markdown =
          '## Guidance\n\n**Seek knowledge** from [the source]'
          '(https://quran.com/2/152).\n\n- Recite *surah*\n- Reflect on `ayah`';
      final plain = MarkdownPlainText.from(markdown);

      expect(plain, contains('Guidance'));
      expect(plain, contains('Seek knowledge'));
      expect(plain, contains('the source'));
      expect(plain, contains('Recite surah'));
      expect(plain, contains('Reflect on ayah'));

      for (final token in ['##', '**', '[', '](', '- ', '*', '`']) {
        expect(
          plain,
          isNot(contains(token)),
          reason: '$token must not be read',
        );
      }
      expect(plain, isNot(contains('https://')));
    });

    test('leaves plain answers untouched', () {
      const answer =
          'I cannot verify this from the available sources. Please consult a reliable source or a qualified scholar.';
      expect(MarkdownPlainText.from(answer), answer);
    });
  });
}
