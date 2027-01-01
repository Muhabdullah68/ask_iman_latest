// lib/web/pages/article_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// Islamic Studies reading pages:
//   /islamic-studies/articles            all articles, filterable by category
//   /islamic-studies/articles/:slug      one article
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/figma_tokens.dart';
import '../../core/utils/seo_meta.dart';
import '../data/islamic_articles.dart';
import '../web_router.dart' show WebRoutes;
import '../widgets/web_animations.dart';
import '../widgets/web_widgets.dart';

const _cream = Color(0xFFFAF7EF);
const _line = Color(0xFFECE6D5);
const _green = FigmaTokens.brandDeepGreen;
const _gold = Color(0xFFB8892F);

String articlePath(IslamicArticle a) =>
    '${WebRoutes.islamicStudies}/articles/${a.slug}';

String articlesPath([String? category]) => category == null
    ? '${WebRoutes.islamicStudies}/articles'
    : '${WebRoutes.islamicStudies}/articles?category=${Uri.encodeComponent(category)}';

// ═══════════════════════════════════════════════════════════════════════════
// ONE ARTICLE
// ═══════════════════════════════════════════════════════════════════════════

class ArticlePage extends StatelessWidget {
  const ArticlePage({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context) {
    final article = IslamicArticles.bySlug(slug);
    if (article == null) return const _NotFound();
    setPageTitle('${article.title} · Islamic Studies · Ask Iman');
    final related = IslamicArticles.all
        .where((a) => a.slug != slug && a.category == article.category)
        .followedBy(
          IslamicArticles.all.where(
            (a) => a.slug != slug && a.category != article.category,
          ),
        )
        .take(3)
        .toList();
    return WebPageScaffold(
      backgroundColor: _cream,
      maxWidth: 820,
      top: _ArticleHero(article: article),
      child: Padding(
        padding: const EdgeInsets.only(top: 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < article.body.length; i++)
              StaggeredReveal(
                index: i.clamp(0, 6),
                stagger: const Duration(milliseconds: 50),
                child: _Block(article.body[i]),
              ),
            const SizedBox(height: 28),
            const _SourceNote(),
            const SizedBox(height: 44),
            if (related.isNotEmpty) ...[
              const Text(
                'Keep reading',
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                  fontFamilyFallback: ['Amiri'],
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: FigmaTokens.textHeading,
                ),
              ),
              const SizedBox(height: 14),
              for (final r in related)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ArticleRowCard(article: r),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ArticleHero extends StatelessWidget {
  const _ArticleHero({required this.article});
  final IslamicArticle article;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F3D2E), Color(0xFF16523D)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: GeometricPattern(
              color: const Color(0xFFF3D58A).withValues(alpha: 0.06),
            ),
          ),
          if (wide)
            Positioned(
              right: 40,
              bottom: 0,
              top: 30,
              child: Opacity(
                opacity: 0.9,
                child: Image.asset(
                  article.image,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          WebContentRail(
            maxWidth: webRailWidth(context),
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 32, wide ? 360 : 0, 44),
              child: HeroEntrance(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Breadcrumbs(article: article),
                    const SizedBox(height: 22),
                    _CategoryChip(article.category, onDark: true),
                    const SizedBox(height: 14),
                    Text(
                      article.title,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                        fontFamilyFallback: ['Amiri'],
                        fontSize: wide ? 42 : 30,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      article.excerpt,
                      style: TextStyle(
                        fontFamily: FigmaTokens.fontFamilyUiSans,
                        fontFamilyFallback: ['Amiri'],
                        fontSize: 16,
                        height: 1.6,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: Color(0xFFF3D58A),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${article.minutes} min read',
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontFamilyFallback: ['Amiri'],
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF3D58A),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.article});
  final IslamicArticle article;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: FigmaTokens.fontFamilyUiSans,
      fontFamilyFallback: ['Amiri'],
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: Colors.white.withValues(alpha: 0.75),
    );
    Widget link(String label, String to) => InkWell(
      onTap: () => context.go(to),
      child: Text(label, style: style.copyWith(color: Colors.white)),
    );
    Widget sep() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Icon(
        Icons.chevron_right_rounded,
        size: 16,
        color: Colors.white.withValues(alpha: 0.5),
      ),
    );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        link('Islamic Studies', WebRoutes.islamicStudies),
        sep(),
        link(article.category, articlesPath(article.category)),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block(this.block);
  final ArticleBlock block;

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(
      fontFamily: FigmaTokens.fontFamilyUiSans,
      fontFamilyFallback: ['Amiri'],
      fontSize: 17,
      height: 1.85,
      color: Color(0xFF33463C),
    );
    return switch (block) {
      ArticleHeading(:final text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Row(
          children: [
            Container(width: 4, height: 24, color: _gold),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                  fontFamilyFallback: ['Amiri'],
                  fontSize: 23,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                  color: FigmaTokens.textHeading,
                ),
              ),
            ),
          ],
        ),
      ),
      ArticleParagraph(:final text) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SelectableText(text, style: body),
      ),
      ArticleList(:final items) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 11, right: 12),
                      child: Icon(Icons.circle, size: 7, color: _gold),
                    ),
                    Expanded(child: SelectableText(item, style: body)),
                  ],
                ),
              ),
          ],
        ),
      ),
      ArticleEvidence(:final text, :final reference, :final isQuran) =>
        Container(
          margin: const EdgeInsets.only(bottom: 20, top: 4),
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          decoration: BoxDecoration(
            color: isQuran ? const Color(0xFFF1F6F2) : const Color(0xFFFBF5E8),
            borderRadius: BorderRadius.circular(16),
            border: Border(
              left: BorderSide(color: isQuran ? _green : _gold, width: 4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isQuran ? 'THE QURAN' : 'HADITH',
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontFamilyFallback: ['Amiri'],
                  fontSize: 11,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w800,
                  color: isQuran ? _green : _gold,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                '“$text”',
                style: body.copyWith(
                  fontSize: 18,
                  fontStyle: FontStyle.italic,
                  color: FigmaTokens.textHeading,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '— $reference',
                style: const TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontFamilyFallback: ['Amiri'],
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: FigmaTokens.textBody,
                ),
              ),
            ],
          ),
        ),
    };
  }
}

