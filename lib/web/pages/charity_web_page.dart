// lib/web/pages/charity_web_page.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE: Charity
//
// Live campaigns and verified help requests from Firestore (charity_causes,
// charity_requests). Every figure shown, including the totals in the hero, is
// computed from those records; nothing is invented. Donating, asking for help
// and "My charity" open the same screens as the app.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';

import '../../core/theme/figma_tokens.dart';
import '../../core/utils/seo_meta.dart';
import '../../features/auth/auth_navigation.dart';
import '../../features/auth/auth_service.dart';
import '../../features/charity/charity_detail_screen.dart';
import '../../features/charity/charity_service.dart';
import '../../features/charity/donate_screen.dart';
import '../../features/charity/my_charity_screen.dart';
import '../../features/charity/request_charity_screen.dart';
import '../widgets/web_animations.dart';
import '../widgets/web_widgets.dart';

const _green = FigmaTokens.brandDeepGreen;
const _green2 = Color(0xFF16523D);
const _gold = Color(0xFFC9A24A);
const _goldSoft = Color(0xFFF3D58A);
const _cream = Color(0xFFFAF7EF);
const _line = Color(0xFFECE6D5);

const _categoryImages = <String, String>{
  'Education': 'assets/category_images/education_relief.jpg',
  'Health': 'assets/category_images/Healthcare-Financial-Relief.jpeg',
  'Medical': 'assets/category_images/Healthcare-Financial-Relief.jpeg',
  'Food': 'assets/category_images/food_relief.jpg',
  'Orphan': 'assets/category_images/orphane_relief.jpg',
  'Mosque': 'assets/category_images/mosque_relief.jpg',
  'Relief': 'assets/category_images/general_relief.jpg',
  'Water': 'assets/category_images/general_relief.jpg',
  'General': 'assets/category_images/general_relief.jpg',
  'Other': 'assets/category_images/other_relief.jpg',
};

String _imageFor(String category) =>
    _categoryImages[category] ?? _categoryImages['Other']!;

String _money(double v) {
  final s = v.toStringAsFixed(0);
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '\$$b';
}

void _signedIn(BuildContext context, VoidCallback then) {
  if (AuthService.instance.currentUser == null) {
    openSignIn(context);
    return;
  }
  then();
}

void _push(BuildContext context, Widget page) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, a, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: Curves.easeOutCubic),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  ),
);

/// The same campaign entered twice (same title, category, goal and amount
/// raised) is shown once.
List<CharityCause> _withoutDuplicates(List<CharityCause> list) {
  final seen = <String>{};
  return [
    for (final c in list)
      if (seen.add(
        '${c.title.trim().toLowerCase()}|${c.category}|${c.goal}|${c.raised}',
      ))
        c,
  ];
}

class CharityWebPage extends StatefulWidget {
  const CharityWebPage({super.key});

  @override
  State<CharityWebPage> createState() => _CharityWebPageState();
}

class _CharityWebPageState extends State<CharityWebPage> {
  final _svc = CharityService.instance;
  late final Stream<List<CharityCause>> _causes = _svc.watchActiveCauses();
  late final Stream<List<CharityRequest>> _requests = _svc.watchRequests();
  String _category = 'All';
  bool _showRequests = false;

