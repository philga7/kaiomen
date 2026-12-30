import 'dart:async';

import 'package:kindling/core/services/auth_service.dart';

/// [AuthBackend] without Firebase. Each sign-in runs [onSignIn] or
/// [onGoogleSignIn], or succeeds with the next id, and becomes [currentUser]
/// once it succeeds. A guest who adds Google keeps their id.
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

  /// The `openExisting` of each Google sign-in.
  final openExistingCalls = <bool>[];

  @override
  Future<AuthUser> signInAsGuest() async {
    signIns++;
    final user = onSignIn == null
        ? AuthUser(uid: 'guest-$signIns', isGuest: true)
        : await onSignIn!();
    currentUser = user;
    return user;
  }

  Future<void> Function(String uid)? onRefreshSignIn;

  @override
  Future<void> refreshSignIn(String uid) async => onRefreshSignIn?.call(uid);

  /// Runs when a reader is asked to pick their Google account again. Throw or
  /// hang here to fail it.
  Future<void> Function()? onConfirmGoogle;
  int googleConfirms = 0;

  @override
  Future<void> confirmWithGoogle(String uid) async {
    googleConfirms++;
    await onConfirmGoogle?.call();
  }

  /// Runs before a user is deleted. Throw or hang here to fail it.
  Future<void> Function()? onDeleteUser;

  @override
  Future<void> deleteUser(String uid) async {
    if (_currentUser?.uid != uid) throw StateError('not signed in');
    await onDeleteUser?.call();
    currentUser = null;
  }

  /// Runs before a sign-out. Throw or hang here to fail one.
  Future<void> Function()? onSignOut;
  int signOuts = 0;

  @override
  Future<void> signOut() async {
    signOuts++;
    await onSignOut?.call();
    currentUser = null;
  }

  @override
  Future<AuthUser> signInWithGoogle({bool openExisting = false}) async {
    googleSignIns++;
    openExistingCalls.add(openExisting);
    final guest = openExisting || _currentUser?.isGuest != true
        ? null
        : _currentUser;
    final user = onGoogleSignIn == null
        ? AuthUser(uid: guest?.uid ?? 'google-$googleSignIns', isGuest: false)
        : await onGoogleSignIn!();
    currentUser = user;
    return user;
  }
}
