import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/theme/app_colors.dart';

import '../../support/contrast.dart';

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
