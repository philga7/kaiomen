import 'package:kindling/core/services/auth_service.dart';

/// [AuthBackend] without Firebase. Each sign-in runs [onSignIn], or succeeds
/// with the next guest id, and becomes [currentUser] once it succeeds.
class FakeAuthBackend implements AuthBackend {
  FakeAuthBackend({this.currentUser, this.onSignIn});

  @override
  AuthUser? currentUser;

  Future<AuthUser> Function()? onSignIn;

  int signIns = 0;

  @override
  Future<AuthUser> signInAsGuest() async {
    signIns++;
    final user = onSignIn == null
        ? AuthUser(uid: 'guest-$signIns', isGuest: true)
        : await onSignIn!();
    currentUser = user;
    return user;
  }
}
