import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class TaqmColors {
  static const Color forestDeep = Color(0xFF163621);
  static const Color forestShadow = Color(0xFF0E2416);
  static const Color tailorGreen = Color(0xFF2D5836);
  static const Color sageThread = Color(0xFF7B9F63);
  static const Color oliveStitch = Color(0xFF4E744C);

  static const Color warmLinen = Color(0xFFF6F0E0);
  static const Color parchmentCream = Color(0xFFFFFDF7);
  static const Color sandPattern = Color(0xFFEAE1CC);
  static const Color draftingBorder = Color(0xFFC8BEA5);

  static const Color charcoalInk = Color(0xFF16211A);
  static const Color slateThread = Color(0xFF4F5D53);

  static const Color nightFelt = Color(0xFF0D1912);
  static const Color elevatedCloth = Color(0xFF15261C);
  static const Color chalkboard = Color(0xFF1E3527);
  static const Color darkSeam = Color(0xFF2E4A39);
  static const Color luminousSage = Color(0xFF8FB577);
  static const Color linenInk = Color(0xFFF4EFE0);
  static const Color mutedSage = Color(0xFFA5B5A9);

  static const Color brassPin = Color(0xFFB88A44);
  static const Color terracottaChalk = Color(0xFFC26B4A);
  static const Color crimsonThread = Color(0xFFB83B3B);
}

class TaqmTheme {
  /// Extracts an accessible accent tint from the user's closet hex palette.
  static Color computeAdaptiveAccent(List<String> hexColors) {
    if (hexColors.isEmpty) return TaqmColors.tailorGreen;

    final parsed = <Color>[];
    for (final raw in hexColors) {
      final clean = raw.replaceAll('#', '').trim();
      if (clean.length == 6) {
        final val = int.tryParse('FF$clean', radix: 16);
        if (val != null) parsed.add(Color(val));
      }
    }
    if (parsed.isEmpty) return TaqmColors.tailorGreen;

    // Prefer chromatic pieces if >= 2 exist; otherwise return refined neutral tint.
    final chromatic = parsed.where((c) {
      final hsl = HSLColor.fromColor(c);
      return hsl.saturation > 0.18 && hsl.lightness > 0.12 && hsl.lightness < 0.88;
    }).toList();

    final source = chromatic.length >= 2 ? chromatic : parsed;
    double r = 0, g = 0, b = 0;
    for (final c in source) {
      r += c.r;
      g += c.g;
      b += c.b;
    }
    final avg = Color.from(
      alpha: 1.0,
      red: r / source.length,
      green: g / source.length,
      blue: b / source.length,
    );

    final hsl = HSLColor.fromColor(avg);
    return hsl
        .withSaturation(hsl.saturation.clamp(0.10, 0.45))
        .withLightness(hsl.lightness.clamp(0.24, 0.42))
        .toColor();
  }

  static ThemeData light({Color? adaptiveAccent}) {
    final accent = adaptiveAccent ?? TaqmColors.forestDeep;
    final bgTint = Color.lerp(TaqmColors.warmLinen, accent, 0.05)!;
    final cardTint = Color.lerp(TaqmColors.parchmentCream, accent, 0.03)!;

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: TaqmColors.forestDeep,
        onPrimary: TaqmColors.warmLinen,
        primaryContainer: Color.lerp(TaqmColors.sandPattern, accent, 0.14)!,
        onPrimaryContainer: TaqmColors.charcoalInk,
        secondary: TaqmColors.oliveStitch,
        onSecondary: TaqmColors.parchmentCream,
        secondaryContainer: TaqmColors.sandPattern,
        onSecondaryContainer: TaqmColors.charcoalInk,
        tertiary: TaqmColors.brassPin,
        onTertiary: TaqmColors.parchmentCream,
        error: TaqmColors.crimsonThread,
        onError: TaqmColors.parchmentCream,
        surface: cardTint,
        onSurface: TaqmColors.charcoalInk,
        onSurfaceVariant: TaqmColors.slateThread,
        outline: TaqmColors.draftingBorder,
        outlineVariant: TaqmColors.sandPattern,
      ),
      scaffoldBackgroundColor: bgTint,
    );

    return _applyTypographyAndComponents(base, isDark: false);
  }

  static ThemeData dark({Color? adaptiveAccent}) {
    final accent = adaptiveAccent ?? TaqmColors.sageThread;
    final bgTint = Color.lerp(TaqmColors.nightFelt, accent, 0.06)!;
    final cardTint = Color.lerp(TaqmColors.elevatedCloth, accent, 0.06)!;

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: TaqmColors.luminousSage,
        onPrimary: TaqmColors.nightFelt,
        primaryContainer: TaqmColors.chalkboard,
        onPrimaryContainer: TaqmColors.linenInk,
        secondary: const Color(0xFFD9CEB2),
        onSecondary: TaqmColors.nightFelt,
        secondaryContainer: TaqmColors.chalkboard,
        onSecondaryContainer: TaqmColors.linenInk,
        tertiary: const Color(0xFFD4A85C),
        onTertiary: TaqmColors.nightFelt,
        error: const Color(0xFFE57373),
        onError: TaqmColors.nightFelt,
        surface: cardTint,
        onSurface: TaqmColors.linenInk,
        onSurfaceVariant: TaqmColors.mutedSage,
        outline: TaqmColors.darkSeam,
        outlineVariant: TaqmColors.chalkboard,
      ),
      scaffoldBackgroundColor: bgTint,
    );

    return _applyTypographyAndComponents(base, isDark: true);
  }

  static ThemeData _applyTypographyAndComponents(ThemeData base, {required bool isDark}) {
    final textTheme = GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.ibmPlexSansArabic(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.26,
        color: base.colorScheme.onSurface,
      ),
      headlineMedium: GoogleFonts.ibmPlexSansArabic(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.32,
        color: base.colorScheme.onSurface,
      ),
      titleMedium: GoogleFonts.ibmPlexSansArabic(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.4,
        color: base.colorScheme.onSurface,
      ),
      bodyMedium: GoogleFonts.ibmPlexSansArabic(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: base.colorScheme.onSurface,
      ),
      labelMedium: GoogleFonts.ibmPlexSansArabic(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.3,
        color: base.colorScheme.onSurfaceVariant,
      ),
      labelSmall: GoogleFonts.ibmPlexSansArabic(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: base.colorScheme.onSurfaceVariant,
      ),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: base.colorScheme.onSurface,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: base.colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: base.colorScheme.outline.withValues(alpha: 0.7)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? TaqmColors.chalkboard : TaqmColors.sandPattern.withValues(alpha: 0.65),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: base.colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: base.colorScheme.outline.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: base.colorScheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          side: BorderSide(color: base.colorScheme.outline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: base.colorScheme.surface,
        indicatorColor: base.colorScheme.primary.withValues(alpha: isDark ? 0.25 : 0.14),
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
        height: 70,
      ),
    );
  }
}
