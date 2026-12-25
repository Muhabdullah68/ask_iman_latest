// lib/web/web_router.dart
// ─────────────────────────────────────────────────────────────────────────────
// ASK IMAN WEBSITE — ROUTES
//
// GoRouter setup for the website with smooth page transitions.
//   /                          Home
//   /quran                     Quran Explorer (tabs)
//   /quran/talawat             Quran → Talawat tab
//   /quran/tarjuma             Quran → Tarjuma tab
//   /quran/tafseer             Quran → Tafseer tab
//   /quran/surah/:id           Surah reader (?ayah=N / ?mode=tarjuma)
//   /quran/hadith              Ahadith library (6 books)
//   /quran/hadith/:slug        Ahadith → book reader
//   /calendar-tools            Calendar & Tools (Ibadah)
//   /calendar-tools/99-names   99 Names explorer
//   /calendar-tools/tasbeeh    Tasbeeh counter
//   /community                 Community & Charity
//   /community/family          Family (deep link)
//   /charity                   Charity campaigns
//   /about                     About Us (#contact anchor)
//   /profile                   Profile
//   /sign-in, /sign-up         Auth
//   /search                    Global search (?q=)
//   /coming-soon               Placeholder
//   /secret-admin-dashboard    Hidden admin (guard)
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/services/alarm_service.dart';
import '../core/services/community_service.dart' show UserRole;
import '../core/theme/app_colors.dart' show AppColors;
import '../shared/widgets/admin_gate.dart';
import 'pages/about_page.dart';
import 'pages/auth_page.dart';
import 'pages/calendar_tools_page.dart';
import 'pages/coming_soon_page.dart';
import 'pages/ask_ai_page.dart';
import 'pages/community_page.dart';
import 'pages/home_page.dart';
import 'pages/article_page.dart';
import 'pages/charity_web_page.dart';
import 'pages/islamic_studies_page.dart';
import 'pages/names_of_allah_page.dart';
import 'pages/profile_page.dart';
import 'package:ask_iman/features/quran/data/surahs_data.dart';

import 'data/surah_pdf_slugs.dart';
import 'pages/quran/hadith_web.dart';
import 'pages/quran/quran_pdf_web.dart';
import 'pages/quran/surah_reading_page.dart';
import 'pages/quran_page.dart';
import 'pages/search_page.dart';
import 'widgets/web_shell.dart';

class WebRoutes {
  static const home = '/';
  static const quran = '/quran';
  static const quranTalawat = '/quran/talawat';
  static const quranTarjuma = '/quran/tarjuma';
  static const quranTafseer = '/quran/tafseer';
  static const quranPdf = '/quran/pdf';
  static const calendarTools = '/calendar-tools';
  static const community = '/community';
  static const charity = '/charity';
  static const about = '/about';
  static const profile = '/profile';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const pendingApproval = '/pending-approval';
  static const islamicStudies = '/islamic-studies';
  static const search = '/search';
  static const comingSoon = '/coming-soon';
  static const askAi = '/ask-ai';
  static const adminDashboard = '/secret-admin-dashboard';

  /// Reader URL for [surah].
  ///
  /// [ayah] is only included when in range, so switching to a shorter surah
  /// never leaves a stale `?ayah=` behind. [tarjuma] keeps the reading mode
  /// across a surah change instead of dropping back to Tilawat.
  static String surah(int surah, {int? ayah, bool tarjuma = false}) {
    final clampedAyah = ayah;
    final query = <String, String>{
      if (tarjuma) 'mode': 'tarjuma',
      if (clampedAyah != null && clampedAyah >= 1) 'ayah': '$clampedAyah',
    };
    return Uri(
      path: '$quran/surah/$surah',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// Reader URL for the surah containing [ayah], defaulting to 1.
  static String pdf(int surah) => '$quranPdf?surah=$surah';

  /// Sign-up URL preselecting [role] for the web wizard.
  static String signUpRole(String role) => '$signUp/$role';

  /// Approval waiting room URL for [role].
  static String pendingApprovalFor(String role) => '$pendingApproval/$role';
}

/// Maps a `:role` path segment onto a [UserRole]. Anything unrecognised falls
/// back to [UserRole.student] rather than erroring, matching how the rest of
/// the app parses the role field.
UserRole _roleFromParam(String? raw) {
  return raw == UserRole.teacher.name ? UserRole.teacher : UserRole.student;
}

String? _ayahFromFragment(String fragment) {
  const prefix = 'ayah-';
  if (fragment.startsWith(prefix)) {
    final body = fragment.substring(prefix.length);
    return RegExp(r'^\d+$').hasMatch(body) ? body : null;
  }
  return null;
}

Widget _slideFadeTransition(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return FadeTransition(
    opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.03),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    ),
  );
}

