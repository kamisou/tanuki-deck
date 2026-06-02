import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../srs/srs_stage.dart';

/// Central app theming.
///
/// The design language is intentionally dark, layered and card-based — closer
/// to an Apple aesthetic than stock Material. A single warm **red** is the
/// brand accent used for generic highlights and primary actions, while each
/// learning **level** carries its own signature colour (see [levelColor]) so
/// progress reads as colour throughout the app.
class AppTheme {
  const AppTheme._();

  /// Brand accent — a warm, slightly desaturated red used for primary actions
  /// and generic highlights that aren't tied to a specific level.
  static const Color brand = Color(0xFFFF453A);
  static const Color brandPressed = Color(0xFFE03A30);

  // Layered near-black surfaces, lightest-on-darkest. Cards sit a step above
  // the scaffold; nested chrome a step above that.
  static const Color _bg = Color(0xFF0B0B0F);
  static const Color _surface = Color(0xFF0B0B0F);
  static const Color _card = Color(0xFF17171C);
  static const Color _cardHigh = Color(0xFF202027);
  static const Color _cardHighest = Color(0xFF2A2A32);
  static const Color _outline = Color(0xFF34343C);

  static const Color _onSurface = Color(0xFFF3F3F6);
  static const Color _onSurfaceVariant = Color(0xFF9A9AA6);

  static ThemeData light() => dark();
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: brand,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF3A1716),
      onPrimaryContainer: Color(0xFFFFD9D6),
      secondary: Color(0xFF7C73F0),
      onSecondary: Colors.white,
      tertiary: Color(0xFF34C9A3),
      onTertiary: Color(0xFF06231C),
      surface: _surface,
      onSurface: _onSurface,
      onSurfaceVariant: _onSurfaceVariant,
      surfaceContainerLowest: Color(0xFF101015),
      surfaceContainerLow: _card,
      surfaceContainer: _card,
      surfaceContainerHigh: _cardHigh,
      surfaceContainerHighest: _cardHighest,
      outline: _outline,
      outlineVariant: Color(0xFF26262C),
      error: Color(0xFFFF6B61),
    );

    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
    final textTheme = _textTheme(base.textTheme);

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: _bg,
      canvasColor: _bg,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: _card,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _cardHigh,
          disabledForegroundColor: _onSurfaceVariant,
          minimumSize: const Size.fromHeight(54),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _onSurface,
          minimumSize: const Size.fromHeight(54),
          side: const BorderSide(color: _outline),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: brand),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _cardHighest,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: _onSurface),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _card,
        hintStyle: textTheme.bodyLarge?.copyWith(color: _onSurfaceVariant),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: brand, width: 2),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF26262C),
        thickness: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: brand,
        linearTrackColor: _cardHigh,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    final inter = GoogleFonts.interTextTheme(base);
    // Tighten tracking on large, bold type for a crisp, modern feel.
    return inter.copyWith(
      displayLarge: inter.displayLarge
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -1.0),
      displayMedium: inter.displayMedium
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.8),
      headlineLarge: inter.headlineLarge
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.6),
      headlineMedium: inter.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      headlineSmall: inter.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: inter.titleLarge
          ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.3),
    );
  }
}

/// Per-level signature colours. Levels cycle through a curated, modern palette
/// so that learners come to associate each level with a colour. Use
/// [levelColor] / [levelGradient] rather than indexing this directly.
const List<Color> _levelPalette = [
  Color(0xFF34C9A3), // teal
  Color(0xFF3B9DFF), // blue
  Color(0xFF7C73F0), // indigo
  Color(0xFFC16BF0), // orchid
  Color(0xFFFF6FA5), // pink
  Color(0xFFFF9F45), // orange
  Color(0xFFF5C84B), // amber
  Color(0xFF5BD96A), // green
];

/// The signature colour for a 1-based [level]. Cycles through the palette for
/// levels beyond its length so every level always has a stable colour.
Color levelColor(int level) {
  final index = (level - 1) % _levelPalette.length;
  return _levelPalette[index.clamp(0, _levelPalette.length - 1)];
}

/// A subtle vertical gradient derived from a level's colour, for banners/heroes.
LinearGradient levelGradient(int level) {
  final c = levelColor(level);
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.lerp(c, Colors.white, 0.12)!,
      c,
      Color.lerp(c, Colors.black, 0.22)!,
    ],
  );
}

/// Colours associated with each SRS category, used for stage chips. Tuned to
/// read clearly on the dark surfaces.
class SrsColors {
  const SrsColors._();

  static const Color apprentice = Color(0xFFFF5DA2);
  static const Color guru = Color(0xFFA06BE8);
  static const Color master = Color(0xFF4D8DFF);
  static const Color enlightened = Color(0xFF34C5E0);
  static const Color burned = Color(0xFF8A8A93);
}

/// Refined success/error accents for review feedback.
class FeedbackColors {
  const FeedbackColors._();

  static const Color correct = Color(0xFF34D399);
  static const Color incorrect = Color(0xFFFF6B61);
}

Color srsCategoryColor(SrsCategory category) => switch (category) {
      SrsCategory.apprentice => SrsColors.apprentice,
      SrsCategory.guru => SrsColors.guru,
      SrsCategory.master => SrsColors.master,
      SrsCategory.enlightened => SrsColors.enlightened,
      SrsCategory.burned => SrsColors.burned,
    };