  @override
  Widget build(BuildContext context) {
    setPageTitle('Charity — Sadaqah, Zakat & Relief · Ask Iman');
    return StreamBuilder<List<CharityCause>>(
      stream: _causes,
      builder: (context, snap) {
        final causes = _withoutDuplicates(snap.data ?? const []);
        return WebPageScaffold(
          backgroundColor: _cream,
          maxWidth: 1180,
          top: _Hero(
            causes: snap.hasData ? causes : null,
            onDonate: () =>
                _signedIn(context, () => _push(context, const DonateScreen())),
            onAskHelp: () => _signedIn(
              context,
              () => _push(context, const RequestCharityScreen()),
            ),
            onMine: () => _signedIn(
              context,
              () => _push(context, const MyCharityScreen()),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              _Toolbar(
                showRequests: _showRequests,
                onTab: (r) => setState(() => _showRequests = r),
                categories: [
                  'All',
                  ...{for (final c in causes) c.category},
                ],
                category: _category,
                onCategory: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 24),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                child: _showRequests
                    ? _RequestsSection(
                        key: const ValueKey('requests'),
                        stream: _requests,
                      )
                    : _CampaignGrid(
                        key: ValueKey('causes-$_category'),
                        loading: !snap.hasData && !snap.hasError,
                        error: snap.hasError,
                        causes: _category == 'All'
                            ? causes
                            : causes
                                  .where((c) => c.category == _category)
                                  .toList(),
                      ),
              ),
              const SizedBox(height: 64),
              const _HowItWorks(),
              const SizedBox(height: 48),
              const _HadithBand(),
            ],
          ),
        );
      },
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({
    required this.causes,
    required this.onDonate,
    required this.onAskHelp,
    required this.onMine,
  });

  final List<CharityCause>? causes;
  final VoidCallback onDonate;
  final VoidCallback onAskHelp;
  final VoidCallback onMine;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final wide = w >= 980;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 28, height: 1.5, color: _goldSoft),
            const SizedBox(width: 10),
            const Text(
              'SADAQAH · ZAKAT · RELIEF',
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 12,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w800,
                color: _goldSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Give with '),
              TextSpan(
                text: 'Ihsan',
                style: TextStyle(color: _goldSoft.withValues(alpha: 0.95)),
              ),
            ],
          ),
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyDisplaySerif,
            fontSize: wide ? 58 : 40,
            height: 1.05,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Support verified campaigns for education, food, health, orphans '
          'and mosques, or ask the community for help. Every request is '
          'reviewed before it goes live.',
          style: TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 16.5,
            height: 1.65,
            color: Colors.white.withValues(alpha: 0.82),
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _HeroButton(
              label: 'Donate now',
              icon: Icons.volunteer_activism_rounded,
              solid: true,
              onTap: onDonate,
            ),
            _HeroButton(
              label: 'Ask for help',
              icon: Icons.handshake_outlined,
              onTap: onAskHelp,
            ),
            _HeroButton(
              label: 'My charity',
              icon: Icons.receipt_long_outlined,
              onTap: onMine,
              text: true,
            ),
          ],
        ),
      ],
    );
    final verse = _VerseCard(causes: causes);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_green, _green2],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: GeometricPattern(color: _goldSoft.withValues(alpha: 0.06)),
          ),
          Positioned(
            right: -120,
            top: -120,
            width: 420,
            height: 420,
            child: TurningRosette(color: _goldSoft.withValues(alpha: 0.12)),
          ),
          const Positioned.fill(child: NoorParticles(count: 18)),
          WebContentRail(
            maxWidth: 1180,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: wide ? 72 : 44),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: HeroEntrance(child: copy)),
                        const SizedBox(width: 48),
                        Expanded(
                          flex: 5,
                          child: HeroEntrance(
                            delay: const Duration(milliseconds: 160),
                            child: verse,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HeroEntrance(child: copy),
                        const SizedBox(height: 32),
                        HeroEntrance(
                          delay: const Duration(milliseconds: 160),
                          child: verse,
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatefulWidget {
  const _HeroButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.solid = false,
    this.text = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool solid;
  final bool text;

  @override
  State<_HeroButton> createState() => _HeroButtonState();
}

class _HeroButtonState extends State<_HeroButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.solid ? _green : Colors.white;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          decoration: BoxDecoration(
            color: widget.solid
                ? (_hover ? const Color(0xFFFBE3A2) : _goldSoft)
                : widget.text
                ? Colors.transparent
                : Colors.white.withValues(alpha: _hover ? 0.14 : 0.06),
            borderRadius: BorderRadius.circular(999),
            border: widget.text
                ? null
                : Border.all(
                    color: widget.solid
                        ? _goldSoft
                        : Colors.white.withValues(alpha: 0.35),
                  ),
            boxShadow: widget.solid && _hover
                ? [
                    BoxShadow(
                      color: _goldSoft.withValues(alpha: 0.35),
                      blurRadius: 22,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: FigmaTokens.fontFamilyUiSans,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: fg,
                  decoration: widget.text && _hover
                      ? TextDecoration.underline
                      : null,
                  decorationColor: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerseCard extends StatelessWidget {
  const _VerseCard({required this.causes});
  final List<CharityCause>? causes;

  @override
  Widget build(BuildContext context) {
    final list = causes;
    final raised = list?.fold<double>(0, (s, c) => s + c.raised) ?? 0;
    final goal = list?.fold<double>(0, (s, c) => s + c.goal) ?? 0;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _goldSoft.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.format_quote_rounded, color: _goldSoft, size: 30),
          const SizedBox(height: 6),
          Text(
            'The example of those who spend their wealth in the way of Allah '
            'is like a seed of grain that grows seven ears; in every ear are '
            'a hundred grains.',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 17,
              height: 1.6,
              fontStyle: FontStyle.italic,
              color: Colors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Surah Al-Baqarah 2:261',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _goldSoft,
            ),
          ),
          const SizedBox(height: 22),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.14)),
          const SizedBox(height: 18),
          if (list == null)
            const _StatsSkeleton()
          else
            Row(
              children: [
                _Stat(value: '${list.length}', label: 'active campaigns'),
                _Stat(value: _money(raised), label: 'raised so far'),
                _Stat(
                  value: goal > 0
                      ? '${(raised / goal * 100).clamp(0, 100).round()}%'
                      : '—',
                  label: 'of combined goals',
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Toolbar: campaigns / requests + category chips ───────────────────────

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.showRequests,
    required this.onTab,
    required this.categories,
    required this.category,
    required this.onCategory,
  });

  final bool showRequests;
  final ValueChanged<bool> onTab;
  final List<String> categories;
  final String category;
  final ValueChanged<String> onCategory;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 24,
          runSpacing: 16,
          children: [
            Text(
              showRequests ? 'Help requests' : 'Active campaigns',
              style: const TextStyle(
                fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: FigmaTokens.textHeading,
              ),
            ),
            _Segmented(showRequests: showRequests, onTab: onTab),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          showRequests
              ? 'Individuals in need, verified by the Ask Iman team.'
              : 'Choose a cause. Progress updates as donations are confirmed.',
          style: const TextStyle(
            fontFamily: FigmaTokens.fontFamilyUiSans,
            fontSize: 14.5,
            color: FigmaTokens.textBody,
          ),
        ),
        if (!showRequests && categories.length > 2) ...[
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in categories)
                _Chip(
                  label: c,
                  selected: c == category,
                  onTap: () => onCategory(c),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.showRequests, required this.onTab});
  final bool showRequests;
  final ValueChanged<bool> onTab;

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool requests) {
      final on = requests == showRequests;
      return GestureDetector(
        onTap: () => onTab(requests),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              color: on ? _green : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: FigmaTokens.fontFamilyUiSans,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: on ? Colors.white : FigmaTokens.textBody,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [seg('Campaigns', false), seg('Help requests', true)],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF8EED8) : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? _gold : _line),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? const Color(0xFF8A6A1C) : FigmaTokens.textBody,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Campaigns ─────────────────────────────────────────────────────────────

class _CampaignGrid extends StatelessWidget {
  const _CampaignGrid({
    super.key,
    required this.causes,
    required this.loading,
    required this.error,
  });

  final List<CharityCause> causes;
  final bool loading;
  final bool error;

  @override
  Widget build(BuildContext context) {
    if (error) {
      return const _Empty(
        icon: Icons.cloud_off_rounded,
        text: 'Campaigns could not be loaded. Please refresh the page.',
      );
    }
    if (!loading && causes.isEmpty) {
      return const _Empty(
        icon: Icons.volunteer_activism_outlined,
        text: 'No active campaigns in this category right now.',
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 980 ? 3 : (c.maxWidth >= 640 ? 2 : 1);
        const gap = 22.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        final items = loading ? List<CharityCause?>.filled(6, null) : causes;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < items.length; i++)
              SizedBox(
                width: w,
                child: StaggeredReveal(
                  index: i % 6,
                  stagger: const Duration(milliseconds: 60),
                  child: items[i] == null
                      ? const _CardSkeleton()
                      : _CampaignCard(cause: items[i]!),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CampaignCard extends StatefulWidget {
  const _CampaignCard({required this.cause});
  final CharityCause cause;

  @override
  State<_CampaignCard> createState() => _CampaignCardState();
}

class _CampaignCardState extends State<_CampaignCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.cause;
    final image = (c.imageUrl != null && c.imageUrl!.startsWith('http'))
        ? Image.network(
            c.imageUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                Image.asset(_imageFor(c.category), fit: BoxFit.cover),
          )
        : Image.asset(
            _imageFor(c.category),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(color: _green),
          );
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () => _push(context, CharityDetailScreen(causeId: c.id)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _hover ? const Color(0xFFD9C38E) : _line),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF243B2E,
                ).withValues(alpha: _hover ? 0.14 : 0.06),
                blurRadius: _hover ? 30 : 14,
                offset: Offset(0, _hover ? 14 : 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedScale(
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      scale: _hover ? 1.05 : 1,
                      child: image,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x8C0B2A1F)],
                          stops: [0.45, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      top: 14,
                      child: _Badge(text: c.category),
                    ),
                    if (c.verified)
                      const Positioned(
                        right: 14,
                        top: 14,
                        child: _Badge(text: 'Verified', icon: Icons.verified),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                        fontSize: 19,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        color: FigmaTokens.textHeading,
                      ),
                    ),
                    if ((c.orgName ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'by ${c.orgName!.trim()}',
                        style: const TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8A6A1C),
                        ),
                      ),
                    ],
                    if (c.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        c.description.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: FigmaTokens.fontFamilyUiSans,
                          fontSize: 13.5,
                          height: 1.5,
                          color: FigmaTokens.textBody,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _Progress(value: c.progress),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: _money(c.raised),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: FigmaTokens.textHeading,
                                  ),
                                ),
                                TextSpan(text: ' of ${_money(c.goal)}'),
                              ],
                            ),
                            style: const TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontSize: 13.5,
                              color: FigmaTokens.textBody,
                            ),
                          ),
                        ),
                        Text(
                          '${c.progressPct}%',
                          style: const TextStyle(
                            fontFamily: FigmaTokens.fontFamilyUiSans,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: _green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _green,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _signedIn(
                              context,
                              () => _push(
                                context,
                                DonateScreen(
                                  causeId: c.id,
                                  causeTitle: c.title,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Donate',
                              style: TextStyle(
                                fontFamily: FigmaTokens.fontFamilyUiSans,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _green,
                            side: const BorderSide(color: _line),
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => _push(
                            context,
                            CharityDetailScreen(causeId: c.id),
                          ),
                          child: const Text(
                            'Details',
                            style: TextStyle(
                              fontFamily: FigmaTokens.fontFamilyUiSans,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xE60F3D2E),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: _goldSoft),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fills from zero to the real progress when it first appears.
class _Progress extends StatelessWidget {
  const _Progress({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          children: [
            Container(height: 8, color: const Color(0xFFEFE9DA)),
            FractionallySizedBox(
              widthFactor: v.clamp(0.0, 1.0),
              child: Container(
                height: 8,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [_green2, _gold]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFE9DA),
        borderRadius: BorderRadius.circular(6),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Container(color: const Color(0xFFF1ECDD)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(220, 18),
                bar(160, 12),
                const SizedBox(height: 8),
                bar(double.infinity, 8),
                bar(120, 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Help requests ─────────────────────────────────────────────────────────

class _RequestsSection extends StatelessWidget {
  const _RequestsSection({super.key, required this.stream});
  final Stream<List<CharityRequest>> stream;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<CharityRequest>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return const _Empty(
            icon: Icons.cloud_off_rounded,
            text: 'Help requests could not be loaded. Please refresh.',
          );
        }
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator(color: _gold)),
          );
        }
        final list = snap.data!;
        if (list.isEmpty) {
          return const _Empty(
            icon: Icons.handshake_outlined,
            text: 'There are no open help requests right now.',
          );
        }
        return LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 2 : 1;
            const gap = 18.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < list.length; i++)
                  SizedBox(
                    width: w,
                    child: StaggeredReveal(
                      index: i % 6,
                      stagger: const Duration(milliseconds: 60),
                      child: _RequestCard(request: list[i]),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request});
  final CharityRequest request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final category = r.category == 'Other' && r.customCategory.isNotEmpty
        ? r.customCategory
        : r.category;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              _imageFor(r.category),
              width: 96,
              height: 96,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Container(width: 96, height: 96, color: _green),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 11,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF8A6A1C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyDisplaySerif,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: FigmaTokens.textHeading,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  r.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    height: 1.45,
                    color: FigmaTokens.textBody,
                  ),
                ),
                const SizedBox(height: 12),
                _Progress(value: r.progress),
                const SizedBox(height: 6),
                Text(
                  '${_money(r.amountReceived)} of ${_money(r.amountNeeded)} '
                  'received',
                  style: const TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: FigmaTokens.textBody,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: _gold),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: FigmaTokens.fontFamilyUiSans,
              fontSize: 15,
              color: FigmaTokens.textBody,
            ),
          ),
        ],
      ),
    );
  }
}

