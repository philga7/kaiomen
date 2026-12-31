import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'kindling_colors.dart';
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

    // Dark names every role: a seeded scheme paints off-palette browns, olive
    // and pale tints.
    final colorScheme = dark
        ? _darkScheme
        : ColorScheme.fromSeed(seedColor: primary).copyWith(
            primary: primary,
            onPrimary: AppColors.surfaceLight,
            surface: surface,
            onSurface: onSurface,
            onSurfaceVariant: onSurfaceVariant,
            outline: rule,
          );

    // Dark keeps the focus fill faint so text on it stays readable; a 2px
    // outline marks keyboard focus instead.
    final focus = AppColors.amber.withValues(alpha: dark ? 0.08 : 0.32);
    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    final ruleSide = BorderSide(color: rule);
    final textTheme = _textTheme(brightness);

    WidgetStateProperty<BorderSide?>? focusSide(BorderSide ring) => dark
        ? WidgetStateProperty.resolveWith(
            (states) => KindlingColors.hasKeyboardFocus(states) ? ring : null,
          )
        : null;
    final textButtonSide = focusSide(KindlingColors.focusSide);
    // Outside the amber fill, where an amber outline would not show.
    final filledButtonSide = focusSide(
      const BorderSide(
        color: AppColors.parchment,
        width: 2,
        strokeAlign: BorderSide.strokeAlignOutside,
      ),
    );

    ButtonStyle flat({
      WidgetStateProperty<BorderSide?>? side,
      Color? foreground,
    }) => ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      shape: WidgetStatePropertyAll(controlShape),
      side: side,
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
      textTheme: textTheme,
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
      filledButtonTheme: FilledButtonThemeData(
        style: flat(side: filledButtonSide),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: flat(side: filledButtonSide),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: flat(
          side: dark
              ? KindlingColors.dark.outlinedSide(light: AppColors.rule)
              : WidgetStatePropertyAll(ruleSide),
          foreground: amberInk,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: flat(side: textButtonSide, foreground: amberInk),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          focusColor: focus,
        ).copyWith(side: textButtonSide),
      ),
      timePickerTheme: dark ? _darkTimePicker(textTheme) : null,
      tooltipTheme: dark ? _darkTooltip(textTheme) : null,
      textSelectionTheme: dark
          ? TextSelectionThemeData(
              cursorColor: AppColors.amberLight,
              selectionHandleColor: AppColors.amberLight,
              selectionColor: AppColors.amber.withValues(alpha: 0.32),
            )
          : null,
    );
  }

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.amberLight,
    onPrimary: AppColors.textPrimary,
    primaryContainer: AppColors.amberWashDark,
    onPrimaryContainer: AppColors.amberLight,
    primaryFixed: AppColors.amberWashDark,
    primaryFixedDim: AppColors.amberWashDark,
    onPrimaryFixed: AppColors.amberLight,
    onPrimaryFixedVariant: AppColors.amberLight,
    secondary: AppColors.amberLight,
    onSecondary: AppColors.textPrimary,
    secondaryContainer: AppColors.amberWashDark,
    onSecondaryContainer: AppColors.amberLight,
    secondaryFixed: AppColors.amberWashDark,
    secondaryFixedDim: AppColors.amberWashDark,
    onSecondaryFixed: AppColors.amberLight,
    onSecondaryFixedVariant: AppColors.amberLight,
    tertiary: AppColors.amberLight,
    onTertiary: AppColors.textPrimary,
    tertiaryContainer: AppColors.amberWashDark,
    onTertiaryContainer: AppColors.amberLight,
    tertiaryFixed: AppColors.amberWashDark,
    tertiaryFixedDim: AppColors.amberWashDark,
    onTertiaryFixed: AppColors.amberLight,
    onTertiaryFixedVariant: AppColors.amberLight,
    error: AppColors.streakOrange,
    onError: AppColors.textPrimary,
    errorContainer: AppColors.cardDark,
    onErrorContainer: AppColors.streakOrange,
    surface: AppColors.surfaceDark,
    onSurface: AppColors.parchment,
    surfaceDim: AppColors.parchmentDark,
    surfaceBright: AppColors.cardDark,
    surfaceContainerLowest: AppColors.parchmentDark,
    surfaceContainerLow: AppColors.surfaceDark,
    surfaceContainer: AppColors.surfaceDark,
    surfaceContainerHigh: AppColors.cardDark,
    surfaceContainerHighest: AppColors.cardDark,
    onSurfaceVariant: AppColors.textSecondaryDark,
    outline: AppColors.ruleDark,
    outlineVariant: AppColors.ruleDark,
    inverseSurface: AppColors.cardDark,
    onInverseSurface: AppColors.parchment,
    inversePrimary: AppColors.amberLight,
    surfaceTint: AppColors.amberLight,
  );

  /// Flutter's picker in palette roles.
  static TimePickerThemeData _darkTimePicker(TextTheme textTheme) {
    Color selected(Set<WidgetState> states, Color on, Color off) =>
        states.contains(WidgetState.selected) ? on : off;
    WidgetStateColor whenSelected(Color on, Color off) =>
        WidgetStateColor.resolveWith((states) => selected(states, on, off));

    final fill = whenSelected(AppColors.amberLight, AppColors.cardDark);
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner),
          borderSide: BorderSide(color: color, width: width),
        );

    return TimePickerThemeData(
      backgroundColor: AppColors.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
        side: BorderSide(color: AppColors.ruleDark),
      ),
      dialBackgroundColor: AppColors.cardDark,
      dialHandColor: AppColors.amberLight,
      dialTextColor: whenSelected(AppColors.textPrimary, AppColors.parchment),
      hourMinuteColor: fill,
      // A typing field reports focused and selected together and stays
      // cardDark, so focus is checked first.
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? AppColors.parchment
            : selected(states, AppColors.textPrimary, AppColors.parchment),
      ),
      dayPeriodColor: whenSelected(AppColors.amberLight, Colors.transparent),
      dayPeriodTextColor: whenSelected(
        AppColors.textPrimary,
        AppColors.textSecondaryDark,
      ),
      dayPeriodBorderSide: const BorderSide(color: AppColors.controlDark),
      // A component text style gets no size from Theme.of, so take it here.
      helpTextStyle: Typography.material2021().englishLike.labelMedium!
          .merge(textTheme.labelMedium)
          .copyWith(color: AppColors.textSecondaryDark),
      entryModeIconColor: AppColors.parchment,
      inputDecorationTheme: InputDecorationThemeData(
        contentPadding: EdgeInsets.zero,
        filled: true,
        fillColor: AppColors.cardDark,
        enabledBorder: field(AppColors.controlDark),
        focusedBorder: field(AppColors.amberLight, 2),
        errorBorder: field(AppColors.streakOrange),
        focusedErrorBorder: field(AppColors.streakOrange, 2),
      ),
    );
  }

  static TooltipThemeData _darkTooltip(TextTheme textTheme) {
    // Material's own default size: smaller where a pointer is used.
    final fontSize = switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.linux ||
      TargetPlatform.windows => 12.0,
      _ => 14.0,
    };
    return TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        border: Border.all(color: AppColors.controlDark),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      textStyle: Typography.material2021().englishLike.bodyMedium!
          .merge(textTheme.bodyMedium)
          .copyWith(color: AppColors.parchment, fontSize: fontSize),
    );
  }

  static TextTheme _textTheme(Brightness brightness) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
    ).textTheme;

    TextStyle lora(TextStyle? style) => GoogleFonts.lora(textStyle: style);
    TextStyle geist(TextStyle? style) => GoogleFonts.geist(textStyle: style);

    final themed = base.copyWith(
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

    // Material's dark text color is a lavender white. Light keeps its default.
    if (brightness == Brightness.light) return themed;
    return themed.apply(
      bodyColor: AppColors.parchment,
      displayColor: AppColors.parchment,
    );
  }
}
