import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';

/// The rest-day message on Home (§5.5): one quiet line and a close button.
class RestMessageCard extends StatelessWidget {
  const RestMessageCard({required this.onDismiss, super.key});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return LedgerPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              // Its own semantics node, so web does not merge it with its
              // neighbours.
              child: Semantics(
                container: true,
                child: Text(
                  AppStrings.homeRestMessage,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.textPrimary,
                    height: 1.4,
                  ),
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