class _SourceNote extends StatelessWidget {
  const _SourceNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: _gold),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Quotations from the Quran are English renderings of the meaning, '
              'with surah and ayah numbers. Hadith are cited by collection and '
              'number so you can look them up. For a ruling that affects you '
              'personally, ask a qualified scholar.',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontFamilyFallback: ['Amiri'],
                fontSize: 13,
                height: 1.6,
                color: FigmaTokens.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ALL ARTICLES
// ═══════════════════════════════════════════════════════════════════════════

class ArticlesIndexPage extends StatelessWidget {
  const ArticlesIndexPage({super.key, this.category, this.query});
  final String? category;
  final String? query;

  @override
  Widget build(BuildContext context) {
    final q = query?.trim().toLowerCase() ?? '';
    final list = IslamicArticles.inCategory(
      category,
    ).where((a) => q.isEmpty || a.searchText.contains(q)).toList();
    setPageTitle('${category ?? 'All'} articles · Islamic Studies · Ask Iman');
    return WebPageScaffold(
      backgroundColor: _cream,
      maxWidth: webRailWidth(context),
      child: Padding(
        padding: const EdgeInsets.only(top: 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => context.go(WebRoutes.islamicStudies),
              child: const Text(
                '← Islamic Studies',
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontFamilyFallback: ['Amiri'],
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _green,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              q.isNotEmpty
                  ? 'Results for "${query!.trim()}"'
                  : category ?? 'All Articles',
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontFamilyFallback: ['Amiri'],
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.textHeading,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'All',
                  selected: category == null,
                  onTap: () => context.go(articlesPath()),
                ),
                for (final c in IslamicArticles.categories)
                  _FilterChip(
                    label: c,
                    selected: c == category,
                    onTap: () => context.go(articlesPath(c)),
                  ),
              ],
            ),
            const SizedBox(height: 26),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: list.isEmpty
                  ? Padding(
                      key: ValueKey('empty-$category'),
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        q.isNotEmpty
                            ? 'No articles match your search yet.'
                            : 'Articles in this category are coming soon.',
                        style: TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontFamilyFallback: ['Amiri'],
                          fontSize: 15,
                          color: FigmaTokens.textBody,
                        ),
                      ),
                    )
                  : Column(
                      key: ValueKey('list-$category'),
                      children: [
                        for (var i = 0; i < list.length; i++)
                          StaggeredReveal(
                            index: i,
                            stagger: const Duration(milliseconds: 60),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: ArticleRowCard(article: list[i]),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _green : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? _green : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontFamilyFallback: ['Amiri'],
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : FigmaTokens.textHeading,
          ),
        ),
      ),
    );
  }
}

/// Horizontal card linking to an article; used in lists and "keep reading".
class ArticleRowCard extends StatefulWidget {
  const ArticleRowCard({super.key, required this.article});
  final IslamicArticle article;

  @override
  State<ArticleRowCard> createState() => _ArticleRowCardState();
}

class _ArticleRowCardState extends State<ArticleRowCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.article;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => context.go(articlePath(a)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _hover ? const Color(0xFFD9C38E) : _line),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF3B4530,
                ).withValues(alpha: _hover ? 0.12 : 0.05),
                blurRadius: _hover ? 22 : 10,
                offset: Offset(0, _hover ? 10 : 4),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 560;
              return Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: narrow ? 84 : 140,
                      height: narrow ? 84 : 104,
                      color: const Color(0xFFF6F1E3),
                      child: AnimatedScale(
                        duration: const Duration(milliseconds: 260),
                        scale: _hover ? 1.04 : 1,
                        child: Image.asset(
                          a.image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _CategoryChip(a.category),
                        const SizedBox(height: 8),
                        Text(
                          a.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                            fontFamilyFallback: ['Amiri'],
                            fontSize: 18,
                            height: 1.3,
                            fontWeight: FontWeight.w800,
                            color: FigmaTokens.textHeading,
                          ),
                        ),
                        if (!narrow) ...[
                          const SizedBox(height: 6),
                          Text(
                            a.excerpt,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontFamilyFallback: ['Amiri'],
                              fontSize: 13.5,
                              height: 1.5,
                              color: FigmaTokens.textBody,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          '${a.minutes} min read',
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontFamilyFallback: ['Amiri'],
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: FigmaTokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedSlide(
                    duration: const Duration(milliseconds: 200),
                    offset: Offset(_hover ? 0.15 : 0, 0),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: _green,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip(this.label, {this.onDark = false});
  final String label;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: onDark
            ? const Color(0xFFF3D58A).withValues(alpha: 0.16)
            : const Color(0xFFF8EED8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: FigmaTokens.fontFamilyUiSans,
          fontFamilyFallback: ['Amiri'],
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: onDark ? const Color(0xFFF3D58A) : const Color(0xFF8A6A1C),
        ),
      ),
    );
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    return WebPageScaffold(
      backgroundColor: _cream,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 80),
        child: Column(
          children: [
            const Text(
              'Article not found',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontFamilyFallback: ['Amiri'],
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.textHeading,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _green),
              onPressed: () => context.go(articlesPath()),
              child: const Text('Browse all articles'),
            ),
          ],
        ),
      ),
    );
  }
}
