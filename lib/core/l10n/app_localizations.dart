import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  Map<String, String> _localizedStrings = {};

  /// English strings, used when a key is missing from the current language,
  /// so users see readable English rather than a raw key name.
  Map<String, String> _fallbackStrings = {};

  Future<void> load() async {
    String jsonString = await rootBundle.loadString(
      'lib/core/l10n/app_${locale.languageCode}.arb',
    );
    Map<String, dynamic> jsonMap = json.decode(jsonString);
    _localizedStrings = jsonMap.map((key, value) {
      return MapEntry(key, value.toString());
    });
    if (locale.languageCode != 'en') {
      try {
        final en = json.decode(
          await rootBundle.loadString('lib/core/l10n/app_en.arb'),
        ) as Map<String, dynamic>;
        _fallbackStrings = en.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {
        _fallbackStrings = {};
      }
    }
  }

  String translate(String key) {
    return _localizedStrings[key] ?? _fallbackStrings[key] ?? key;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ur', 'ps'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    AppLocalizations localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => true;
}
