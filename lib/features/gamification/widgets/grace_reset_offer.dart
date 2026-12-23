import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../providers/streak_provider.dart';

/// What to do with the streak when a finished reading is recorded.
class GraceResetDecision {
  const GraceResetDecision({this.keepStreakAsOf});

  /// Set when the reader chose to keep the streak: the moment of the offer.
  /// Pass it to `invokeGraceReset` and `recordReading`, so a dialog left open
  /// over midnight cannot lose the streak it offered to keep. Null records
  /// the reading as usual.
  final DateTime? keepStreakAsOf;
}

/// Offers Grace Reset when the streak is eligible (§5.4). Call it before
/// anything about a finished reading is saved.
///
/// Returns null when the reader backed out, so nothing should be recorded.
/// If eligibility cannot be read there is no offer: finishing a reading is
/// never blocked.
Future<GraceResetDecision?> offerGraceReset(
  BuildContext context,
  WidgetRef ref,
) async {
  final asOf = ref.read(streakClockProvider)();
  final bool eligible;
  try {
    // The cached snapshot can be from an earlier day: its midnight refresh
    // only runs while something is listening.
    ref.invalidate(streakProvider);
    eligible = (await ref.read(streakProvider.future)).graceResetAvailable;
  } catch (_) {
    return const GraceResetDecision();
  }
  if (!context.mounted) return null;
  if (!eligible) return const GraceResetDecision();

  final keep = await showDialog<bool>(
    context: context,
    // A tap outside must not choose for the reader.
    barrierDismissible: false,
    // On the reader's own navigator, so leaving the page (browser Back) takes
    // the offer along instead of stranding it over the next screen.
    useRootNavigator: false,
    builder: (_) => const _GraceResetDialog(),
  );
  if (keep == null || !context.mounted) return null;
  return GraceResetDecision(keepStreakAsOf: keep ? asOf : null);
}

/// Flat Ledger surface. Pops true to keep the streak, false to start fresh,
/// and nothing on Back or Escape.
class _GraceResetDialog extends StatelessWidget {
  const _GraceResetDialog();

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );

    return CallbackShortcuts(
      // A dialog that ignores outside taps ignores Escape too.
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      // Focus sits on neither button, so Enter cannot choose by accident.
      child: Focus(
        autofocus: true,
        child: Dialog(
          backgroundColor: colors.surface,
          elevation: 0,
          insetPadding: const EdgeInsets.all(AppSpacing.lg),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.panel),
            side: BorderSide(color: colors.rule),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.graceResetTitle,
                    style: textTheme.headlineSmall?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    AppStrings.graceResetBody,
                    style: textTheme.bodyLarge?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amber,
                      foregroundColor: AppColors.surfaceLight,
                      minimumSize: const Size.fromHeight(52),
                      shape: shape,
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(
                      AppStrings.graceResetKeep,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(
                      AppStrings.graceResetFresh,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
