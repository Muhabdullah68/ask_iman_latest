// lib/web/data/quran_reader_prefs.dart
// Reading preferences for the website's Quran reader: separate size steps for
// the Arabic text and for the translation, remembered between visits.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuranReaderPrefs extends ChangeNotifier {
  QuranReaderPrefs._() {
    _restore();
  }

  static final QuranReaderPrefs instance = QuranReaderPrefs._();

  /// Size steps offered in the reading settings, as multipliers.
  static const List<double> steps = [0.85, 1.0, 1.2, 1.4, 1.65];
  static const List<String> stepLabels = ['S', 'M', 'L', 'XL', 'XXL'];
  static const int defaultStep = 1;

  static const _arabicKey = 'quran.reader.arabic_step';
  static const _translationKey = 'quran.reader.translation_step';

  int _arabicStep = defaultStep;
  int _translationStep = defaultStep;

  int get arabicStep => _arabicStep;
  int get translationStep => _translationStep;
  double get arabicScale => steps[_arabicStep];
  double get translationScale => steps[_translationStep];

  Future<void> _restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      final a = p.getInt(_arabicKey);
      final t = p.getInt(_translationKey);
      var changed = false;
      if (a != null && a >= 0 && a < steps.length && a != _arabicStep) {
        _arabicStep = a;
        changed = true;
      }
      if (t != null && t >= 0 && t < steps.length && t != _translationStep) {
        _translationStep = t;
        changed = true;
      }
      if (changed) notifyListeners();
    } catch (_) {
      // Preferences unavailable (private mode): defaults are fine.
    }
  }

  void setArabicStep(int step) => _set(step, arabic: true);
  void setTranslationStep(int step) => _set(step, arabic: false);

  Future<void> _set(int step, {required bool arabic}) async {
    final s = step.clamp(0, steps.length - 1);
    if (arabic ? s == _arabicStep : s == _translationStep) return;
    if (arabic) {
      _arabicStep = s;
    } else {
      _translationStep = s;
    }
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt(arabic ? _arabicKey : _translationKey, s);
    } catch (_) {}
  }
}
