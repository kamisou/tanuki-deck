import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../srs/srs_stage.dart';

/// Central app theming.
///
/// The design language is intentionally dark, layered and card-based — closer
/// to an Apple aesthetic than stock Material. A single warm **copper** — the
/// Tanuki's own colour — is the brand accent used for primary actions and
/// generic highlights, while spaced-repetition **stages** each carry a
/// signature colour (see [srsCategoryColor]) so progress reads as colour
/// throughout the app.
class AppTheme {
  const AppTheme._();

  /// Brand accent — the warm copper of the Tanuki mascot, used for primary
  /// actions, the hero card and generic highlights.
  static const Color brand = Color(0xFFCC7A4F);
  static const Color brandPressed = Color(0xFFB86A42);

  /// The Tanuki's dark fur tone — used for brand chips on copper surfaces.
  static const Color brandInk = Color(0xFF2A211B);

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

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: brand,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF3A2618),
      onPrimaryContainer: Color(0xFFFAE2D1),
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
    // Hanken Grotesk is the UI typeface from the design mocks. CJK learning
    // glyphs fall back to [japaneseTextStyle] (Zen Kaku Gothic New).
    final hanken = GoogleFonts.hankenGroteskTextTheme(base);
    // Tighten tracking on large, bold type for a crisp, modern feel.
    return hanken.copyWith(
      displayLarge: hanken.displayLarge
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1.0),
      displayMedium: hanken.displayMedium
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
      displaySmall: hanken.displaySmall
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineLarge: hanken.headlineLarge
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
      headlineMedium: hanken.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: hanken.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge: hanken.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
    );
  }
}

/// The typeface for displayed Japanese characters — Zen Kaku Gothic New, the
/// CJK face from the design mocks. Use for kanji / vocabulary glyphs so they
/// render with consistent, rounded strokes regardless of the platform font.
TextStyle japaneseTextStyle({
  required double fontSize,
  Color? color,
  FontWeight fontWeight = FontWeight.w500,
  double height = 1,
  List<Shadow>? shadows,
}) {
  return GoogleFonts.zenKakuGothicNew(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight,
    height: height,
    shadows: shadows,
  );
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
LinearGradient levelGradient(int level) => colorGradient(levelColor(level));

/// A subtle diagonal gradient derived from any [c], for flashy filled surfaces.
LinearGradient colorGradient(Color c) {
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

/// Signature colours for each spaced-repetition stage grouping. These are the
/// colours learners come to read as "how well do I know this" — used on the
/// Levels grid tiles, the collection breakdown bar and review cards.
Color srsCategoryColor(SrsCategory category) => switch (category) {
      SrsCategory.apprentice => const Color(0xFF35C46B), // green
      SrsCategory.guru => const Color(0xFF3B9DFF), // blue
      SrsCategory.master => const Color(0xFFA063F0), // purple
      SrsCategory.enlightened => const Color(0xFFF2A93B), // amber
      SrsCategory.burned => const Color(0xFFFF5A4F), // red
    };

/// Human label for an SRS category (used by legends).
String srsCategoryLabel(SrsCategory category) => switch (category) {
      SrsCategory.apprentice => 'Apprentice',
      SrsCategory.guru => 'Guru',
      SrsCategory.master => 'Master',
      SrsCategory.enlightened => 'Enlightened',
      SrsCategory.burned => 'Burned',
    };

/// The categories in progression order, for legends and stacked bars.
const List<SrsCategory> kSrsCategoryOrder = [
  SrsCategory.apprentice,
  SrsCategory.guru,
  SrsCategory.master,
  SrsCategory.enlightened,
  SrsCategory.burned,
];

/// Refined success/error accents for review feedback.
class FeedbackColors {
  const FeedbackColors._();

  static const Color correct = Color(0xFF34D399);
  static const Color incorrect = Color(0xFFFF6B61);
}
