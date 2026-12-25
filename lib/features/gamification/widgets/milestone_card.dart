import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';

/// The streak milestone on Home: a title, one line and a close button.
class MilestoneCard extends StatelessWidget {
  const MilestoneCard({required this.days, required this.onDismiss, super.key});

  /// One of the streak milestones.
  final int days;
  final VoidCallback onDismiss;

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
              // Its own semantics node, so web does not merge it with its
              // neighbours.
              child: Semantics(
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
