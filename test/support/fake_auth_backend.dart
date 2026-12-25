import 'dart:async';

import 'package:kindling/core/services/auth_service.dart';

/// [AuthBackend] without Firebase. Each sign-in runs [onSignIn] or
/// [onGoogleSignIn], or succeeds with the next id, and becomes [currentUser]
/// once it succeeds.
class FakeAuthBackend implements AuthBackend {
  FakeAuthBackend({AuthUser? currentUser, this.onSignIn, this.onGoogleSignIn})
    : _currentUser = currentUser;

  final _changes = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  set currentUser(AuthUser? user) {
    _currentUser = user;
    _changes.add(user);
  }

  @override
  Stream<AuthUser?> get userChanges async* {
    yield _currentUser;
    yield* _changes.stream;
  }

  Future<AuthUser> Function()? onSignIn;
  Future<AuthUser> Function()? onGoogleSignIn;

  int signIns = 0;
  int googleSignIns = 0;

  @override
  Future<AuthUser> signInAsGuest() async {
    signIns++;
    final user = onSignIn == null
        ? AuthUser(uid: 'guest-$signIns', isGuest: true)
        : await onSignIn!();
    currentUser = user;
    return user;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    googleSignIns++;
    final user = onGoogleSignIn == null
        ? AuthUser(uid: 'google-$googleSignIns', isGuest: false)
        : await onGoogleSignIn!();
    currentUser = user;
    return user;
  }
}
