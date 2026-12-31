import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../providers/privacy_change_provider.dart';
import 'privacy_link.dart';

/// Tells a reader on Home that the privacy page changed: one line, a link to it
/// and a close button.
class PrivacyChangeCard extends ConsumerWidget {
  const PrivacyChangeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final change = ref.read(privacyChangeProvider.notifier);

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
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Its own semantics node, so web does not merge it with its
                  // neighbours.
                  Semantics(
                    container: true,
                    child: Text(
                      AppStrings.privacyChanged,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                  PrivacyLink(
                    label: AppStrings.privacyLink,
                    onTap: () {
                      change.dismiss();
                      context.push('/privacy');
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: AppStrings.closeTooltip,
            onPressed: change.dismiss,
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
