import 'package:material_ui/material_ui.dart';

/// Warm palette, away from the usual clinic blue.
abstract final class AppTheme {
  static const _seed = Color(0xFFB4532A);
  static const _background = Color(0xFFFBF6F1);

  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
    scaffoldBackgroundColor: _background,
    appBarTheme: const AppBarTheme(backgroundColor: _background),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    ),
    cardTheme: const CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.only(bottom: 8),
    ),
  );
}