CustomTransitionPage<void> _buildPage(Widget child, GoRouterState state) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 250),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) =>
        _slideFadeTransition(child, animation),
  );
}

final router = GoRouter(
  navigatorKey: AlarmService.instance.navigatorKey,
  initialLocation: WebRoutes.home,
  routes: [
    // ── Home ─────────────────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.home,
      name: 'home',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: HomePage()), state),
    ),

    // ── Quran Explorer ────────────────────────────────────────────────────
    GoRoute(
      path: '/quran',
      name: 'quran',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: QuranPage()), state),
      routes: [
        GoRoute(
          path: 'talawat',
          name: 'quranTalawat',
          pageBuilder: (context, state) =>
              _buildPage(WebShell(child: const QuranPage(tab: 0)), state),
        ),
        GoRoute(
          path: 'tarjuma',
          name: 'quranTarjuma',
          pageBuilder: (context, state) =>
              _buildPage(WebShell(child: const QuranPage(tab: 1)), state),
        ),
        GoRoute(
          path: 'tafseer',
          name: 'quranTafseer',
          pageBuilder: (context, state) =>
              _buildPage(WebShell(child: const QuranPage(tab: 2)), state),
        ),
        GoRoute(
          path: 'settings',
          name: 'quranSettingsLegacy',
          redirect: (_, _) => WebRoutes.quranTalawat,
        ),
        GoRoute(
          path: 'pdf',
          name: 'quranPdf',
          pageBuilder: (context, state) => _buildPage(
            WebShell(
              child: QuranPdfWeb(
                surah: clampSurahParam(state.uri.queryParameters['surah']),
              ),
            ),
            state,
          ),
        ),
        GoRoute(
          path: 'share',
          name: 'quranShareLegacy',
          redirect: (context, state) {
            final params = state.uri.queryParameters;
            // Validated, not forwarded raw: an out-of-range ayah used to be
            // passed straight into the reader URL.
            final surah = int.tryParse(params['surah'] ?? '');
            if (surah == null || surah < 1 || surah > 114) {
              return WebRoutes.quranTalawat;
            }
            final meta = SurahsData.surahs[surah - 1];
            final ayah = int.tryParse(params['ayah'] ?? '');
            return WebRoutes.surah(
              surah,
              ayah:
                  (ayah != null && ayah >= 1 && ayah <= (meta['ayahs'] as int))
                  ? ayah
                  : null,
            );
          },
        ),
        GoRoute(
          path: 'surah/:id',
          name: 'quranSurah',
          pageBuilder: (context, state) {
            final params = state.uri.queryParameters;
            final ayahStr =
                params['ayah'] ?? _ayahFromFragment(state.uri.fragment);
            final surah = int.tryParse(state.pathParameters['id'] ?? '') ?? 1;
            return _buildPage(
              WebShell(
                child: SurahReadingPage(
                  surahNum: clampSurahParam('$surah'),
                  initialAyah: int.tryParse(ayahStr ?? ''),
                  tarjuma: params['mode'] == 'tarjuma',
                ),
              ),
              state,
            );
          },
        ),
        GoRoute(
          path: 'hadith',
          name: 'quranHadith',
          pageBuilder: (context, state) =>
              _buildPage(const WebShell(child: HadithLibraryPage()), state),
          routes: [
            GoRoute(
              path: ':slug',
              name: 'quranHadithBook',
              pageBuilder: (context, state) {
                final slug = state.pathParameters['slug'] ?? 'bukhari';
                return _buildPage(
                  WebShell(child: HadithBookPage(slug: slug)),
                  state,
                );
              },
            ),
          ],
        ),
        // Legacy route redirects
        GoRoute(
          path: 'translation',
          name: 'quranTranslationLegacy',
          redirect: (_, _) => WebRoutes.quranTarjuma,
        ),
        GoRoute(
          path: 'juzz',
          name: 'quranJuzzLegacy',
          redirect: (_, _) => WebRoutes.quranTalawat,
        ),
        GoRoute(
          path: 'ayah',
          name: 'quranAyahLegacy',
          redirect: (_, _) => WebRoutes.quranTalawat,
        ),
      ],
    ),

    // ── Islamic Studies ───────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.islamicStudies,
      name: 'islamicStudies',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: IslamicStudiesPage()), state),
      routes: [
        GoRoute(
          path: 'articles',
          name: 'islamicArticles',
          pageBuilder: (context, state) => _buildPage(
            WebShell(
              child: ArticlesIndexPage(
                category: state.uri.queryParameters['category'],
                query: state.uri.queryParameters['q'],
              ),
            ),
            state,
          ),
          routes: [
            GoRoute(
              path: ':slug',
              name: 'islamicArticle',
              pageBuilder: (context, state) => _buildPage(
                WebShell(
                  child: ArticlePage(slug: state.pathParameters['slug'] ?? ''),
                ),
                state,
              ),
            ),
          ],
        ),
      ],
    ),

    // ── Calendar & Tools ──────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.calendarTools,
      name: 'calendarTools',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: CalendarToolsPage()), state),
      routes: [
        GoRoute(
          path: '99-names',
          name: 'namesOfAllah',
          pageBuilder: (context, state) =>
              _buildPage(const WebShell(child: NamesOfAllahPage()), state),
        ),
        GoRoute(
          path: 'tasbeeh',
          name: 'tasbeeh',
          pageBuilder: (context, state) =>
              _buildPage(const WebShell(child: TasbeehPage()), state),
        ),
      ],
    ),

    // ── Community & Charity ───────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.community,
      name: 'community',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: CommunityPage()), state),
      routes: [
        GoRoute(
          path: 'family',
          name: 'communityFamily',
          pageBuilder: (context, state) =>
              _buildPage(const WebShell(child: CommunityPage()), state),
        ),
      ],
    ),
    GoRoute(
      path: WebRoutes.charity,
      name: 'charity',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: CharityWebPage()), state),
    ),

    // ── About Us ──────────────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.about,
      name: 'about',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: AboutPage()), state),
    ),

    // ── Profile & Auth ────────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.profile,
      name: 'profile',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: ProfilePage()), state),
    ),
    GoRoute(
      path: WebRoutes.signIn,
      name: 'signIn',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: SignInPage()), state),
    ),
    GoRoute(
      path: WebRoutes.signUp,
      name: 'signUp',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: SignUpPage()), state),
      routes: [
        GoRoute(
          path: ':role',
          name: 'signUpRole',
          pageBuilder: (context, state) {
            // This used to ignore the path parameter, so `/sign-up/teacher`
            // silently opened the student wizard.
            final role = _roleFromParam(state.pathParameters['role']);
            return _buildPage(WebShell(child: SignUpPage(role: role)), state);
          },
        ),
      ],
    ),
    GoRoute(
      path: WebRoutes.pendingApproval,
      name: 'pendingApproval',
      pageBuilder: (context, state) => _buildPage(
        WebShell(child: PendingApprovalPage(role: UserRole.student.name)),
        state,
      ),
      routes: [
        GoRoute(
          path: ':role',
          name: 'pendingApprovalRole',
          pageBuilder: (context, state) {
            final role = _roleFromParam(state.pathParameters['role']);
            return _buildPage(
              WebShell(child: PendingApprovalPage(role: role.name)),
              state,
            );
          },
        ),
      ],
    ),

    // ── Search ────────────────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.search,
      name: 'search',
      pageBuilder: (context, state) {
        final q = state.uri.queryParameters['q'] ?? '';
        return _buildPage(WebShell(child: SearchPage(initialQuery: q)), state);
      },
    ),

    // ── Ask AI ────────────────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.askAi,
      name: 'askAi',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: AskAiPage()), state),
    ),

    // ── Placeholders ──────────────────────────────────────────────────────
    GoRoute(
      path: WebRoutes.comingSoon,
      name: 'comingSoon',
      pageBuilder: (context, state) =>
          _buildPage(const WebShell(child: ComingSoonPage()), state),
    ),

    // ── Hidden admin dashboard (guard) ────────────────────────────────────
    // Previously this rendered `ProfilePage()` with no auth check at all, so
    // anyone who typed the URL got through. It now runs the same two-layer
    // auth + Firestore role check the mobile guard uses, and bounces
    // unauthorized visitors back to the home page.
    GoRoute(
      path: WebRoutes.adminDashboard,
      name: 'adminDashboard',
      pageBuilder: (context, state) => _buildPage(
        WebShell(
          child: AdminGate(
            onUnauthorized: (ctx, reason) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text(reason),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
              ctx.go(WebRoutes.home);
            },
          ),
        ),
        state,
      ),
    ),
  ],
  errorBuilder: (context, state) =>
      WebShell(child: ComingSoonPage(title: 'Page Not Found')),
);
