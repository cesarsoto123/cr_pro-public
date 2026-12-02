import 'package:flutter/material.dart';

import 'design/app_colors.dart';
import 'design/app_spacing.dart';
import 'design/app_typography.dart';

abstract final class AppTheme {
  static const Color _seed = Color(0xFF2563EB);

  /// Dark-only theme for the redesigned CRpro experience.
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.dark(
      primary: AppColors.sky,
      onPrimary: const Color(0xFF06101A),
      secondary: AppColors.violet,
      onSecondary: const Color(0xFF06101A),
      tertiary: AppColors.record,
      onTertiary: const Color(0xFF06101A),
      surface: AppColors.surface,
      onSurface: AppColors.text,
      surfaceContainerHighest: AppColors.surfaceHigh,
      onSurfaceVariant: AppColors.textSecondary,
      error: AppColors.error,
      onError: const Color(0xFF2A0505),
      outline: AppColors.borderStrong,
      outlineVariant: AppColors.border,
      inverseSurface: AppColors.text,
      onInverseSurface: AppColors.bg,
      inversePrimary: AppColors.violet,
    ),
    textTheme: AppTypography.textTheme,
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: AppColors.text, size: 22),
      actionsIconTheme: IconThemeData(color: AppColors.text, size: 22),
      titleTextStyle: TextStyle(
        fontFamily: AppTypography.displayFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        fontVariations: [FontVariation('wght', 700)],
        color: AppColors.text,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(
        fontFamily: AppTypography.textFamily,
        fontSize: 16,
        color: AppColors.textTertiary,
      ),
      labelStyle: const TextStyle(
        fontFamily: AppTypography.textFamily,
        fontSize: 14,
        color: AppColors.textSecondary,
      ),
      floatingLabelStyle: const TextStyle(
        fontFamily: AppTypography.textFamily,
        fontSize: 12,
        color: AppColors.sky,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: const BorderSide(color: AppColors.sky, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: AppTypography.secondary.copyWith(color: AppColors.text),
      actionTextColor: AppColors.sky,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.bgElevated,
      modalBackgroundColor: AppColors.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
      ),
    ),
    dividerColor: AppColors.border,
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
  );

  /// Previous Material theme, kept for legacy surfaces (coach) until the
  /// redesign reaches them.
  static ThemeData get legacyLight => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: _seed),
  );

  /// Backwards-compatible alias for [legacyLight].
  static ThemeData get light => legacyLight;
}
