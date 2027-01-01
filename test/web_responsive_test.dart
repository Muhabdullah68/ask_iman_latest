// test/web_responsive_test.dart
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// RESPONSIVE / NO-OVERFLOW REGRESSION GUARD (website)
//
// Pumps each firebase-free website page inside its real theme + router harness
// at phone / tablet / laptop / desktop widths and asserts the frame never
// reports a RenderFlex overflow or other layout exception.
//
// Excluded surfaces (need Firebase / network / audio that tests can't provide):
//   * CharityPage / ProfilePage (their embedded screens build Firestore/Auth
//     service streams synchronously during layout -> [core/no-app])
//   * QuranPage (IndexedStack builds 5 async data-fetching panes at once; its
//     pinned chrome + per-pane layout is verified in the local build step)
//
// Included despite touching Firebase: CommunityPage + auth pages, because the
// web helpers (webAuthStateChanges) degrade to a signed-out guest frame while
// Firebase is unavailable, so their layout is still exercised.
//
// IMPORTANT: fonts fall back to the test "Ahem" font, so this guards against
// layout/overflow regressions structurally, not as a pixel-perfect screenshot.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:ask_iman/core/providers/locale_provider.dart';
import 'package:ask_iman/core/providers/theme_provider.dart';
import 'package:ask_iman/core/theme/app_theme.dart';
import 'package:ask_iman/core/services/community_service.dart' show UserRole;
import 'package:ask_iman/web/pages/about_page.dart';
import 'package:ask_iman/web/pages/auth_page.dart';
import 'package:ask_iman/web/pages/calendar_tools_page.dart';
import 'package:ask_iman/web/pages/coming_soon_page.dart';
import 'package:ask_iman/web/pages/info_pages.dart';
import 'package:ask_iman/web/pages/qibla_prayer_page.dart';
import 'package:ask_iman/web/pages/community_page.dart';
import 'package:ask_iman/web/pages/home_page.dart';
import 'package:ask_iman/web/pages/islamic_studies_page.dart';
import 'package:ask_iman/web/pages/names_of_allah_page.dart';
import 'package:ask_iman/web/pages/quran/hadith_web.dart';
import 'package:ask_iman/web/pages/quran/surah_reading_page.dart';
import 'package:ask_iman/web/pages/quran/tafseer_web.dart';
import 'package:ask_iman/web/pages/quran_page.dart';
import 'package:ask_iman/web/pages/search_page.dart';
import 'package:ask_iman/web/widgets/web_navbar.dart';

/// Every route a page could navigate to (dummy targets) so any `context.go`
/// triggered during layout/taps never throws.
const _dummyPaths = <String>[
  '/quran',
  '/quran/talawat',
  '/quran/tarjuma',
  '/quran/tafseer',
  '/quran/settings',
  '/quran/share',
  '/quran/surah/:id',
  '/calendar-tools',
  '/calendar-tools/99-names',
  '/calendar-tools/tasbeeh',
  '/community',
  '/community/family',
  '/charity',
  '/about',
  '/profile',
  '/sign-in',
  '/sign-up',
  '/sign-up/:role',
  '/search',
  '/coming-soon',
  '/secret-admin-dashboard',
];

GoRouter _harness(Widget page) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Material(child: page),
      ),
      for (final p in _dummyPaths)
        GoRoute(
          path: p,
          builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
        ),
    ],
  );
}

Future<void> _pumpAt(
  WidgetTester tester,
  Widget page,
  Size size,
  String label,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.getTheme(const Locale('en'), Brightness.light),
        routerConfig: _harness(page),
      ),
    ),
  );
  // Advance a few frames so entrance animations run their first frames.
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 120));

  expect(
    tester.takeException(),
    isNull,
    reason: 'Overflow / exception on "$label" at ${size.width.toInt()}px',
  );
}

