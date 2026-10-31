import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Surfaces and body text for the active [ThemeData.brightness].
///
/// Accent colors ([AppColors.amber], streak, XP, Sabbath, correct, wrong)
/// stay on [AppColors] in both themes.
class KindlingColors {
  const KindlingColors._(this._dark);

  final bool _dark;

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
}
