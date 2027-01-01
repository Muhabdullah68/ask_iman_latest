import 'package:ask_iman/core/providers/locale_provider.dart';
import 'package:ask_iman/core/providers/theme_provider.dart';
import 'package:ask_iman/core/theme/app_theme.dart';
import 'package:ask_iman/web/pages/quran_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

Future<List<int>> _pump(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final taps = <int>[];
  var current = 0;
  await t.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.getTheme(const Locale('en'), Brightness.light),
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) => quranHeaderForTest(
                    current: current,
                    onSelect: (i) => setState(() {
                      taps.add(i);
                      current = i;
                    }),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pump(const Duration(milliseconds: 250));
  return taps;
}

void main() {
  for (final w in [320.0, 375.0, 768.0, 1024.0, 1440.0]) {
    testWidgets('Quran header fits at ${w.toInt()}px', (t) async {
      await _pump(t, Size(w, 800));
      expect(t.takeException(), isNull);
      expect(find.text('Quran Explorer'), findsOneWidget);
      expect(find.text('Recite, understand and reflect.'), findsOneWidget);
    });
  }

  testWidgets('each tab calls the page selector with its index', (t) async {
    final taps = await _pump(t, const Size(1440, 800));
    await t.tap(find.textContaining('Translation'));
    await t.pump(const Duration(milliseconds: 250));
    await t.tap(find.textContaining('Commentary'));
    await t.pump(const Duration(milliseconds: 250));
    await t.tap(find.textContaining('Recitation'));
    await t.pump(const Duration(milliseconds: 250));
    expect(taps, [1, 2, 0]);
  });

  testWidgets('tabs are exposed as links to the existing URLs', (t) async {
    final handle = t.ensureSemantics();
    await _pump(t, const Size(1440, 800));
    for (final (label, url) in [
      ('Recitation (Talawat)', '/quran/talawat'),
      ('Translation (Tarjuma)', '/quran/tarjuma'),
      ('Commentary (Tafseer)', '/quran/tafseer'),
    ]) {
      final node = t.getSemantics(find.bySemanticsLabel(label));
      expect(node.getSemanticsData().linkUrl.toString(), url);
    }
    handle.dispose();
  });
}
