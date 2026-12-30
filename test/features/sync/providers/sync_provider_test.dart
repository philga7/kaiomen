import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/progress_sync_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/providers/quiz_results_provider.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/discipline/providers/chapter_reader_provider.dart';
import 'package:kindling/features/discipline/providers/discipline_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/ledger/providers/ledger_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';
import 'package:kindling/features/sync/models/sync_state.dart';
import 'package:kindling/features/sync/models/synced_progress.dart';
import 'package:kindling/features/sync/providers/sync_provider.dart';

import '../../../support/fake_auth_backend.dart';
import '../../../support/fake_progress_backend.dart';
import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

final _today = DateTime(2026, 12, 29, 9);
const _readerA = AuthUser(uid: 'a', isGuest: false);
const _readerB = AuthUser(uid: 'b', isGuest: false);

enum _Part { stats, settings, bigStory, discipline, quizResults }

/// Like Hive, a write is in memory at once and on disk later.
class _Store extends InMemoryLocalStore {
  Future<void> Function()? onQuizWrite;
  Future<void> Function()? onStatsWrite;
  Future<void> Function()? onDisciplineWrite;
  Future<void> Function()? onSettingsWrite;

  bool ledgerFull = false;

  @override
  Future<void> writeLedgerEntry(LedgerEntry entry) async {
    if (ledgerFull) throw StateError('disk full');
    return super.writeLedgerEntry(entry);
  }

  /// Records that can't be saved. Each write shows, then is taken back.
  Set<_Part> full = {};

  Future<void> _put<T>(
    _Part part,
    T before,
    Future<void> Function(T) write,
    T value, [
    Future<void> Function()? toDisk,
  ]) async {
    await write(value);
    await toDisk?.call();
    if (!full.contains(part)) return;
    // Long enough for the providers to show it.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await write(before);
    throw StateError('disk full');
  }

  @override
  Future<void> writeQuizResults(QuizResultRecord value) => _put(
    _Part.quizResults,
    quizResults,
    super.writeQuizResults,
    value,
    onQuizWrite,
  );

  @override
  Future<void> writeStats(UserStats value) =>
      _put(_Part.stats, stats, super.writeStats, value, onStatsWrite);

  @override
  Future<void> writeDisciplineProgress(DisciplineProgress value) => _put(
    _Part.discipline,
    readDisciplineProgress(),
    super.writeDisciplineProgress,
    value,
    onDisciplineWrite,
  );

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress value) => _put(
    _Part.bigStory,
    bigStoryProgress,
    super.writeBigStoryProgress,
    value,
  );

  @override
  Future<void> writeSettings(UserSettings value) => _put(
    _Part.settings,
    settings,
    super.writeSettings,
    value,
    onSettingsWrite,
  );

  SyncedProgress get progress => SyncedProgress(
    stats: stats,
    settings: settings,
    bigStory: bigStoryProgress,
    discipline: readDisciplineProgress(),
    quizResults: quizResults,
  );
}

Map<String, dynamic> _record(SyncedProgress progress) => {
  'schema': 1,
  'updated_at': Timestamp.fromDate(_today),
  ...progress.toMap(),
};

const _accountProgress = SyncedProgress(
  stats: UserStats(
    streakCount: 12,
    longestStreak: 15,
    totalXp: 300,
    lastReadDate: '2026-12-28',
  ),
  settings: UserSettings(
    sabbathDay: SabbathDay.saturday,
    theme: ThemePreference.dark,
  ),
  bigStory: BigStoryProgress(
    currentStoryIndex: 1,
    completedStories: [0],
    quizScores: {0: 1},
  ),
  discipline: DisciplineProgress(
    currentBook: 'Luke',
    currentChapter: 3,
    completedChapters: ['Luke_1', 'Luke_2'],
  ),
);

