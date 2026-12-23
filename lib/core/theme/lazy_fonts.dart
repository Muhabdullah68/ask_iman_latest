import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Fonts too large to load at startup.
///
/// Flutter web downloads every font declared under `fonts:` in pubspec
/// before it draws the first frame. Jameel (Urdu Nastaliq) is 13 MB, so it
/// is bundled as a plain asset and registered here only when Urdu is used.
/// Text laid out before it arrives uses the fallback font and re-renders
/// automatically once it loads.
class LazyFonts {
  LazyFonts._();

  static Future<void>? _jameel;

  /// Starts loading Jameel once; later calls return the same future.
  static Future<void> ensureJameel() => _jameel ??= _load(
        'Jameel',
        'fonts/Jameel.ttf',
      );

  static Future<void> _load(String family, String asset) async {
    try {
      final loader = FontLoader(family)..addFont(rootBundle.load(asset));
      await loader.load();
    } catch (e) {
      debugPrint('LazyFonts: could not load $family: $e');
    }
  }
}
