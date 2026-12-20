import 'package:flutter/material.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';

import 'ledger_text_helpers.dart';

enum HairlineTone { amber, gold }

/// A Ledger hairline progress bar: a 3px `rule` track with an amber or gold
/// fill, and an optional mono label row above it (KIN-169).
///
/// Replaces the 8px rounded `LinearProgressIndicator`s. It never animates.
class HairlineProgress extends StatelessWidget {
  const HairlineProgress({
    required this.value,
    this.tone = HairlineTone.amber,
    this.label,
    this.trailingLabel,
    this.thickness = 3,
    super.key,
  }) : assert(thickness >= 3 && thickness <= 4);

  static const trackKey = Key('hairline-progress-track');
  static const fillKey = Key('hairline-progress-fill');

  /// 0 to 1. Values outside are clamped.
  final double value;
  final HairlineTone tone;

  /// Left of the label row, drawn as a [Kicker].
  final String? label;

  /// Right of the label row, in mono meta, such as "40%".
  final String? trailingLabel;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final v = value.clamp(0.0, 1.0);
    final fill = tone == HairlineTone.amber
        ? AppColors.amber
        : AppColors.xpGold;

    return Semantics(
      label: label,
      value: '${(v * 100).round()}%',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null || trailingLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
              child: Row(
                children: [
                  Expanded(
                    child: label == null ? const SizedBox() : Kicker(label!),
                  ),
                  if (trailingLabel != null) MetaText(trailingLabel!),
                ],
              ),
            ),
          SizedBox(
            height: thickness,
            child: ColoredBox(
              key: trackKey,
              color: colors.rule,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: v,
                  heightFactor: 1,
                  child: ColoredBox(key: fillKey, color: fill),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
