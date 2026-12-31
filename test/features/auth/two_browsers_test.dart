import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/progress_sync_service.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/sync/providers/sync_provider.dart';

import '../../support/fake_auth_backend.dart';
import '../../support/fake_progress_backend.dart';
import '../../support/file_asset_bundle.dart';
import '../../support/in_memory_local_store.dart';

final _today = DateTime(2026, 12, 29, 9);
const _google = 'Sign in with Google';
const _tapAgain = 'You already have an account. Tap again to open it.';

InMemoryLocalStore _browser({UserStats stats = const UserStats()}) =>
    InMemoryLocalStore(
      settings: const UserSettings(onboardingComplete: true),
      stats: stats,
    );

LedgerEntry _chapter(int number, String date) => LedgerEntry(
  id: 'mark-$number',
  date: date,
  kind: LedgerEntryKind.chapterRead,
  title: 'Mark $number',
  xp: 10,
  recordedAt: DateTime.parse(date),
);

/// The app as it ships: nothing here turns sign-in on (KIN-196).
void main() {
  late FakeProgressBackend server;

  setUp(() => server = FakeProgressBackend(serverTime: _today));

  /// Opens the app at Home on the browser that [store] and [auth] stand for.
  Future<void> open(
    WidgetTester tester,
    InMemoryLocalStore store,
    FakeAuthBackend auth,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The default test font is far wider than the app's.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception.toString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          localStoreServiceProvider.overrideWithValue(store),
          firebaseReadyProvider.overrideWithValue(Future.value()),
          authBackendProvider.overrideWithValue(auth),
          progressBackendProvider.overrideWithValue(server),
          streakClockProvider.overrideWithValue(() => _today),
          ...bundledContentOverrides,
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(App)));

  Future<void> goTo(WidgetTester tester, String location) async {
    container(tester).read(routerProvider).go(location);
    await tester.pumpAndSettle();
  }

  Future<void> tapGoogle(WidgetTester tester) async {
    await tester.tap(find.text(_google));
    await tester.pumpAndSettle();
  }

  Finder inPanel(Key panel, String text) => find.descendant(
    of: find.byKey(panel),
    matching: find.textContaining(text),
  );

  testWidgets('a guest who signs in finds their streak, XP and history on a '
      'second browser', (tester) async {
    final first =
        _browser(
            stats: const UserStats(
              streakCount: 5,
              longestStreak: 9,
              totalXp: 340,
              lastReadDate: '2026-12-29',
            ),
          )
          ..ledger.addAll([
            _chapter(1, '2026-11-30'),
            _chapter(2, '2026-12-28'),
            _chapter(3, '2026-12-29'),
          ]);
    await first.writeDisciplineProgress(
      const DisciplineProgress(
        currentBook: 'Mark',
        currentChapter: 4,
        completedChapters: ['Mark_1', 'Mark_2', 'Mark_3'],
      ),
    );
    final firstAuth = FakeAuthBackend();
    await open(tester, first, firstAuth);
    expect(firstAuth.currentUser?.isGuest, isTrue);
    // Nothing goes to Firestore before the reader signs in.
    expect(server.updates, 0);
    expect(server.historyCalls, isEmpty);

    await goTo(tester, '/profile/settings');
    await tapGoogle(tester);
    final reader = firstAuth.currentUser!;
    expect(reader.isGuest, isFalse);

    // Firebase refuses to add a Google account to a guest when it already has
    // a Kaiomen account.
    final second = _browser();
    late final FakeAuthBackend secondAuth;
    secondAuth = FakeAuthBackend(
      onSignIn: () async => const AuthUser(uid: 'guest-b', isGuest: true),
      onGoogleSignIn: () async => secondAuth.openExistingCalls.last
          ? reader
          : throw FirebaseAuthException(code: 'credential-already-in-use'),
    );
    await open(tester, second, secondAuth);
    expect(secondAuth.currentUser?.uid, 'guest-b');
    expect(inPanel(HomeScreen.streakPanelKey, '340 XP'), findsNothing);

    await goTo(tester, '/profile/settings');
    await tapGoogle(tester);
    expect(find.text(_tapAgain), findsOneWidget);
    await tapGoogle(tester);
    expect(secondAuth.currentUser?.uid, reader.uid);
    await goTo(tester, '/home');

    final streak = find.descendant(
      of: find.byKey(HomeScreen.streakPanelKey),
      matching: find.text('5'),
    );
    expect(streak, findsOneWidget);
    expect(inPanel(HomeScreen.streakPanelKey, 'best 9'), findsOneWidget);
    expect(inPanel(HomeScreen.streakPanelKey, '340 XP'), findsOneWidget);
    for (final chapter in [1, 2, 3]) {
      expect(
        inPanel(HomeScreen.ledgerPanelKey, 'Mark $chapter'),
        findsOneWidget,
      );
    }
    expect(second.stats.toMap(), first.stats.toMap());
    expect(
      {for (final entry in second.ledger) entry.id},
      {for (final entry in first.ledger) entry.id},
    );
    expect(second.readDisciplineProgress().completedChapters, [
      'Mark_1',
      'Mark_2',
      'Mark_3',
    ]);
    expect(container(tester).read(syncProvider), isTrue);
  });

  // The second tap skips linking, so Google's window can end in an account
  // that the guest was never part of.
  testWidgets('a guest who then picks another, unused Google account keeps '
      'their progress', (tester) async {
    const stats = UserStats(
      streakCount: 5,
      longestStreak: 9,
      totalXp: 340,
      lastReadDate: '2026-12-29',
    );
    final store = _browser(stats: stats)..ledger.add(_chapter(3, '2026-12-29'));
    late final FakeAuthBackend auth;
    auth = FakeAuthBackend(
      onGoogleSignIn: () async => auth.openExistingCalls.last
          ? const AuthUser(uid: 'other', isGuest: false)
          : throw FirebaseAuthException(code: 'credential-already-in-use'),
    );
    await open(tester, store, auth);
    await goTo(tester, '/profile/settings');
    await tapGoogle(tester);
    await tapGoogle(tester);

    expect(auth.currentUser?.uid, 'other');
    expect(auth.signIns, 1);
    expect(store.stats.toMap(), stats.toMap());
    expect(store.ledger, hasLength(1));
    expect(server.records.keys, ['other']);
    expect(server.records['other']!['stats'], stats.toMap());
    expect((server.months['other']!['2026-12']!['entries'] as Map).keys, [
      'mark-3',
    ]);
    expect(container(tester).read(syncProvider), isTrue);
  });
}
