import 'package:flutter/material.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';

enum LabelChipVariant { neutral, accent, positive, caution }

/// A Ledger mono chip: 1 to 4 words, uppercase, radius 4, 1px border
/// (KIN-169).
///
/// The color always comes with its words. Screen readers hear [label] as
/// written, not the uppercase drawing, so short words are not spelled out.
class LabelChip extends StatelessWidget {
  const LabelChip(
    this.label, {
    this.variant = LabelChipVariant.neutral,
    super.key,
  });

  static const frameKey = Key('label-chip-frame');

  final String label;
  final LabelChipVariant variant;

  @override
  Widget build(BuildContext context) {
    assert(() {
      final words = label.trim().split(RegExp(r'\s+')).length;
      return words >= 1 && words <= 4;
    }(), 'LabelChip takes 1 to 4 words: "$label"');

    final colors = KindlingColors.of(context);
    final ink = switch (variant) {
      LabelChipVariant.neutral => colors.textSecondary,
      LabelChipVariant.accent => colors.amberInk,
      LabelChipVariant.positive => colors.positiveInk,
      LabelChipVariant.caution => colors.cautionInk,
    };
    final border = variant == LabelChipVariant.neutral
        ? colors.control(light: colors.ruleStrong)
        : ink;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: DecoratedBox(
        key: frameKey,
        decoration: BoxDecoration(
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm - 2,
            vertical: 2,
          ),
          child: Text(
            label.toUpperCase(),
            style: LedgerText.of(context).chip.copyWith(color: ink),
          ),
        ),
      ),
    );
  }
}
