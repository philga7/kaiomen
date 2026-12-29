import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../support/fake_analytics_backend.dart';
import '../../support/fake_auth_backend.dart';
import '../../support/in_memory_local_store.dart';

const _google = AuthUser(uid: 'google-1', isGuest: false);
const _onboarded = UserSettings(
  onboardingComplete: true,
  privacyNoticeSeen: true,
);

/// Fails the writes that would finish onboarding until [failing] is cleared.
class _FailingStore extends InMemoryLocalStore {
  bool failing = true;

  @override
  Future<void> writeSettings(UserSettings value) async {
    if (failing && value.onboardingComplete) throw StateError('disk full');
    await super.writeSettings(value);
  }
}

late FakeAnalyticsBackend _analytics;

void _expectOnlySignIn() {
  final (name, parameters) = _analytics.events.single;
  expect(name, 'sign_in');
  expect(parameters, {'method': 'google'});
}

/// The whole app on the counted site, with the Google button turned on.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required String location,
  InMemoryLocalStore? store,
  FakeAuthBackend? auth,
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

  tester.platformDispatcher.defaultRouteNameTestValue = location;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

  _analytics = FakeAnalyticsBackend();
  final container = ProviderContainer(
    overrides: [
      siteHostProvider.overrideWithValue('kaiomen.informedcrew.com'),
      signInEnabledProvider.overrideWithValue(true),
      localStoreServiceProvider.overrideWithValue(
        store ?? InMemoryLocalStore(),
      ),
      firebaseReadyProvider.overrideWithValue(Future.value()),
      analyticsBackendProvider.overrideWithValue(_analytics),
      authBackendProvider.overrideWithValue(auth ?? FakeAuthBackend()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const App()),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _welcomeToSabbath(WidgetTester tester) async {
  await _tap(tester, 'CONTINUE');
  await _tap(tester, 'Continue');
}

void main() {
  group('onboarding_complete', () {
    for (final (choice, leave, minutes) in [
      ('5 min', 'Continue', 5),
      ('10 min', 'Continue', 10),
      ("I'll decide later", 'Continue', null),
      ('5 min', 'Skip for now', null),
    ]) {
      for (final (button, sabbathSet) in [
        ('Get Started', 1),
        ('No thanks', 0),
      ]) {
        testWidgets('"$choice", "$leave", "$button"', (tester) async {
          await _pump(tester, location: '/onboarding/welcome');
          await _tap(tester, 'CONTINUE');
          await _tap(tester, choice);
          await _tap(tester, leave);
          expect(_analytics.calls, isEmpty);

          await _tap(tester, button);

          expect(find.byType(HomeScreen), findsOneWidget);
          final (name, parameters) = _analytics.events.single;
          expect(name, 'onboarding_complete');
          expect(parameters, {
            'time_minutes': ?minutes,
            'sabbath_set': sabbathSet,
          });
        });
      }
    }

    testWidgets('a time changed after going back is the one sent', (
      tester,
    ) async {
      await _pump(tester, location: '/onboarding/welcome');
      await _welcomeToSabbath(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tap(tester, '5 min');
      await _tap(tester, 'Continue');
      await _tap(tester, 'Get Started');

      expect(_analytics.events.single.$2, {
        'time_minutes': 5,
        'sabbath_set': 1,
      });
    });

    testWidgets('a double tap counts once', (tester) async {
      await _pump(tester, location: '/onboarding/welcome');
      await _welcomeToSabbath(tester);
      final onPressed = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .onPressed!;

      onPressed();
      onPressed();
      await tester.pumpAndSettle();

      expect(_analytics.events, hasLength(1));
    });

    testWidgets('opening onboarding again counts nothing', (tester) async {
      final app = await _pump(tester, location: '/onboarding/welcome');
      await _welcomeToSabbath(tester);
      await _tap(tester, 'Get Started');
      app.read(routerProvider).go('/onboarding/sabbath');
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_analytics.events, hasLength(1));
    });

    testWidgets('a failed save counts nothing, the next try counts once', (
      tester,
    ) async {
      final store = _FailingStore();
      await _pump(tester, location: '/onboarding/welcome', store: store);
      await _welcomeToSabbath(tester);
      await _tap(tester, 'Get Started');
      expect(tester.takeException(), isA<StateError>());
      expect(_analytics.calls, isEmpty);

      store.failing = false;
      await _welcomeToSabbath(tester);
      await _tap(tester, 'Get Started');
      expect(_analytics.events, hasLength(1));
    });

    testWidgets('leaving through "Continue as guest" is not counted', (
      tester,
    ) async {
      await _pump(tester, location: '/onboarding/welcome');
      await _tap(tester, 'I already have an account');
      await _tap(tester, 'Continue as guest');

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(_analytics.events, isEmpty);
    });
  });

  group('sign_in', () {
    testWidgets('from Welcome counts once, when onboarding is saved', (
      tester,
    ) async {
      await _pump(tester, location: '/onboarding/welcome');
      await _tap(tester, 'I already have an account');
      await _tap(tester, 'Continue with Google');

      expect(find.byType(HomeScreen), findsOneWidget);
      _expectOnlySignIn();
    });

    testWidgets('after onboarding counts only the sign-in', (tester) async {
      await _pump(
        tester,
        location: '/sign-in',
        store: InMemoryLocalStore(settings: _onboarded),
      );
      await _tap(tester, 'Continue with Google');

      _expectOnlySignIn();
    });

    testWidgets('the Apple placeholder is not counted', (tester) async {
      await _pump(
        tester,
        location: '/sign-in',
        store: InMemoryLocalStore(settings: _onboarded),
      );
      await _tap(tester, 'Continue with Apple');

      expect(_analytics.events, isEmpty);
    });

    for (final code in [
      'popup-closed-by-user',
      'cancelled-popup-request',
      'popup-blocked',
      'network-request-failed',
      'credential-already-in-use',
      'internal-error',
    ]) {
      testWidgets('$code is not counted, a later success is', (tester) async {
        final auth = FakeAuthBackend(
          onGoogleSignIn: () async => throw FirebaseAuthException(code: code),
        );
        await _pump(
          tester,
          location: '/sign-in',
          store: InMemoryLocalStore(settings: _onboarded),
          auth: auth,
        );
        await _tap(tester, 'Continue with Google');
        expect(auth.googleSignIns, 1);
        expect(find.byType(SignInScreen), findsOneWidget);
        expect(_analytics.events, isEmpty);

        auth.onGoogleSignIn = null;
        await _tap(tester, 'Continue with Google');
        _expectOnlySignIn();
      });
    }

    testWidgets('a double tap counts once', (tester) async {
      final popup = Completer<AuthUser>();
      await _pump(
        tester,
        location: '/sign-in',
        store: InMemoryLocalStore(settings: _onboarded),
        auth: FakeAuthBackend(onGoogleSignIn: () => popup.future),
      );
      final onTap = tester
          .widget<InkWell>(
            find.ancestor(
              of: find.text('Continue with Google'),
              matching: find.byType(InkWell),
            ),
          )
          .onTap!;
      onTap();
      onTap();
      popup.complete(_google);
      await tester.pumpAndSettle();

      _expectOnlySignIn();
    });

    testWidgets('finished after leaving the screen still counts once', (
      tester,
    ) async {
      final popup = Completer<AuthUser>();
      final app = await _pump(
        tester,
        location: '/sign-in',
        store: InMemoryLocalStore(settings: _onboarded),
        auth: FakeAuthBackend(onGoogleSignIn: () => popup.future),
      );
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      app.read(routerProvider).go('/home');
      await tester.pumpAndSettle();
      popup.complete(_google);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      _expectOnlySignIn();
    });

    testWidgets('finished after going back to Welcome counts once the '
        'remaining steps are saved', (tester) async {
      final popup = Completer<AuthUser>();
      final app = await _pump(
        tester,
        location: '/onboarding/welcome',
        auth: FakeAuthBackend(onGoogleSignIn: () => popup.future),
      );
      await _tap(tester, 'I already have an account');
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      app.read(routerProvider).go('/onboarding/welcome');
      await tester.pumpAndSettle();
      popup.complete(_google);
      await tester.pumpAndSettle();
      expect(_analytics.calls, isEmpty);

      await _welcomeToSabbath(tester);
      await _tap(tester, 'Get Started');
      expect(_analytics.events.map((event) => event.$1), [
        'sign_in',
        'onboarding_complete',
      ]);
      // The rest day waits this long to sync.
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
