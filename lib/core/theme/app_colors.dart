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
}
