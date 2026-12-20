import 'package:flutter/material.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/theme/app_spacing.dart';
import 'package:kindling/core/theme/kindling_colors.dart';

import 'ledger_text_helpers.dart';

/// A flat Ledger panel: `surface` fill, 1px `rule` border, radius 10
/// (KIN-169).
///
/// Shows [child]; or, while [loading], three still skeleton bars; or, with
/// no [child], the one-line [emptyMessage].
class LedgerPanel extends StatelessWidget {
  const LedgerPanel({
    this.kicker,
    this.action,
    this.child,
    this.emptyMessage,
    this.loading = false,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  static const frameKey = Key('ledger-panel-frame');
  static const skeletonKey = Key('ledger-panel-skeleton');

  /// Optional heading, drawn as a [Kicker].
  final String? kicker;

  /// Optional trailing action beside the kicker, such as a text button.
  final Widget? action;
  final Widget? child;

  /// One line shown when there is no [child] and the panel is not loading.
  final String? emptyMessage;
  final bool loading;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final heading = kicker == null && action == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: kicker == null ? const SizedBox() : Kicker(kicker!),
                ),
                ?action,
              ],
            ),
          );

    return DecoratedBox(
      key: frameKey,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.rule),
        borderRadius: BorderRadius.circular(AppRadius.panel),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [?heading, _body(context, colors)],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, KindlingColors colors) {
    if (loading) return _Skeleton(color: colors.card);
    if (child != null) return child!;
    return Text(
      emptyMessage ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.color});

  final Color color;

  static const _widths = [1.0, 0.8, 0.6];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: LedgerPanel.skeletonKey,
      label: AppStrings.ledgerLoading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _widths.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.sm),
              child: FractionallySizedBox(
                widthFactor: _widths[i],
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                  ),
                  child: const SizedBox(height: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
