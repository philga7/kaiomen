import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/auth_service.dart';

/// Records each call that signs someone in. Nothing here reaches Firebase.
class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  @override
  _FakeUser? currentUser;

  final calls = <String>[];
  AuthCredential? usedCredential;
  Object? linkError;
  Object? credentialError;
  Object? tokenError;

  @override
  Future<UserCredential> signInWithPopup(AuthProvider provider) async {
    calls.add('signInWithPopup ${provider.providerId}');
    return _signedInAs(_FakeUser(this, 'google'));
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    calls.add('signInWithCredential');
    usedCredential = credential;
    if (credentialError case final error?) throw error;
    return _signedInAs(_FakeUser(this, 'google'));
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    currentUser = null;
  }

  UserCredential _signedInAs(_FakeUser user) {
    currentUser = user;
    return _FakeUserCredential(user);
  }
}

class _FakeUser extends Fake implements User {
  _FakeUser(
    this._auth,
    this.uid, {
    this.isAnonymous = false,
    this.email,
    this.providerData = const [],
  });

  @override
  final String? email;

  @override
  final List<UserInfo> providerData;

  final _FakeFirebaseAuth _auth;

  @override
  final String uid;

  @override
  final bool isAnonymous;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    _auth.calls.add('getIdToken $forceRefresh');
    if (_auth.tokenError case final error?) throw error;
    return 'token';
  }

  @override
  Future<UserCredential> reauthenticateWithPopup(AuthProvider provider) async {
    _auth.calls.add('reauthenticateWithPopup ${provider.providerId}');
    return _FakeUserCredential(this);
  }

  @override
  Future<void> delete() async {
    _auth.calls.add('delete $uid');
    _auth.currentUser = null;
  }

  @override
  Future<UserCredential> linkWithPopup(AuthProvider provider) async {
    _auth.calls.add('linkWithPopup ${provider.providerId}');
    if (_auth.linkError case final error?) throw error;
    return _auth._signedInAs(_FakeUser(_auth, uid));
  }
}

class _FakeUserCredential extends Fake implements UserCredential {
  _FakeUserCredential(this.user);

  @override
  final User user;
}

