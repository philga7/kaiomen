import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_flags.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';

/// Dismissible (Home) or persistent (Profile) guest storage durability nudge,
/// drawn as a flat [LedgerPanel] (KIN-173).
class GuestStorageNudgeCard extends ConsumerWidget {
  const GuestStorageNudgeCard({super.key, this.onDismiss});

  /// When non-null, shows a dismiss control (Home banner).
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signInEnabled = ref.watch(signInEnabledProvider);
    final textTheme = Theme.of(context).textTheme;

    final colors = KindlingColors.of(context);

    return LedgerPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.cloud_off_outlined,
                  color: colors.amberInk,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  AppStrings.guestStorageNudgeTitle,
                  style: textTheme.titleMedium?.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (onDismiss != null)
                IconButton(
                  tooltip: AppStrings.guestStorageNudgeDismiss,
                  onPressed: onDismiss,
                  icon: Icon(Icons.close, color: colors.textSecondary),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              signInEnabled
                  ? '${AppStrings.guestStorageNudgeBody} '
                        '${AppStrings.guestStorageNudgeSignInSentence}'
                  : AppStrings.guestStorageNudgeBody,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          if (signInEnabled) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => context.push('/sign-in'),
                child: const Text(AppStrings.guestStorageNudgeCta),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
