import 'package:flutter/material.dart';

abstract final class AppColors {
  AppColors._();

  static const Color parchment = Color(0xFFF7F6F2);
  static const Color parchmentDark = Color(0xFF171614);
  static const Color amber = Color(0xFFC17D3C);
  static const Color amberLight = Color(0xFFD4956A);
  static const Color streakOrange = Color(0xFFFF6B35);
  static const Color xpGold = Color(0xFFD4A017);
  static const Color sabbathGold = Color(0xFFE8C94F);
  static const Color correctGreen = Color(0xFF437A22);
  static const Color wrongRose = Color(0xFFE8B4B8);
  static const Color textPrimary = Color(0xFF1A1714);

  /// Dark-page fill for the streak "Active" chip. Parchment type on this
  /// fill is about 4.8:1, and the fill is about 3.5:1 against [parchmentDark].
  static const Color activeChipDark = Color(0xFF7A6A5C);
  static const Color textSecondary = Color(0xFF6B6560);

  /// Secondary body text on [parchmentDark] and [cardDark]. 6.8:1 and 5.9:1.
  static const Color textSecondaryDark = Color(0xFFA39E96);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1C1B19);
  static const Color cardLight = Color(0xFFF0EDE6);
  static const Color cardDark = Color(0xFF252320);

  // Ledger tokens (KIN-168). Derived from the palette above; no new hues.

  /// 1px panel and divider line on [parchment] / [cardLight].
  static const Color rule = Color(0xFFE4DFD5);

  /// 1px panel and divider line on [parchmentDark] / [cardDark].
  static const Color ruleDark = Color(0xFF2E2B27);

  /// Stronger rule for focused or selected outlines (light).
  static const Color ruleStrong = Color(0xFFCFC8BB);

  /// Stronger rule for focused or selected outlines (dark).
  static const Color ruleStrongDark = Color(0xFF4A4540);

  /// Control outlines, unfilled controls and progress tracks in dark: the
  /// midpoint of [ruleStrongDark] and [textSecondaryDark]. At least 3:1 on
  /// every dark background.
  static const Color controlDark = Color(0xFF76726B);

  /// Darkened [amber] for small amber text on light surfaces.
  /// About 5.3:1 on [parchment], where [amber] is only 3.1:1.
  static const Color amberInk = Color(0xFF8F5A24);

  /// Amber-tinted row or chip fill (light).
  static const Color amberWash = Color(0xFFF6EBDD);

  /// Amber-tinted row or chip fill (dark).
  static const Color amberWashDark = Color(0xFF2A211A);

  // Chip inks (KIN-169). Derived shades for small text; no new hues.

  /// Darkened [streakOrange] for small caution text on light surfaces.
  /// About 5.0:1 on [parchment]; dark mode uses [streakOrange] itself.
  static const Color cautionInk = Color(0xFFB5461A);

  /// Lightened [correctGreen] for small positive text on dark surfaces.
  /// About 6.4:1 on [parchmentDark], where [correctGreen] is only 3.5:1.
  static const Color correctGreenLight = Color(0xFF6FA84A);
}
