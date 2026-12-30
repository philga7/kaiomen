import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/onboarding/providers/onboarding_provider.dart';
import 'package:kindling/features/onboarding/screens/sabbath_onboarding_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';
import 'package:kindling/features/sync/models/sync_state.dart';

import '../../../support/fake_auth_backend.dart';
import '../../../support/in_memory_local_store.dart';

class _CountingAuthService implements AuthService {
  int calls = 0;

  @override
  Future<AuthUser?> ensureGuest() async {
    calls++;
    return null;
  }

  @override
  Future<SignInOutcome> signInWithGoogle({bool openExisting = false}) =>
      throw UnimplementedError();

  @override
  Future<bool> signOut() => throw UnimplementedError();

  @override
  Future<void> refreshSignIn(String uid) => throw UnimplementedError();

  @override
  Future<GoogleCheck> confirmWithGoogle(String uid) =>
      throw UnimplementedError();

  @override
  Future<bool> deleteUser(String uid) => throw UnimplementedError();

  @override
  final guestSigningIn = ValueNotifier(false);

  @override
  Stream<AuthUser?> get userChanges => const Stream.empty();
}

InMemoryLocalStore _store({required bool onboarded}) =>
    InMemoryLocalStore(settings: UserSettings(onboardingComplete: onboarded));

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required ProviderContainer container,
  String location = '/',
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
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const App()),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('App asks for a guest', () {
    late _CountingAuthService auth;

    ProviderContainer container({required bool onboarded}) {
      auth = _CountingAuthService();
      return ProviderContainer(
        overrides: [
          localStoreServiceProvider.overrideWithValue(
            _store(onboarded: onboarded),
          ),
          authServiceProvider.overrideWithValue(auth),
        ],
      );
    }

    testWidgets('once, and only when onboarding completes', (tester) async {
      final app = await _pumpApp(
        tester,
        container: container(onboarded: false),
      );
      expect(auth.calls, 0);

      await app.read(onboardingProvider.notifier).complete();
      await tester.pumpAndSettle();

      expect(auth.calls, 1);
    });

    testWidgets('at launch for a reader who already onboarded', (tester) async {
      await _pumpApp(tester, container: container(onboarded: true));

      expect(auth.calls, 1);
    });

    testWidgets('never when the browser holds an account\'s progress', (
      tester,
    ) async {
      final app = container(onboarded: true);
      await app
          .read(localStoreServiceProvider)
          .writeSyncState(const SyncState(uid: 'a'));

      await _pumpApp(tester, container: app);

      expect(auth.calls, 0);
    });

    testWidgets('not again when the app rebuilds', (tester) async {
      final app = await _pumpApp(tester, container: container(onboarded: true));

      app.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      tester.element(find.byType(App)).markNeedsBuild();
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(auth.calls, 1);
    });
  });

  group('onboarding reaches Home', () {
    Future<void> finishOnboarding(
      WidgetTester tester, {
      required Future<void> ready,
      required FakeAuthBackend backend,
    }) async {
      await _pumpApp(
        tester,
        location: '/onboarding/sabbath',
        container: ProviderContainer(
          overrides: [
            localStoreServiceProvider.overrideWithValue(
              _store(onboarded: false),
            ),
            firebaseReadyProvider.overrideWithValue(ready),
            authBackendProvider.overrideWithValue(backend),
          ],
        ),
      );
      expect(find.byType(SabbathOnboardingScreen), findsOneWidget);

      final button = find.text('Get Started');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    }

    testWidgets('while the sign-in never completes', (tester) async {
      final backend = FakeAuthBackend(
        onSignIn: () => Completer<AuthUser>().future,
      );
      await finishOnboarding(tester, ready: Future.value(), backend: backend);
      expect(backend.signIns, 1);

      await tester.pump(const Duration(seconds: 15));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('while Firebase never gets ready', (tester) async {
      final backend = FakeAuthBackend();
      await finishOnboarding(
        tester,
        ready: Completer<void>().future,
        backend: backend,
      );

      await tester.pump(const Duration(seconds: 15));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(backend.signIns, 0);
    });
  });
}
