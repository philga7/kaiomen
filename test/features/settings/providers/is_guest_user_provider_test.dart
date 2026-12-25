import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../../support/fake_auth_backend.dart';

const _guest = AuthUser(uid: 'guest', isGuest: true);
const _google = AuthUser(uid: 'google', isGuest: false);

Future<ProviderContainer> _container(
  FakeAuthBackend backend, {
  Future<void>? ready,
}) async {
  final container = ProviderContainer(
    overrides: [
      firebaseReadyProvider.overrideWithValue(ready ?? Future.value()),
      authBackendProvider.overrideWithValue(backend),
    ],
  );
  addTearDown(container.dispose);
  container.listen(isGuestUserProvider, (_, _) {});
  await pumpEventQueue();
  return container;
}

void main() {
  for (final (name, user, isGuest) in [
    ('no user', null, true),
    ('a guest', _guest, true),
    ('a Google user', _google, false),
  ]) {
    test('is $isGuest for $name', () async {
      final container = await _container(FakeAuthBackend(currentUser: user));

      expect(container.read(isGuestUserProvider), isGuest);
    });
  }

  test('is true while Firebase has not started', () async {
    final container = await _container(
      FakeAuthBackend(currentUser: _google),
      ready: Completer<void>().future,
    );

    expect(container.read(isGuestUserProvider), isTrue);
  });

  test('follows a guest who signs in with Google', () async {
    final backend = FakeAuthBackend(currentUser: _guest);
    final container = await _container(backend);
    expect(container.read(isGuestUserProvider), isTrue);

    await container.read(authServiceProvider).signInWithGoogle();
    await pumpEventQueue();

    expect(container.read(isGuestUserProvider), isFalse);
  });
}
