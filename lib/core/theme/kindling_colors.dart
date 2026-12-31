import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Surfaces and body text for the active [ThemeData.brightness].
///
/// Accent colors ([AppColors.amber], streak, XP, Sabbath, correct, wrong)
/// stay on [AppColors] in both themes.
class KindlingColors {
  const KindlingColors._(this._dark);

  final bool _dark;

  /// The dark set, for [AppTheme] which has no [BuildContext].
  static const KindlingColors dark = KindlingColors._(true);

  static KindlingColors of(BuildContext context) {
    return KindlingColors._(Theme.of(context).brightness == Brightness.dark);
  }

  Color get parchment => _dark ? AppColors.parchmentDark : AppColors.parchment;

  Color get surface => _dark ? AppColors.surfaceDark : AppColors.surfaceLight;

  Color get card => _dark ? AppColors.cardDark : AppColors.cardLight;

  /// Body text. Parchment on the dark scaffold (16.7:1).
  Color get textPrimary => _dark ? AppColors.parchment : AppColors.textPrimary;

  Color get textSecondary =>
      _dark ? AppColors.textSecondaryDark : AppColors.textSecondary;

  /// Streak "Active" chip. Dark ink on the light page, [AppColors.activeChipDark]
  /// on the dark page so the fill stays visible.
  Color get activeChip =>
      _dark ? AppColors.activeChipDark : AppColors.textPrimary;

  /// 1px panel border and divider.
  Color get rule => _dark ? AppColors.ruleDark : AppColors.rule;

  /// Stronger rule for selected or focused outlines.
  Color get ruleStrong =>
      _dark ? AppColors.ruleStrongDark : AppColors.ruleStrong;

  /// Keyboard focus outline of a dark button.
  static const BorderSide focusSide = BorderSide(
    color: AppColors.amberLight,
    width: 2,
  );

  /// Whether a button with [states] should show [focusSide]. Focus alone is
  /// not enough: a dialog's autofocused button has it on a phone too.
  static bool hasKeyboardFocus(Set<WidgetState> states) =>
      states.contains(WidgetState.focused) &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  /// Control outlines, unfilled controls and progress tracks.
  /// [AppColors.controlDark] in dark; light keeps each widget's own color,
  /// passed as [light].
  Color control({required Color light}) =>
      _dark ? AppColors.controlDark : light;

  /// Outline of an outlined control. Dark adds a 2px [AppColors.amberLight]
  /// keyboard focus side; light is 1px [light] in every state.
  WidgetStateProperty<BorderSide> outlinedSide({required Color light}) =>
      WidgetStateProperty.resolveWith(
        (states) => _dark && hasKeyboardFocus(states)
            ? focusSide
            : BorderSide(color: control(light: light)),
      );

  /// Small amber text: [AppColors.amberInk] on light surfaces,
  /// [AppColors.amberLight] on dark ones. Use [AppColors.amber] only for
  /// fills, icons and large type.
  Color get amberInk => _dark ? AppColors.amberLight : AppColors.amberInk;

  /// Amber-tinted row or chip fill.
  Color get amberWash => _dark ? AppColors.amberWashDark : AppColors.amberWash;

  /// Small positive text, such as a positive chip.
  Color get positiveInk =>
      _dark ? AppColors.correctGreenLight : AppColors.correctGreen;

  /// Small caution text, such as a caution chip.
  Color get cautionInk => _dark ? AppColors.streakOrange : AppColors.cautionInk;
}
