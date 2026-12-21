import 'package:material_ui/material_ui.dart';

/// Colors from the logo.
abstract final class AppColors {
  static const teal = Color(0xFF185F62);
  static const tealDeep = Color(0xFF0F4446);
  static const orange = Color(0xFFD3702D);
  static const peach = Color(0xFFED9C58);
  static const cream = Color(0xFFFBF5E8);
  static const sand = Color(0xFFF3E7D3); // soft fills on cream
  static const line = Color(0xFFE8DAC2); // warm borders instead of grey shadows
  static const ink = Color(0xFF22302F); // text
  static const inkSoft = Color(0xFF5E6B69); // secondary text
  static const white = Color(0xFFFFFFFF);
  static const peachSoft = Color(0xFFFCE8D6); // warm highlight blocks
  static const danger = Color(0xFFB3412E); // out of stock, expired

  /// Colors used for people (avatars), in the logo order.
  static const people = [teal, orange, peach];
}

/// Corner radii by level: page blocks > cards > controls.
abstract final class AppRadius {
  static const block = 28.0;
  static const card = 20.0;
  static const control = 14.0;
}

/// Shadows tinted with the brand teal (never plain grey).
abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x120F4446), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A0F4446), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const raised = [
    BoxShadow(color: Color(0x290F4446), blurRadius: 18, offset: Offset(0, 6)),
  ];
}

abstract final class AppTheme {
  static const _font = 'Nunito';

  static final light = _build();

  static ThemeData _build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      onPrimary: AppColors.white,
      secondary: AppColors.orange,
      onSecondary: AppColors.white,
      tertiary: AppColors.peach,
      surface: AppColors.cream,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkSoft,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
    );

    // Type scale: one family (Nunito), weight does the hierarchy.
    const text = TextTheme(
      displaySmall: TextStyle(
        fontSize: 34,
        height: 1.1,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 1.2,
        fontWeight: FontWeight.w800,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        fontSize: 15,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: TextStyle(
        fontSize: 15,
        height: 1.45,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: TextStyle(
        fontSize: 13,
        height: 1.4,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
      labelMedium: TextStyle(
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: TextStyle(
        fontSize: 12,
        height: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );

    return ThemeData(
      colorScheme: scheme,
      fontFamily: _font,
      textTheme: text.apply(
        fontFamily: _font,
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      scaffoldBackgroundColor: AppColors.cream,
      // Warm, teal-tinted touch feedback instead of the default grey.
      splashColor: AppColors.teal.withValues(alpha: 0.08),
      highlightColor: AppColors.teal.withValues(alpha: 0.05),
      hoverColor: AppColors.teal.withValues(alpha: 0.03),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: _font,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: const TextStyle(
          color: AppColors.inkSoft,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          color: AppColors.teal,
          fontWeight: FontWeight.w700,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          borderSide: const BorderSide(color: AppColors.teal, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: controlShape,
          textStyle: const TextStyle(
            fontFamily: _font,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: controlShape,
          side: const BorderSide(color: AppColors.line, width: 1.5),
          foregroundColor: AppColors.teal,
          textStyle: const TextStyle(
            fontFamily: _font,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.teal,
          textStyle: const TextStyle(
            fontFamily: _font,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.sand,
        side: BorderSide.none,
        shape: StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: _font,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        padding: EdgeInsets.symmetric(horizontal: 4),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.tealDeep,
        contentTextStyle: const TextStyle(
          fontFamily: _font,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.block),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0x660F4446),
        showDragHandle: true,
        dragHandleColor: AppColors.line,
        constraints: BoxConstraints(maxWidth: 560),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.block),
          ),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        headerForegroundColor: AppColors.ink,
        dividerColor: AppColors.line,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.block),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.cream,
        hourMinuteColor: AppColors.white,
        dialBackgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.block),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(50)),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.teal
                : AppColors.white,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.white
                : AppColors.ink,
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: _font, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.orange,
        foregroundColor: AppColors.white,
        extendedTextStyle: const TextStyle(
          fontFamily: _font,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
        shape: const StadiumBorder(),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.teal,
      ),
    );
  }
}
