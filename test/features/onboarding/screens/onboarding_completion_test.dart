import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/gamification/screens/profile_screen.dart';
import 'package:kindling/features/onboarding/screens/commitment_onboarding_screen.dart';
import 'package:kindling/features/onboarding/screens/sabbath_onboarding_screen.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';

import '../../../support/fake_auth_backend.dart';
import '../../../support/in_memory_local_store.dart';

late InMemoryLocalStore _store;
late ProviderContainer _container;

String get _location => _container
    .read(routerProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .toString();

// Pushed routes do not update the router's own location without
// optionURLReflectsImperativeAPIs, so read it from the visible screen.
String _locationOf(WidgetTester tester, Type screen) =>
    GoRouterState.of(tester.element(find.byType(screen))).uri.toString();

Future<void> _pumpAt(
  WidgetTester tester,
  String location, {
  bool signInEnabled = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // The default test font (Ahem) is far wider than the app's real text, so
  // dense screens overflow here; layout is not under test.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('overflowed')) return;
    originalOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = originalOnError);

  tester.platformDispatcher.defaultRouteNameTestValue = location;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

  _store = InMemoryLocalStore();
  _container = ProviderContainer(
    overrides: [
      localStoreServiceProvider.overrideWithValue(_store),
      signInEnabledProvider.overrideWithValue(signInEnabled),
      firebaseReadyProvider.overrideWithValue(Future.value()),
      authBackendProvider.overrideWithValue(FakeAuthBackend()),
    ],
  );
  addTearDown(_container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: _container,
      child: MaterialApp.router(routerConfig: _container.read(routerProvider)),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Sabbath step', () {
    for (final label in ['Get Started', 'No thanks']) {
      testWidgets('"$label" completes onboarding and goes home', (
        tester,
      ) async {
        await _pumpAt(tester, '/onboarding/sabbath');
        expect(_store.settings.onboardingComplete, isFalse);

        await _tapText(tester, label);

        expect(_store.settings.onboardingComplete, isTrue);
        expect(_location, '/home');
        expect(find.byType(HomeScreen), findsOneWidget);
      });

      testWidgets('"$label" goes to a valid from target', (tester) async {
        await _pumpAt(tester, '/onboarding/sabbath?from=%2Fprofile%2Fsettings');

        await _tapText(tester, label);

        expect(_store.settings.onboardingComplete, isTrue);
        expect(_location, '/profile/settings');
        expect(find.byType(SettingsScreen), findsOneWidget);
      });

      testWidgets('"$label" ignores an unsafe from target', (tester) async {
        await _pumpAt(tester, '/onboarding/sabbath?from=%2F%2Fevil.com');

        await _tapText(tester, label);

        expect(_store.settings.onboardingComplete, isTrue);
        expect(_location, '/home');
      });
    }
  });

  group('Sabbath pick', () {
    testWidgets('"Get Started" saves the chosen day', (tester) async {
      await _pumpAt(tester, '/onboarding/sabbath');

      await _tapText(tester, SabbathDay.wednesday.label);
      await _tapText(tester, 'Get Started');

      expect(_store.settings.sabbathDay, SabbathDay.wednesday);
      expect(_store.settings.onboardingComplete, isTrue);
    });

    testWidgets('"No thanks" saves no rest day even with a day highlighted', (
      tester,
    ) async {
      await _pumpAt(tester, '/onboarding/sabbath');

      await _tapText(tester, SabbathDay.wednesday.label);
      await _tapText(tester, 'No thanks');

      expect(_store.settings.sabbathDay, isNull);
      expect(_store.settings.onboardingComplete, isTrue);
    });
  });

  group('carrying from', () {
    testWidgets('welcome -> commitment -> sabbath keeps from', (tester) async {
      await _pumpAt(tester, '/onboarding/welcome?from=%2Fprofile');

      await _tapText(tester, 'CONTINUE');
      expect(
        _locationOf(tester, CommitmentOnboardingScreen),
        '/onboarding/commitment?from=%2Fprofile',
      );

      await _tapText(tester, 'Continue');
      expect(
        _locationOf(tester, SabbathOnboardingScreen),
        '/onboarding/sabbath?from=%2Fprofile',
      );

      await _tapText(tester, 'Get Started');
      expect(_location, '/profile');
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('commitment "Skip for now" keeps from', (tester) async {
      await _pumpAt(tester, '/onboarding/commitment?from=%2Fprofile');

      await _tapText(tester, 'Skip for now');

      expect(
        _locationOf(tester, SabbathOnboardingScreen),
        '/onboarding/sabbath?from=%2Fprofile',
      );
    });

    testWidgets('welcome without from adds no query', (tester) async {
      await _pumpAt(tester, '/onboarding/welcome');

      expect(_store.settings.privacyNoticeSeen, isFalse);
      await _tapText(tester, 'CONTINUE');
      expect(_store.settings.privacyNoticeSeen, isTrue);

      expect(
        _locationOf(tester, CommitmentOnboardingScreen),
        '/onboarding/commitment',
      );
    });

    testWidgets('welcome "I already have an account" keeps from', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        '/onboarding/welcome?from=%2Fprofile',
        signInEnabled: true,
      );

      await _tapText(tester, 'I already have an account');
      expect(_store.settings.privacyNoticeSeen, isTrue);

      expect(_locationOf(tester, SignInScreen), '/sign-in?from=%2Fprofile');
    });
  });

  group('sign-in', () {
    for (final label in [
      'Continue as guest',
      'Continue with Google',
      'Continue with Apple',
    ]) {
      testWidgets('"$label" completes onboarding and goes home', (
        tester,
      ) async {
        await _pumpAt(tester, '/sign-in', signInEnabled: true);

        await _tapText(tester, label);

        expect(_store.settings.onboardingComplete, isTrue);
        expect(_location, '/home');
      });

      testWidgets('"$label" goes to a valid from target', (tester) async {
        await _pumpAt(tester, '/sign-in?from=%2Fprofile', signInEnabled: true);

        await _tapText(tester, label);

        expect(_store.settings.onboardingComplete, isTrue);
        expect(_location, '/profile');
      });
    }

    testWidgets('an onboarding from target falls back to /home', (
      tester,
    ) async {
      await _pumpAt(
        tester,
        '/sign-in?from=%2Fonboarding%2Fsabbath',
        signInEnabled: true,
      );

      await _tapText(tester, 'Continue as guest');

      expect(_location, '/home');
    });
  });
}
