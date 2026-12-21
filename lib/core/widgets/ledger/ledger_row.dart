import 'package:flutter/material.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';

import 'ledger_text_helpers.dart';

/// A divided Ledger row with a 1px top `rule` (KIN-169).
///
/// Leading meta (a date, say), the [child], and a trailing mono [figure].
/// [highlighted] tints the row `amberWash` and draws an inset 3px amber bar
/// down its left edge as a fill, not a border.
class LedgerRow extends StatelessWidget {
  const LedgerRow({
    required this.child,
    this.leading,
    this.figure,
    this.figureColor,
    this.highlighted = false,
    this.leadingWidth = 56,
    super.key,
  });

  static const frameKey = Key('ledger-row-frame');
  static const highlightBarKey = Key('ledger-row-highlight-bar');
  static const double _barWidth = 3;

  final Widget child;
  final String? leading;
  final String? figure;

  /// Defaults to `KindlingColors.textPrimary`; XP figures pass `amberInk`.
  final Color? figureColor;
  final bool highlighted;

  /// Width of the leading meta column, so dates line up down a list.
  final double leadingWidth;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (leading != null)
            SizedBox(
              width: leadingWidth,
              child: MetaText(leading!, maxLines: 1),
            ),
          Expanded(child: child),
          if (figure != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
              child: MetaText(
                figure!,
                color: figureColor ?? colors.textPrimary,
              ),
            ),
        ],
      ),
    );

    return DecoratedBox(
      key: frameKey,
      decoration: BoxDecoration(
        color: highlighted ? colors.amberWash : null,
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      // Clear the 1px top rule so the bar starts below it.
      child: Padding(
        padding: const EdgeInsets.only(top: 1),
        // Always a Stack, so toggling [highlighted] keeps the child mounted.
        child: Stack(
          children: [
            content,
            if (highlighted)
              const PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: _barWidth,
                child: ColoredBox(key: highlightBarKey, color: AppColors.amber),
              ),
          ],
        ),
      ),
    );
  }
}
