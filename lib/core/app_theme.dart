import 'package:flutter/material.dart';

abstract class AppColors {
  static const forest = Color(0xFF193D30),
      lime = Color(0xFFC9EE65),
      cream = Color(0xFFF8F7F2),
      ink = Color(0xFF18201C),
      amber = Color(0xFFF3B76A),
      muted = Color(0xFF69756D);
}

abstract class AppTheme {
  static ThemeData light() => _theme(
    Brightness.light,
    AppColors.cream,
    AppColors.ink,
    AppColors.forest,
  );
  static ThemeData dark() => _theme(
    Brightness.dark,
    const Color(0xFF111713),
    const Color(0xFFF1F3ED),
    AppColors.lime,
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
          .apply(fontFamily: 'sans-serif', bodyColor: text, displayColor: text),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF1A241E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
