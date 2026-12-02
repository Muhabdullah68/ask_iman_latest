import 'package:ask_iman/core/utils/safe_markdown_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SafeMarkdownLink', () {
    test('allows only absolute http/https links', () {
      expect(SafeMarkdownLink.isAllowed('https://quran.com/2/152'), isTrue);
      expect(SafeMarkdownLink.isAllowed('http://example.com/source'), isTrue);
      expect(SafeMarkdownLink.isAllowed(' HTTPS://EXAMPLE.COM/x '), isTrue);
    });

    test('rejects unsafe and relative links', () {
      for (final href in <String?>[
        null,
        '',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'data:text/html,<script>alert(1)</script>',
        'tel:+15551234567',
        'mailto:someone@example.com',
        '/relative/path',
        'quran.com/2/152',
        'not a url',
      ]) {
        expect(
          SafeMarkdownLink.isAllowed(href),
          isFalse,
          reason: '$href must never be opened from an AI answer',
        );
      }
    });
  });
}
