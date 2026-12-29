import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_ready.dart';

class AuthUser {
  const AuthUser({required this.uid, required this.isGuest, this.email});

  final String uid;
  final bool isGuest;

  /// Null for a guest.
  final String? email;
}

/// How a sign-in the reader asked for ended.
enum SignInOutcome {
  signedIn,
  cancelled,
  popupBlocked,
  unavailable,
  failed,

  /// The Google account already has a Kaiomen account, and only another tap can
  /// open it. That tap passes `openExisting`.
  tapAgain,
}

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

  /// Opens Google's window. Web only. A guest keeps their uid, unless that
  /// Google account already has a Kaiomen account: then the guest is replaced.
  /// [openExisting] skips the guest and signs in to the Google account itself.
  Future<AuthUser> signInWithGoogle({bool openExisting = false});

  /// Asks the server for a new sign-in token for [uid]. Throws when it refuses,
  /// as it does for a deleted account, when it can't be reached, and when
  /// [uid] is no longer the current user.
  Future<void> refreshSignIn(String uid);

  Future<void> signOut();
}

/// The Google account already has a Kaiomen account.
const _accountInUse = 'credential-already-in-use';

class FirebaseAuthBackend implements AuthBackend {
  /// Tests pass their own [auth].
  const FirebaseAuthBackend({FirebaseAuth Function() auth = _instance})
    : _lookUp = auth;

  final FirebaseAuth Function() _lookUp;

  static FirebaseAuth _instance() => FirebaseAuth.instance;

  // Looked up on each use: it throws until Firebase has started.
  FirebaseAuth get _auth => _lookUp();

  @override
  AuthUser? get currentUser => _toAuthUserOrNull(_auth.currentUser);

  @override
  Stream<AuthUser?> get userChanges =>
      _auth.userChanges().map(_toAuthUserOrNull);

  @override
  Future<AuthUser> signInAsGuest() async =>
      _toAuthUser((await _auth.signInAnonymously()).user!);

  @override
  Future<AuthUser> signInWithGoogle({bool openExisting = false}) async {
    final user = _auth.currentUser;
    // Nothing is awaited before either window opens, or the browser blocks it.
    final result = user != null && user.isAnonymous && !openExisting
        ? await _linkGuest(user)
        : await _auth.signInWithPopup(GoogleAuthProvider());
    return _toAuthUser(result.user!);
  }

  @override
  Future<void> refreshSignIn(String uid) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw StateError('That user is not signed in');
    }
    await user.getIdToken(true);
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<UserCredential> _linkGuest(User guest) async {
    try {
      return await guest.linkWithPopup(GoogleAuthProvider());
    } on FirebaseAuthException catch (inUse) {
      final credential = inUse.credential;
      if (inUse.code != _accountInUse || credential == null) rethrow;
      try {
        return await _auth.signInWithCredential(credential);
      } on FirebaseAuthException catch (error) {
        if (error.code == 'network-request-failed') rethrow;
        // The credential can be unusable. A new window still works.
        throw inUse;
      }
    }
  }

  static AuthUser? _toAuthUserOrNull(User? user) =>
      user == null ? null : _toAuthUser(user);

  static AuthUser _toAuthUser(User user) => AuthUser(
    uid: user.uid,
    isGuest: user.isAnonymous,
    // Firebase leaves the user's own email empty when a guest adds Google.
    email:
        user.email ??
        user.providerData.map((info) => info.email).nonNulls.firstOrNull,
  );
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
  final _guestSigningIn = ValueNotifier(false);

  /// Whether a guest sign-in is on its way. Google must wait for it: a guest
  /// reply that arrives after Google finishes replaces the Google user.
  ValueListenable<bool> get guestSigningIn => _guestSigningIn;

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
      debugPrint('Guest sign-in failed: ${firebaseErrorCode(error)}');
      return null;
    }
  }

  /// Opens Google's sign-in window. Never throws. Call it straight from the
  /// tap: browsers block a window that opens late, so nothing is awaited before
  /// the backend call. The button must be off while [guestSigningIn] is true.
  Future<SignInOutcome> signInWithGoogle({bool openExisting = false}) async {
    if (!_started) return SignInOutcome.unavailable;
    try {
      await _backend.signInWithGoogle(openExisting: openExisting);
      return SignInOutcome.signedIn;
    } on Object catch (error) {
      final code = firebaseErrorCode(error);
      debugPrint('Google sign-in failed: $code');
      return switch (code) {
        'popup-closed-by-user' ||
        'user-cancelled' ||
        'cancelled-popup-request' => SignInOutcome.cancelled,
        'provider-already-linked' => SignInOutcome.signedIn,
        _accountInUse => SignInOutcome.tapAgain,
        'popup-blocked' => SignInOutcome.popupBlocked,
        'network-request-failed' => SignInOutcome.unavailable,
        _ => SignInOutcome.failed,
      };
    }
  }

  /// Whether the reader is now signed out. Never throws.
  Future<bool> signOut() async {
    try {
      await _ready;
      await _backend.signOut();
      return true;
    } on Object catch (error) {
      debugPrint('Sign-out failed: ${firebaseErrorCode(error)}');
      return false;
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
  Future<AuthUser> _signIn() {
    if (_signingIn case final running?) return running;
    _guestSigningIn.value = true;
    return _signingIn = _backend.signInAsGuest().whenComplete(() {
      _signingIn = null;
      _guestSigningIn.value = false;
    });
  }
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

/// [AuthService.guestSigningIn], for widgets to watch.
final guestSigningInProvider = Provider<bool>((ref) {
  final signingIn = ref.watch(authServiceProvider).guestSigningIn;
  void refresh() => ref.invalidateSelf();
  signingIn.addListener(refresh);
  ref.onDispose(() => signingIn.removeListener(refresh));
  return signingIn.value;
});

/// Null until Firebase has started, and while nobody is signed in.
final authUserProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authServiceProvider).userChanges,
);
