import 'package:flutter_test/flutter_test.dart';
import 'package:ask_iman/web/widgets/web_navbar.dart';

void main() {
  test('only the most specific nav link is active', () {
    expect(navLinkActive('/', '/'), isTrue);
    expect(navLinkActive('/', '/quran'), isFalse);
    expect(navLinkActive('/quran', '/quran'), isTrue);
    expect(navLinkActive('/quran', '/quran/hadith'), isFalse);
    expect(navLinkActive('/quran/hadith', '/quran/hadith'), isTrue);
    expect(navLinkActive('/quran/hadith', '/quran/hadith/bukhari'), isTrue);
    expect(navLinkActive('/quran', '/quran/surah/2'), isTrue);
  });
}
