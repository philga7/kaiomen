import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/constants/app_flags.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/progress_sync_service.dart';
import 'package:kindling/features/auth/providers/sign_out_provider.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/ledger/providers/ledger_provider.dart';
import 'package:kindling/features/onboarding/providers/onboarding_provider.dart';
import 'package:kindling/features/onboarding/screens/welcome_onboarding_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';
import 'package:kindling/features/settings/widgets/account_card.dart';
import 'package:kindling/features/sync/models/sync_state.dart';
import 'package:kindling/features/sync/models/synced_progress.dart';
import 'package:kindling/features/sync/providers/sync_provider.dart';

import '../../../support/fake_analytics_backend.dart';
import '../../../support/fake_auth_backend.dart';
import '../../../support/fake_progress_backend.dart';
import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

final _today = DateTime(2026, 12, 29, 9);
const _guest = AuthUser(uid: 'g', isGuest: true);
const _reader = AuthUser(uid: 'a', isGuest: false, email: 'ruth@example.com');

// The plan's copy, word for word.
const _signedInAs = 'Signed in as ruth@example.com';
const _saved = 'Saved to your account';
const _waiting = 'Waiting to save';
const _guestLine = 'Your progress lives only in this browser.';
const _droppedLine =
    "You've been signed out. Sign in again to keep your progress saved. If you "
    'deleted your account, signing in starts a new one from zero.';
const _google = 'Sign in with Google';
const _signOut = 'Sign out';
const _ask =
    "Some reading hasn't been saved to your account yet. Sign out anyway and "
    'lose it?';
const _stay = 'Stay signed in';
const _delete = 'Delete my account';
const _askDelete =
    'This deletes your Kaiomen account and everything saved in it. It can\'t be '
    'undone.';
const _keepAccount = 'Keep my account';
const _confirmDelete = 'Delete';
const _deleteFailed = "Couldn't finish deleting. Try again.";

class _Store extends InMemoryLocalStore {
  _Store({super.settings, super.stats, super.quizResults});

  bool failClear = false;

  /// Whether even noting that a clear has begun fails.
  bool failClearing = false;

  @override
  Future<void> writeSyncState(SyncState state) async {
    if (failClearing && state.uid == SyncState.clearing.uid) {
      throw StateError('disk full');
    }
    await super.writeSyncState(state);
  }

  Duration clearTakes = Duration.zero;

  @override
  Future<void> clearProgress() async {
    if (failClear) throw StateError('disk full');
    if (clearTakes > Duration.zero) await Future<void>.delayed(clearTakes);
    await super.clearProgress();
  }
}

