import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every key passed to `translate('...')` must exist in the English strings,
/// otherwise the raw key (e.g. "askHelp") is shown to users.
void main() {
  test('all translate() keys exist in app_en.arb', () {
    final en = json.decode(File('lib/core/l10n/app_en.arb').readAsStringSync())
        as Map<String, dynamic>;
    final keyPattern = RegExp(r"translate\(\s*'([A-Za-z0-9_]+)'\s*\)");
    final missing = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      for (final m in keyPattern.allMatches(f.readAsStringSync())) {
        if (!en.containsKey(m.group(1))) missing.add('${m.group(1)} (${f.path})');
      }
    }
    expect(missing, isEmpty, reason: 'Missing English strings:\n${missing.join('\n')}');
  });
}
