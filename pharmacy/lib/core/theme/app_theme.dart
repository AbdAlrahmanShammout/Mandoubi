import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_fonts.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';

/// Light theme for the pharmacy app. Text styles stay on the phone scale.
abstract final class AppTheme {
  static ThemeData light() {
    const textTheme = TextTheme(
      headlineMedium: AppTypeScale.signInHeadlineStyle,
      titleLarge: AppTypeScale.pageTitleStyle,
      titleMedium: AppTypeScale.sectionTitleStyle,
      titleSmall: AppTypeScale.productTitleStyle,
      bodyLarge: AppTypeScale.bodyStyle,
      bodyMedium: AppTypeScale.bodyStyle,
      bodySmall: AppTypeScale.captionStyle,
      labelLarge: AppTypeScale.buttonStyle,
      labelMedium: AppTypeScale.labelStyle,
      labelSmall: AppTypeScale.navLabelStyle,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppFonts.body,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.primaryDark,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.danger,
      ),
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      visualDensity: VisualDensity.compact,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          textStyle: AppTypeScale.buttonStyle,
          shape: const RoundedRectangleBorder(),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          textStyle: AppTypeScale.buttonStyle,
          shape: const RoundedRectangleBorder(),
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        constraints: BoxConstraints(minHeight: AppSpacing.fieldHeight),
        hintStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: AppTypeScale.field,
          color: AppColors.textSecondary,
        ),
        labelStyle: AppTypeScale.labelStyle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}
