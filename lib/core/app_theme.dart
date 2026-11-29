import 'package:flutter/material.dart';

abstract class AppColors {
  static const ink = Color(0xFF171716),
      orange = Color(0xFFFF6B35),
      orangeSoft = Color(0xFFFFD7C9),
      cream = Color(0xFFF4F2ED),
      surface = Color(0xFFFFFEFC),
      amber = Color(0xFFF5C84C),
      muted = Color(0xFF6F6B65);
}

abstract class AppTheme {
  static ThemeData light() => _theme(
    Brightness.light,
    AppColors.cream,
    AppColors.ink,
    AppColors.orange,
  );
  static ThemeData dark() => _theme(
    Brightness.dark,
    const Color(0xFF181716),
    const Color(0xFFF8F6F1),
    AppColors.orange,
  );
  static ThemeData _theme(
    Brightness brightness,
    Color surface,
    Color text,
    Color primary,
  ) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
      onSurface: text,
      secondary: AppColors.amber,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
      textTheme: ThemeData(brightness: brightness).textTheme
          .apply(fontFamily: 'sans-serif', bodyColor: text, displayColor: text)
          .copyWith(
            headlineSmall: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
            titleLarge: const TextStyle(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? AppColors.surface
            : const Color(0xFF282624),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      cardTheme: CardThemeData(
        color: brightness == Brightness.light
            ? AppColors.surface
            : const Color(0xFF282624),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(48, 52),
          side: BorderSide(color: text.withValues(alpha: 0.16)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
