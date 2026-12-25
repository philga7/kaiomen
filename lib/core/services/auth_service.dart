import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_ready.dart';

class AuthUser {
  const AuthUser({required this.uid, required this.isGuest});

  final String uid;
  final bool isGuest;
}

/// How a sign-in the reader asked for ended.
enum SignInOutcome { signedIn, cancelled, popupBlocked, unavailable, failed }

/// The Firebase calls, so tests can replace them. Use only once Firebase is
/// ready.
abstract interface class AuthBackend {
  /// The saved user, restored by the time Firebase is ready. On web the SDK
  /// checks it with Google at each launch and drops it if the server answers
  /// with an error such as a 503, though not when offline. The next guest then
  /// has a new uid, so nothing may assume that the uid is permanent.
  AuthUser? get currentUser;

  /// The current user, then each change to it, including token refreshes.
  Stream<AuthUser?> get userChanges;

  Future<AuthUser> signInAsGuest();

  /// Opens Google's window. Web only.
  Future<AuthUser> signInWithGoogle();
}

class FirebaseAuthBackend implements AuthBackend {
  const FirebaseAuthBackend();

  // Looked up on each use: it throws until Firebase has started.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  AuthUser? get currentUser => _toAuthUserOrNull(_auth.currentUser);

  @override
  Stream<AuthUser?> get userChanges =>
      _auth.userChanges().map(_toAuthUserOrNull);

  @override
  Future<AuthUser> signInAsGuest() async =>
      _toAuthUser((await _auth.signInAnonymously()).user!);

  @override
  Future<AuthUser> signInWithGoogle() async =>
      _toAuthUser((await _auth.signInWithPopup(GoogleAuthProvider())).user!);

  static AuthUser? _toAuthUserOrNull(User? user) =>
      user == null ? null : _toAuthUser(user);

  static AuthUser _toAuthUser(User user) =>
      AuthUser(uid: user.uid, isGuest: user.isAnonymous);
}

class AuthService {
  AuthService({
    required Future<void> ready,
    required AuthBackend backend,
    Duration timeout = const Duration(seconds: 15),
  }) : _ready = ready,
       _backend = backend,
       _timeout = timeout {
    _ready.then((_) => _started = true).ignore();
  }

  final Future<void> _ready;
  final AuthBackend _backend;
  final Duration _timeout;

  /// Whether [_ready] has completed, for a caller that can't wait for it.
  bool _started = false;
  Future<AuthUser?>? _running;
  Future<AuthUser>? _signingIn;

  /// The saved user, or a new guest. Null when it could not sign in.
  /// Never throws. Calls made while one is running share its result.
  Future<AuthUser?> ensureGuest() =>
      _running ??= _ensureGuest().whenComplete(() {
        _running = null;
      });

  Future<AuthUser?> _ensureGuest() async {
    var expired = false;

    Future<AuthUser?> attempt() async {
      await _ready;
      // Firebase was ready too late. The caller already has its null, so
      // starting a sign-in now could race a later call and make two guests.
      if (expired) return null;
      return _backend.currentUser ?? await _signIn();
    }

    try {
      return await attempt().timeout(_timeout);
    } on Object catch (error) {
      expired = true;
      debugPrint('Guest sign-in failed: ${_code(error)}');
      return null;
    }
  }

  /// Opens Google's sign-in window. Never throws. Call it straight from the
  /// tap: browsers block a window that opens late, so nothing is awaited before
  /// the backend call, not even a guest sign-in that is still running.
  Future<SignInOutcome> signInWithGoogle() async {
    if (!_started) return SignInOutcome.unavailable;
    try {
      await _backend.signInWithGoogle();
      return SignInOutcome.signedIn;
    } on Object catch (error) {
      final code = _code(error);
      debugPrint('Google sign-in failed: $code');
      return switch (code) {
        'popup-closed-by-user' ||
        'cancelled-popup-request' => SignInOutcome.cancelled,
        'popup-blocked' => SignInOutcome.popupBlocked,
        'network-request-failed' => SignInOutcome.unavailable,
        _ => SignInOutcome.failed,
      };
    }
  }

  /// The saved user once Firebase has started, then each change. Emits nothing
  /// when Firebase can't start.
  Stream<AuthUser?> get userChanges async* {
    try {
      await _ready;
    } on Object {
      return;
    }
    yield* _backend.userChanges;
  }

  /// A sign-in can't be cancelled, so one that outlives its timeout is joined
  /// by the next call instead of starting a second guest.
  Future<AuthUser> _signIn() =>
      _signingIn ??= _backend.signInAsGuest().whenComplete(() {
        _signingIn = null;
      });

  /// Never the message, which can hold request details.
  static String _code(Object error) => switch (error) {
    FirebaseException(:final code) => code,
    TimeoutException() => 'timeout',
    _ => 'unknown',
  };
}

final authBackendProvider = Provider<AuthBackend>(
  (ref) => const FirebaseAuthBackend(),
);

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(
    ready: ref.watch(firebaseReadyProvider),
    backend: ref.watch(authBackendProvider),
  ),
);

/// Null until Firebase has started, and while nobody is signed in.
final authUserProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).userChanges,
);
