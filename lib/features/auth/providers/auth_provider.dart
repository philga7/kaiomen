import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/auth_service.dart';

/// What the sign-in screen shows: whether a sign-in is running, and how the
/// last one ended.
class AuthState {
  const AuthState({this.isLoading = false, this.outcome});

  final bool isLoading;
  final SignInOutcome? outcome;

  /// What to tell the reader about how it ended, if anything.
  String? get errorLine => switch (outcome) {
    SignInOutcome.popupBlocked => AppStrings.signInPopupBlocked,
    SignInOutcome.unavailable => AppStrings.signInUnavailable,
    SignInOutcome.failed => AppStrings.signInFailed,
    SignInOutcome.tapAgain => AppStrings.signInTapAgain,
    SignInOutcome.signedIn || SignInOutcome.cancelled || null => null,
  };
}

class AuthNotifier extends Notifier<AuthState> {
  /// Set once the reader is told to tap again to open their account. It lasts
  /// until they leave the screen, so closing that window does not start over.
  bool _openExisting = false;

  // Watched here, not first read on the tap: the service must exist before the
  // tap to know that Firebase has started.
  @override
  AuthState build() {
    ref.watch(authServiceProvider);
    _openExisting = false;
    return const AuthState();
  }

  Future<bool> signInWithApple() async {
    state = const AuthState(isLoading: true);
    // TODO: wire AuthService.signInWithApple()
    state = const AuthState();
    return true;
  }

  /// True once signed in. A tap while a sign-in is running does nothing, a
  /// guest's included. Await nothing before the service call, or the browser
  /// blocks the window.
  Future<bool> signInWithGoogle() async {
    if (state.isLoading || ref.read(guestSigningInProvider)) return false;
    state = const AuthState(isLoading: true);
    final outcome = await ref
        .read(authServiceProvider)
        .signInWithGoogle(openExisting: _openExisting);
    // The reader can leave the screen while Google's window is open.
    if (ref.mounted) {
      if (outcome == SignInOutcome.tapAgain) _openExisting = true;
      state = AuthState(outcome: outcome);
    }
    return outcome == SignInOutcome.signedIn;
  }
}

/// Disposed with the screen, so an old message is not shown on the next visit.
final authProvider = NotifierProvider.autoDispose<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
