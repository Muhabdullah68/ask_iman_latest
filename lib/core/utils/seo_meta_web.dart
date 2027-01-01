// lib/core/utils/seo_meta_web.dart
// ─────────────────────────────────────────────────────────────────────────────
// SEO — Flutter Web implementation. Writes a descriptive per-route <title>
// into `document.title` so browser tabs, history and search engines see a
// meaningful title for each page (changes.txt Phase 3.4).
// ─────────────────────────────────────────────────────────────────────────────

// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

void setTitle(String title) {
  try {
    if (html.document.title != title) {
      html.document.title = title;
    }
    _setMeta('property', 'og:title', title);
    _setMeta('name', 'twitter:title', title);
  } catch (_) {
    // Silently swallow — failing to set a title is non-critical.
  }
}

void setDescription(String description) {
  _setMeta('name', 'description', description);
  _setMeta('property', 'og:description', description);
  _setMeta('name', 'twitter:description', description);
}

void _setMeta(String attr, String key, String value) {
  try {
    var el = html.document.head?.querySelector('meta[$attr="$key"]');
    if (el == null) {
      el = html.MetaElement()..setAttribute(attr, key);
      html.document.head?.append(el);
    }
    el.setAttribute('content', value);
  } catch (_) {
    // Non-critical.
  }
}

void setCanonical(String path) {
  try {
    final href = '${html.window.location.origin}$path';
    var el = html.document.head?.querySelector('link[rel="canonical"]');
    if (el == null) {
      el = html.LinkElement()..rel = 'canonical';
      html.document.head?.append(el);
    }
    el.setAttribute('href', href);
    _setMeta('property', 'og:url', href);
  } catch (_) {
    // Non-critical.
  }
}
