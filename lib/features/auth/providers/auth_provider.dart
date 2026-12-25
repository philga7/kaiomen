import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/auth_service.dart';

/// What the sign-in screen shows: whether a sign-in is running, and how the
/// last one ended.
class AuthState {
  const AuthState({this.isLoading = false, this.outcome});

  final bool isLoading;
  final SignInOutcome? outcome;
}

class AuthNotifier extends Notifier<AuthState> {
  // Watched here, not first read on the tap: the service must exist before the
  // tap to know that Firebase has started.
  @override
  AuthState build() {
    ref.watch(authServiceProvider);
    return const AuthState();
  }

  Future<bool> signInWithApple() async {
    state = const AuthState(isLoading: true);
    // TODO: wire AuthService.signInWithApple()
    state = const AuthState();
    return true;
  }

  /// True once signed in. A tap while a sign-in is running does nothing. Await
  /// nothing before the service call, or the browser blocks the window.
  Future<bool> signInWithGoogle() async {
    if (state.isLoading) return false;
    state = const AuthState(isLoading: true);
    final outcome = await ref.read(authServiceProvider).signInWithGoogle();
    // The reader can leave the screen while Google's window is open.
    if (ref.mounted) state = AuthState(outcome: outcome);
    return outcome == SignInOutcome.signedIn;
  }
}

/// Disposed with the screen, so an old message is not shown on the next visit.
final authProvider = NotifierProvider.autoDispose<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
