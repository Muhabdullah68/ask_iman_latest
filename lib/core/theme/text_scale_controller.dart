import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TextScalePreset {
  small('Small', 0.9),
  standard('Default', 1.0),
  large('Large', 1.25);

  final String label;
  final double scale;

  const TextScalePreset(this.label, this.scale);

  static const String prefKey = 'quran.text_scale';

  static TextScalePreset fromScale(double scale) {
    var best = TextScalePreset.standard;
    var bestDelta = (scale - standard.scale).abs();
    for (final preset in TextScalePreset.values) {
      final delta = (scale - preset.scale).abs();
      if (delta < bestDelta) {
        best = preset;
        bestDelta = delta;
      }
    }
    return best;
  }

  static TextScalePreset fromStorage(String? raw) {
    for (final preset in TextScalePreset.values) {
      if (preset.name == raw) return preset;
    }
    return standard;
  }
}

/// Persists the reader's Small / Default / Large text scaling.
///
/// The scale is applied at the app root as a `MediaQuery.textScaler`
/// override, so every descendant -- including tafsir and tarjuma text --
/// follows the same preference instead of each widget re-deriving its own
/// font size.
class TextScaleController extends ChangeNotifier {
  TextScaleController(this._preset);

  factory TextScaleController.fromPrefs() {
    return TextScaleController(TextScalePreset.standard);
  }

  TextScalePreset _preset;

  TextScalePreset get preset => _preset;

  double get scale => _preset.scale;

  TextScaler get textScaler => TextScaler.linear(_preset.scale);

  String get label => _preset.label;

  static Future<TextScaleController> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return TextScaleController(
        TextScalePreset.fromStorage(prefs.getString(TextScalePreset.prefKey)),
      );
    } catch (_) {
      // Preferences are unavailable (private mode, first-run races); the
      // default preset is a fine fallback.
      return TextScaleController(TextScalePreset.standard);
    }
  }

  Future<void> setPreset(TextScalePreset preset) async {
    if (preset == _preset) return;
    _preset = preset;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(TextScalePreset.prefKey, preset.name);
    } catch (_) {
      // Persistence is best-effort; the in-memory change still applies.
    }
  }

  Future<void> step(int delta) {
    final index = TextScalePreset.values.indexOf(_preset) + delta;
    if (index < 0 || index >= TextScalePreset.values.length) {
      return Future<void>.value();
    }
    return setPreset(TextScalePreset.values[index]);
  }
}
