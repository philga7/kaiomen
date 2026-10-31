import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/theme/app_colors.dart';

double _linear(double channel) {
  final c = channel <= 1 ? channel : channel / 255;
  if (c <= 0.04045) return c / 12.92;
  return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color color) {
  return 0.2126 * _linear(color.r) +
      0.7152 * _linear(color.g) +
      0.0722 * _linear(color.b);
}

double contrast(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final hi = math.max(first, second);
  final lo = math.min(first, second);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('body text and the dark Active chip meet WCAG AA', () {
    expect(
      contrast(AppColors.textPrimary, AppColors.parchment),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.parchment, AppColors.parchmentDark),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.textSecondary, AppColors.parchment),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.textSecondaryDark, AppColors.parchmentDark),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.textSecondaryDark, AppColors.cardDark),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.parchment, AppColors.textPrimary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.textPrimary, AppColors.parchment),
      greaterThanOrEqualTo(3),
    );
    expect(
      contrast(AppColors.parchment, AppColors.activeChipDark),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.activeChipDark, AppColors.parchmentDark),
      greaterThanOrEqualTo(3),
    );
  });
}
