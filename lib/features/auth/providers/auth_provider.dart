import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Auth state until Firebase sign-in is fully wired.
class AuthState {
  const AuthState({this.isLoading = false});

  final bool isLoading;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<bool> signInWithApple() async {
    state = const AuthState(isLoading: true);
    // TODO: wire AuthService.signInWithApple()
    state = const AuthState();
    return true;
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthState(isLoading: true);
    // TODO: wire AuthService.signInWithGoogle()
    state = const AuthState();
    return true;
  }

  Future<bool> continueAsGuest() async {
    state = const AuthState(isLoading: true);
    // TODO: wire anonymous/guest auth via AuthService
    state = const AuthState();
    return true;
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
