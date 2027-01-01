import 'package:ask_iman/features/quran/data/quran_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  // Network calls fail in tests (HTTP 400), so these pass only when the
  // bundled, verified text is used.
  test('Al-Baqarah loads from local text with English and Urdu', () async {
    final ayahs = await QuranApiService.fetchSurah(2);
    expect(ayahs, isNotNull);
    expect(ayahs!.length, 286);
    expect(ayahs.first['num'], '1');
    expect(ayahs[254]['t'], contains('Allah - there is no deity except Him'));
    expect(ayahs.every((a) => a['a']!.isNotEmpty), isTrue);
    expect(ayahs.every((a) => a['tu']!.isNotEmpty), isTrue);
  });

  test('Urdu translation loads locally', () async {
    final urdu = await QuranApiService.fetchUrdu(114);
    expect(urdu, isNotNull);
    expect(urdu!.length, 6);
  });

  test('every surah has the right number of ayahs', () async {
    var total = 0;
    for (var s = 1; s <= 114; s++) {
      total += (await QuranApiService.fetchSurahFull(s))!.length;
    }
    expect(total, 6236);
  });
}
