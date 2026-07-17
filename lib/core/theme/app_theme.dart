import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.amber,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      primaryColor: AppColors.amber,
      cardColor: AppColors.cardLight,
      scaffoldBackgroundColor: AppColors.parchment,
      textTheme: _textTheme(Brightness.light),
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.amberLight,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      primaryColor: AppColors.amberLight,
      cardColor: AppColors.cardDark,
      scaffoldBackgroundColor: AppColors.parchmentDark,
      textTheme: _textTheme(Brightness.dark),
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
