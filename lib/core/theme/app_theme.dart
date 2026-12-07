import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:nineach/core/navigation/app_navigation.dart';

/// Soft, airy marketplace palette: white surfaces, pale grey fields,
/// a green accent for selection/favourites and green primary actions.
abstract class AppColors {
  static const ink = Color(0xFF0B1A14),
      // Brand accent: selection, favourites, links, my chat bubbles.
      accent = Color(
        0xFF0E9F6E,
      ),
      accentDark = Color(0xFF047857),
      accentSoft = Color(0xFFE7F6EF),
      // Primary call-to-action buttons.
      green = Color(
        0xFF0E9F6E,
      ),
      greenDark = Color(0xFF047857),
      field = Color(0xFFF2FAF6),
      line = Color(0xFFE4EBE8),
      surface = Color(0xFFFFFFFF),
      canvas = Color(0xFFF6F8F7),
      muted = Color(0xFF76867F),
      body = Color(0xFF33433C),
      star = accent,
      // Profile redesign tokens.
      deep = Color(
        0xFF043D2B,
      ),
      amber = Color(0xFFF6A609),
      amberSoft = Color(0xFFFFF4DC),
      danger = Color(0xFFE8505B),
      track = Color(0xFFEDF1EF),
      online = Color(0xFF20C785),
      // Pastel tile backgrounds for product cards.
      tileGreen = Color(
        0xFFD9EBD3,
      ),
      tileGrey = Color(0xFFECEDEF),
      tileLilac = Color(0xFFE3E6F7),
      tilePeach = Color(0xFFF9E6D6),
      tileBlue = Color(0xFFDCEBF5);

  static Color tileFor(String seed) {
    const tiles = [tileGreen, tileGrey, tileLilac, tilePeach, tileBlue];
    return tiles[seed.codeUnits.fold<int>(0, (a, b) => a + b) % tiles.length];
  }
}

abstract class AppTheme {
  static ThemeData light() =>
      _theme(Brightness.light, AppColors.surface, AppColors.ink);
  static ThemeData dark() =>
      _theme(Brightness.dark, const Color(0xFF17181C), const Color(0xFFF4F4F6));

  static ThemeData _theme(Brightness brightness, Color surface, Color text) {
    final light = brightness == Brightness.light;
    final fill = light ? AppColors.field : const Color(0xFF24262C);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: brightness,
      primary: AppColors.accent,
      onPrimary: Colors.white,
      secondary: AppColors.green,
      onSecondary: Colors.white,
      surface: surface,
      onSurface: text,
    );
    final radius = BorderRadius.circular(14);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: light ? AppColors.canvas : surface,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SoftSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: SoftSlidePageTransitionsBuilder(),
          TargetPlatform.windows: SoftSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: SoftSlidePageTransitionsBuilder(),
          TargetPlatform.linux: SoftSlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: SoftSlidePageTransitionsBuilder(),
        },
      ),
      textTheme:
          GoogleFonts.plusJakartaSansTextTheme(
                ThemeData(brightness: brightness).textTheme,
              )
              .apply(bodyColor: text, displayColor: text)
              .copyWith(
                headlineSmall: const TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
                titleLarge: const TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        hintStyle: const TextStyle(color: AppColors.muted),
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      cardTheme: CardThemeData(
        color: light ? AppColors.surface : const Color(0xFF24262C),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: light ? AppColors.line : Colors.white10),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: fill,
        selectedColor: AppColors.accentSoft,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: TextStyle(color: text, fontWeight: FontWeight.w600),
        checkmarkColor: AppColors.accent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(48, 52),
          side: BorderSide(color: text.withValues(alpha: 0.12)),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.accentDark),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: light ? AppColors.line : Colors.white12,
        space: 1,
        thickness: 1,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    );
  }
}
