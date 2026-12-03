import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_iman/core/theme/app_theme.dart';
import 'package:ask_iman/features/quran/widgets/quran_search_bar.dart';

void main() {
  testWidgets('Quran search bar opts out of the global opaque input fill', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.getLightTheme(const Locale('en')),
        home: Scaffold(
          body: QuranSearchBar(
            controller: controller,
            hintText: 'Search',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.color, Colors.white);
    expect(field.decoration?.filled, isFalse);
    expect(field.decoration?.fillColor, Colors.transparent);
  });
}