/// Flushes pending entrance-animation timers, then unmounts the page so
/// periodic timers (home slider) and repeating tickers are disposed before
/// the framework's invariant checks.
Future<void> _settleAndUnmount(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  // Full device sweep. Every page is pumped at each width, so an overflow at
  // 320px (smallest supported) or at any laptop/desktop step fails the suite.
  const sizes = <Size>[
    Size(320, 900),
    Size(360, 900),
    Size(390, 900),
    Size(414, 900),
    Size(480, 900),
    Size(600, 900),
    Size(768, 900),
    Size(834, 900),
    Size(1024, 900),
    Size(1180, 900),
    Size(1280, 900),
    Size(1440, 900),
    Size(1600, 900),
    Size(1920, 1080),
    Size(2560, 1440),
    // 1920px screen at 50% browser zoom.
    Size(3840, 2160),
  ];

  String sizeLabel(Size s) {
    return '${s.width.toInt()}px';
  }

  testWidgets('HomePage renders without overflow at all widths', (t) async {
    for (final s in sizes) {
      await _pumpAt(t, const HomePage(), s, 'Home ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('AboutPage renders without overflow at all widths', (t) async {
    for (final s in sizes) {
      await _pumpAt(t, const AboutPage(), s, 'About ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('CalendarToolsPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(
        t,
        const CalendarToolsPage(),
        s,
        'Calendar ${sizeLabel(s)}',
      );
    }
    await _settleAndUnmount(t);
  });

  testWidgets('NamesOfAllahPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(t, const NamesOfAllahPage(), s, '99 Names ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('SearchPage renders without overflow at all widths', (t) async {
    for (final s in sizes) {
      await _pumpAt(t, const SearchPage(), s, 'Search ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('NotFoundPage renders without overflow at all widths', (t) async {
    for (final s in sizes) {
      await _pumpAt(t, const NotFoundPage(), s, '404 ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('PrivacyPolicyPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(t, const PrivacyPolicyPage(), s, 'Privacy ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('TermsOfServicePage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(t, const TermsOfServicePage(), s, 'Terms ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('HelpFaqPage renders without overflow at all widths', (t) async {
    for (final s in sizes) {
      await _pumpAt(t, const HelpFaqPage(), s, 'Help ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('QiblaPrayerPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(t, const QiblaPrayerPage(), s, 'Qibla ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('IslamicStudiesPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(
        t,
        const IslamicStudiesPage(),
        s,
        'Islamic Studies ${sizeLabel(s)}',
      );
    }
    await _settleAndUnmount(t);
  });

  // The Quran section gets its own coverage because it carries the most
  // layout risk: pinned audio bar, nested reader columns and the 30-tile juz
  // bookshelf all reflow per width.

  testWidgets('QuranPage renders without overflow at all widths', (t) async {
    for (final tab in [0, 1, 2]) {
      for (final s in sizes) {
        await _pumpAt(
          t,
          QuranPage(tab: tab),
          s,
          'Quran tab $tab ${sizeLabel(s)}',
        );
      }
    }
    await _settleAndUnmount(t);
  });

  testWidgets('TafseerWeb renders without overflow at all widths', (t) async {
    // TafseerWeb is intentionally taller than any viewport (it stacks a long
    // navigator list above the commentary). QuranPage wraps it in a
    // SingleChildScrollView (quran_page.dart:96), so the test mirrors that
    // composition instead of pumping it into a fixed-height box.
    for (final s in sizes) {
      await _pumpAt(
        t,
        const SingleChildScrollView(child: TafseerWeb()),
        s,
        'Tafseer ${sizeLabel(s)}',
      );
    }
    await _settleAndUnmount(t);
  });

  testWidgets('SurahReadingPage renders without overflow at all widths', (
    t,
  ) async {
    // 2:286 is the longest surah and the worst case for the chunked ayah list.
    for (final surah in [1, 2, 114]) {
      for (final s in sizes) {
        await _pumpAt(
          t,
          SurahReadingPage(surahNum: surah),
          s,
          'Surah $surah ${sizeLabel(s)}',
        );
      }
    }
    await _settleAndUnmount(t);
  });

  testWidgets('WebNavbar renders without overflow at all widths', (t) async {
    // The navbar opens the end drawer via Scaffold.of, so it needs a host.
    for (final s in sizes) {
      await _pumpAt(
        t,
        Scaffold(body: const WebNavbar(currentPath: '/quran')),
        s,
        'Navbar ${sizeLabel(s)}',
      );
    }
    await _settleAndUnmount(t);
  });

  testWidgets('Navbar links never sit under the auth buttons or get clipped', (
    t,
  ) async {
    const widths = [
      320,
      360,
      375,
      390,
      414,
      430,
      480,
      768,
      820,
      1024,
      1180,
      1280,
      1366,
      1440,
      1600,
      1920,
    ];
    const labels = [
      'Home',
      'Quran',
      'Hadith',
      'Islamic Studies',
      'Tools',
      'Charity',
      'Community',
    ];
    for (final w in widths) {
      final size = Size(w.toDouble(), 900);
      await _pumpAt(
        t,
        Scaffold(body: const WebNavbar(currentPath: '/')),
        size,
        'Navbar $w',
      );
      final linkRects = [
        for (final l in labels)
          if (find.text(l).evaluate().isNotEmpty) t.getRect(find.text(l).first),
      ];
      // Either every link is shown or none (menu-only layout).
      expect(
        linkRects.length,
        anyOf(0, labels.length),
        reason: 'partial link strip at $w',
      );
      for (final r in linkRects) {
        expect(r.left, greaterThanOrEqualTo(0), reason: 'clipped left at $w');
        expect(r.right, lessThanOrEqualTo(w), reason: 'clipped right at $w');
      }
      final signIn = find.text('Sign In');
      if (signIn.evaluate().isNotEmpty && linkRects.isNotEmpty) {
        final auth = t.getRect(signIn.first);
        for (final r in linkRects) {
          expect(
            r.right,
            lessThanOrEqualTo(auth.left),
            reason: 'link overlaps Sign In at $w',
          );
        }
      }
    }
    await _settleAndUnmount(t);
  });

  // ── Secondary surfaces ────────────────────────────────────────────────────
  // Hadith library + a book reader, the two remaining public content pages.

  testWidgets('HadithLibraryPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(
        t,
        const HadithLibraryPage(),
        s,
        'Hadith library ${sizeLabel(s)}',
      );
    }
    await _settleAndUnmount(t);
  });

  testWidgets('HadithBookPage renders without overflow at all widths', (
    t,
  ) async {
    for (final slug in const ['sahih-bukhari', 'sahih-muslim']) {
      for (final s in sizes) {
        await _pumpAt(
          t,
          HadithBookPage(slug: slug),
          s,
          'Hadith book $slug ${sizeLabel(s)}',
        );
      }
    }
    await _settleAndUnmount(t);
  });

  // ── Firebase-adjacent pages ───────────────────────────────────────────────
  // CommunityPage and the auth pages degrade gracefully via webAuthStateChanges
  // (they render guest/signed-out chrome while Firebase is unavailable), so their
  // responsive layout is still testable here.
  //
  // CharityPage and ProfilePage are excluded: their embedded list/profile
  // screens build `CharityService.instance` / `CommunityService.instance`
  // streams during layout, and those singletons touch `FirebaseFirestore.instance`
  // and `FirebaseAuth.instance` directly, which throws [core/no-app] when no
  // Firebase app exists in the test host.

  testWidgets('CommunityPage renders without overflow at all widths', (
    t,
  ) async {
    for (final s in sizes) {
      await _pumpAt(t, const CommunityPage(), s, 'Community ${sizeLabel(s)}');
    }
    await _settleAndUnmount(t);
  });

  testWidgets('Auth pages render without overflow at all widths', (t) async {
    final pages = <Widget>[
      const SignInPage(),
      const SignUpPage(),
      SignUpPage(role: UserRole.teacher),
      const PendingApprovalPage(role: 'teacher'),
    ];
    final labels = ['Sign in', 'Sign up', 'Sign up teacher', 'Pending'];
    for (var i = 0; i < pages.length; i++) {
      for (final s in sizes) {
        await _pumpAt(t, pages[i], s, '${labels[i]} ${sizeLabel(s)}');
      }
    }
    await _settleAndUnmount(t);
  });
}
