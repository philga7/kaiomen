import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final parchment = dark ? AppColors.parchmentDark : AppColors.parchment;
    final surface = dark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final card = dark ? AppColors.cardDark : AppColors.cardLight;
    final primary = dark ? AppColors.amberLight : AppColors.amber;
    final onSurface = dark ? AppColors.parchment : AppColors.textPrimary;
    final onSurfaceVariant = dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: AppColors.surfaceLight,
          surface: surface,
          onSurface: onSurface,
          onSurfaceVariant: onSurfaceVariant,
          outline: card,
        );

    final focus = AppColors.amber.withValues(alpha: 0.32);
    final focusStyle = ButtonStyle(
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return focus;
        return null;
      }),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      primaryColor: primary,
      focusColor: focus,
      hoverColor: AppColors.amber.withValues(alpha: 0.08),
      cardColor: card,
      scaffoldBackgroundColor: parchment,
      textTheme: _textTheme(brightness),
      filledButtonTheme: FilledButtonThemeData(style: focusStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: focusStyle),
      textButtonTheme: TextButtonThemeData(style: focusStyle),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(focusColor: focus),
      ),
    );
  }

  static TextTheme _textTheme(Brightness brightness) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
    ).textTheme;

    TextStyle lora(TextStyle? style) => GoogleFonts.lora(textStyle: style);
    TextStyle inter(TextStyle? style) => GoogleFonts.inter(textStyle: style);

    return base.copyWith(
      displayLarge: lora(base.displayLarge),
      displayMedium: lora(base.displayMedium),
      displaySmall: lora(base.displaySmall),
      headlineLarge: lora(base.headlineLarge),
      headlineMedium: lora(base.headlineMedium),
      headlineSmall: lora(base.headlineSmall),
      bodyLarge: inter(base.bodyLarge),
      bodyMedium: inter(base.bodyMedium),
      bodySmall: inter(base.bodySmall),
      labelLarge: inter(base.labelLarge),
      labelMedium: inter(base.labelMedium),
      labelSmall: inter(base.labelSmall),
      titleLarge: inter(base.titleLarge),
      titleMedium: inter(base.titleMedium),
      titleSmall: inter(base.titleSmall),
    );
  }
}
