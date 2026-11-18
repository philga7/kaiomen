import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_flags.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/kindling_colors.dart';

/// Dismissible (Home) or persistent (Profile) guest storage durability nudge.
class GuestStorageNudgeCard extends ConsumerWidget {
  const GuestStorageNudgeCard({super.key, this.onDismiss});

  /// When non-null, shows a dismiss control (Home banner).
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signInEnabled = ref.watch(signInEnabledProvider);
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: KindlingColors.of(context).surface,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: KindlingColors.of(context).card, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  color: AppColors.amber,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppStrings.guestStorageNudgeTitle,
                    style: textTheme.titleMedium?.copyWith(
                      color: KindlingColors.of(context).textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onDismiss != null)
                  IconButton(
                    tooltip: AppStrings.guestStorageNudgeDismiss,
                    onPressed: onDismiss,
                    icon: Icon(
                      Icons.close,
                      color: KindlingColors.of(context).textSecondary,
                    ),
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
                  color: KindlingColors.of(context).textSecondary,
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
      ),
    );
  }
}