void main() {
  late _FakeFirebaseAuth auth;
  late FirebaseAuthBackend backend;
  final credential = GoogleAuthProvider.credential(idToken: 'fake');

  setUp(() {
    auth = _FakeFirebaseAuth();
    backend = FirebaseAuthBackend(auth: () => auth);
  });

  void beGuest() =>
      auth.currentUser = _FakeUser(auth, 'guest', isAnonymous: true);

  test('a guest is linked, and keeps the same uid', () async {
    beGuest();

    final user = await backend.signInWithGoogle();

    expect(auth.calls, ['linkWithPopup google.com']);
    expect((user.uid, user.isGuest), ('guest', false));
  });

  test('with no user, signs in', () async {
    final user = await backend.signInWithGoogle();

    expect(auth.calls, ['signInWithPopup google.com']);
    expect(user.uid, 'google');
  });

  test('openExisting signs a guest in without linking', () async {
    beGuest();

    final user = await backend.signInWithGoogle(openExisting: true);

    expect(auth.calls, ['signInWithPopup google.com']);
    expect(user.uid, 'google');
  });

  for (final guest in [true, false]) {
    test('opens the window in the same turn, guest: $guest', () {
      if (guest) beGuest();

      unawaited(backend.signInWithGoogle());

      expect(auth.calls, hasLength(1));
    });
  }

  group('when the Google account already has an account', () {
    setUp(beGuest);

    test('signs in with the credential the error carries', () async {
      auth.linkError = FirebaseAuthException(
        code: 'credential-already-in-use',
        credential: credential,
      );

      final user = await backend.signInWithGoogle();

      expect(auth.calls, ['linkWithPopup google.com', 'signInWithCredential']);
      expect(auth.usedCredential, same(credential));
      expect(user.uid, 'google');
    });

    Matcher throwsCode(String code) => throwsA(
      isA<FirebaseAuthException>().having((e) => e.code, 'code', code),
    );

    test('passes the error on when it carries no credential', () async {
      auth.linkError = FirebaseAuthException(code: 'credential-already-in-use');

      await expectLater(
        backend.signInWithGoogle(),
        throwsCode('credential-already-in-use'),
      );
      expect(auth.calls, ['linkWithPopup google.com']);
    });

    for (final (code, thrown) in [
      ('invalid-credential', 'credential-already-in-use'),
      ('network-request-failed', 'network-request-failed'),
    ]) {
      test('a credential refused with $code gives $thrown', () async {
        auth
          ..linkError = FirebaseAuthException(
            code: 'credential-already-in-use',
            credential: credential,
          )
          ..credentialError = FirebaseAuthException(code: code);

        await expectLater(backend.signInWithGoogle(), throwsCode(thrown));
      });
    }
  });

  group('refreshSignIn', () {
    test('asks the server for a new token', () async {
      beGuest();

      await backend.refreshSignIn('guest');

      expect(auth.calls, ['getIdToken true']);
    });

    test('throws when the server refuses', () async {
      beGuest();
      auth.tokenError = FirebaseAuthException(code: 'user-token-expired');

      await expectLater(
        backend.refreshSignIn('guest'),
        throwsA(same(auth.tokenError)),
      );
    });

    test('throws when someone else, or nobody, is signed in', () async {
      await expectLater(backend.refreshSignIn('guest'), throwsStateError);
      beGuest();
      await expectLater(backend.refreshSignIn('other'), throwsStateError);
      expect(auth.calls, isEmpty);
    });
  });

  group('confirmWithGoogle', () {
    test('asks for Google again, in the same turn', () async {
      auth.currentUser = _FakeUser(auth, 'google');

      final confirmed = backend.confirmWithGoogle('google');

      expect(auth.calls, ['reauthenticateWithPopup google.com']);
      await confirmed;
    });

    test('throws when someone else, or nobody, is signed in', () async {
      await expectLater(backend.confirmWithGoogle('google'), throwsStateError);
      auth.currentUser = _FakeUser(auth, 'other');
      await expectLater(backend.confirmWithGoogle('google'), throwsStateError);
      expect(auth.calls, isEmpty);
    });
  });

  group('deleteUser', () {
    test('deletes the user', () async {
      auth.currentUser = _FakeUser(auth, 'google');

      await backend.deleteUser('google');

      expect(auth.calls, ['delete google']);
    });

    test('throws when someone else, or nobody, is signed in', () async {
      await expectLater(backend.deleteUser('google'), throwsStateError);
      auth.currentUser = _FakeUser(auth, 'other');
      await expectLater(backend.deleteUser('google'), throwsStateError);
      expect(auth.calls, isEmpty);
    });
  });

  group('email', () {
    test('is the user\'s own', () {
      auth.currentUser = _FakeUser(auth, 'google', email: 'r@example.com');

      expect(backend.currentUser?.email, 'r@example.com');
    });

    test('comes from Google when a linked guest has none', () {
      auth.currentUser = _FakeUser(
        auth,
        'google',
        providerData: [
          UserInfo.fromJson({
            'uid': '1',
            'providerId': 'google.com',
            'email': 'r@example.com',
            'isAnonymous': false,
            'isEmailVerified': true,
          }),
        ],
      );

      expect(backend.currentUser?.email, 'r@example.com');
    });

    test('is null for a guest', () {
      beGuest();

      expect(backend.currentUser?.email, isNull);
    });
  });

  test('signOut signs out', () async {
    beGuest();

    await backend.signOut();

    expect(auth.calls, ['signOut']);
    expect(backend.currentUser, isNull);
  });

  test('another linking error does not sign in, credential or not', () async {
    beGuest();
    auth.linkError = FirebaseAuthException(
      code: 'popup-closed-by-user',
      credential: credential,
    );

    await expectLater(
      backend.signInWithGoogle(),
      throwsA(same(auth.linkError)),
    );
    expect(auth.calls, ['linkWithPopup google.com']);
  });
}