void main() {
  late _Store store;
  late FakeAuthBackend auth;
  late FakeProgressBackend backend;

  setUp(() {
    store = _Store();
    auth = FakeAuthBackend(currentUser: _readerA);
    backend = FakeProgressBackend(serverTime: _today);
  });

  /// In the widget tree, so the end of a test disposes the providers and
  /// their timers.
  Widget scope(Widget child) => ProviderScope(
    overrides: [
      localStoreServiceProvider.overrideWithValue(store),
      firebaseReadyProvider.overrideWithValue(Future.value()),
      authBackendProvider.overrideWithValue(auth),
      progressBackendProvider.overrideWithValue(backend),
      streakClockProvider.overrideWithValue(() => _today),
      ...bundledContentOverrides,
    ],
    child: child,
  );

  /// Runs what is due now. Riverpod passes changes on with zero-length timers.
  Future<void> flush(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(Duration.zero);
    }
  }

  /// The app's providers without its screens, launched and settled.
  Future<ProviderContainer> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      scope(
        Consumer(
          builder: (_, ref, _) {
            ref.watch(syncProvider);
            return const SizedBox();
          },
        ),
      ),
    );
    await flush(tester);
    return ProviderScope.containerOf(tester.element(find.byType(SizedBox)));
  }

  /// Long enough for a change to be sent.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await flush(tester);
  }

  void hideAndShow(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  Map<String, dynamic> sent(String uid, String part) =>
      backend.records[uid]![part] as Map<String, dynamic>;

  Future<void> read(ProviderContainer container, int chapter) => container
      .read(chapterReaderProvider.notifier)
      .markAsRead((book: 'mark', chapter: chapter));

  Future<void> finishQuiz(ProviderContainer container) => container
      .read(quizResultsProvider.notifier)
      .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);

  // A first sync that finds no record looks twice: it checks in between that
  // the account still exists.
  group('who syncs', () {
    for (final (name, user) in [
      ('a guest', const AuthUser(uid: 'g', isGuest: true)),
      ('a signed-out reader', null),
    ]) {
      testWidgets('$name never reaches the backend', (tester) async {
        auth = FakeAuthBackend(currentUser: user);
        final container = await launch(tester);

        await read(container, 5);
        await finishQuiz(container);
        await settle(tester);
        hideAndShow(tester);
        await settle(tester);

        expect(backend.updates, 0);
        expect(store.syncState, isNull);
        expect(store.ledger, isNotEmpty);
        expect(backend.historyCalls, isEmpty);
      });
    }

    testWidgets('a guest who adds Google syncs at once', (tester) async {
      auth = FakeAuthBackend(
        currentUser: const AuthUser(uid: 'a', isGuest: true),
      );
      store.stats = const UserStats(totalXp: 50);
      await launch(tester);

      auth.currentUser = _readerA;
      await flush(tester);

      expect(sent('a', 'stats')['total_xp'], 50);
      expect(store.syncState?.uid, 'a');
    });

    testWidgets('a sign-in token refresh starts nothing', (tester) async {
      await launch(tester);

      auth.currentUser = const AuthUser(uid: 'a', isGuest: false);
      await settle(tester);

      expect(backend.updates, 2);
    });
  });

  group('when', () {
    testWidgets('ten quick changes make one sync', (tester) async {
      final container = await launch(tester);
      expect(backend.updates, 2);

      for (var i = 0; i < 10; i++) {
        await container
            .read(statsProvider.notifier)
            .update((stats) => stats.copyWith(totalXp: stats.totalXp + 1));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(backend.updates, 2);
      await settle(tester);

      expect(backend.updates, 3);
      expect(sent('a', 'stats')['total_xp'], 10);

      await tester.pump(const Duration(minutes: 5));
      expect(backend.updates, 3);
    });

    testWidgets('a change to a setting that stays here starts nothing', (
      tester,
    ) async {
      final container = await launch(tester);

      container.read(settingsProvider.notifier).setAnalyticsEnabled(false);
      await settle(tester);

      expect(backend.updates, 2);
    });

    testWidgets('showing the app again syncs, at most once a minute', (
      tester,
    ) async {
      await launch(tester);

      hideAndShow(tester);
      await flush(tester);
      expect(backend.updates, 3);

      await tester.pump(const Duration(seconds: 59));
      hideAndShow(tester);
      await flush(tester);
      expect(backend.updates, 3);

      await tester.pump(const Duration(seconds: 1));
      hideAndShow(tester);
      await flush(tester);
      expect(backend.updates, 4);
    });

    testWidgets('one at a time, then one more for a change meanwhile', (
      tester,
    ) async {
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final container = await launch(tester);

      await read(container, 5);
      await settle(tester);
      await read(container, 6);
      await settle(tester);
      expect(backend.updates, 1);

      reply.complete();
      await settle(tester);

      expect(backend.updates, 3);
      expect(sent('a', 'discipline_progress')['completed_chapters'], [
        'Mark_5',
        'Mark_6',
      ]);
    });
  });

  group('saving the result here', () {
    testWidgets('shows the account and remembers what both hold', (
      tester,
    ) async {
      store.settings = const UserSettings(
        onboardingComplete: true,
        analyticsEnabled: false,
      );
      backend.records['a'] = _record(_accountProgress);

      final container = await launch(tester);

      expect(container.read(statsProvider).streakCount, 12);
      expect(container.read(disciplineProvider).currentBook, 'Luke');
      final settings = container.read(settingsProvider);
      expect(settings.themeMode, ThemeMode.dark);
      expect(settings.sabbathDay, SabbathDay.saturday);
      expect(store.progress.sameAs(_accountProgress), isTrue);
      expect(store.settings.onboardingComplete, isTrue);
      expect(store.settings.analyticsEnabled, isFalse);
      expect(store.syncState?.uid, 'a');
      expect(store.syncState!.base!.sameAs(_accountProgress), isTrue);
    });

    testWidgets('a chapter finished during a sync is kept and sent', (
      tester,
    ) async {
      backend.records['a'] = _record(_accountProgress);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final container = await launch(tester);

      await read(container, 5);
      reply.complete();
      await flush(tester);

      const all = {'Luke_1', 'Luke_2', 'Mark_5'};
      expect(container.read(disciplineProvider).completedChapters.toSet(), all);
      expect(
        (sent('a', 'discipline_progress')['completed_chapters'] as List)
            .toSet(),
        all,
      );
      expect(container.read(statsProvider).streakCount, 13);
      expect(sent('a', 'stats')['streak_count'], 13);
    });

    testWidgets('a rest day picked during a later sync is kept and sent', (
      tester,
    ) async {
      final container = await launch(tester);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      hideAndShow(tester);
      await flush(tester);

      container
          .read(settingsProvider.notifier)
          .setSabbathDay(SabbathDay.friday);
      reply.complete();
      await settle(tester);

      expect(container.read(settingsProvider).sabbathDay, SabbathDay.friday);
      expect(
        sent('a', 'settings')['sabbath_day'],
        sabbathDayToStorage(SabbathDay.friday),
      );
    });

    testWidgets('changes made during the first sync are kept and sent', (
      tester,
    ) async {
      backend.records['a'] = _record(_accountProgress);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final container = await launch(tester);

      container.read(settingsProvider.notifier)
        ..setSabbathDay(SabbathDay.friday)
        ..setThemeMode(ThemeMode.light);
      await read(container, 5);
      reply.complete();
      await settle(tester);

      final settings = container.read(settingsProvider);
      expect(settings.sabbathDay, SabbathDay.friday);
      expect(settings.themeMode, ThemeMode.light);
      final place = container.read(disciplineProvider);
      expect((place.currentBook, place.currentChapter), ('Mark', 6));
      expect(
        sent('a', 'settings')['sabbath_day'],
        sabbathDayToStorage(SabbathDay.friday),
      );
      expect(sent('a', 'settings')['theme'], 'light');
      expect(sent('a', 'discipline_progress')['current_chapter'], 6);
      expect(store.syncState!.base!.sameAs(store.progress), isTrue);
    });

    testWidgets('a setting changed back during a sync is kept and sent', (
      tester,
    ) async {
      final container = await launch(tester);
      final settings = container.read(settingsProvider.notifier);
      final reply = Completer<void>();
      settings.setThemeMode(ThemeMode.dark);
      backend.onUpdate = () => reply.future;
      await settle(tester);

      settings.setThemeMode(ThemeMode.system);
      reply.complete();
      await settle(tester);

      expect(container.read(settingsProvider).themeMode, ThemeMode.system);
      expect(sent('a', 'settings')['theme'], 'system');
    });

    testWidgets(
      'a theme picked while the first result is being saved is kept',
      (tester) async {
        backend.records['a'] = _record(_accountProgress);
        final disk = Completer<void>();
        store.onSettingsWrite = () => disk.future;
        final container = await launch(tester);
        expect(container.read(settingsProvider).themeMode, ThemeMode.dark);

        container
            .read(settingsProvider.notifier)
            .setThemeMode(ThemeMode.system);
        disk.complete();
        await settle(tester);
        hideAndShow(tester);
        await settle(tester);

        expect(container.read(settingsProvider).themeMode, ThemeMode.system);
        expect(sent('a', 'settings')['theme'], 'system');
      },
    );

    testWidgets(
      'a rest day picked after the first result could not be saved is '
      'kept',
      (tester) async {
        backend.records['a'] = _record(_accountProgress);
        store.full = {_Part.settings};
        final container = await launch(tester);
        expect(tester.takeException(), isNotNull);
        expect(container.read(settingsProvider).sabbathDay, SabbathDay.sunday);

        store.full = {};
        container
            .read(settingsProvider.notifier)
            .setSabbathDay(SabbathDay.friday);
        await settle(tester);

        final settings = container.read(settingsProvider);
        expect(settings.sabbathDay, SabbathDay.friday);
        expect(settings.themeMode, ThemeMode.dark);
        expect(
          sent('a', 'settings')['sabbath_day'],
          sabbathDayToStorage(SabbathDay.friday),
        );
      },
    );

    testWidgets('the account still wins after a first sync that failed', (
      tester,
    ) async {
      backend.records['a'] = _record(_accountProgress);
      backend.onUpdate = () => throw StateError('refused');
      final container = await launch(tester);

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
      backend.onUpdate = null;
      await settle(tester);

      expect(container.read(settingsProvider).themeMode, ThemeMode.dark);
    });

    testWidgets('an unreadable reminder time is replaced in the account', (
      tester,
    ) async {
      final record = _record(_accountProgress);
      (record['settings'] as Map)['notification_time'] = 'soon';
      backend.records['a'] = record;

      final container = await launch(tester);
      expect(store.syncState?.uid, 'a');
      await read(container, 5);
      await settle(tester);

      expect(sent('a', 'settings')['notification_time'], '07:00');
      expect(store.syncState!.base!.sameAs(store.progress), isTrue);
    });

    testWidgets('reading while the result is being saved is kept', (
      tester,
    ) async {
      backend.records['a'] = _record(_accountProgress);
      final disk = Completer<void>();
      store.onStatsWrite = () => disk.future;
      final container = await launch(tester);
      expect(container.read(statsProvider).streakCount, 12);
      expect(
        store.syncState?.base,
        isNull,
        reason: 'progress is not on disk yet',
      );

      final reading = read(container, 5);
      await flush(tester);
      disk.complete();
      await reading;
      await settle(tester);

      expect(store.stats.streakCount, 13);
      expect(sent('a', 'stats')['streak_count'], 13);
      expect(store.syncState!.base!.stats.streakCount, 13);
    });

    testWidgets('a failed save here keeps the old sync state', (tester) async {
      backend.records['a'] = _record(_accountProgress);
      store.full = {_Part.discipline};

      final container = await launch(tester);

      expect(tester.takeException(), isStateError);
      expect(store.syncState?.base, isNull);
      expect(container.read(disciplineProvider).currentBook, 'Mark');

      store.full = {};
      hideAndShow(tester);
      await flush(tester);
      expect(container.read(disciplineProvider).currentBook, 'Luke');
      expect(store.syncState?.uid, 'a');
    });
  });

  group('a result that can\'t be saved here waits for the next moment', () {
    for (final part in [_Part.stats, _Part.discipline, _Part.settings]) {
      testWidgets(part.name, (tester) async {
        // Only [part] differs, so nothing is saved.
        final account = switch (part) {
          _Part.stats => SyncedProgress(
            stats: _accountProgress.stats,
            discipline: store.readDisciplineProgress(),
          ),
          _Part.settings => SyncedProgress(
            settings: _accountProgress.settings,
            discipline: store.readDisciplineProgress(),
          ),
          _ => SyncedProgress(discipline: _accountProgress.discipline),
        };
        backend.records['a'] = _record(account);
        store.full = {part};
        final before = store.progress;
        final container = await launch(tester);
        expect(tester.takeException(), isNotNull);

        for (var i = 0; i < 12; i++) {
          await settle(tester);
        }
        expect(backend.updates, 1);
        expect(tester.takeException(), isNull);
        expect(store.progress.sameAs(before), isTrue);

        hideAndShow(tester);
        await settle(tester);
        expect(tester.takeException(), isNotNull);
        expect(backend.updates, 2);

        store.full = {};
        await container
            .read(statsProvider.notifier)
            .update((stats) => stats.copyWith(graceResetsUsed: 1));
        await settle(tester);
        expect(backend.updates, 3);
        expect(store.syncState!.base!.sameAs(store.progress), isTrue);
      });
    }

    testWidgets('when one part is saved', (tester) async {
      backend.records['a'] = _record(_accountProgress);
      store.full = {_Part.discipline};
      await launch(tester);
      expect(tester.takeException(), isStateError);

      // What was saved is a change, so it tries once more.
      await settle(tester);
      expect(tester.takeException(), isStateError);
      for (var i = 0; i < 12; i++) {
        await settle(tester);
      }
      expect(backend.updates, 2);
    });

    testWidgets('for another reader', (tester) async {
      // Only the stats differ from an empty start.
      await store.writeDisciplineProgress(const DisciplineProgress());
      store
        ..stats = const UserStats(totalXp: 900)
        ..syncState = SyncState(uid: 'a', base: store.progress)
        ..full = {_Part.stats};
      auth = FakeAuthBackend(currentUser: _readerB);
      await launch(tester);
      expect(tester.takeException(), isStateError);

      for (var i = 0; i < 12; i++) {
        await settle(tester);
      }
      expect(backend.updates, 2);
      expect(sent('b', 'stats')['total_xp'], 0);
    });
  });

  group('whether everything is in the account', () {
    testWidgets('follows changes and syncs', (tester) async {
      final container = await launch(tester);
      expect(container.read(syncProvider), isTrue);

      await read(container, 5);
      await flush(tester);
      expect(container.read(syncProvider), isFalse);

      backend.onUpdate = () => throw StateError('refused');
      await settle(tester);
      expect(container.read(syncProvider), isFalse);

      backend.onUpdate = null;
      hideAndShow(tester);
      await flush(tester);
      expect(container.read(syncProvider), isTrue);
    });

    testWidgets('sees a setting that is still being saved', (tester) async {
      final container = await launch(tester);
      final disk = Completer<void>();
      store.onSettingsWrite = () => disk.future;

      container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      disk.complete();
      await flush(tester);

      expect(container.read(syncProvider), isFalse);
    });

    testWidgets('is false for a guest', (tester) async {
      auth = FakeAuthBackend(
        currentUser: const AuthUser(uid: 'g', isGuest: true),
      );
      final container = await launch(tester);

      expect(container.read(syncProvider), isFalse);
      expect(
        await container.read(syncProvider.notifier).saveToAccount(),
        isFalse,
      );
      expect(backend.updates, 0);
    });
  });

  group('saveToAccount', () {
    testWidgets('sends a change at once', (tester) async {
      final container = await launch(tester);
      await read(container, 5);

      bool? saved;
      unawaited(
        container
            .read(syncProvider.notifier)
            .saveToAccount()
            .then((value) => saved = value),
      );
      await flush(tester);

      expect(saved, isTrue);
      expect(sent('a', 'stats')['streak_count'], 1);
    });

    testWidgets('needs no connection when all is saved', (tester) async {
      final container = await launch(tester);
      backend.onUpdate = () => throw StateError('offline');

      expect(
        await container.read(syncProvider.notifier).saveToAccount(),
        isTrue,
      );
      expect(backend.updates, 2);
    });

    testWidgets('waits for a running sync, then sends what it missed', (
      tester,
    ) async {
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final container = await launch(tester);
      await read(container, 5);

      bool? saved;
      unawaited(
        container
            .read(syncProvider.notifier)
            .saveToAccount()
            .then((value) => saved = value),
      );
      await flush(tester);
      expect(saved, isNull);

      reply.complete();
      await flush(tester);
      expect(saved, isTrue);
      expect(sent('a', 'stats')['streak_count'], 1);
    });

    testWidgets('is false when it can\'t be sent', (tester) async {
      final container = await launch(tester);
      await read(container, 5);
      backend.onUpdate = () => throw StateError('offline');

      expect(
        await container.read(syncProvider.notifier).saveToAccount(),
        isFalse,
      );
    });
  });

  group('unsent reading history', () {
    LedgerEntry row(String id, DateTime recordedAt) => LedgerEntry(
      id: id,
      date: '2026-11-02',
      kind: LedgerEntryKind.chapterRead,
      title: id,
      recordedAt: recordedAt,
    );

    Set<String> sentRows() => {
      for (final month in [...?backend.months['a']?.values])
        ...(month['entries'] as Map).keys.cast<String>(),
    };

    Future<bool?> save(WidgetTester tester, ProviderContainer container) async {
      bool? saved;
      unawaited(
        container
            .read(syncProvider.notifier)
            .saveToAccount()
            .then((value) => saved = value),
      );
      await settle(tester);
      return saved;
    }

    testWidgets('is not everything saved, and is tried again', (tester) async {
      store.ledger.add(row('here', DateTime(2026, 11, 2)));
      backend.onHistory = () => throw StateError('refused');
      final container = await launch(tester);
      expect(store.syncState?.base, isNotNull);
      expect(container.read(syncProvider), isFalse);
      expect(await save(tester, container), isFalse);

      backend.onHistory = null;
      expect(await save(tester, container), isTrue);
      expect(sentRows(), {'here'});
      expect(container.read(syncProvider), isTrue);
    });

    testWidgets('that came without other progress goes up too', (tester) async {
      final container = await launch(tester);
      expect(container.read(syncProvider), isTrue);

      await container
          .read(ledgerProvider.notifier)
          .recordRestDay(DateTime(2026, 11, 1));
      await flush(tester);
      expect(container.read(syncProvider), isFalse);

      expect(await save(tester, container), isTrue);
      expect(sentRows(), {'rest-2026-11-01'});
    });

    testWidgets('does not count a row from a device whose clock is ahead', (
      tester,
    ) async {
      final ahead = row('ahead', DateTime(2030));
      backend.months['a'] = {
        ahead.month: {
          'entries': {ahead.id: ahead.toMap()},
          'updated_at': Timestamp.fromDate(backend.serverTime),
        },
      };
      final container = await launch(tester);

      expect(store.ledger.map((entry) => entry.id), ['ahead']);
      expect(container.read(syncProvider), isTrue);
    });
  });

  group('doing it again as a sync ends', () {
    testWidgets('a quiz pays nothing twice', (tester) async {
      store
        ..stats = const UserStats(totalXp: 75)
        ..bigStoryProgress = const BigStoryProgress(
          currentStoryIndex: 1,
          completedStories: [0],
          quizScores: {0: 2},
        )
        ..quizResults = const QuizResultRecord(
          byStory: {
            '1': StoryQuizResult(
              correctCount: 2,
              questionCount: 2,
              xpAwarded: 75,
              lastAward: 0,
            ),
          },
        );
      backend.records['a'] = _record(
        const SyncedProgress(
          stats: UserStats(totalXp: 150),
          bigStory: BigStoryProgress(
            currentStoryIndex: 2,
            completedStories: [0, 1],
            quizScores: {0: 2, 1: 2},
          ),
          quizResults: QuizResultRecord(
            byStory: {
              '1': StoryQuizResult(
                correctCount: 2,
                questionCount: 2,
                xpAwarded: 75,
                lastAward: 75,
              ),
              '2': StoryQuizResult(
                correctCount: 2,
                questionCount: 2,
                xpAwarded: 75,
                lastAward: 75,
              ),
            },
          ),
        ),
      );
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final container = await launch(tester);
      final disk = Completer<void>();
      store.onQuizWrite = () => disk.future;

      final retake = finishQuiz(container);
      reply.complete();
      await flush(tester);
      disk.complete();
      await retake;
      await settle(tester);

      expect(store.syncState?.base, isNotNull);
      expect(
        container.read(quizResultsProvider).toMap(),
        store.quizResults.toMap(),
      );
      await container
          .read(quizResultsProvider.notifier)
          .recordFinish(storyId: '2', correctCount: 2, questionCount: 2);
      expect(store.stats.totalXp, 150);
    });

    testWidgets('a chapter keeps the account\'s', (tester) async {
      await store.writeDisciplineProgress(
        const DisciplineProgress(
          currentBook: 'Mark',
          currentChapter: 6,
          completedChapters: ['Mark_5'],
        ),
      );
      backend.records['a'] = _record(_accountProgress);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      final container = await launch(tester);
      final disk = Completer<void>();
      store.onDisciplineWrite = () => disk.future;

      final reading = read(container, 5);
      await flush(tester);
      reply.complete();
      await flush(tester);
      disk.complete();
      await reading;
      await settle(tester);

      final shown = container.read(disciplineProvider);
      expect(shown.toMap(), store.readDisciplineProgress().toMap());
      expect(shown.completedChapters.toSet(), {'Luke_1', 'Luke_2', 'Mark_5'});
    });
  });

  group('a quiz', () {
    testWidgets('is not sent between its result and its XP', (tester) async {
      final container = await launch(tester);
      final disk = Completer<void>();
      store.onQuizWrite = () => disk.future;

      final finish = finishQuiz(container);
      hideAndShow(tester);
      await settle(tester);
      expect(backend.updates, 2);

      disk.complete();
      await finish;
      await settle(tester);

      expect(store.stats.totalXp, 75);
      expect(sent('a', 'stats')['total_xp'], 75);
    });

    testWidgets('pays once when a sync ends between its result and its XP', (
      tester,
    ) async {
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      backend.records['a'] = _record(_accountProgress);
      final container = await launch(tester);
      final disk = Completer<void>();
      store.onQuizWrite = () => disk.future;

      final finish = finishQuiz(container);
      reply.complete();
      await flush(tester);
      expect(store.stats.totalXp, 0);
      expect(store.syncState?.base, isNull);

      disk.complete();
      await finish;
      expect(store.stats.totalXp, 75);
      await settle(tester);

      expect(store.stats.totalXp, 300);
      expect(store.quizResults['1']?.xpAwarded, 75);
      expect(store.syncState?.uid, 'a');
    });

    testWidgets('finishes while a sync hangs', (tester) async {
      backend.onUpdate = () => Completer<void>().future;
      final container = await launch(tester);
      expect(backend.updates, 1);

      var finished = false;
      unawaited(finishQuiz(container).then((_) => finished = true));
      await flush(tester);

      expect(finished, isTrue);
      expect(store.stats.totalXp, 75);
      expect(store.bigStoryProgress.completedStories, [0]);

      // Once that sync gives up, the quiz still reaches the account.
      backend.onUpdate = null;
      await tester.pump(const Duration(seconds: 15));
      await flush(tester);
      expect(sent('a', 'stats')['total_xp'], 75);
    });
  });

  testWidgets('a failed sync changes nothing and waits for the next change', (
    tester,
  ) async {
    const base = SyncedProgress(stats: UserStats(totalXp: 25));
    store
      ..stats = const UserStats(totalXp: 50)
      ..syncState = const SyncState(uid: 'a', base: base);
    backend.onUpdate = () => throw StateError('refused');
    final before = store.progress;
    final container = await launch(tester);
    await tester.pump(const Duration(minutes: 5));

    expect(backend.updates, 1);
    expect(store.progress.sameAs(before), isTrue);
    expect(container.read(statsProvider).totalXp, 50);
    expect(store.syncState!.base!.sameAs(base), isTrue);

    backend.onUpdate = null;
    await read(container, 5);
    await settle(tester);
    expect(sent('a', 'stats')['total_xp'], 50);
  });

  group('another account', () {
    void belongsToA() {
      store
        ..stats = const UserStats(
          streakCount: 40,
          longestStreak: 40,
          totalXp: 900,
          lastReadDate: '2026-12-29',
        )
        ..settings = const UserSettings(theme: ThemePreference.light)
        ..syncState = SyncState(uid: 'a', base: store.progress);
    }

    testWidgets('gets its own progress, not reader A\'s', (tester) async {
      belongsToA();
      backend.records['b'] = _record(_accountProgress);
      auth = FakeAuthBackend(currentUser: _readerB);

      await launch(tester);
      await settle(tester);

      expect(backend.writes, 0);
      expect(store.progress.sameAs(_accountProgress), isTrue);
      expect(store.syncState?.uid, 'b');
    });

    testWidgets('starts empty when it has none', (tester) async {
      belongsToA();
      auth = FakeAuthBackend(currentUser: _readerB);

      final container = await launch(tester);
      await settle(tester);

      expect(container.read(statsProvider).streakCount, 0);
      expect(store.progress.sameAs(const SyncedProgress()), isTrue);
      expect(sent('b', 'stats')['total_xp'], 0);
      expect(store.syncState?.uid, 'b');
    });

    testWidgets('signing in during a sync gets nothing of reader A\'s, even '
        'when A never synced', (tester) async {
      store.stats = const UserStats(totalXp: 900);
      backend.records['b'] = _record(_accountProgress);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      await launch(tester);
      expect(backend.updates, 1);

      auth.currentUser = _readerB;
      await flush(tester);
      reply.complete();
      await settle(tester);

      expect(sent('b', 'stats')['total_xp'], 300);
      expect(store.stats.totalXp, 300);
      expect(store.syncState?.uid, 'b');
    });

    testWidgets('gets nothing of reader A\'s after A signed out during the '
        'first sync', (tester) async {
      store.stats = const UserStats(totalXp: 900);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      await launch(tester);

      auth.currentUser = null;
      await flush(tester);
      reply.complete();
      await settle(tester);
      // Known after a reload too.
      expect(store.syncState?.uid, 'a');
      expect(store.syncState?.base, isNull);

      auth.currentUser = _readerB;
      await settle(tester);

      expect(sent('a', 'stats')['total_xp'], 900);
      expect(sent('b', 'stats')['total_xp'], 0);
      expect(store.stats.totalXp, 0);
      expect(store.syncState?.uid, 'b');
    });

    testWidgets('signing in while reader A\'s result is being saved waits', (
      tester,
    ) async {
      backend.records['a'] = _record(_accountProgress);
      final disk = Completer<void>();
      store.onStatsWrite = () => disk.future;
      await launch(tester);

      auth.currentUser = _readerB;
      await flush(tester);
      expect(backend.updates, 1);
      disk.complete();
      await settle(tester);

      expect(sent('b', 'stats')['total_xp'], 0);
      expect(store.stats.totalXp, 0);
      expect(store.syncState?.uid, 'b');
    });

    testWidgets('gets nothing of what a failed clear left behind', (
      tester,
    ) async {
      store
        ..stats = const UserStats(totalXp: 900)
        ..syncState = SyncState.clearing;
      backend.records['a'] = _record(_accountProgress);

      await launch(tester);

      expect(sent('a', 'stats')['total_xp'], 300);
      expect(store.progress.sameAs(_accountProgress), isTrue);
      expect(store.syncState?.uid, 'a');
    });

    testWidgets('a switch that is only partly saved merges into neither', (
      tester,
    ) async {
      belongsToA();
      const aAccount = SyncedProgress(stats: UserStats(totalXp: 900));
      backend.records['a'] = _record(aAccount);
      backend.records['b'] = _record(_accountProgress);
      store.full = {_Part.stats};
      auth = FakeAuthBackend(currentUser: _readerB);
      await launch(tester);
      expect(tester.takeException(), isStateError);
      expect(store.readDisciplineProgress().currentBook, 'Luke');

      store.full = {};
      auth.currentUser = _readerA;
      await settle(tester);

      expect(sent('a', 'discipline_progress')['completed_chapters'], isEmpty);
      expect(store.progress.sameAs(aAccount), isTrue);
      expect(store.syncState?.uid, 'a');
      expect(sent('b', 'stats')['total_xp'], 300);
    });

    testWidgets('signing out during a sync saves nothing here', (tester) async {
      backend.records['a'] = _record(_accountProgress);
      final reply = Completer<void>();
      backend.onUpdate = () => reply.future;
      await launch(tester);

      auth.currentUser = null;
      reply.complete();
      await settle(tester);

      expect(store.stats.streakCount, 0);
      expect(store.syncState?.base, isNull);
      expect(backend.updates, 1);
    });
  });

  group('reading history', () {
    LedgerEntry entry(
      String id,
      String date, {
      LedgerEntryKind kind = LedgerEntryKind.chapterRead,
      DateTime? recordedAt,
    }) => LedgerEntry(
      id: id,
      date: date,
      kind: kind,
      title: id,
      xp: 0,
      recordedAt: recordedAt ?? DateTime.parse(date),
    );

    void accountHas(String uid, List<LedgerEntry> entries) {
      for (final entry in entries) {
        final month = (backend.months[uid] ??= {})[entry.month] ??= {
          'entries': <String, dynamic>{},
          'updated_at': Timestamp.fromDate(backend.serverTime),
        };
        (month['entries'] as Map)[entry.id] = entry.toMap();
      }
    }

    Set<String> accountIds(String uid) => {
      for (final month in [...?backend.months[uid]?.values])
        ...(month['entries'] as Map).keys.cast<String>(),
    };

    Set<String> idsHere() => {for (final entry in store.ledger) entry.id};

    final here = entry('here', '2026-10-02');
    final there = entry('there', '2026-09-14');

    testWidgets('a first sync combines every month and shows it', (
      tester,
    ) async {
      store.ledger.add(here);
      accountHas('a', [there]);

      final container = await launch(tester);

      expect(backend.historyCalls.first, 'all');
      expect(idsHere(), {'here', 'there'});
      expect(accountIds('a'), {'here', 'there'});
      expect(container.read(ledgerProvider).entries.map((entry) => entry.id), [
        'here',
        'there',
      ]);
      expect(store.syncState?.historySyncedAt, _today);
      expect(store.syncState?.base, isNotNull);
    });

    testWidgets('after that, a chapter goes up and older months are left', (
      tester,
    ) async {
      store.ledger.add(here);
      final container = await launch(tester);
      hideAndShow(tester);
      await flush(tester);
      backend.historyCalls.clear();
      final before = backend.historyWrites;

      await read(container, 5);
      await settle(tester);

      expect(backend.historyCalls.toSet(), {'changed', '2026-12', '2026-11'});
      expect(backend.historyWrites, before + 1);
      expect(accountIds('a'), idsHere());
      expect(idsHere(), hasLength(2));

      hideAndShow(tester);
      await settle(tester);
      expect(backend.historyWrites, before + 1);
    });

    testWidgets('a row dated in an older month but recorded since goes up', (
      tester,
    ) async {
      store
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2026, 12, 28),
          historyReadTo: DateTime(2026, 12, 28),
        )
        ..ledger.addAll([
          entry('known', '2026-08-01'),
          entry('late', '2026-09-20', recordedAt: DateTime(2026, 12, 28, 9)),
        ]);
      backend.records['a'] = _record(store.progress);

      await launch(tester);

      expect(backend.historyCalls.toSet(), {
        'changed',
        '2026-12',
        '2026-11',
        '2026-09',
      });
      expect(accountIds('a'), {'late'});
    });

    testWidgets('all goes up again when the record is gone', (tester) async {
      // Another device began to delete the account and couldn't finish.
      store
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2026, 12, 28),
          historyReadTo: DateTime(2026, 12, 28),
        )
        ..ledger.addAll([
          entry('old', '2026-08-01'),
          entry('new', '2026-12-20'),
        ]);

      final container = await launch(tester);

      expect(accountIds('a'), {'old', 'new'});
      expect(container.read(syncProvider), isTrue);
    });

    testWidgets('all goes up after a sync that was cut off once the record was '
        'back', (tester) async {
      store
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2026, 12, 28),
          historyReadTo: DateTime(2026, 12, 28),
        )
        ..ledger.add(entry('old', '2026-08-01'));
      backend.onHistory = () async => throw StateError('offline');
      final container = await launch(tester);
      expect(backend.records['a'], isNotNull);
      expect(container.read(syncProvider), isFalse);

      backend.onHistory = null;
      hideAndShow(tester);
      await tester.pump(const Duration(minutes: 1));
      hideAndShow(tester);
      await settle(tester);

      expect(accountIds('a'), {'old'});
    });

    testWidgets('an old month another device sent late arrives', (
      tester,
    ) async {
      store
        ..ledger.add(here)
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2026, 12, 28),
          historyReadTo: DateTime(2026, 12, 28),
        );
      accountHas('a', [there]);

      await launch(tester);

      expect(idsHere(), {'here', 'there'});
      expect(store.syncState?.historyReadTo, _today);
    });

    testWidgets('a last sync in the future sends every month', (tester) async {
      store
        ..ledger.add(here)
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2027, 3),
          historyReadTo: DateTime(2026, 12, 28),
        );

      await launch(tester);

      expect(accountIds('a'), {'here'});
      expect(store.syncState?.historySyncedAt, _today);
    });

    testWidgets('failing does not fail the progress sync', (tester) async {
      store.ledger.add(here);
      backend
        ..records['a'] = _record(_accountProgress)
        ..onHistory = () => throw StateError('refused');

      final container = await launch(tester);

      expect(container.read(statsProvider).streakCount, 12);
      expect(store.syncState!.base!.sameAs(_accountProgress), isTrue);
      expect(store.syncState?.historySyncedAt, isNull);
      expect(idsHere(), {'here'});

      backend.onHistory = null;
      hideAndShow(tester);
      await flush(tester);
      expect(accountIds('a'), {'here'});
      expect(store.syncState?.historySyncedAt, _today);
    });

    testWidgets('that can\'t be saved here is read again next time', (
      tester,
    ) async {
      accountHas('a', [there]);
      store.ledgerFull = true;
      final container = await launch(tester);
      expect(tester.takeException(), isStateError);
      expect(store.syncState?.base, isNotNull);
      expect(store.syncState?.historySyncedAt, isNull);
      expect(container.read(ledgerProvider).entries, isEmpty);

      store.ledgerFull = false;
      hideAndShow(tester);
      await flush(tester);
      expect(idsHere(), {'there'});
    });

    testWidgets('a chapter finished during it is kept and sent', (
      tester,
    ) async {
      accountHas('a', [there]);
      final reply = Completer<void>();
      backend.onHistory = () => reply.future;
      final container = await launch(tester);

      await read(container, 5);
      backend.onHistory = null;
      reply.complete();
      await settle(tester);

      expect(container.read(ledgerProvider).entries, hasLength(2));
      expect(idsHere(), hasLength(2));
      expect(accountIds('a'), idsHere());
    });

    testWidgets('of reader A never reaches reader B', (tester) async {
      store
        ..ledger.add(here)
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2026, 12, 28),
        );
      accountHas('b', [there]);
      auth = FakeAuthBackend(currentUser: _readerB);

      final container = await launch(tester);
      await settle(tester);

      expect(accountIds('b'), {'there'});
      expect(idsHere(), {'there'});
      expect(container.read(ledgerProvider).entries.single.id, 'there');
    });

    testWidgets('of reader A stays until reader B has synced', (tester) async {
      store
        ..ledger.add(here)
        ..syncState = SyncState(
          uid: 'a',
          base: store.progress,
          historySyncedAt: DateTime(2026, 12, 28),
          historyReadTo: DateTime(2026, 12, 28),
        );
      backend.onUpdate = () => throw StateError('refused');
      auth = FakeAuthBackend(currentUser: _readerB);

      await launch(tester);

      expect(backend.historyCalls, isEmpty);
      expect(idsHere(), {'here'});
      expect(store.syncState?.uid, 'a');
      expect(store.syncState?.base, isNotNull);
      expect(
        store.syncState?.historySyncedAt,
        isNull,
        reason: 'all of it is read again if A comes back',
      );
      expect(store.syncState?.historyReadTo, isNull);
    });

    testWidgets('signing out during it saves nothing here', (tester) async {
      accountHas('a', [there]);
      final reply = Completer<void>();
      backend.onHistory = () => reply.future;
      await launch(tester);

      auth.currentUser = null;
      reply.complete();
      await settle(tester);

      expect(store.ledger, isEmpty);
      expect(store.syncState?.historySyncedAt, isNull);
    });
  });

  group('an account deleted on another device', () {
    for (final code in ['user-not-found', 'user-token-expired']) {
      testWidgets('is not written back, and the reader is dropped: $code', (
        tester,
      ) async {
        store.stats = const UserStats(totalXp: 75);
        final container = await launch(tester);
        expect(backend.records['a'], isNotNull);
        backend.records.clear();
        backend.months.clear();
        auth.onRefreshSignIn = (_) async =>
            throw FirebaseAuthException(code: code);

        await read(container, 1);
        await settle(tester);

        expect(backend.records, isEmpty);
        expect(backend.months, isEmpty);
        expect(auth.currentUser, isNull);
        expect(auth.signIns, 0);
        expect(store.syncState?.uid, 'a');
        expect(store.stats.totalXp, 75);
        expect(store.readDisciplineProgress().completedChapters, {'Mark_1'});

        // Sync has stopped.
        final updates = backend.updates;
        await read(container, 2);
        await settle(tester);
        hideAndShow(tester);
        await flush(tester);
        expect(backend.updates, updates);
        await tester.pump(const Duration(minutes: 1));
      });
    }

    testWidgets('is not written back by a device that never synced', (
      tester,
    ) async {
      auth.onRefreshSignIn = (_) async =>
          throw FirebaseAuthException(code: 'user-token-expired');
      store.stats = const UserStats(totalXp: 75);

      await launch(tester);

      expect(backend.records, isEmpty);
      expect(auth.currentUser, isNull);
      expect(store.syncState?.uid, 'a');
      expect(store.stats.totalXp, 75);
    });

    testWidgets('a refresh that can\'t reach the server drops nobody', (
      tester,
    ) async {
      auth.onRefreshSignIn = (_) async =>
          throw FirebaseAuthException(code: 'network-request-failed');

      await launch(tester);

      expect(backend.records, isEmpty);
      expect(auth.currentUser, _readerA);
    });
  });

  group('after a delete that failed', () {
    test('the state is kept across a relaunch', () {
      const state = SyncState(uid: 'a', recordMayBeGone: true);
      expect(SyncState.fromSaved(state.toMap())?.recordMayBeGone, isTrue);
      expect(
        SyncState.fromSaved(const SyncState(uid: 'a').toMap())?.recordMayBeGone,
        isFalse,
      );
    });

    testWidgets('a relaunch without a connection counts as not saved', (
      tester,
    ) async {
      store.syncState = SyncState(
        uid: 'a',
        base: store.progress,
        recordMayBeGone: true,
      );
      backend.onUpdate = () async => throw StateError('offline');
      final container = await launch(tester);
      final sync = container.read(syncProvider.notifier);

      expect(container.read(syncProvider), isFalse);
      expect(await tester.runAsync(sync.saveToAccount), isFalse);

      backend.onUpdate = null;
      expect(await tester.runAsync(sync.saveToAccount), isTrue);
      expect(backend.records['a'], isNotNull);
      expect(store.syncState?.recordMayBeGone, isFalse);
    });

    testWidgets('what was read during it is sent', (tester) async {
      final container = await launch(tester);
      final deleting = Completer<void>();
      final done = container
          .read(syncProvider.notifier)
          .whileStopped('a', () => deleting.future);
      await tester.pump();
      await read(container, 1);
      await settle(tester);
      final before = backend.updates;
      expect(container.read(syncProvider), isFalse);

      deleting.complete();
      await done;
      await settle(tester);

      expect(backend.updates, greaterThan(before));
      expect(container.read(syncProvider), isTrue);
    });
  });

  testWidgets('Home shows the account\'s streak after sign-in', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The default test font is far wider than the app's.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception.toString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);
    store.settings = const UserSettings(onboardingComplete: true);
    auth = FakeAuthBackend();
    backend.records['a'] = _record(_accountProgress);

    await tester.pumpWidget(scope(const App()));
    await tester.pumpAndSettle();
    Finder streak(String text) => find.descendant(
      of: find.byKey(HomeScreen.streakPanelKey),
      matching: find.text(text),
    );
    expect(streak('12'), findsNothing);
    expect(backend.updates, 0);

    auth.currentUser = _readerA;
    await tester.pumpAndSettle();

    expect(streak('12'), findsOneWidget);
    expect(streak(AppStrings.homeDaysInARow(12)), findsOneWidget);
  });
}
