import 'package:flutter/material.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/theme/ledger_text.dart';

import 'ledger_text_helpers.dart';

enum HairlineTone { amber, gold }

/// A Ledger hairline progress bar: a 3px `rule` track (the control color in
/// dark, with a 2px gap after the fill) with an amber or gold fill, and an
/// optional mono label row above it (KIN-169). The row wraps when its two
/// labels do not fit side by side.
///
/// Replaces the 8px rounded `LinearProgressIndicator`s. It never animates.
class HairlineProgress extends StatelessWidget {
  const HairlineProgress({
    required this.value,
    this.tone = HairlineTone.amber,
    this.label,
    this.trailingLabel,
    this.widestTrailingLabel,
    this.thickness = 3,
    super.key,
  }) : assert(thickness >= 3 && thickness <= 4);

  /// The track. In dark, part way along, only the part after the gap.
  static const trackKey = Key('hairline-progress-track');
  static const fillKey = Key('hairline-progress-fill');

  /// 0 to 1. Values outside are clamped.
  final double value;
  final HairlineTone tone;

  /// Left of the label row, drawn as a [Kicker].
  final String? label;

  /// Right of the label row, in mono meta, such as "40%".
  final String? trailingLabel;

  /// The widest [trailingLabel] can become. Room is kept for it, so the height
  /// stays the same as [trailingLabel] changes.
  /// The longest text is the widest only because [MetaText] is monospaced.
  final String? widestTrailingLabel;
  final double thickness;

  static const double _gap = 2;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final v = value.clamp(0.0, 1.0);
    final fill = tone == HairlineTone.amber
        ? AppColors.amber
        : AppColors.xpGold;
    final track = colors.control(light: colors.rule);
    final filled = FractionallySizedBox(
      widthFactor: v,
      heightFactor: 1,
      child: ColoredBox(key: fillKey, color: fill),
    );
    // Amber on the dark track is hard to tell apart, so the background shows
    // between them.
    final gapped =
        Theme.of(context).brightness == Brightness.dark && v > 0 && v < 1;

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
              child: _LabelRow(
                label: label,
                trailingLabel: trailingLabel,
                widestTrailingLabel: widestTrailingLabel ?? trailingLabel,
              ),
            ),
          SizedBox(
            height: thickness,
            child: gapped
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: filled,
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FractionallySizedBox(
                          widthFactor: 1 - v,
                          heightFactor: 1,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: _gap,
                            ),
                            child: ColoredBox(key: trackKey, color: track),
                          ),
                        ),
                      ),
                    ],
                  )
                : ColoredBox(
                    key: trackKey,
                    color: track,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: filled,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The label at the start and the trailing label at the end, on one line when
/// both fit and otherwise on two, so neither is squeezed (KIN-207).
class _LabelRow extends StatelessWidget {
  const _LabelRow({this.label, this.trailingLabel, this.widestTrailingLabel});

  final String? label;
  final String? trailingLabel;
  final String? widestTrailingLabel;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      SizedBox(
        width: double.infinity,
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            if (label case final label?) Kicker(label),
            // Only takes up room. A line that comes and goes would resize the
            // passage, which moves its progress, which could bring the line
            // back, and so on for ever.
            if (widestTrailingLabel case final widest?)
              Visibility.maintain(
                visible: false,
                // Not a Text, so nothing finds the label twice.
                child: RichText(
                  text: TextSpan(
                    text: widest,
                    style: DefaultTextStyle.of(
                      context,
                    ).style.merge(LedgerText.of(context).meta),
                  ),
                  textScaler: MediaQuery.textScalerOf(context),
                ),
              ),
          ],
        ),
      ),
      if (trailingLabel case final trailing?)
        Positioned.fill(
          child: Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: MetaText(trailing, textAlign: TextAlign.end),
          ),
        ),
    ],
  );
}
