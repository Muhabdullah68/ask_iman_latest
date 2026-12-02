// Converts rendered markdown back to readable plain text for on-device TTS.
// It only removes markup tokens; it never adds or rewrites answer content.

class MarkdownPlainText {
  const MarkdownPlainText._();

  static String from(String markdown) {
    var text = markdown;

    // Fenced/indented code: keep the code, drop the fence markers.
    text = text.replaceAllMapped(
      RegExp(r'```[^\n]*\n?([\s\S]*?)```'),
      (m) => m.group(1) ?? '',
    );

    // Links and images: keep the label/alt text, not the URL or syntax.
    text = text.replaceAllMapped(
      RegExp(r'!?\[([^\]\n]+)\]\([^\)\n]+\)'),
      (m) => m.group(1) ?? '',
    );

    // Emphasis and inline code.
    text = text
        .replaceAllMapped(RegExp(r'\*\*([^*\n]+)\*\*'), (m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'__([^_\n]+)__'), (m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'\*([^*\n]+)\*'), (m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'_([^_\n]+)_'), (m) => m.group(1) ?? '')
        .replaceAllMapped(RegExp(r'`([^`\n]+)`'), (m) => m.group(1) ?? '');

    // Block prefixes.
    text = text
        .replaceAll(RegExp(r'^ {0,3}#{1,6}\s+', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*[-+]\s+', multiLine: true), '');

    return text.trim();
  }
}
