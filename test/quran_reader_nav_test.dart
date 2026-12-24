import 'dart:convert';
import 'dart:io';

import 'package:ask_iman/core/providers/locale_provider.dart';
import 'package:ask_iman/core/providers/theme_provider.dart';
import 'package:ask_iman/core/theme/app_theme.dart';
import 'package:ask_iman/core/theme/text_scale_controller.dart';
import 'package:ask_iman/web/pages/quran/surah_reading_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Next/Previous Ayah must bring the newly shown ayahs to the top of the
/// reading view, not leave the reader at the bottom of the old page.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settleData(WidgetTester t) async {
    // Data loading (cache, network fallback, bundled text) is real async.
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Next Ayah scrolls the new page to the top', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(
            create: (_) => TextScaleController(TextScalePreset.standard),
          ),
        ],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getTheme(const Locale('en'), Brightness.light),
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) =>
                    const Material(child: SurahReadingPage(surahNum: 1)),
              ),
            ],
          ),
        ),
      ),
    );
    await settleData(t);

    final next = find.text('Next Ayah').last;
    await t.ensureVisible(next);
    await t.pumpAndSettle();
    final viewportTop = t
        .getTopLeft(find.byType(SingleChildScrollView).first)
        .dy;
    final before = t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    await t.tap(next);
    await t.pump();
    await settleData(t);
    await t.pumpAndSettle();

    // Al-Fatihah page 2 starts at ayah 6 (official KFGQPC text).
    final fatiha =
        (json.decode(File('assets/quran/kfgqpc/001.json').readAsStringSync())
                as List)
            .cast<String>();
    final ayah6 = find.text(fatiha[5]);
    expect(ayah6, findsOneWidget);
    final top = t.getTopLeft(ayah6).dy - viewportTop;
    final after = t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    expect(after, lessThan(before), reason: 'should scroll up to the new page');
    expect(
      top,
      inInclusiveRange(0, 160),
      reason: 'ayah 6 should sit at the top, was ${top}px down',
    );

    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
  });
}
