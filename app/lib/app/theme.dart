import 'package:material_ui/material_ui.dart';

/// Warm palette, away from the usual clinic blue.
abstract final class AppTheme {
  static const _seed = Color(0xFFB4532A);

  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
    scaffoldBackgroundColor: const Color(0xFFFBF6F1),
  );
}
