import 'package:flutter_test/flutter_test.dart';
import 'package:ask_iman/web/data/islamic_articles.dart';

void main() {
  test('every category has at least five articles', () {
    for (final c in IslamicArticles.categories) {
      expect(
        IslamicArticles.inCategory(c).length,
        greaterThanOrEqualTo(5),
        reason: c,
      );
    }
  });

  test('slugs are unique and every article has a body and evidence', () {
    final slugs = IslamicArticles.all.map((a) => a.slug).toList();
    expect(slugs.toSet().length, slugs.length);
    for (final a in IslamicArticles.all) {
      expect(IslamicArticles.categories, contains(a.category), reason: a.slug);
      expect(a.body.whereType<ArticleEvidence>(), isNotEmpty, reason: a.slug);
      expect(a.minutes, greaterThan(0));
    }
    expect(IslamicArticles.featured.length, 3);
  });
}