// ── How giving works + hadith ─────────────────────────────────────────────

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const _steps = [
    (
      Icons.travel_explore_rounded,
      'Choose a cause',
      'Pick a verified campaign or a help request that moves you.',
    ),
    (
      Icons.account_balance_outlined,
      'Send your gift',
      'Transfer to the account shown on the donation screen, then upload '
          'the payment screenshot.',
    ),
    (
      Icons.verified_user_outlined,
      'We confirm it',
      'The Ask Iman team checks each donation before it is added to the '
          'campaign\'s progress.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SectionFadeIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How giving works',
            style: TextStyle(
              fontFamily: FigmaTokens.fontFamilyDisplaySerif,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: FigmaTokens.textHeading,
            ),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 860 ? 3 : 1;
              const gap = 18.0;
              final w = (c.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < _steps.length; i++)
                    SizedBox(
                      width: w,
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _line),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F6F2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(_steps[i].$1, color: _green),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${i + 1}. ${_steps[i].$2}',
                                    style: const TextStyle(
                                      fontFamily:
                                          FigmaTokens.fontFamilyDisplaySerif,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: FigmaTokens.textHeading,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _steps[i].$3,
                                    style: const TextStyle(
                                      fontFamily: FigmaTokens.fontFamilyUiSans,
                                      fontSize: 13.5,
                                      height: 1.55,
                                      color: FigmaTokens.textBody,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HadithBand extends StatelessWidget {
  const _HadithBand();

  @override
  Widget build(BuildContext context) {
    return SectionFadeIn(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_green, _green2]),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: GeometricPattern(
                color: _goldSoft.withValues(alpha: 0.05),
                tile: 48,
              ),
            ),
            Column(
              children: [
                const Text(
                  'مَا نَقَصَتْ صَدَقَةٌ مِنْ مَالٍ',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyArabicSerif,
                    fontSize: 30,
                    height: 1.6,
                    color: _goldSoft,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '"Charity does not decrease wealth."',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 17,
                    fontStyle: FontStyle.italic,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Sahih Muslim 2588',
                  style: TextStyle(
                    fontFamily: FigmaTokens.fontFamilyUiSans,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: _goldSoft,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
