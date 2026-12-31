import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/progress_sync_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/auth/screens/sign_in_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/sync/models/sync_state.dart';

import '../../../support/fake_auth_backend.dart';
import '../../../support/fake_progress_backend.dart';
import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

const _save = 'Save your progress';
const _title = '7 days.';
const _guest = AuthUser(uid: 'guest', isGuest: true);

/// Wednesday; the default Sabbath is Sunday.
final _wednesday = DateTime(2026, 11, 18, 12);

InMemoryLocalStore _storeAt(int streak, {bool offered = false}) =>
    InMemoryLocalStore(
      settings: UserSettings.fromMap({
        'onboarding_complete': true,
        'save_progress_offered': offered,
      }),
      stats: UserStats(
        streakCount: streak,
        longestStreak: streak,
        lastReadDate: '2026-11-17',
      ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late ProviderContainer container;
  late FakeAuthBackend auth;
  setUp(() => auth = FakeAuthBackend(currentUser: _guest));

  Future<void> launch(
    WidgetTester tester,
    InMemoryLocalStore store, {
    bool? signInEnabled,
    ThemeData? theme,
    Size size = const Size(390, 1800),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    container = ProviderContainer(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        firebaseReadyProvider.overrideWithValue(Future.value()),
        authBackendProvider.overrideWithValue(auth),
        progressBackendProvider.overrideWithValue(
          FakeProgressBackend(serverTime: _wednesday),
        ),
        streakClockProvider.overrideWithValue(() => _wednesday),
        if (signInEnabled != null)
          signInEnabledProvider.overrideWithValue(signInEnabled),
        ...bundledContentOverrides,
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        key: UniqueKey(),
        container: container,
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: container.read(routerProvider),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> read(WidgetTester tester) async {
    await container.read(streakProvider.notifier).recordReading();
    await tester.pumpAndSettle();
  }

  testWidgets('a guest\'s 7-day card offers to save, beside Close', (
    tester,
  ) async {
    await launch(tester, _storeAt(6));
    await read(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.text(_save), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
  });

  testWidgets('it opens sign-in, and is gone once the reader has signed in', (
    tester,
  ) async {
    await launch(tester, _storeAt(6));
    await read(tester);

    await tester.tap(find.text(_save));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(auth.currentUser?.isGuest, isFalse);
    expect(find.text(_title), findsOneWidget);
    expect(find.text(_save), findsNothing);
  });

  testWidgets('it stays with its card through a rebuild and a tab change', (
    tester,
  ) async {
    await launch(tester, _storeAt(6));
    await read(tester);

    container.invalidate(streakProvider);
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/profile');
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/home');
    await tester.pumpAndSettle();

    expect(find.text(_save), findsOneWidget);
  });

  testWidgets('a second 7-day streak does not offer again', (tester) async {
    final store = _storeAt(6);
    await launch(tester, store);
    await read(tester);
    expect(find.text(_save), findsOneWidget);

    // Never closed: the app was just left. The streak then started over.
    store.stats = _storeAt(6).stats;
    await launch(tester, store);
    expect(find.text(_title), findsNothing);
    await read(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.text(_save), findsNothing);
  });

  testWidgets('a signed-in reader is offered nothing, and it is not used up', (
    tester,
  ) async {
    auth = FakeAuthBackend(
      currentUser: const AuthUser(uid: 'a', isGuest: false),
    );
    final store = _storeAt(6);
    await launch(tester, store);
    await read(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.text(_save), findsNothing);
    expect(store.settings.toMap()['save_progress_offered'], isFalse);
  });

  testWidgets('nor is a reader Firebase dropped', (tester) async {
    auth = FakeAuthBackend();
    await launch(tester, _storeAt(6)..syncState = const SyncState(uid: 'a'));
    await read(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.text(_save), findsNothing);
  });

  testWidgets('nor a guest at 30 days', (tester) async {
    await launch(tester, _storeAt(29));
    await read(tester);

    expect(find.text('30 days.'), findsOneWidget);
    expect(find.text(_save), findsNothing);
  });

  testWidgets('nor anyone while sign-in is off', (tester) async {
    await launch(tester, _storeAt(6), signInEnabled: false);
    await read(tester);

    expect(find.text(_title), findsOneWidget);
    expect(find.text(_save), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('fits 320px at 2x text, dark: $dark', (tester) async {
      await launch(
        tester,
        _storeAt(6),
        theme: dark ? AppTheme.dark : AppTheme.light,
        size: const Size(320, 1800),
        textScale: 2,
      );
      await read(tester);

      expect(tester.takeException(), isNull);
      final button = tester.getRect(
        find.ancestor(of: find.text(_save), matching: find.byType(TextButton)),
      );
      expect(button.height, greaterThanOrEqualTo(44));
      expect(button.right, lessThanOrEqualTo(320));
    });
  }
}
