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

/// The Firebase calls, so tests can replace them. Use only once Firebase is
/// ready.
abstract interface class AuthBackend {
  /// The saved user, restored by the time Firebase is ready. On web the SDK
  /// checks it with Google at each launch and drops it if the server answers
  /// with an error such as a 503, though not when offline. The next guest then
  /// has a new uid, so nothing may assume that the uid is permanent.
  AuthUser? get currentUser;

  Future<AuthUser> signInAsGuest();
}

class FirebaseAuthBackend implements AuthBackend {
  const FirebaseAuthBackend();

  // Looked up on each use: it throws until Firebase has started.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  AuthUser? get currentUser {
    final user = _auth.currentUser;
    return user == null ? null : _toAuthUser(user);
  }

  @override
  Future<AuthUser> signInAsGuest() async =>
      _toAuthUser((await _auth.signInAnonymously()).user!);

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
       _timeout = timeout;

  final Future<void> _ready;
  final AuthBackend _backend;
  final Duration _timeout;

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
