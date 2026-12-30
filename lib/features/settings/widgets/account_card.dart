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
class AccountCard extends ConsumerWidget {
  const AccountCard(this.account, {super.key});

  final AccountStatus account;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LedgerPanel(
    child: switch (account) {
      SignedInAccount(:final uid, :final email) => _SignedIn(
        uid: uid,
        email: email,
      ),
      GuestAccount() => const _SignedOut(line: AppStrings.accountGuest),
      HalfClearedAccount() => const _HalfCleared(),
      // Their account was deleted and this browser couldn't be cleared at all.
      DroppedAccount() when ref.watch(deleteAccountProvider).isOnlyClearing =>
        const _HalfCleared(),
      DroppedAccount() => const _SignedOut(
        line: AppStrings.accountDropped,
        canSignOut: true,
      ),
    },
  );
}

class _SignedIn extends ConsumerWidget {
  const _SignedIn({required this.uid, required this.email});

  final String uid;
  final String? email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = KindlingColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final deleting = ref.watch(deleteAccountProvider);
    final deleteFailed =
        deleting.failedFor == uid ||
        (!deleting.isRunning && ref.watch(unfinishedDeleteProvider) == uid);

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
        const SizedBox(height: AppSpacing.sm),
        const _DeleteAccountButton(),
        if (deleteFailed) const _ErrorLine(AppStrings.deleteAccountFailed),
      ],
    );
  }
}

class _HalfCleared extends ConsumerWidget {
  const _HalfCleared();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDeleting = ref.watch(deleteAccountProvider).isOnlyClearing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isDeleting
              ? AppStrings.deleteAccountFailed
              : AppStrings.signOutFailed,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: KindlingColors.of(context).textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _SignOutButton(
          loseUnsaved: true,
          label: isDeleting ? AppStrings.deleteAccount : AppStrings.signOut,
        ),
      ],
    );
  }
}

class _DeleteAccountButton extends ConsumerWidget {
  const _DeleteAccountButton();

  Future<void> _ask(BuildContext context) {
    // Taken before the wait: the reader can leave Settings meanwhile.
    final container = ProviderScope.containerOf(context, listen: false);
    final router = GoRouter.of(context);

    Future<void> delete() async {
      if (await container
          .read(deleteAccountProvider.notifier)
          .deleteAccount()) {
        router.go('/onboarding/welcome');
      }
    }

    return showDialog<void>(
      context: context,
      builder: (_) => _ConfirmDialog(
        question: AppStrings.deleteAccountQuestion,
        keepLabel: AppStrings.keepAccount,
        confirmLabel: AppStrings.deleteAccountConfirm,
        // From the tap itself, not after the dialog closes: the browser blocks
        // a Google window that opens late.
        onConfirm: delete,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRunning = ref.watch(deleteAccountProvider).isRunning;
    final isSigningOut = ref.watch(signOutProvider) == SignOutProgress.running;

    return TextButton(
      style: TextButton.styleFrom(
        foregroundColor: KindlingColors.of(context).textSecondary,
        minimumSize: const Size.fromHeight(48),
      ),
      onPressed: isRunning || isSigningOut ? null : () => _ask(context),
      child: Text(
        isRunning ? AppStrings.signInOneMoment : AppStrings.deleteAccount,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _SignOutButton extends ConsumerWidget {
  const _SignOutButton({
    this.loseUnsaved = false,
    this.keepLabel = AppStrings.staySignedIn,
    this.label = AppStrings.signOut,
  });

  /// Skips the last sync and the question.
  final bool loseUnsaved;

  /// The answer that loses nothing.
  final String keepLabel;

  final String label;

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
        builder: (_) => _ConfirmDialog(
          question: AppStrings.signOutUnsaved,
          keepLabel: keepLabel,
          confirmLabel: AppStrings.signOut,
        ),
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
    final isDeleting = ref.watch(deleteAccountProvider).isRunning;

    return OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: isRunning || isDeleting ? null : () => _signOut(context),
      child: Text(
        isRunning ? AppStrings.signInOneMoment : label,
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
    final isWaiting =
        isLoading ||
        ref.watch(guestSigningInProvider) ||
        ref.watch(deleteAccountProvider).isRunning;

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

/// Asks before the reader loses something. Pops true when they accept it. Every
/// other way out keeps it, Enter included.
class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.question,
    required this.keepLabel,
    required this.confirmLabel,
    this.onConfirm,
  });

  final String question;
  final String keepLabel;
  final String confirmLabel;

  /// Runs in the tap, before the dialog closes.
  final VoidCallback? onConfirm;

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
                question,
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
                onPressed: () {
                  onConfirm?.call();
                  Navigator.of(context).pop(true);
                },
                child: Text(confirmLabel, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
