import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart' show DefaultFirebaseOptions;
import 'web/web_router.dart' show router;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart' as theme;
import 'core/theme/text_scale_controller.dart';
import 'core/services/notification_service.dart';
import 'core/services/prayer_service.dart';
import 'core/services/quran_download_service.dart';
import 'core/services/alarm_service.dart';
import 'core/services/tutorial_service.dart';
import 'core/services/fcm_service.dart';
import 'core/services/ask_iman_ai_service.dart';
import 'core/l10n/app_localizations.dart';
import 'core/providers/locale_provider.dart';
import 'core/providers/theme_provider.dart';
import 'screens/splash_screen.dart';
import 'shared/widgets/admin_gate.dart';

void main() async {
  debugPrint('MAIN: Starting...');
  WidgetsFlutterBinding.ensureInitialized();
  // Report (and contain) any framework error so a bug never hard-crashes the
  // app into the "app has stopped" dialog â€” it's logged for diagnosis instead.
  FlutterError.onError = (details) {
    debugPrint('MAIN: FlutterError: ${details.exception}\n${details.stack}');
  };
  // Keep uncaught async errors reported without moving `runApp` into a new
  // zone — doing that after ensureInitialized() causes a FlutterError zone
  // mismatch on every cold start.
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    debugPrint('MAIN: Uncaught error: $error\n$stack');
    return true;
  };
  debugPrint('MAIN: Widgets initialized');

  if (!kIsWeb) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  debugPrint('MAIN: Orientation set');

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('MAIN: Firebase initialized');
  } catch (e) {
    debugPrint('MAIN: Firebase error: $e');
  }

  tz_data.initializeTimeZones();
  debugPrint('MAIN: Timezones initialized');

  try {
    await NotificationService.initialize();
    debugPrint('MAIN: NotificationService initialized');
  } catch (e) {
    debugPrint('MAIN: NotificationService error: $e');
  }

  try {
    PrayerService().initialize(NotificationService.plugin).ignore();
    debugPrint('MAIN: PrayerService initialized');
  } catch (e) {
    debugPrint('MAIN: PrayerService error: $e');
  }

  try {
    await QuranDownloadService().init();
    debugPrint('MAIN: QuranDownloadService initialized');
  } catch (e) {
    debugPrint('MAIN: QuranDownloadService error: $e');
  }

  try {
    await initializeDateFormatting('ur');
    await initializeDateFormatting('ps');
    debugPrint('MAIN: Date formatting initialized');
  } catch (e) {
    debugPrint('MAIN: Date formatting error: $e');
  }

  try {
    await TutorialService.instance.initialize();
    debugPrint('MAIN: TutorialService initialized');
  } catch (e) {
    debugPrint('MAIN: TutorialService error: $e');
  }

  try {
    await AskImanAiService.bootstrap();
    debugPrint(
      'MAIN: AskImanAiService configured: ${AskImanAiService.isConfigured}',
    );
    // Warm the Quran corpus in the background so the user's first verse
    // verification in the session is instant (uses the on-disk cache).
    // Errors are swallowed by prewarmCorpus itself.
    unawaited(AskImanAiService.prewarmCorpus());
  } catch (e) {
    debugPrint('MAIN: AskImanAiService bootstrap error: $e');
  }

  if (!kIsWeb) {
    try {
      final fcm = FcmService.instance;
      fcm.setLocalNotificationPlugin(NotificationService.plugin);
      fcm.setNavigatorKey(AlarmService.instance.navigatorKey);
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await fcm.initialize(uid: uid);
      debugPrint('MAIN: FcmService initialized');
    } catch (e) {
      debugPrint('MAIN: FcmService error: $e');
    }
  }

  late final TextScaleController textScaleController;
  try {
    textScaleController = await TextScaleController.load();
    debugPrint('MAIN: Text scale restored: ${textScaleController.label}');
  } catch (e) {
    debugPrint('MAIN: Text scale error: $e');
    textScaleController = TextScaleController(TextScalePreset.standard);
  }

  debugPrint('MAIN: Running app...');
  runApp(AskImanApp(textScaleController: textScaleController));
  debugPrint('MAIN: App running');
}

