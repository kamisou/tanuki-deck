import 'package:flutter/material.dart';

/// Central app theming. Colours echo the SRS categories used throughout the UI
/// so progress reads consistently across screens.
class AppTheme {
  const AppTheme._();

  // Brand seed — a deep indigo/violet reminiscent of sumi ink.
  static const Color _seed = Color(0xFF5B4B8A);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}

/// Colours associated with each SRS category, used for chips and the character
/// banners shown during lessons and reviews.
class SrsColors {
  const SrsColors._();

  static const Color apprentice = Color(0xFFDD0093);
  static const Color guru = Color(0xFF882D9E);
  static const Color master = Color(0xFF294DDB);
  static const Color enlightened = Color(0xFF0093DD);
  static const Color burned = Color(0xFF434343);

  static const Color kanji = Color(0xFFDD0093);
  static const Color vocabulary = Color(0xFF9D34DA);
}
