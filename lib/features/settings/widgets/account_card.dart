import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/kindling_colors.dart';
import '../../../core/widgets/ledger/ledger_panel.dart';
import '../../auth/providers/account_status_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/sign_in_count_provider.dart';
import '../../auth/providers/sign_out_provider.dart';
import '../../sync/providers/sync_provider.dart';

/// The account section of Settings: who is signed in, and signing in or out
/// (KIN-194).
class AccountCard extends StatelessWidget {
  const AccountCard(this.account, {super.key});

  final AccountStatus account;

  @override
  Widget build(BuildContext context) => LedgerPanel(
    child: switch (account) {
      SignedInAccount(:final email) => _SignedIn(email: email),
      GuestAccount() => const _SignedOut(line: AppStrings.accountGuest),
      HalfClearedAccount() => const _HalfCleared(),
      DroppedAccount() => const _SignedOut(
        line: AppStrings.accountDropped,
        canSignOut: true,
      ),
    },
  );
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn({required this.email});

  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          email == null
              ? AppStrings.accountSignedIn
              : AppStrings.accountSignedInAs(email!),
          style: textTheme.bodyLarge?.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          ref.watch(syncProvider)
              ? AppStrings.accountSaved
              : AppStrings.accountWaiting,
          style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _SignOutButton(),
        if (ref.watch(signOutProvider) == SignOutProgress.failed)
          const _ErrorLine(AppStrings.signOutFailed),
      ],
    );
  }
}

class _HalfCleared extends StatelessWidget {
  const _HalfCleared();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        AppStrings.signOutFailed,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: KindlingColors.of(context).textPrimary,
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      const _SignOutButton(loseUnsaved: true),
    ],
  );
}

class _SignOutButton extends ConsumerWidget {
  const _SignOutButton({
    this.loseUnsaved = false,
    this.keepLabel = AppStrings.staySignedIn,
  });

  /// Skips the last sync and the question.
  final bool loseUnsaved;

  /// The answer that loses nothing.
  final String keepLabel;

  Future<void> _signOut(BuildContext context) async {
    // Taken before the wait: the reader can leave Settings meanwhile, and must
    // still be asked.
    final container = ProviderScope.containerOf(context, listen: false);
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);

    var outcome = await container
        .read(signOutProvider.notifier)
        .signOut(loseUnsaved: loseUnsaved);
    if (outcome == SignOutOutcome.notSaved && navigator.mounted) {
      final loseUnsaved = await showDialog<bool>(
        context: navigator.context,
        builder: (_) => _UnsavedDialog(keepLabel: keepLabel),
      );
      if (loseUnsaved != true) return;
      outcome = await container
          .read(signOutProvider.notifier)
          .signOut(loseUnsaved: true);
    }
    if (outcome == SignOutOutcome.signedOut) router.go('/onboarding/welcome');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRunning = ref.watch(signOutProvider) == SignOutProgress.running;

    return OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: isRunning ? null : () => _signOut(context),
      child: Text(
        isRunning ? AppStrings.signInOneMoment : AppStrings.signOut,
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// A guest, or a reader Firebase dropped.
class _SignedOut extends ConsumerWidget {
  const _SignedOut({required this.line, this.canSignOut = false});

  final String line;

  /// Whether this browser holds an account's progress, which the next person
  /// on it must be able to clear.
  final bool canSignOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final AuthState(:isLoading, :errorLine) = ref.watch(authProvider);
    final isWaiting = isLoading || ref.watch(guestSigningInProvider);

    Future<void> signIn() async {
      // Read before the wait: the reader can leave while the window is open.
      final countGoogleSignIn = ref.read(countGoogleSignInProvider);
      if (await ref.read(authProvider.notifier).signInWithGoogle()) {
        countGoogleSignIn();
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          line,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          style: _filledStyle,
          onPressed: isWaiting ? null : signIn,
          child: Text(
            isWaiting ? AppStrings.signInOneMoment : AppStrings.accountSignIn,
            textAlign: TextAlign.center,
          ),
        ),
        if (errorLine != null) _ErrorLine(errorLine),
        if (canSignOut) ...[
          const SizedBox(height: AppSpacing.sm),
          const _SignOutButton(keepLabel: AppStrings.keepUnsaved),
          if (ref.watch(signOutProvider) == SignOutProgress.failed)
            const _ErrorLine(AppStrings.signOutFailed),
        ],
      ],
    );
  }
}

final _filledStyle = FilledButton.styleFrom(
  backgroundColor: AppColors.amber,
  foregroundColor: AppColors.surfaceLight,
  minimumSize: const Size.fromHeight(48),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  ),
);

class _ErrorLine extends StatelessWidget {
  const _ErrorLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md),
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: KindlingColors.of(context).cautionInk,
        ),
      ),
    ),
  );
}

/// Pops true to sign out and lose what isn't saved. Every other way out keeps
/// it, Enter included.
class _UnsavedDialog extends StatelessWidget {
  const _UnsavedDialog({required this.keepLabel});

  final String keepLabel;

  @override
  Widget build(BuildContext context) {
    final colors = KindlingColors.of(context);

    return Dialog(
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
                AppStrings.signOutUnsaved,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                autofocus: true,
                style: _filledStyle,
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(keepLabel, textAlign: TextAlign.center),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text(
                  AppStrings.signOut,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
