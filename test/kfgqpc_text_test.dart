import 'dart:convert';
import 'dart:io';

import 'package:ask_iman/features/quran/data/surahs_data.dart';
import 'package:ask_iman/features/quran/data/kfgqpc_text.dart';
import 'package:flutter_test/flutter_test.dart';

/// The official KFGQPC text bundled for the website's Quran reader.
void main() {
  List<String> surah(int n) => (json.decode(
    File(
      'assets/quran/kfgqpc/${n.toString().padLeft(3, '0')}.json',
    ).readAsStringSync(),
  ) as List).cast<String>();

  test('all 114 surahs are present with the right ayah counts', () {
    var total = 0;
    for (var n = 1; n <= 114; n++) {
      final ayahs = surah(n);
      expect(
        ayahs.length,
        SurahsData.surahs[n - 1]['ayahs'],
        reason: 'surah $n',
      );
      expect(ayahs.every((a) => a.trim().isNotEmpty), isTrue, reason: '$n');
      total += ayahs.length;
    }
    expect(total, 6236);
  });

  test('text is in the KFGQPC encoding the Quran font renders', () {
    // Characters from the API encoding that the KFGQPC font draws as dotted
    // circles, plus layout controls and newlines that must not appear.
    final foreign = RegExp('[\u06CC\u06DF\u200A\u2060\n]');
    for (var n = 1; n <= 114; n++) {
      for (final a in surah(n)) {
        expect(foreign.hasMatch(a), isFalse, reason: 'surah $n: $a');
      }
    }
  });

  test('Bismillah is shown once, not repeated inside ayah 1', () {
    expect(surah(1).first, startsWith('بِسۡمِ'));
    expect(surah(2).first, 'الٓمٓ');
    for (var n = 2; n <= 114; n++) {
      expect(surah(n).first.startsWith('بِسۡمِ'), isFalse, reason: '$n');
    }
  });

  testWidgets('apply swaps Arabic by ayah number and keeps other fields', (
    t,
  ) async {
    // Real async: large assets are decoded off the fake test clock.
    final out = (await t.runAsync(
      () => KfgqpcText.apply(2, [
        {'num': '1', 'a': 'old', 't': 'Alif, Lam, Meem.'},
        {'num': '999', 'a': 'keep', 't': 'x'},
      ]),
    ))!;
    expect(out[0]['a'], 'الٓمٓ');
    expect(out[0]['t'], 'Alif, Lam, Meem.');
    expect(out[1]['a'], 'keep');
  });
}
