// Safe external-link handling for rendered Ask AI markdown.
//
// Grounded answers may contain source links, but the renderer must never open
// arbitrary schemes (javascript:, file:, data:, app-specific deep links, ...).
// Only plain http/https URLs are allowed, and nothing is auto-loaded: links
// open only after the user taps them.

import 'package:url_launcher/url_launcher.dart';

class SafeMarkdownLink {
  const SafeMarkdownLink._();

  /// Returns true only for absolute http/https URLs. Relative links are
  /// rejected because there is no trusted base URL for AI answers.
  static bool isAllowed(String? href) {
    if (href == null) return false;
    final uri = Uri.tryParse(href.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    final scheme = uri.scheme.toLowerCase();
    return scheme == 'http' || scheme == 'https';
  }

  /// Opens an allowed link externally. Returns false for unsafe or missing
  /// links and when the device has no handler, without throwing.
  static Future<bool> open(String? href) async {
    if (!isAllowed(href)) return false;
    try {
      return await launchUrl(
        Uri.parse(href!.trim()),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
