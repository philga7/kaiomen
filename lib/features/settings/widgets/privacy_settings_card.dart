import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/focus_ring.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../providers/settings_provider.dart';

/// The last rows of Settings: a link to the privacy page and the "Share how
/// you use Kaiomen" switch.
class PrivacySettingsCard extends ConsumerWidget {
  const PrivacySettingsCard({super.key});

  static const _rowPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final labelStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.textPrimary,
    );

    return LedgerPanel(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            MergeSemantics(
              child: Semantics(
                link: true,
                child: FocusRing(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.panel),
                  ),
                  child: InkWell(
                    onTap: () => context.push('/privacy'),
                    child: Padding(
                      padding: _rowPadding,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.privacyLink,
                              style: labelStyle,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: colors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Divider(),
            FocusRing(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.panel),
              ),
              child: SwitchListTile(
                contentPadding: _rowPadding.copyWith(top: 0, bottom: 0),
                title: Text(AppStrings.shareUsage, style: labelStyle),
                // The theme's outline is a hairline color, too faint for an off
                // switch.
                inactiveThumbColor: colors.textSecondary,
                inactiveTrackColor: colors.card,
                trackOutlineColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? null
                      : colors.textSecondary,
                ),
                value: ref.watch(
                  settingsProvider.select((s) => s.analyticsEnabled),
                ),
                onChanged: ref
                    .read(settingsProvider.notifier)
                    .setAnalyticsEnabled,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
