import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class TaqmColors {
  // Calm Editorial Palette (Part 5)
  static const Color warmOffWhite = Color(0xFFF5F4F0);
  static const Color softWhite = Color(0xFFFFFFFF);
  static const Color lightStone = Color(0xFFE9E7E2);
  static const Color charcoal = Color(0xFF30343B);
  static const Color mutedSlate = Color(0xFF748091);
  static const Color softBlueAccent = Color(0xFF8999AC);

  // Subtle Semantic Tones (Restrained, never neon or oversaturated)
  static const Color sagePositive = Color(0xFF5D7A67);
  static const Color warmSandAmber = Color(0xFF9E7B4F);
  static const Color mutedTerracotta = Color(0xFFA85B52);

  // Dark Slate Counterpart
  static const Color nightCanvas = Color(0xFF15181D);
  static const Color nightSurface = Color(0xFF1E2229);
  static const Color nightStone = Color(0xFF282D36);
  static const Color nightBorder = Color(0xFF323844);
  static const Color nightText = Color(0xFFF2F1ED);
  static const Color nightMuted = Color(0xFF9BA5B4);
}

class TaqmTheme {
  /// Computes a restrained, accessible tint from closet colors while preserving calm editorial balance.
  static Color computeAdaptiveAccent(List<String> hexColors) {
    if (hexColors.isEmpty) return TaqmColors.softBlueAccent;

    final parsed = <Color>[];
    for (final raw in hexColors) {
      final clean = raw.replaceAll('#', '').trim();
      if (clean.length == 6) {
        final val = int.tryParse('FF$clean', radix: 16);
        if (val != null) parsed.add(Color(val));
      }
    }
    if (parsed.isEmpty) return TaqmColors.softBlueAccent;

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
    final subtleTint = adaptiveAccent != null
        ? Color.lerp(TaqmColors.softBlueAccent, adaptiveAccent, 0.12)!
        : TaqmColors.softBlueAccent;

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: TaqmColors.charcoal,
        onPrimary: TaqmColors.softWhite,
        primaryContainer: TaqmColors.lightStone,
        onPrimaryContainer: TaqmColors.charcoal,
        secondary: subtleTint,
        onSecondary: TaqmColors.softWhite,
        secondaryContainer: TaqmColors.lightStone,
        onSecondaryContainer: TaqmColors.charcoal,
        tertiary: TaqmColors.softBlueAccent,
        onTertiary: TaqmColors.softWhite,
        error: TaqmColors.mutedTerracotta,
        onError: TaqmColors.softWhite,
        surface: TaqmColors.softWhite,
        onSurface: TaqmColors.charcoal,
        onSurfaceVariant: TaqmColors.mutedSlate,
        outline: const Color(0xFFDCD9D2),
        outlineVariant: TaqmColors.lightStone,
      ),
      scaffoldBackgroundColor: TaqmColors.warmOffWhite,
    );

    return _applyTypographyAndComponents(base, isDark: false);
  }

  static ThemeData dark({Color? adaptiveAccent}) {
    final subtleTint = adaptiveAccent != null
        ? Color.lerp(TaqmColors.softBlueAccent, adaptiveAccent, 0.14)!
        : TaqmColors.softBlueAccent;

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: TaqmColors.nightText,
        onPrimary: TaqmColors.nightCanvas,
        primaryContainer: TaqmColors.nightStone,
        onPrimaryContainer: TaqmColors.nightText,
        secondary: subtleTint,
        onSecondary: TaqmColors.nightCanvas,
        secondaryContainer: TaqmColors.nightStone,
        onSecondaryContainer: TaqmColors.nightText,
        tertiary: TaqmColors.softBlueAccent,
        onTertiary: TaqmColors.nightCanvas,
        error: const Color(0xFFD98880),
        onError: TaqmColors.nightCanvas,
        surface: TaqmColors.nightSurface,
        onSurface: TaqmColors.nightText,
        onSurfaceVariant: TaqmColors.nightMuted,
        outline: TaqmColors.nightBorder,
        outlineVariant: TaqmColors.nightStone,
      ),
      scaffoldBackgroundColor: TaqmColors.nightCanvas,
    );

    return _applyTypographyAndComponents(base, isDark: true);
  }

  static ThemeData _applyTypographyAndComponents(ThemeData base, {required bool isDark}) {
    final textTheme = GoogleFonts.ibmPlexSansArabicTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.ibmPlexSansArabic(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.3,
        color: base.colorScheme.onSurface,
      ),
      headlineMedium: GoogleFonts.ibmPlexSansArabic(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.32,
        letterSpacing: -0.2,
        color: base.colorScheme.onSurface,
      ),
      titleMedium: GoogleFonts.ibmPlexSansArabic(
        fontSize: 15,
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
      dividerTheme: DividerThemeData(
        color: base.colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? TaqmColors.nightCanvas : TaqmColors.warmOffWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: base.colorScheme.onSurface,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: base.colorScheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: base.colorScheme.outlineVariant, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? TaqmColors.nightStone : TaqmColors.lightStone.withValues(alpha: 0.65),
        selectedColor: base.colorScheme.primary,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: textTheme.labelMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? TaqmColors.nightSurface : TaqmColors.softWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: base.colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: base.colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: TaqmColors.softBlueAccent, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: base.colorScheme.outline),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: base.colorScheme.primary,
        foregroundColor: base.colorScheme.onPrimary,
        elevation: 1.5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: base.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: base.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: base.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: TaqmColors.softBlueAccent.withValues(alpha: isDark ? 0.22 : 0.16),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? base.colorScheme.onSurface : base.colorScheme.onSurfaceVariant,
            size: 23,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: selected ? base.colorScheme.onSurface : base.colorScheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        height: 68,
      ),
    );
  }
}