void main() {
  late _Store store;
  late FakeAuthBackend auth;
  late FakeProgressBackend backend;
  late FakeAnalyticsBackend analytics;

  setUp(() {
    store =
        _Store(
            settings: const UserSettings(
              onboardingComplete: true,
              privacyNoticeSeen: true,
              privacyChangeSeen: true,
              saveProgressOffered: true,
              analyticsEnabled: false,
              theme: ThemePreference.dark,
              sabbathDay: SabbathDay.friday,
            ),
            stats: const UserStats(
              streakCount: 3,
              longestStreak: 3,
              totalXp: 75,
              lastReadDate: '2026-12-28',
            ),
            quizResults: const QuizResultRecord(
              byStory: {
                '1': StoryQuizResult(
                  correctCount: 2,
                  questionCount: 2,
                  xpAwarded: 75,
                ),
              },
            ),
          )
          ..bigStoryProgress = const BigStoryProgress(
            currentStoryIndex: 1,
            completedStories: [0],
            quizScores: {0: 2},
          );
    store.ledger.add(
      LedgerEntry(
        id: 'x',
        date: '2026-12-28',
        kind: LedgerEntryKind.chapterRead,
        title: 'Mark 4',
        recordedAt: _today,
      ),
    );
    auth = FakeAuthBackend(currentUser: _reader);
    backend = FakeProgressBackend(serverTime: _today);
    analytics = FakeAnalyticsBackend();
  });

  /// Opens Settings in the whole app.
  Future<ProviderContainer> pump(
    WidgetTester tester, {
    bool enabled = true,
    Future<void>? ready,
    Size size = const Size(390, 1600),
    String host = '',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The default test font is far wider than the app's.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception.toString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);
    tester.platformDispatcher.defaultRouteNameTestValue = '/profile/settings';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStoreServiceProvider.overrideWithValue(store),
          signInEnabledProvider.overrideWithValue(enabled),
          firebaseReadyProvider.overrideWithValue(ready ?? Future.value()),
          authBackendProvider.overrideWithValue(auth),
          progressBackendProvider.overrideWithValue(backend),
          analyticsBackendProvider.overrideWithValue(analytics),
          siteHostProvider.overrideWithValue(host),
          streakClockProvider.overrideWithValue(() => _today),
          ...bundledContentOverrides,
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(App)));
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Object? sentSetting(String key) =>
      (backend.records['a']!['settings'] as Map)[key];

  void expectCleared(ProviderContainer container) {
    expect(store.stats.toMap(), const UserStats().toMap());
    expect(store.bigStoryProgress.completedStories, isEmpty);
    expect(store.quizResults.byStory, isEmpty);
    expect(store.readDisciplineProgress().completedChapters, isEmpty);
    expect(store.ledger, isEmpty);
    expect(store.syncState, isNull);
    expect(
      store.settings.toMap(),
      const UserSettings(
        theme: ThemePreference.dark,
        analyticsEnabled: false,
      ).toMap(),
    );
    expect(container.read(statsProvider).totalXp, 0);
    expect(container.read(ledgerProvider).entries, isEmpty);
    expect(container.read(onboardingProvider), isFalse);
    final settings = container.read(settingsProvider);
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.analyticsEnabled, isFalse);
    expect(settings.sabbathDay, SabbathDay.sunday);
  }

  group('shows', () {
    testWidgets('a Google reader, saved, above Your Rhythm', (tester) async {
      await pump(tester);

      expect(find.text(_signedInAs), findsOneWidget);
      expect(find.text(_saved), findsOneWidget);
      expect(find.text(_signOut), findsOneWidget);
      expect(find.text(_google), findsNothing);
      expect(
        tester.getBottomLeft(find.byType(AccountCard)).dy,
        lessThan(tester.getTopLeft(find.text('YOUR RHYTHM')).dy),
      );
    });

    testWidgets('a Google reader with something left to save', (tester) async {
      backend.onUpdate = () => throw StateError('offline');
      await pump(tester);

      expect(find.text(_waiting), findsOneWidget);
      expect(find.text(_saved), findsNothing);
    });

    testWidgets('a Google reader whose email is not known', (tester) async {
      auth = FakeAuthBackend(
        currentUser: const AuthUser(uid: 'a', isGuest: false),
      );
      await pump(tester);

      expect(find.text(AppStrings.accountSignedIn), findsOneWidget);
      expect(find.textContaining('null'), findsNothing);
    });

    testWidgets('a guest', (tester) async {
      auth = FakeAuthBackend(currentUser: _guest);
      await pump(tester);

      expect(find.text(_guestLine), findsOneWidget);
      expect(find.text(_google), findsOneWidget);
      expect(find.text(_signOut), findsNothing);
    });

    testWidgets('a dropped reader, who does not become a guest', (
      tester,
    ) async {
      auth = FakeAuthBackend();
      store.syncState = const SyncState(uid: 'a');
      final container = await pump(tester);

      expect(find.text(_droppedLine), findsOneWidget);
      expect(find.text(_google), findsOneWidget);
      expect(auth.signIns, 0);
      expect(container.read(statsProvider).streakCount, 3);
    });

    testWidgets('a reader dropped while the app is open', (tester) async {
      await pump(tester);

      auth.currentUser = null;
      await tester.pumpAndSettle();

      expect(find.text(_droppedLine), findsOneWidget);
      expect(auth.signIns, 0);
    });

    testWidgets('nothing about an account until Firebase answers', (
      tester,
    ) async {
      store.syncState = const SyncState(uid: 'a');
      await pump(tester, ready: Completer<void>().future);

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text(_droppedLine), findsNothing);
      expect(find.text(_guestLine), findsNothing);
      expect(find.text(AppStrings.accountHeading.toUpperCase()), findsNothing);
    });

    for (final (name, user) in [
      ('a reader', _reader),
      ('a guest', _guest),
      ('nobody', null),
    ]) {
      testWidgets('nothing while the flag is off: $name', (tester) async {
        auth = FakeAuthBackend(currentUser: user);
        store.syncState = const SyncState(uid: 'a');
        await pump(tester, enabled: false);

        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byType(AccountCard), findsNothing);
        expect(find.text(_google), findsNothing);
        expect(find.text(_signOut), findsNothing);
      });
    }

    for (final dark in [false, true]) {
      testWidgets('everything at 320 px with double-size text, dark: $dark', (
        tester,
      ) async {
        store.settings = store.settings.copyWith(
          theme: dark ? ThemePreference.dark : ThemePreference.light,
        );
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pump(tester, size: const Size(320, 2600));

        final card = tester.getRect(find.byType(AccountCard));
        for (final text in [_signedInAs, _saved, _signOut]) {
          final rect = tester.getRect(find.text(text));
          expect(card.contains(rect.topLeft), isTrue, reason: text);
          expect(card.contains(rect.bottomRight), isTrue, reason: text);
        }
      });
    }
  });

  group('Sign in with Google', () {
    testWidgets('links a guest, counts it and shows the account', (
      tester,
    ) async {
      auth = FakeAuthBackend(currentUser: _guest)
        ..onGoogleSignIn = () async =>
            const AuthUser(uid: 'g', isGuest: false, email: 'ruth@example.com');
      store.settings = store.settings.copyWith(analyticsEnabled: true);
      await pump(tester, host: 'kaiomen.informedcrew.com');

      await tap(tester, _google);

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text(_signedInAs), findsOneWidget);
      expect(find.text(_saved), findsOneWidget);
      expect(backend.records['g'], isNotNull);
      expect(analytics.events.map((event) => event.$1), ['sign_in']);
    });

    testWidgets('signs a dropped reader back in and merges', (tester) async {
      auth = FakeAuthBackend()..onGoogleSignIn = () async => _reader;
      const base = SyncedProgress(
        discipline: DisciplineProgress(currentBook: 'Mark', currentChapter: 5),
      );
      store.syncState = const SyncState(uid: 'a', base: base);
      backend.records['a'] = {
        'schema': 1,
        'updated_at': Timestamp.fromDate(_today),
        ...base.toMap(),
      };
      await pump(tester);

      await tap(tester, _google);

      expect(find.text(_signedInAs), findsOneWidget);
      expect((backend.records['a']!['stats'] as Map)['total_xp'], 75);
      expect(store.stats.streakCount, 3);
    });

    testWidgets('says why it failed, then lets the reader tap again', (
      tester,
    ) async {
      auth = FakeAuthBackend(currentUser: _guest)
        ..onGoogleSignIn = () async =>
            throw FirebaseAuthException(code: 'credential-already-in-use');
      await pump(tester);

      await tap(tester, _google);
      expect(find.text(AppStrings.signInTapAgain), findsOneWidget);

      auth.onGoogleSignIn = () async => _reader;
      await tap(tester, _google);
      expect(auth.openExistingCalls, [false, true]);
      expect(find.text(_signedInAs), findsOneWidget);
    });

    testWidgets('waits for a guest sign-in', (tester) async {
      final guest = Completer<AuthUser>();
      auth = FakeAuthBackend(onSignIn: () => guest.future);
      await pump(tester);

      expect(find.text(_google), findsNothing);
      await tap(tester, AppStrings.signInOneMoment);
      expect(auth.googleSignIns, 0);

      guest.complete(_guest);
      await tester.pumpAndSettle();
      expect(find.text(_google), findsOneWidget);
    });
  });

  group('Sign out', () {
    testWidgets('clears this browser and goes to Welcome', (tester) async {
      final container = await pump(tester);

      await tap(tester, _signOut);

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expect(find.text(_ask), findsNothing);
      expect(auth.currentUser, isNull);
      expect(auth.signIns, 0);
      expectCleared(container);
      expect((backend.records['a']!['stats'] as Map)['total_xp'], 75);

      // Nothing is sent or written again later.
      await tester.pump(const Duration(minutes: 1));
      expect((backend.records['a']!['stats'] as Map)['total_xp'], 75);
      expect(store.syncState, isNull);
    });

    testWidgets('saves what was waiting first', (tester) async {
      backend.onUpdate = () => throw StateError('offline');
      final container = await pump(tester);
      expect(backend.records, isEmpty);

      backend.onUpdate = null;
      await tap(tester, _signOut);

      expect((backend.records['a']!['stats'] as Map)['total_xp'], 75);
      expectCleared(container);
    });

    testWidgets('can\'t be tapped twice', (tester) async {
      backend.onUpdate = () => throw StateError('offline');
      await pump(tester);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, _signOut),
      );

      button.onPressed!();
      button.onPressed!();
      await tester.pump();
      expect(find.text(AppStrings.signInOneMoment), findsOneWidget);
      reply.complete();
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
    });

    group('when the last save fails', () {
      Future<ProviderContainer> askFirst(WidgetTester tester) async {
        backend.onUpdate = () => throw StateError('offline');
        final container = await pump(tester);
        await tap(tester, _signOut);
        expect(find.text(_ask), findsOneWidget);
        expect(auth.signOuts, 0);
        expect(store.stats.totalXp, 75);
        return container;
      }

      void expectStayed() {
        expect(find.text(_ask), findsNothing);
        expect(find.text(_signedInAs), findsOneWidget);
        expect(find.text(_signOut), findsOneWidget);
        expect(auth.signOuts, 0);
        expect(store.stats.totalXp, 75);
        expect(store.ledger, hasLength(1));
      }

      testWidgets('Stay signed in keeps everything', (tester) async {
        await askFirst(tester);

        await tap(tester, _stay);

        expectStayed();
      });

      testWidgets('Enter and Escape stay signed in', (tester) async {
        for (final key in [
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.escape,
        ]) {
          await askFirst(tester);
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
          expectStayed();
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('Sign out loses it', (tester) async {
        final container = await askFirst(tester);

        await tester.tap(find.text(_signOut).last);
        await tester.pumpAndSettle();

        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expect(auth.currentUser, isNull);
        expectCleared(container);
      });

      testWidgets('it asks even after the reader left Settings', (
        tester,
      ) async {
        final reply = Completer<void>();
        backend.onUpdate = () => throw StateError('offline');
        final container = await pump(tester);
        backend.onUpdate = () => reply.future;
        await tester.tap(find.text(_signOut));
        await tester.pump();

        container.read(routerProvider).go('/chapter/mark/5');
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsNothing);
        reply.completeError(StateError('offline'));
        await tester.pumpAndSettle();
        expect(find.text(_ask), findsOneWidget);

        await tap(tester, _signOut);
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expectCleared(container);
      });
    });

    group('for a dropped reader', () {
      testWidgets('whose first save here failed: signs in, or asks', (
        tester,
      ) async {
        auth = FakeAuthBackend();
        store.syncState = SyncState.mixed;
        await pump(tester);

        expect(find.text(AppStrings.signOutFailed), findsNothing);
        expect(find.text(_droppedLine), findsOneWidget);
        expect(find.text(_google), findsOneWidget);

        await tap(tester, _signOut);
        expect(find.text(_ask), findsOneWidget);
        expect(store.stats.totalXp, 75);
      });

      testWidgets('asks before losing what never reached the account', (
        tester,
      ) async {
        auth = FakeAuthBackend();
        store.syncState = const SyncState(uid: 'a');
        final container = await pump(tester);

        await tap(tester, _signOut);
        expect(find.text(_ask), findsOneWidget);
        expect(find.text(_stay), findsNothing);
        await tap(tester, 'Keep it');
        expect(find.text(_droppedLine), findsOneWidget);
        expect(store.stats.totalXp, 75);

        await tap(tester, _signOut);
        await tester.tap(find.text(_signOut).last);
        await tester.pumpAndSettle();
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expect(backend.updates, 0);
        expectCleared(container);
      });

      testWidgets('clears at once when the account has everything', (
        tester,
      ) async {
        final container = await pump(tester);
        auth.currentUser = null;
        await tester.pumpAndSettle();
        expect(find.text(_droppedLine), findsOneWidget);

        await tap(tester, _signOut);

        expect(find.text(_ask), findsNothing);
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expectCleared(container);
      });
    });

    testWidgets('sends reading history first, or asks', (tester) async {
      backend.onHistory = () => throw StateError('refused');
      final container = await pump(tester);
      expect(find.text(_waiting), findsOneWidget);

      await tap(tester, _signOut);
      expect(find.text(_ask), findsOneWidget);
      expect(auth.signOuts, 0);
      await tap(tester, _stay);
      expect(store.ledger, hasLength(1));

      backend.onHistory = null;
      await tap(tester, _signOut);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      final month = backend.months['a']!['2026-12']!;
      expect((month['entries'] as Map).keys, ['x']);
      expectCleared(container);
    });

    testWidgets('a history row recorded as the sign-out ends is kept', (
      tester,
    ) async {
      final reply = Completer<void>();
      auth.onSignOut = () => reply.future;
      final container = await pump(tester);
      await tester.tap(find.text(_signOut));
      await tester.pump();
      expect(auth.signOuts, 1);

      await container.read(ledgerProvider.notifier).recordRestDay(_today);
      reply.complete();
      await tester.pumpAndSettle();

      expect(store.ledger, hasLength(2));
      expect(store.syncState?.uid, 'a');
      expect(find.text(_droppedLine), findsOneWidget);
    });

    testWidgets('a refused sign-out changes nothing and says so', (
      tester,
    ) async {
      auth.onSignOut = () async => throw StateError('refused');
      await pump(tester);

      await tap(tester, _signOut);

      expect(find.text(AppStrings.signOutFailed), findsOneWidget);
      expect(find.text(_signedInAs), findsOneWidget);
      expect(store.stats.totalXp, 75);

      auth.onSignOut = null;
      await tap(tester, _signOut);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
    });

    testWidgets('a clear that fails marks what is left as nobody\'s', (
      tester,
    ) async {
      store.failClear = true;
      final container = await pump(tester);

      await tap(tester, _signOut);
      expect(tester.takeException(), isStateError);
      expect(store.syncState?.uid, SyncState.clearing.uid);
      // Not "sign in again to keep your progress": it can't be kept.
      expect(find.text(_droppedLine), findsNothing);
      expect(find.text(AppStrings.signOutFailed), findsOneWidget);

      store.failClear = false;
      await tap(tester, _signOut);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);
    });

    testWidgets('one that was cut off is finished at the next launch', (
      tester,
    ) async {
      auth = FakeAuthBackend();
      store.syncState = SyncState.clearing;

      await finishSignOut(store);

      final container = await pump(tester);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);
    });

    testWidgets('finishing one at launch never stops the app opening', (
      tester,
    ) async {
      store
        ..syncState = SyncState.clearing
        ..failClear = true;

      await finishSignOut(store);

      expect(tester.takeException(), isStateError);
      expect(store.syncState?.uid, SyncState.clearing.uid);
    });

    testWidgets('launching clears nothing for anyone else', (tester) async {
      for (final state in [null, SyncState.mixed, const SyncState(uid: 'a')]) {
        store.syncState = state;
        await finishSignOut(store);
        expect(store.stats.totalXp, 75);
        expect(store.syncState, state);
      }
    });

    testWidgets('a slow clear does not leave the dropped line behind', (
      tester,
    ) async {
      store.clearTakes = const Duration(seconds: 1);
      final container = await pump(tester);
      await tap(tester, _signOut);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);

      // The next person's guest sign-in never answers.
      auth.onSignIn = () => Completer<AuthUser>().future;
      await container.read(onboardingProvider.notifier).complete();
      container.read(routerProvider).go('/profile/settings');
      await tester.pumpAndSettle();
      expect(find.text(_droppedLine), findsNothing);
      expect(find.text(_guestLine), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
    });

    testWidgets('progress made as the sign-out ends is kept', (tester) async {
      final reply = Completer<void>();
      auth.onSignOut = () => reply.future;
      final container = await pump(tester);
      await tester.tap(find.text(_signOut));
      await tester.pump();
      expect(auth.signOuts, 1);

      await container
          .read(statsProvider.notifier)
          .update((stats) => stats.copyWith(totalXp: 500));
      reply.complete();
      await tester.pumpAndSettle();

      expect(store.stats.totalXp, 500);
      expect(store.syncState?.uid, 'a');
      expect(find.text(_droppedLine), findsOneWidget);
    });

    testWidgets(
      'a reply that arrives after it can\'t reset the account later',
      (tester) async {
        backend.onUpdate = () => throw StateError('offline');
        final container = await pump(tester);
        await tap(tester, _signOut);
        expect(find.text(_ask), findsOneWidget);
        final reply = Completer<void>();
        backend.onUpdate = () => reply.future;
        unawaited(container.read(syncProvider.notifier).saveToAccount());
        await tester.pump();

        await tester.tap(find.text(_signOut).last);
        await tester.pumpAndSettle();
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        reply.complete();
        await tester.pumpAndSettle();
        expect(sentSetting('sabbath_day'), 5);
        expect(store.syncState, isNull);

        backend.onUpdate = null;
        auth.currentUser = _reader;
        await tester.pumpAndSettle();
        expect(sentSetting('sabbath_day'), 5);
        expect(store.settings.sabbathDay, SabbathDay.friday);
        expect(store.stats.totalXp, 75);
      },
    );

    testWidgets('the next reader becomes a new guest after onboarding', (
      tester,
    ) async {
      final container = await pump(tester);
      await tap(tester, _signOut);

      await container.read(onboardingProvider.notifier).complete();
      GoRouter.of(
        tester.element(find.byType(WelcomeOnboardingScreen)),
      ).go('/home');
      await tester.pumpAndSettle();

      expect(auth.signIns, 1);
      expect(store.syncState, isNull);
      expect(store.stats.totalXp, 0);
    });
  });

  group('Delete my account', () {
    late List<String> steps;

    /// Which step throws, if any.
    String? failing;

    setUp(() {
      steps = [];
      failing = null;
    });

    Future<void> step(String name) async {
      steps.add(name);
      if (failing == name) throw StateError('$name failed');
    }

    /// Settings, synced, with each delete call written to [steps].
    Future<ProviderContainer> pumpToDelete(WidgetTester tester) async {
      auth
        ..onConfirmGoogle = (() => step('google'))
        ..onDeleteUser = () => step('user');
      backend.onDelete = step;
      final container = await pump(tester);
      expect(backend.records['a'], isNotNull);
      expect(backend.months['a'], hasLength(1));
      return container;
    }

    Future<void> delete(WidgetTester tester) async {
      await tap(tester, _delete);
      await tap(tester, _confirmDelete);
    }

    /// Only the marker, which keeps any device from saving there again.
    void expectNothingInAccount() {
      expect(backend.records['a']!.keys, ['deleted_at']);
      expect(backend.months['a'] ?? const {}, isEmpty);
    }

    testWidgets('is under Sign out, for a Google reader only', (tester) async {
      await pump(tester);
      expect(
        tester.getTopLeft(find.text(_delete)).dy,
        greaterThan(tester.getBottomLeft(find.text(_signOut)).dy),
      );

      auth.currentUser = _guest;
      await tester.pumpAndSettle();
      expect(find.text(_delete), findsNothing);
      auth.currentUser = null;
      await tester.pumpAndSettle();
      expect(find.text(_droppedLine), findsOneWidget);
      expect(find.text(_delete), findsNothing);
    });

    testWidgets('is hidden while sign-in is off', (tester) async {
      await pump(tester, enabled: false);

      expect(find.text(_delete), findsNothing);
    });

    testWidgets('keeps the account unless the reader taps Delete', (
      tester,
    ) async {
      await pumpToDelete(tester);

      await tap(tester, _delete);
      expect(find.text(_askDelete), findsOneWidget);
      await tap(tester, _keepAccount);
      for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.escape]) {
        await tap(tester, _delete);
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(find.text(_askDelete), findsNothing);
      }

      expect(steps, isEmpty);
      expect(find.text(_signedInAs), findsOneWidget);
    });

    testWidgets('deletes in order, clears this browser, goes to Welcome', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);

      await delete(tester);

      expect(steps, ['google', 'record', 'history', 'user']);
      expectNothingInAccount();
      expect(auth.currentUser, isNull);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);

      // Nothing is sent, and no guest made, later.
      final updates = backend.updates;
      await tester.pump(const Duration(minutes: 1));
      expect(backend.updates, updates);
      expect(auth.signIns, 0);
      expectNothingInAccount();
    });

    testWidgets('opens Google\'s window in the same turn as the tap', (
      tester,
    ) async {
      await pumpToDelete(tester);
      await tap(tester, _delete);

      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, _confirmDelete),
          )
          .onPressed!();

      expect(auth.googleConfirms, 1);
      await tester.pumpAndSettle();
    });

    for (final code in [
      'popup-closed-by-user',
      'user-cancelled',
      'cancelled-popup-request',
    ]) {
      testWidgets('$code deletes nothing and says nothing', (tester) async {
        await pumpToDelete(tester);
        auth.onConfirmGoogle = () async =>
            throw FirebaseAuthException(code: code);

        await delete(tester);

        expect(steps, isEmpty);
        expect(backend.records['a'], isNotNull);
        expect(backend.months['a'], hasLength(1));
        expect(find.text(_signedInAs), findsOneWidget);
        expect(find.text(_saved), findsOneWidget);
        expect(find.text(_deleteFailed), findsNothing);
        expect(store.stats.totalXp, 75);
      });
    }

    testWidgets('picking another Google account deletes nothing', (
      tester,
    ) async {
      await pumpToDelete(tester);
      auth.onConfirmGoogle = () async =>
          throw FirebaseAuthException(code: 'user-mismatch');

      await delete(tester);

      expect(steps, isEmpty);
      expect(backend.records['a'], isNotNull);
      expect(find.text(_signedInAs), findsOneWidget);
      expect(find.text(_deleteFailed), findsOneWidget);
    });

    for (final (name, before) in [
      ('google', <String>[]),
      ('record', ['google']),
      ('history', ['google', 'record']),
      ('user', ['google', 'record', 'history']),
    ]) {
      testWidgets('failing at $name keeps the reader, and a retry works', (
        tester,
      ) async {
        final container = await pumpToDelete(tester);
        failing = name;

        await delete(tester);

        expect(steps, [...before, name]);
        expect(find.text(_deleteFailed), findsOneWidget);
        expect(find.text(_signedInAs), findsOneWidget);
        expect(auth.currentUser, _reader);
        expect(store.stats.totalXp, 75);
        expect(store.ledger, hasLength(1));
        // Never "Saved to your account" once something may be missing from it.
        expect(find.text(name == 'google' ? _saved : _waiting), findsOneWidget);

        failing = null;
        await delete(tester);

        expectNothingInAccount();
        expect(auth.currentUser, isNull);
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expectCleared(container);
      });
    }

    testWidgets('a marker that can\'t be written changes nothing', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      failing = 'record';
      await delete(tester);

      await container
          .read(statsProvider.notifier)
          .update((stats) => stats.copyWith(totalXp: 100));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect((backend.records['a']!['stats'] as Map)['total_xp'], 100);
      expect(backend.months['a'], hasLength(1));
      expect(find.text(_saved), findsOneWidget);
    });

    testWidgets('after a failure, signing out asks and saves nothing', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      failing = 'user';
      await delete(tester);

      await tap(tester, _signOut);
      expect(find.text(_ask), findsOneWidget);
      await tester.tap(find.text(_signOut).last);
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectNothingInAccount();
      expectCleared(container);
      expect(container.read(deleteAccountProvider).failedFor, isNull);
    });

    for (final name in ['history', 'user']) {
      testWidgets('failing at $name still shows after a relaunch, and a retry '
          'works', (tester) async {
        await pumpToDelete(tester);
        failing = name;
        await delete(tester);
        await tester.pumpWidget(const SizedBox());

        final container = await pump(tester);
        expect(find.text(_deleteFailed), findsOneWidget);
        expect(find.text(_waiting), findsOneWidget);
        expect(store.stats.totalXp, 75);

        failing = null;
        await delete(tester);
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expectNothingInAccount();
        expectCleared(container);
      });
    }

    testWidgets('one another device couldn\'t finish shows here too', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      backend.records['a'] = {'deleted_at': Timestamp.fromDate(_today)};
      expect(find.text(_deleteFailed), findsNothing);

      await tester.runAsync(
        container.read(syncProvider.notifier).saveToAccount,
      );
      await container
          .read(statsProvider.notifier)
          .update((stats) => stats.copyWith(totalXp: 100));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text(_deleteFailed), findsOneWidget);
      expect(find.text(_waiting), findsOneWidget);
      expect(store.stats.totalXp, 100, reason: 'a marker is never merged');
      await delete(tester);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectNothingInAccount();
    });

    testWidgets('a reader who signs in to one shows it, and loses nothing '
        'here', (tester) async {
      backend.records['a'] = {'deleted_at': Timestamp.fromDate(_today)};
      store.syncState = const SyncState(uid: 'b');

      await pump(tester);

      expect(find.text(_deleteFailed), findsOneWidget);
      expect(store.stats.totalXp, 75);
      expect(store.syncState?.uid, 'b');
    });

    testWidgets('signing in again after a delete starts a new account', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      await delete(tester);

      auth.currentUser = const AuthUser(uid: 'a2', isGuest: false);
      await tester.pumpAndSettle();
      await container
          .read(statsProvider.notifier)
          .update((stats) => stats.copyWith(totalXp: 25));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect((backend.records['a2']!['stats'] as Map)['total_xp'], 25);
      expectNothingInAccount();
    });

    testWidgets('waits for a running sync, and starts none until it ends', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      await container
          .read(statsProvider.notifier)
          .update((stats) => stats.copyWith(totalXp: 100));
      await tester.pump(const Duration(seconds: 5));
      final updates = backend.updates;

      await tap(tester, _delete);
      await tester.tap(find.text(_confirmDelete));
      await tester.pump(const Duration(seconds: 1));
      expect(steps, ['google']);
      expect(find.text(AppStrings.signInOneMoment), findsOneWidget);

      final deletingUser = Completer<void>();
      auth.onDeleteUser = () => deletingUser.future;
      reply.complete();
      await tester.pumpAndSettle();
      expect(steps, ['google', 'record', 'history']);

      // Reading on another screen while the account goes.
      await container
          .read(statsProvider.notifier)
          .update((stats) => stats.copyWith(totalXp: 125));
      await tester.pump(const Duration(seconds: 6));
      expect(backend.updates, updates);
      expectNothingInAccount();

      deletingUser.complete();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectNothingInAccount();
      expectCleared(container);
    });

    testWidgets('neither button works while it runs', (tester) async {
      await pumpToDelete(tester);
      final window = Completer<void>();
      auth.onConfirmGoogle = () => window.future;
      await tap(tester, _delete);
      await tester.tap(find.text(_confirmDelete));
      await tester.pumpAndSettle();

      await tap(tester, _signOut);
      await tap(tester, AppStrings.signInOneMoment);
      expect(auth.signOuts, 0);
      expect(auth.googleConfirms, 1);
      expect(find.text(_askDelete), findsNothing);

      window.complete();
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
    });

    testWidgets('a reader who left Settings still ends at Welcome', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      final deletingUser = Completer<void>();
      auth.onDeleteUser = () => deletingUser.future;
      await delete(tester);

      container.read(routerProvider).go('/chapter/mark/5');
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);
      deletingUser.complete();
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);
    });

    testWidgets('a reader who left Settings finds the failure there', (
      tester,
    ) async {
      final container = await pumpToDelete(tester);
      final deletingUser = Completer<void>();
      auth.onDeleteUser = () => deletingUser.future;
      await delete(tester);
      container.read(routerProvider).go('/chapter/mark/5');
      await tester.pumpAndSettle();
      deletingUser.completeError(StateError('offline'));
      await tester.pumpAndSettle();

      container.read(routerProvider).go('/profile/settings');
      await tester.pumpAndSettle();

      expect(find.text(_deleteFailed), findsOneWidget);
    });

    for (final code in ['user-not-found', 'user-token-expired']) {
      testWidgets('$code at the last step means it is already gone', (
        tester,
      ) async {
        final container = await pumpToDelete(tester);
        auth.onDeleteUser = () async => throw FirebaseAuthException(code: code);

        await delete(tester);

        expect(auth.currentUser, isNull);
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expectCleared(container);
      });
    }

    for (final code in ['user-mismatch', 'user-token-expired']) {
      testWidgets('a retry finishes when only the reply was lost: $code', (
        tester,
      ) async {
        final container = await pumpToDelete(tester);
        // Deleted on the server, but this browser never heard.
        failing = 'user';
        await delete(tester);
        expect(find.text(_deleteFailed), findsOneWidget);
        auth
          ..onConfirmGoogle = (() async =>
              throw FirebaseAuthException(code: code))
          ..onRefreshSignIn = (_) async =>
              throw FirebaseAuthException(code: 'user-token-expired');

        await delete(tester);

        expect(auth.currentUser, isNull);
        expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
        expectCleared(container);
      });
    }

    testWidgets('an account another device deleted shows as signed out', (
      tester,
    ) async {
      await pumpToDelete(tester);
      auth.onConfirmGoogle = () async =>
          throw FirebaseAuthException(code: 'user-token-expired');

      await delete(tester);

      expect(steps, isEmpty);
      expect(find.text(_droppedLine), findsOneWidget);
      expect(store.stats.totalXp, 75);
    });

    testWidgets('a clear that fails can be tried again', (tester) async {
      final container = await pumpToDelete(tester);
      store.failClear = true;

      await delete(tester);
      expect(tester.takeException(), isStateError);
      expect(auth.currentUser, isNull);
      expect(store.syncState?.uid, SyncState.clearing.uid);
      expect(find.text(_deleteFailed), findsOneWidget);
      expect(find.text(_droppedLine), findsNothing);

      store.failClear = false;
      await tap(tester, _delete);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);
    });

    testWidgets('a clear that can\'t even begin says so too', (tester) async {
      final container = await pumpToDelete(tester);
      store.failClearing = true;

      await delete(tester);
      expect(tester.takeException(), isStateError);
      expect(store.syncState?.uid, 'a');
      expect(find.text(_deleteFailed), findsOneWidget);
      expect(find.text(_droppedLine), findsNothing);

      store.failClearing = false;
      await tap(tester, _delete);
      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);
    });

    testWidgets('a sync after a failure puts nothing back, so a retry finishes '
        'even when the sign-in has ended', (tester) async {
      final container = await pumpToDelete(tester);
      failing = 'user';
      await delete(tester);
      await tester.runAsync(
        container.read(syncProvider.notifier).saveToAccount,
      );
      await tester.pumpAndSettle();
      expectNothingInAccount();
      auth.onConfirmGoogle = () async =>
          throw FirebaseAuthException(code: 'user-token-expired');

      await delete(tester);

      expect(find.byType(WelcomeOnboardingScreen), findsOneWidget);
      expectCleared(container);
    });
  });
}
