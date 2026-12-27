import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';

import '../../../support/fake_auth_backend.dart';
import '../../../support/in_memory_local_store.dart';

const _googleLabel = 'Continue with Google';
const _errorLines = [
  AppStrings.signInPopupBlocked,
  AppStrings.signInUnavailable,
  AppStrings.signInFailed,
  AppStrings.signInTapAgain,
];

late InMemoryLocalStore _store;

/// Opens `/sign-in` in the app's own router with the button turned on, as a
/// reader who has not onboarded.
Future<GoRouter> _pump(
  WidgetTester tester,
  FakeAuthBackend backend, {
  Future<void>? ready,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // The default test font is far wider than the app's; layout is not under
  // test.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('overflowed')) return;
    originalOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = originalOnError);

  tester.platformDispatcher.defaultRouteNameTestValue = '/sign-in';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

  _store = InMemoryLocalStore();
  final container = ProviderContainer(
    overrides: [
      localStoreServiceProvider.overrideWithValue(_store),
      signInEnabledProvider.overrideWithValue(true),
      firebaseReadyProvider.overrideWithValue(ready ?? Future.value()),
      authBackendProvider.overrideWithValue(backend),
    ],
  );
  addTearDown(container.dispose);
  final router = container.read(routerProvider);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(SignInScreen), findsOneWidget);
  return router;
}

Future<void> _tapGoogle(WidgetTester tester) async {
  await tester.tap(find.text(_googleLabel));
  await tester.pumpAndSettle();
}

InkWell _googleInkWell(WidgetTester tester, String label) => tester.widget(
  find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
);

void _expectStillHere({String? line}) {
  expect(find.byType(SignInScreen), findsOneWidget);
  expect(_store.settings.onboardingComplete, isFalse);
  for (final text in _errorLines) {
    expect(find.text(text), text == line ? findsOneWidget : findsNothing);
  }
}

