import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'ledger_text.dart';

abstract final class AppTheme {
  AppTheme._();

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final parchment = dark ? AppColors.parchmentDark : AppColors.parchment;
    final surface = dark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final card = dark ? AppColors.cardDark : AppColors.cardLight;
    final rule = dark ? AppColors.ruleDark : AppColors.rule;
    final primary = dark ? AppColors.amberLight : AppColors.amber;
    final amberInk = dark ? AppColors.amberLight : AppColors.amberInk;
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
          outline: rule,
        );

    final focus = AppColors.amber.withValues(alpha: 0.32);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    final ruleSide = BorderSide(color: rule);

    ButtonStyle flat({BorderSide? side, Color? foreground}) => ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      shape: WidgetStatePropertyAll(controlShape),
      side: side == null ? null : WidgetStatePropertyAll(side),
      // Disabled resolves to null so the Material default (onSurface at 38%)
      // still marks a disabled button.
      foregroundColor: foreground == null
          ? null
          : WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.disabled) ? null : foreground,
            ),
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
      dividerColor: rule,
      dividerTheme: DividerThemeData(color: rule, thickness: 1, space: 1),
      scaffoldBackgroundColor: parchment,
      textTheme: _textTheme(brightness),
      extensions: [LedgerText.build(color: onSurfaceVariant)],
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.panel),
          side: ruleSide,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: flat()),
      elevatedButtonTheme: ElevatedButtonThemeData(style: flat()),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: flat(side: ruleSide, foreground: amberInk),
      ),
      textButtonTheme: TextButtonThemeData(style: flat(foreground: amberInk)),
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
    TextStyle geist(TextStyle? style) => GoogleFonts.geist(textStyle: style);

    return base.copyWith(
      displayLarge: lora(base.displayLarge),
      displayMedium: lora(base.displayMedium),
      displaySmall: lora(base.displaySmall),
      headlineLarge: lora(base.headlineLarge),
      headlineMedium: lora(base.headlineMedium),
      headlineSmall: lora(base.headlineSmall),
      bodyLarge: geist(base.bodyLarge),
      bodyMedium: geist(base.bodyMedium),
      bodySmall: geist(base.bodySmall),
      labelLarge: geist(base.labelLarge),
      labelMedium: geist(base.labelMedium),
      labelSmall: geist(base.labelSmall),
      titleLarge: geist(base.titleLarge),
      titleMedium: geist(base.titleMedium),
      titleSmall: geist(base.titleSmall),
    );
  }
}
