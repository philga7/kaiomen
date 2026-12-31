import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';

import '../../support/fake_auth_backend.dart';

const _guest = AuthUser(uid: 'guest', isGuest: true);
const _timeout = Duration(seconds: 15);

AuthService _service(FakeAuthBackend backend, {Future<void>? ready}) =>
    AuthService(ready: ready ?? Future.value(), backend: backend);

void main() {
  group('ensureGuest', () {
    test('returns the saved user without signing in', () async {
      const saved = AuthUser(uid: 'saved', isGuest: false);
      final backend = FakeAuthBackend(currentUser: saved);

      expect(await _service(backend).ensureGuest(), same(saved));
      expect(backend.signIns, 0);
    });

    test('signs in once when there is no user', () async {
      final backend = FakeAuthBackend();
      final service = _service(backend);

      final user = await service.ensureGuest();

      expect(user?.uid, 'guest-1');
      expect(user?.isGuest, isTrue);
      expect((await service.ensureGuest())?.uid, 'guest-1');
      expect(backend.signIns, 1);
    });

    test('reads the saved user only after Firebase is ready', () async {
      final ready = Completer<void>();
      final backend = FakeAuthBackend();
      final result = _service(backend, ready: ready.future).ensureGuest();
      await pumpEventQueue();
      expect(backend.signIns, 0);

      backend.currentUser = _guest;
      ready.complete();

      expect(await result, same(_guest));
      expect(backend.signIns, 0);
    });

    test('two calls at once share one sign-in', () async {
      final backend = FakeAuthBackend();
      final service = _service(backend);

      final users = await Future.wait([
        service.ensureGuest(),
        service.ensureGuest(),
      ]);

      expect(users.map((user) => user?.uid), ['guest-1', 'guest-1']);
      expect(backend.signIns, 1);
    });

    test(
      'a refused sign-in gives null, and a later call tries again',
      () async {
        final backend = FakeAuthBackend(
          onSignIn: () async => throw StateError('refused'),
        );
        final service = _service(backend);
        expect(await service.ensureGuest(), isNull);

        backend.onSignIn = null;

        expect((await service.ensureGuest())?.uid, 'guest-2');
      },
    );

    test('gives null when Firebase fails to start', () async {
      final backend = FakeAuthBackend();
      final service = _service(
        backend,
        ready: Future.error(StateError('no Firebase')),
      );

      expect(await service.ensureGuest(), isNull);
      expect(backend.signIns, 0);
    });
  });

  // A guest reply that arrives after Google finishes replaces the Google user.
  group('ensureGuest while Google\'s window is open', () {
    testWidgets('makes no guest when the reader signs in', (tester) async {
      final window = Completer<AuthUser>();
      final backend = FakeAuthBackend(onGoogleSignIn: () => window.future);
      final service = _service(backend);
      await tester.pump();
      final signIn = service.signInWithGoogle();

      final result = service.ensureGuest();
      // As long as the reader likes.
      await tester.pump(const Duration(minutes: 5));
      expect(backend.signIns, 0);
      expect(service.guestSigningIn.value, isFalse);

      const reader = AuthUser(uid: 'google', isGuest: false);
      window.complete(reader);
      await tester.pump();

      expect(await signIn, SignInOutcome.signedIn);
      expect(await result, same(reader));
      expect(backend.signIns, 0);
      expect(backend.currentUser, same(reader));
    });

    testWidgets('makes one when the reader closes it', (tester) async {
      final window = Completer<AuthUser>();
      final backend = FakeAuthBackend(onGoogleSignIn: () => window.future);
      final service = _service(backend);
      await tester.pump();
      final signIn = service.signInWithGoogle();
      final result = service.ensureGuest();
      await tester.pump(const Duration(minutes: 5));

      window.completeError(FirebaseAuthException(code: 'popup-closed-by-user'));
      await tester.pump();

      expect(await signIn, SignInOutcome.cancelled);
      expect((await result)?.uid, 'guest-1');
      expect(backend.signIns, 1);
    });

    testWidgets('waits for the last of two windows', (tester) async {
      final windows = [Completer<AuthUser>(), Completer<AuthUser>()];
      var opened = 0;
      final backend = FakeAuthBackend(
        onGoogleSignIn: () => windows[opened++].future,
      );
      final service = _service(backend);
      await tester.pump();
      unawaited(service.signInWithGoogle());
      unawaited(service.signInWithGoogle());
      unawaited(service.ensureGuest());

      windows[0].completeError(
        FirebaseAuthException(code: 'cancelled-popup-request'),
      );
      await tester.pump();
      expect(backend.signIns, 0);

      windows[1].complete(const AuthUser(uid: 'google', isGuest: false));
      await tester.pump();
      expect(backend.signIns, 0);
      expect(backend.currentUser?.uid, 'google');
    });
  });

  // testWidgets runs on a fake clock, so the timeout passes at once.
  group('ensureGuest timeout', () {
    testWidgets('gives null when Firebase never gets ready', (tester) async {
      final backend = FakeAuthBackend();
      final service = _service(backend, ready: Completer<void>().future);
      var done = false;
      AuthUser? user = _guest;
      unawaited(
        service.ensureGuest().then((value) {
          user = value;
          done = true;
        }),
      );

      await tester.pump(_timeout - const Duration(seconds: 1));
      expect(done, isFalse);
      await tester.pump(const Duration(seconds: 1));

      expect(done, isTrue);
      expect(user, isNull);
    });

    testWidgets('an attempt that timed out does not sign in when Firebase is '
        'ready late', (tester) async {
      final ready = Completer<void>();
      final backend = FakeAuthBackend();
      final service = _service(backend, ready: ready.future);
      unawaited(service.ensureGuest());
      await tester.pump(_timeout);

      ready.complete();
      await tester.pump();
      expect(backend.signIns, 0);

      final later = service.ensureGuest();
      await tester.pump();
      expect((await later)?.uid, 'guest-1');
      expect(backend.signIns, 1);
    });

    testWidgets('one timeout covers the wait and the sign-in together', (
      tester,
    ) async {
      final ready = Completer<void>();
      final backend = FakeAuthBackend(
        onSignIn: () => Completer<AuthUser>().future,
      );
      var done = false;
      unawaited(
        _service(
          backend,
          ready: ready.future,
        ).ensureGuest().then((_) => done = true),
      );
      await tester.pump(const Duration(seconds: 10));
      ready.complete();
      await tester.pump();
      expect(backend.signIns, 1);

      await tester.pump(const Duration(seconds: 5));

      expect(done, isTrue);
    });

    testWidgets('a later call joins a sign-in that outlived its timeout', (
      tester,
    ) async {
      final slow = Completer<AuthUser>();
      final backend = FakeAuthBackend(onSignIn: () => slow.future);
      final service = _service(backend);
      AuthUser? first = _guest;
      unawaited(service.ensureGuest().then((user) => first = user));
      await tester.pump(_timeout);
      expect(first, isNull);

      final later = service.ensureGuest();
      await tester.pump();
      slow.complete(_guest);
      await tester.pump();

      expect(await later, same(_guest));
      expect(backend.signIns, 1);
    });

    testWidgets(
      'a sign-in refused after the timeout is not an uncaught error',
      (tester) async {
        final slow = Completer<AuthUser>();
        final service = _service(FakeAuthBackend(onSignIn: () => slow.future));
        unawaited(service.ensureGuest());
        await tester.pump(_timeout);

        slow.completeError(StateError('refused late'));
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('signInWithGoogle', () {
    for (final (code, outcome) in [
      ('popup-closed-by-user', SignInOutcome.cancelled),
      ('cancelled-popup-request', SignInOutcome.cancelled),
      ('user-cancelled', SignInOutcome.cancelled),
      ('provider-already-linked', SignInOutcome.signedIn),
      ('credential-already-in-use', SignInOutcome.tapAgain),
      ('popup-blocked', SignInOutcome.popupBlocked),
      ('network-request-failed', SignInOutcome.unavailable),
      ('operation-not-allowed', SignInOutcome.failed),
    ]) {
      test('$code gives ${outcome.name}', () async {
        final service = _service(
          FakeAuthBackend(
            onGoogleSignIn: () async => throw FirebaseAuthException(code: code),
          ),
        );
        await pumpEventQueue();

        expect(await service.signInWithGoogle(), outcome);
      });
    }

    test('an error that is not from Firebase gives failed', () async {
      final service = _service(
        FakeAuthBackend(onGoogleSignIn: () async => throw StateError('odd')),
      );
      await pumpEventQueue();

      expect(await service.signInWithGoogle(), SignInOutcome.failed);
    });

    test('success gives signedIn', () async {
      final backend = FakeAuthBackend(currentUser: _guest);
      final service = _service(backend);
      await pumpEventQueue();

      expect(await service.signInWithGoogle(), SignInOutcome.signedIn);
      expect(backend.currentUser?.isGuest, isFalse);
    });

    for (final (name, ready) in [
      ('has not started', () => Completer<void>().future),
      (
        'failed to start',
        () => Future<void>.error(StateError('no Firebase'))..ignore(),
      ),
    ]) {
      test(
        'gives unavailable with no backend call when Firebase $name',
        () async {
          final backend = FakeAuthBackend();
          final service = _service(backend, ready: ready());
          await pumpEventQueue();

          expect(await service.signInWithGoogle(), SignInOutcome.unavailable);
          expect(backend.googleSignIns, 0);
        },
      );
    }

    test('calls the backend in the same turn, even while a guest sign-in is '
        'running', () async {
      final backend = FakeAuthBackend(
        onSignIn: () => Completer<AuthUser>().future,
      );
      final service = _service(backend);
      unawaited(service.ensureGuest());
      await pumpEventQueue();
      expect(backend.signIns, 1);

      unawaited(service.signInWithGoogle());

      expect(backend.googleSignIns, 1);
    });
  });

  group('guestSigningIn', () {
    for (final succeeds in [true, false]) {
      test('is true until the guest sign-in '
          '${succeeds ? 'succeeds' : 'fails'}', () async {
        final guest = Completer<AuthUser>();
        final service = _service(FakeAuthBackend(onSignIn: () => guest.future));
        expect(service.guestSigningIn.value, isFalse);

        final result = service.ensureGuest();
        await pumpEventQueue();
        expect(service.guestSigningIn.value, isTrue);

        succeeds
            ? guest.complete(_guest)
            : guest.completeError(StateError('refused'));
        await result;
        expect(service.guestSigningIn.value, isFalse);
      });
    }

    testWidgets('stays true when the guest sign-in outlives its timeout', (
      tester,
    ) async {
      final slow = Completer<AuthUser>();
      final service = _service(FakeAuthBackend(onSignIn: () => slow.future));
      unawaited(service.ensureGuest());
      await tester.pump(_timeout);
      expect(service.guestSigningIn.value, isTrue);

      slow.complete(_guest);
      await tester.pump();
      expect(service.guestSigningIn.value, isFalse);
    });

    test('stays false when there is a saved user', () async {
      final service = _service(FakeAuthBackend(currentUser: _guest));
      var changes = 0;
      service.guestSigningIn.addListener(() => changes++);

      await service.ensureGuest();

      expect(changes, 0);
    });
  });

  group('userChanges', () {
    test(
      'waits for Firebase, then gives the saved user and each change',
      () async {
        final ready = Completer<void>();
        final backend = FakeAuthBackend(currentUser: _guest);
        final service = _service(backend, ready: ready.future);
        final seen = <(String?, bool?)>[];
        final subscription = service.userChanges.listen(
          (user) => seen.add((user?.uid, user?.isGuest)),
        );
        addTearDown(subscription.cancel);
        await pumpEventQueue();
        expect(seen, isEmpty);

        ready.complete();
        await pumpEventQueue();
        expect(seen, [('guest', true)]);

        await service.signInWithGoogle();
        await pumpEventQueue();
        expect(seen, [('guest', true), ('guest', false)]);
      },
    );

    test('ends without an error when Firebase fails to start', () async {
      final service = _service(
        FakeAuthBackend(),
        ready: Future.error(StateError('no Firebase')),
      );

      expect(await service.userChanges.toList(), isEmpty);
    });
  });

  group('providers', () {
    test('reading the default firebaseReadyProvider raises no uncaught '
        'error', () async {
      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        final container = ProviderContainer();
        container.read(firebaseReadyProvider);
        await pumpEventQueue();
        container.dispose();
      }, (error, _) => uncaught.add(error));

      expect(uncaught, isEmpty);
    });

    test('the defaults give null when Firebase was not started', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(await container.read(authServiceProvider).ensureGuest(), isNull);
    });

    test('the Firebase backend can be created before Firebase starts', () {
      expect(FirebaseAuthBackend.new, returnsNormally);
    });
  });

  group('signOut', () {
    test('is true once signed out', () async {
      final backend = FakeAuthBackend(currentUser: _guest);

      expect(await _service(backend).signOut(), isTrue);
      expect(backend.currentUser, isNull);
    });

    test('is false when it fails', () async {
      final backend = FakeAuthBackend(currentUser: _guest)
        ..onSignOut = () async => throw StateError('refused');

      expect(await _service(backend).signOut(), isFalse);
      expect(backend.currentUser, same(_guest));
    });
  });

  group('confirmWithGoogle', () {
    const reader = AuthUser(uid: 'a', isGuest: false);

    test('is unavailable before Firebase has started', () async {
      final backend = FakeAuthBackend(currentUser: reader);
      final service = AuthService(
        ready: Completer<void>().future,
        backend: backend,
      );

      expect(await service.confirmWithGoogle('a'), GoogleCheck.failed);
      expect(backend.googleConfirms, 0);
    });

    test('another account, while this one still exists, fails', () async {
      final backend = FakeAuthBackend(currentUser: reader)
        ..onConfirmGoogle = () async =>
            throw FirebaseAuthException(code: 'user-mismatch');
      final service = _service(backend);
      await pumpEventQueue();

      expect(await service.confirmWithGoogle('a'), GoogleCheck.failed);
      expect(backend.currentUser, same(reader));
    });
  });

  group('refreshSignIn', () {
    test('signs nobody else out when the account is gone', () async {
      const other = AuthUser(uid: 'b', isGuest: false);
      final backend = FakeAuthBackend(
        currentUser: const AuthUser(uid: 'a', isGuest: false),
      );
      backend.onRefreshSignIn = (_) async {
        backend.currentUser = other;
        throw FirebaseAuthException(code: 'user-token-expired');
      };

      await expectLater(
        _service(backend).refreshSignIn('a'),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(backend.currentUser, same(other));
    });
  });
}
