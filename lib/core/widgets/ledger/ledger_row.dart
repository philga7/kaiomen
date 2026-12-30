import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';

import 'ledger_text_helpers.dart';

/// A divided Ledger row with a 1px top `rule` (KIN-169).
///
/// Leading meta (a date, say), the [child], and a trailing mono [figure].
/// [highlighted] tints the row `amberWash` and draws an inset 3px amber bar
/// down its left edge as a fill, not a border.
///
/// The leading column grows with the reader's text size. When large text would
/// leave the child too little room, the child moves under the leading meta and
/// the figure, at the full width (KIN-208).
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

  /// The narrowest row, at normal text size, that keeps everything on one line.
  static const double _oneLineWidth = 280;

  final Widget child;
  final String? leading;
  final String? figure;

  /// Defaults to `KindlingColors.textPrimary`; XP figures pass `amberInk`.
  final Color? figureColor;
  final bool highlighted;

  /// Width of the leading meta column at normal text size, so dates line up
  /// down a list.
  final double leadingWidth;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: leading == null && figure == null
          ? SizedBox(width: double.infinity, child: child)
          : LayoutBuilder(builder: _withMeta),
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

  Widget _withMeta(BuildContext context, BoxConstraints constraints) {
    // How much larger than normal the meta text is drawn; never below 1.
    final size = LedgerText.of(context).meta.fontSize ?? 12;
    final growth = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(size) / size,
    );
    final leading = this.leading;
    final figure = this.figure;
    final figureText = figure == null
        ? null
        : MetaText(
            figure,
            color: figureColor ?? KindlingColors.of(context).textPrimary,
          );

    if (constraints.maxWidth + 2 * AppSpacing.md < _oneLineWidth * growth) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            children: [if (leading != null) MetaText(leading), ?figureText],
          ),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        if (leading != null)
          SizedBox(
            width: leadingWidth * growth,
            child: MetaText(leading, maxLines: 1),
          ),
        Expanded(child: child),
        if (figureText != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
            child: figureText,
          ),
      ],
    );
  }
}