/// Applies the persisted reader text scale at the app root so every route
/// inherits it, instead of each page re-deriving its own font sizes.
Widget _withTextScale(BuildContext context, Widget child) {
  return Consumer<TextScaleController>(
    builder: (context, controller, _) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: controller.textScaler),
        child: child,
      );
    },
  );
}

class AskImanApp extends StatelessWidget {
  const AskImanApp({super.key, this.textScaleController});

  /// Restored reader text scale, resolved once at startup so the persisted
  /// Small / Default / Large preference survives app and browser reloads.
  final TextScaleController? textScaleController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
        ChangeNotifierProvider(create: (_) => AlarmService.instance),
        ChangeNotifierProvider(create: (_) => PrayerService()),
        ChangeNotifierProvider(create: (_) => QuranDownloadService()),
        ChangeNotifierProvider(create: (_) => TutorialService.instance),
        ChangeNotifierProvider(
          create: (_) => textScaleController ?? TextScaleController.fromPrefs(),
        ),
      ],
      child: Consumer2<LocaleProvider, ThemeProvider>(
        builder: (context, localeProvider, themeProvider, child) {
          if (kIsWeb) {
            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              title: 'ASK Iman',
              themeMode: themeProvider.themeMode,
              theme: AppTheme.getLightTheme(localeProvider.locale),
              darkTheme: AppTheme.getDarkTheme(localeProvider.locale),
              builder: (context, child) => _withTextScale(
                context,
                AnimatedTheme(
                  data: Theme.of(context),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                  child: child!,
                ),
              ),
              routerConfig: router,
              locale: localeProvider.locale,
              localizationsDelegates: const [
                AppLocalizationsDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [
                Locale('en'),
                Locale('ur'),
                Locale('ps'),
              ],
            );
          }
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'ASK Iman',
            themeMode: themeProvider.themeMode,
            theme: AppTheme.getLightTheme(localeProvider.locale),
            darkTheme: AppTheme.getDarkTheme(localeProvider.locale),
            builder: (context, child) => AnimatedTheme(
              data: Theme.of(context),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              child: child!,
            ),
            navigatorKey: AlarmService.instance.navigatorKey,
            locale: localeProvider.locale,
            localizationsDelegates: const [
              AppLocalizationsDelegate(),
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('ur'), Locale('ps')],
            home: const SplashScreen(),
            onGenerateRoute: _adminSecretRouteGuard,
            onUnknownRoute: (settings) => MaterialPageRoute(
              builder: (_) => Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: theme.AppColors.error,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Oops! Page not found.',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).pushNamedAndRemoveUntil('/', (route) => false),
                        child: const Text('Go Home'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// ðŸ”’ HIDDEN ADMIN ROUTE GUARD â€” /secret-admin-dashboard
// NEVER link to this route from any UI. Admin must memorize URL.
// Protection layers:
//   1. Signed in check
//   2. Firestore user doc `role == admin` check (double-check with auth UID)
//   3. Fallback: redirect to home with silent snackbar on fail
// Firestore Security Rules must ALSO enforce the role check.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
const String _kHiddenAdminRouteName = '/secret-admin-dashboard';

Route<dynamic>? _adminSecretRouteGuard(RouteSettings settings) {
  if (settings.name == _kHiddenAdminRouteName) {
    return MaterialPageRoute(
      settings: settings,
      builder: (context) => const AdminGate(),
      fullscreenDialog: true,
    );
  }
  // '/' has to be handled here too. `home: SplashScreen()` registers the
  // initial route, but `onGenerateRoute` is still consulted for a *named*
  // push of '/', and returning null sent the caller straight into
  // `onUnknownRoute`. The two `pushNamedAndRemoveUntil('/', ...)` escape
  // hatches (the error screen's "Go Home" and the admin guard's unauthorized
  // redirect) therefore re-entered that same error screen forever, with no
  // way out of it.
  if (settings.name == '/') {
    return MaterialPageRoute(
      settings: settings,
      builder: (context) => const SplashScreen(),
    );
  }
  // Let all other routes fall through to default / onUnknownRoute
  return null;
}
