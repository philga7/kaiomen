import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/widgets/grace_reset_offer.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

const _title = 'Grace is free.';
const _keep = 'Keep my streak';
const _fresh = 'Start fresh';

class _Bible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 1;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: 'mark',
      name: 'Mark',
      testament: 'new',
      chapterCount: 16,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async =>
      BibleChapter(
        bookSlug: bookSlug,
        bookName: 'Mark',
        number: chapter,
        verses: const [
          BibleVerse(number: 1, text: 'They came to the other side.'),
        ],
      );
}

class _UnreadableStreak extends StreakNotifier {
  @override
  Future<StreakSnapshot> build() async => throw Exception('unreadable');
}

enum _Reader {
  chapter('/chapter/mark/5', 'Mark as Read'),
  story('/story/1', 'Take the quiz');

  const _Reader(this.path, this.finishLabel);

  final String path;
  final String finishLabel;
}

// Wednesday. The default Sabbath is Sunday.
final _wednesday = DateTime(2026, 11, 18, 12);

/// Last read Monday, so only Tuesday was missed.
UserStats _missedOneDay() => const UserStats(
  streakCount: 5,
  longestStreak: 5,
  lastReadDate: '2026-11-16',
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<InMemoryLocalStore> pump(
    WidgetTester tester,
    _Reader reader, {
    UserStats? stats,
    DateTime Function()? clock,
    Size size = const Size(800, 900),
    ThemeData? theme,
    bool unreadableStreak = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore(stats: stats ?? _missedOneDay());
    final router = GoRouter(
      initialLocation: reader.path,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const Text('home stub')),
        GoRoute(
          path: '/chapter/:book/:chapter',
          builder: (_, _) => const ChapterReaderScreen(),
        ),
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
        GoRoute(path: '/quiz/:id', builder: (_, _) => const QuizScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bundledStoryOverride,
          bibleContentServiceProvider.overrideWithValue(_Bible()),
          localStoreServiceProvider.overrideWithValue(store),
          streakClockProvider.overrideWithValue(clock ?? () => _wednesday),
          if (unreadableStreak)
            streakProvider.overrideWith(_UnreadableStreak.new),
        ],
        child: MaterialApp.router(theme: theme, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> showFinishButton(WidgetTester tester, _Reader reader) async {
    await tester.scrollUntilVisible(
      find.text(reader.finishLabel),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Twice: the lazy list only learns its length as it scrolls.
    for (var i = 0; i < 2; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -10000));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();
  }

  Future<void> finish(WidgetTester tester, _Reader reader) async {
    await showFinishButton(tester, reader);
    await tester.tap(find.text(reader.finishLabel));
    await tester.pumpAndSettle();
  }

  void expectNothingRecorded(InMemoryLocalStore store, _Reader reader) {
    expect(store.stats.streakCount, 5);
    expect(store.stats.lastReadDate, '2026-11-16');
    expect(store.stats.graceResetsUsed, 0);
    expect(store.ledger, isEmpty);
    expect(store.readDisciplineProgress().completedChapters, isEmpty);
    expect(find.text(reader.finishLabel), findsOneWidget);
  }

  void expectFinished(InMemoryLocalStore store, _Reader reader) {
    expect(store.ledger, hasLength(1));
    switch (reader) {
      case _Reader.chapter:
        expect(store.readDisciplineProgress().completedChapters, ['Mark_5']);
        expect(find.text('home stub'), findsOneWidget);
      case _Reader.story:
        expect(find.byType(QuizScreen), findsOneWidget);
    }
  }

  for (final reader in _Reader.values) {
    group('${reader.name} reader', () {
      testWidgets('offers Grace Reset before anything is recorded', (
        tester,
      ) async {
        final store = await pump(tester, reader);
        await finish(tester, reader);

        expect(find.text(_title), findsOneWidget);
        expect(find.text(_keep), findsOneWidget);
        expect(find.text(_fresh), findsOneWidget);
        expectNothingRecorded(store, reader);
      });

      testWidgets('Keep my streak bridges the day and counts today', (
        tester,
      ) async {
        final store = await pump(tester, reader);
        await finish(tester, reader);
        await tester.tap(find.text(_keep));
        await tester.pumpAndSettle();

        expect(store.stats.streakCount, 6);
        expect(store.stats.lastReadDate, '2026-11-18');
        expect(store.stats.graceResetsUsed, 1);
        expectFinished(store, reader);
      });

      testWidgets('Start fresh records a new streak of 1', (tester) async {
        final store = await pump(tester, reader);
        await finish(tester, reader);
        await tester.tap(find.text(_fresh));
        await tester.pumpAndSettle();

        expect(store.stats.streakCount, 1);
        expect(store.stats.longestStreak, 5);
        expect(store.stats.lastReadDate, '2026-11-18');
        expect(store.stats.graceResetsUsed, 0);
        expectFinished(store, reader);
      });

      testWidgets('a tap outside does not choose', (tester) async {
        final store = await pump(tester, reader);
        await finish(tester, reader);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();

        expect(find.text(_title), findsOneWidget);
        expectNothingRecorded(store, reader);
      });

      for (final (name, cancel) in [
        (
          'Escape',
          (WidgetTester t) => t.sendKeyEvent(LogicalKeyboardKey.escape),
        ),
        ('system Back', (WidgetTester t) => t.binding.handlePopRoute()),
      ]) {
        testWidgets('$name records nothing and the reader can tap again', (
          tester,
        ) async {
          final store = await pump(tester, reader);
          await finish(tester, reader);
          await cancel(tester);
          await tester.pumpAndSettle();

          expect(find.text(_title), findsNothing);
          expectNothingRecorded(store, reader);

          await tester.tap(find.text(reader.finishLabel));
          await tester.pumpAndSettle();
          expect(find.text(_title), findsOneWidget);
          await tester.tap(find.text(_keep));
          await tester.pumpAndSettle();
          expect(store.stats.streakCount, 6);
          expectFinished(store, reader);
        });
      }

      testWidgets('a double tap opens one dialog', (tester) async {
        final store = await pump(tester, reader);
        await showFinishButton(tester, reader);
        // Both presses land before the dialog can block the second one.
        final button = tester.widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text(reader.finishLabel),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        );
        button.onPressed!();
        button.onPressed!();
        await tester.pumpAndSettle();

        expect(find.text(_title), findsOneWidget);
        await tester.tap(find.text(_keep));
        await tester.pumpAndSettle();
        expect(find.text(_title), findsNothing);
        expect(store.stats.streakCount, 6);
        expect(store.stats.graceResetsUsed, 1);
        expectFinished(store, reader);
      });

      for (final (name, now, stats, expected) in [
        ('a first read', _wednesday, const UserStats(), 1),
        (
          'a consecutive day',
          _wednesday,
          const UserStats(streakCount: 5, lastReadDate: '2026-11-17'),
          6,
        ),
        (
          'a day already read',
          _wednesday,
          const UserStats(streakCount: 5, lastReadDate: '2026-11-18'),
          5,
        ),
        (
          'two missed days',
          _wednesday,
          const UserStats(streakCount: 5, lastReadDate: '2026-11-15'),
          1,
        ),
        (
          'only a Sabbath missed',
          DateTime(2026, 11, 16, 12),
          const UserStats(streakCount: 5, lastReadDate: '2026-11-14'),
          6,
        ),
      ]) {
        testWidgets('no offer for $name', (tester) async {
          final store = await pump(
            tester,
            reader,
            stats: stats,
            clock: () => now,
          );
          await finish(tester, reader);

          expect(find.text(_title), findsNothing);
          expect(store.stats.streakCount, expected);
        });
      }

      testWidgets('eligibility is read fresh, not from an old snapshot', (
        tester,
      ) async {
        var now = DateTime(2026, 11, 17, 12);
        await pump(tester, reader, clock: () => now);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(Scrollable).last),
        );
        final before = await container.read(streakProvider.future);
        expect(before.graceResetAvailable, isFalse);

        now = _wednesday;
        await finish(tester, reader);

        expect(find.text(_title), findsOneWidget);
      });

      testWidgets('keeping still counts if midnight passes on the dialog', (
        tester,
      ) async {
        var now = DateTime(2026, 11, 18, 23, 59);
        final store = await pump(tester, reader, clock: () => now);
        await finish(tester, reader);
        now = DateTime(2026, 11, 19, 0, 1);
        await tester.tap(find.text(_keep));
        await tester.pumpAndSettle();

        expect(store.stats.streakCount, 6);
        expect(store.stats.lastReadDate, '2026-11-18');
      });

      testWidgets('unreadable eligibility does not block finishing', (
        tester,
      ) async {
        final store = await pump(tester, reader, unreadableStreak: true);
        await finish(tester, reader);

        expect(find.text(_title), findsNothing);
        expect(store.stats.lastReadDate, '2026-11-18');
        expectFinished(store, reader);
      });
    });
  }

  // The dialog alone, on a bare page, so only its own layout is measured.
  for (final (name, theme) in [
    ('light', () => AppTheme.light),
    ('dark', () => AppTheme.dark),
  ]) {
    testWidgets('dialog fits 320px at 2x text in $name', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...bundledContentOverrides,
            localStoreServiceProvider.overrideWithValue(
              InMemoryLocalStore(stats: _missedOneDay()),
            ),
            streakClockProvider.overrideWithValue(() => _wednesday),
          ],
          child: MaterialApp(
            theme: theme(),
            home: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () => offerGraceReset(context, ref),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text(_title), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(_fresh));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_fresh));
      await tester.pumpAndSettle();
      expect(find.text(_title), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  group('in the app shell', () {
    Future<InMemoryLocalStore> pumpApp(
      WidgetTester tester,
      _Reader reader,
    ) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = InMemoryLocalStore(
        stats: _missedOneDay(),
        settings: const UserSettings(onboardingComplete: true),
      );
      final container = ProviderContainer(
        overrides: [
          bundledStoryOverride,
          bibleContentServiceProvider.overrideWithValue(_Bible()),
          localStoreServiceProvider.overrideWithValue(store),
          streakClockProvider.overrideWithValue(() => _wednesday),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(routerProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      router.go(reader.path);
      await tester.pumpAndSettle();
      return store;
    }

    for (final reader in _Reader.values) {
      testWidgets('${reader.name} browser Back takes the offer away and '
          'records nothing', (tester) async {
        final store = await pumpApp(tester, reader);
        await finish(tester, reader);
        expect(find.text(_title), findsOneWidget);

        // What the browser sends on Back: a new location, not a pop.
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/navigation',
          const JSONMethodCodec().encodeMethodCall(
            const MethodCall('pushRouteInformation', {
              'location': '/home',
              'state': null,
            }),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();

        expect(find.text(_title), findsNothing);
        expect(store.readStats().streakCount, 5);
        expect(store.readStats().lastReadDate, '2026-11-16');
        expect(store.readStats().graceResetsUsed, 0);
        expect(store.readDisciplineProgress().completedChapters, isEmpty);
      });
    }
  });
}