void main() {
  test('sign-in is still turned off', () {
    expect(AppFlags.signInEnabled, isFalse);
  });

  testWidgets('success leaves the screen', (tester) async {
    final backend = FakeAuthBackend();
    await _pump(tester, backend);

    await _tapGoogle(tester);

    expect(backend.googleSignIns, 1);
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(_store.settings.onboardingComplete, isTrue);
  });

  testWidgets('cancel stays with no message', (tester) async {
    final backend = FakeAuthBackend(
      onGoogleSignIn: () async =>
          throw FirebaseAuthException(code: 'popup-closed-by-user'),
    );
    await _pump(tester, backend);

    await _tapGoogle(tester);

    expect(backend.googleSignIns, 1);
    _expectStillHere();
    expect(find.text(_googleLabel), findsOneWidget);
  });

  for (final (code, line) in [
    ('popup-blocked', AppStrings.signInPopupBlocked),
    ('network-request-failed', AppStrings.signInUnavailable),
    ('internal-error', AppStrings.signInFailed),
  ]) {
    testWidgets('$code stays and shows its line until the next try', (
      tester,
    ) async {
      final backend = FakeAuthBackend(
        onGoogleSignIn: () async => throw FirebaseAuthException(code: code),
      );
      await _pump(tester, backend);

      await _tapGoogle(tester);
      _expectStillHere(line: line);

      final retry = Completer<AuthUser>();
      backend.onGoogleSignIn = () => retry.future;
      await tester.tap(find.text(_googleLabel));
      await tester.pump();
      _expectStillHere();
    });
  }

  testWidgets('says Google is out of reach when Firebase has not started', (
    tester,
  ) async {
    final backend = FakeAuthBackend();
    await _pump(tester, backend, ready: Completer<void>().future);

    await _tapGoogle(tester);

    expect(backend.googleSignIns, 0);
    _expectStillHere(line: AppStrings.signInUnavailable);
  });

  testWidgets('a double tap makes one call, in the same turn as the tap', (
    tester,
  ) async {
    final popup = Completer<AuthUser>();
    final backend = FakeAuthBackend(onGoogleSignIn: () => popup.future);
    await _pump(tester, backend);
    final onTap = _googleInkWell(tester, _googleLabel).onTap!;

    onTap();
    expect(backend.googleSignIns, 1);
    onTap();
    await tester.pump();

    expect(backend.googleSignIns, 1);
    _expectStillHere();

    popup.complete(const AuthUser(uid: 'google', isGuest: false));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('an account in use asks for a second tap, which opens it', (
    tester,
  ) async {
    final backend = FakeAuthBackend(
      currentUser: const AuthUser(uid: 'guest', isGuest: true),
      onGoogleSignIn: () async =>
          throw FirebaseAuthException(code: 'credential-already-in-use'),
    );
    await _pump(tester, backend);

    await _tapGoogle(tester);
    _expectStillHere(line: AppStrings.signInTapAgain);
    expect(backend.openExistingCalls, [false]);

    backend.onGoogleSignIn = null;
    await _tapGoogle(tester);

    expect(backend.openExistingCalls, [false, true]);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('closing the second window does not start over', (tester) async {
    var code = 'credential-already-in-use';
    final backend = FakeAuthBackend(
      onGoogleSignIn: () async => throw FirebaseAuthException(code: code),
    );
    await _pump(tester, backend);
    await _tapGoogle(tester);

    code = 'popup-closed-by-user';
    await _tapGoogle(tester);
    _expectStillHere();
    await _tapGoogle(tester);

    expect(backend.openExistingCalls, [false, true, true]);
  });

  for (final succeeds in [true, false]) {
    testWidgets('the button waits for a guest sign-in that '
        '${succeeds ? 'succeeds' : 'fails'}', (tester) async {
      final guest = Completer<AuthUser>();
      final backend = FakeAuthBackend(onSignIn: () => guest.future);
      await _pump(tester, backend);
      final onTap = _googleInkWell(tester, _googleLabel).onTap!;

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SignInScreen)),
      );
      unawaited(container.read(authServiceProvider).ensureGuest());
      await tester.idle();
      // The screen has not been redrawn yet, so the old button can still be
      // tapped.
      onTap();
      expect(backend.googleSignIns, 0);

      await tester.pumpAndSettle();
      expect(find.text(_googleLabel), findsNothing);
      expect(_googleInkWell(tester, AppStrings.signInOneMoment).onTap, isNull);

      succeeds
          ? guest.complete(const AuthUser(uid: 'guest', isGuest: true))
          : guest.completeError(StateError('refused'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.signInOneMoment), findsNothing);

      _googleInkWell(tester, _googleLabel).onTap!();
      expect(backend.googleSignIns, 1);
      await tester.pumpAndSettle();
      expect(backend.currentUser?.uid, succeeds ? 'guest' : 'google-1');
    });
  }

  testWidgets('an old message is gone when the screen opens again', (
    tester,
  ) async {
    final backend = FakeAuthBackend(
      onGoogleSignIn: () async =>
          throw FirebaseAuthException(code: 'popup-blocked'),
    );
    final router = await _pump(tester, backend);
    await _tapGoogle(tester);
    _expectStillHere(line: AppStrings.signInPopupBlocked);

    router.go('/onboarding/welcome');
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsNothing);
    router.go('/sign-in');
    await tester.pumpAndSettle();

    _expectStillHere();
  });

  testWidgets('leaving while the window is open raises no error', (
    tester,
  ) async {
    final popup = Completer<AuthUser>();
    final router = await _pump(
      tester,
      FakeAuthBackend(onGoogleSignIn: () => popup.future),
    );
    await tester.tap(find.text(_googleLabel));
    await tester.pump();

    router.go('/onboarding/welcome');
    await tester.pumpAndSettle();
    popup.completeError(FirebaseAuthException(code: 'popup-closed-by-user'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_store.settings.onboardingComplete, isFalse);
  });

  testWidgets('a sign-in that succeeds after leaving does not end onboarding', (
    tester,
  ) async {
    final popup = Completer<AuthUser>();
    final router = await _pump(
      tester,
      FakeAuthBackend(onGoogleSignIn: () => popup.future),
    );
    await tester.tap(find.text(_googleLabel));
    await tester.pump();

    router.go('/onboarding/welcome');
    await tester.pumpAndSettle();
    popup.complete(const AuthUser(uid: 'google-1', isGuest: false));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_store.settings.onboardingComplete, isFalse);
  });

  for (final isWeb in [true, false]) {
    testWidgets('Apple button with isWeb $isWeb', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => SignInScreen(isWeb: isWeb),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localStoreServiceProvider.overrideWithValue(InMemoryLocalStore()),
            authBackendProvider.overrideWithValue(FakeAuthBackend()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      expect(
        find.text('Continue with Apple'),
        isWeb ? findsNothing : findsOneWidget,
      );
      expect(find.text(_googleLabel), findsOneWidget);
    });
  }
}
