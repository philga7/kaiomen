import 'dart:async';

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
}
