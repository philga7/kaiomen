import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';

/// The streak milestone on Home: a title, one line and a close button, and for
/// a guest at 7 days, once, a button to save their progress.
class MilestoneCard extends StatelessWidget {
  const MilestoneCard({
    required this.days,
    required this.onDismiss,
    this.onSave,
    super.key,
  });

  /// One of the streak milestones.
  final int days;
  final VoidCallback onDismiss;

  /// Shows [AppStrings.milestoneSave] when not null.
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return LedgerPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Its own semantics node, so web does not merge it with its
                  // neighbours.
                  Semantics(
                    container: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.milestoneTitle(days),
                          style: textTheme.headlineSmall?.copyWith(
                            color: colors.amberInk,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          AppStrings.milestoneLine(days),
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onSave != null)
                    TextButton(
                      onPressed: onSave,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.amberInk,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        // As for the close button below.
                        visualDensity: VisualDensity.standard,
                      ),
                      child: const Text(AppStrings.milestoneSave),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: AppStrings.closeTooltip,
            onPressed: onDismiss,
            // Desktop browsers use a compact density, which would shrink the
            // target below 44px.
            visualDensity: VisualDensity.standard,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            icon: Icon(Icons.close, size: 20, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
