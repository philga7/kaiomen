import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/milestone_card_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../support/file_asset_bundle.dart';
import '../../support/fake_analytics_backend.dart';
import '../../support/fake_auth_backend.dart';
import '../../support/in_memory_local_store.dart';

const _onboarded = UserSettings(
  onboardingComplete: true,
  privacyNoticeSeen: true,
);

// The default Sabbath is Sunday.
final _saturday = DateTime(2026, 11, 14, 12);
final _monday = DateTime(2026, 11, 16, 12);
final _tuesday = DateTime(2026, 11, 17, 12);
final _wednesday = DateTime(2026, 11, 18, 12);

/// A streak of [count] last read on Monday the 16th.
UserStats _readMonday(int count) => UserStats(
  streakCount: count,
  longestStreak: count,
  lastReadDate: '2026-11-16',
);

class _Store extends InMemoryLocalStore {
  _Store({super.stats, super.settings = _onboarded})
    : super(currentBook: '1 John', currentChapter: 2);

  bool failing = false;

  @override
  Future<void> writeStats(UserStats value) async {
    if (failing) throw StateError('disk full');
    await super.writeStats(value);
  }
}

class _Bible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 1;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: '1-john',
      name: '1 John',
      testament: 'new',
      chapterCount: 5,
    ),
    // The story reader's book.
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
        bookName: '1 John',
        number: chapter,
        verses: const [BibleVerse(number: 1, text: 'God is light.')],
      );
}

typedef _Event = (String, Map<String, Object>);

_Event _extended(int count) => ('streak_extended', {'streak_count': count});
_Event _broken(int count) => ('streak_broken', {'streak_count': count});
_Event _graceReset(int count) => ('grace_reset_used', {'streak_count': count});
_Event _milestone(int days) => ('milestone_reached', {'days': days});

const _streakEvents = {
  'streak_extended',
  'streak_broken',
  'grace_reset_used',
  'milestone_reached',
};

late FakeAnalyticsBackend _analytics;

/// Exactly these streak events, in order. Other features count their own.
void _expectEvents(List<_Event> expected) {
  final actual = _analytics.events
      .where((event) => _streakEvents.contains(event.$1))
      .toList();
  expect(actual.map((event) => event.$1), expected.map((event) => event.$1));
  for (var i = 0; i < expected.length; i++) {
    expect(actual[i].$2, expected[i].$2);
  }
}

/// Providers on the counted site, with the clock at [now].
ProviderContainer _container({
  InMemoryLocalStore? store,
  DateTime? now,
  Object? analyticsError,
  Future<void>? firebaseReady,
}) {
  _analytics = FakeAnalyticsBackend(error: analyticsError);
  final container = ProviderContainer(
    overrides: [
      bundledStoryOverride,
      siteHostProvider.overrideWithValue('kaiomen.informedcrew.com'),
      localStoreServiceProvider.overrideWithValue(store ?? _Store()),
      bibleContentServiceProvider.overrideWithValue(_Bible()),
      streakClockProvider.overrideWithValue(() => now ?? _wednesday),
      firebaseReadyProvider.overrideWithValue(firebaseReady ?? Future.value()),
      analyticsBackendProvider.overrideWithValue(_analytics),
      authBackendProvider.overrideWithValue(FakeAuthBackend()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// One reading per day in [days], through the shared streak code.
Future<void> _read(ProviderContainer container, List<DateTime> days) async {
  for (final day in days) {
    await container.read(streakProvider.notifier).recordReading(now: day);
  }
  await pumpEventQueue();
}

/// The whole app, opened at [location].
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required String location,
  _Store? store,
  Object? analyticsError,
  Future<void>? firebaseReady,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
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

  final container = _container(
    store: store,
    analyticsError: analyticsError,
    firebaseReady: firebaseReady,
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const App()),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

/// The two places a reading is finished.
const _readers = [
  (name: 'chapter', location: '/chapter/1-john/2', button: 'Mark as Read'),
  (name: 'story', location: '/story/1', button: 'Take the quiz'),
];

Future<void> _finish(WidgetTester tester, String button) async {
  // Twice: the lazy list only learns its length as it scrolls.
  for (var i = 0; i < 2; i++) {
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -10000));
    await tester.pumpAndSettle();
  }
  await tester.pumpAndSettle();
  await _tap(tester, button);
}

void main() {
  group('the shared streak code', () {
    test('a first ever read extends the streak to 1', () async {
      await _read(_container(), [_monday]);
      _expectEvents([_extended(1)]);
    });

    test('the next day extends it, the same day again sends nothing', () async {
      await _read(_container(), [_monday, _tuesday, _tuesday]);
      _expectEvents([_extended(1), _extended(2)]);
    });

    test('a rest day in between keeps the streak going', () async {
      await _read(_container(), [_saturday, _monday]);
      _expectEvents([_extended(1), _extended(2)]);
    });

    test('a read after two missed days sends only the streak that ended, '
        'and the next day extends the new one', () async {
      await _read(_container(store: _Store(stats: _readMonday(12))), [
        DateTime(2026, 11, 19, 12),
        DateTime(2026, 11, 20, 12),
      ]);
      _expectEvents([_broken(12), _extended(2)]);
    });

    test('a streak of 1 that ended counts as broken', () async {
      await _read(_container(store: _Store(stats: _readMonday(1))), [
        DateTime(2026, 11, 19, 12),
      ]);
      _expectEvents([_broken(1)]);
    });

    test('a saved date that is too far ahead sends nothing', () async {
      final store = _Store(
        stats: const UserStats(
          streakCount: 6,
          longestStreak: 6,
          lastReadDate: '2099-01-01',
        ),
      );
      await _read(_container(store: store), [_wednesday]);
      expect(store.stats.lastReadDate, '2026-11-18');
      _expectEvents([]);
    });

    test('a Grace Reset that is not available sends nothing', () async {
      final container = _container(store: _Store(stats: _readMonday(5)));
      await container
          .read(streakProvider.notifier)
          .invokeGraceReset(now: _tuesday);
      await pumpEventQueue();
      _expectEvents([]);
    });

    for (final days in streakMilestones) {
      test('$days days is counted once, when it is reached', () async {
        final container = _container(
          store: _Store(stats: _readMonday(days - 1)),
          now: _tuesday,
        );
        await _read(container, [_tuesday]);
        _expectEvents([_extended(days), _milestone(days)]);

        // Showing and closing the Home card, and reading on, add none.
        container.listen(milestoneCardProvider, (_, _) {});
        await pumpEventQueue();
        expect(container.read(milestoneCardProvider), days);
        container.read(milestoneCardProvider.notifier).dismiss();
        await _read(container, [_tuesday, _wednesday]);
        _expectEvents([_extended(days), _milestone(days), _extended(days + 1)]);
      });
    }

    test('nothing when a save fails, once when a retry works', () async {
      final store = _Store(stats: _readMonday(6))..failing = true;
      final container = _container(store: store);
      final streak = container.read(streakProvider.notifier);

      await expectLater(streak.recordReading(now: _tuesday), throwsStateError);
      await expectLater(
        streak.invokeGraceReset(now: _wednesday),
        throwsStateError,
      );
      await expectLater(
        streak.recordReading(now: DateTime(2026, 11, 20, 12)),
        throwsStateError,
      );
      await pumpEventQueue();
      _expectEvents([]);

      store.failing = false;
      await _read(container, [_tuesday]);
      _expectEvents([_extended(7), _milestone(7)]);
    });

    test('nothing with the Settings switch off', () async {
      final store = _Store(
        stats: _readMonday(6),
        settings: _onboarded.copyWith(analyticsEnabled: false),
      );
      await _read(_container(store: store), [_tuesday]);
      expect(store.stats.streakCount, 7);
      expect(_analytics.calls, isEmpty);
    });
  });

  for (final reader in _readers) {
    group('finishing a ${reader.name}', () {
      void expectLeft() => reader.name == 'story'
          ? expect(find.byType(QuizScreen), findsOneWidget)
          : expect(find.byType(ChapterReaderScreen), findsNothing);

      testWidgets('counts a first read', (tester) async {
        await _pump(tester, location: reader.location);
        _expectEvents([]);
        await _finish(tester, reader.button);

        expectLeft();
        _expectEvents([_extended(1)]);
      });

      testWidgets('Grace Reset accepted, reaching a milestone', (tester) async {
        await _pump(
          tester,
          location: reader.location,
          store: _Store(stats: _readMonday(6)),
        );
        await _finish(tester, reader.button);
        _expectEvents([]);
        await _tap(tester, 'Keep my streak');

        _expectEvents([_graceReset(6), _extended(7), _milestone(7)]);
      });

      testWidgets('Grace Reset declined', (tester) async {
        await _pump(
          tester,
          location: reader.location,
          store: _Store(stats: _readMonday(6)),
        );
        await _finish(tester, reader.button);
        await _tap(tester, 'Start fresh');

        _expectEvents([_broken(6)]);
      });

      testWidgets('a throwing analytics backend changes nothing on screen', (
        tester,
      ) async {
        final store = _Store(stats: _readMonday(6));
        await _pump(
          tester,
          location: reader.location,
          store: store,
          analyticsError: StateError('blocked'),
        );
        await _finish(tester, reader.button);
        await _tap(tester, 'Keep my streak');

        expect(tester.takeException(), isNull);
        expectLeft();
        expect(store.stats.streakCount, 7);
        _expectEvents([_graceReset(6), _extended(7), _milestone(7)]);
      });

      testWidgets('does not wait for analytics', (tester) async {
        final store = _Store(stats: _readMonday(6));
        await _pump(
          tester,
          location: reader.location,
          store: store,
          firebaseReady: Completer<void>().future,
        );
        await _finish(tester, reader.button);
        await _tap(tester, 'Keep my streak');

        expectLeft();
        expect(store.stats.streakCount, 7);
        _expectEvents([]);
        // Lets the service's wait for Firebase run out.
        await tester.pump(const Duration(seconds: 16));
      });
    });
  }

  testWidgets('a chapter whose streak save fails counts nothing until a retry '
      'works', (tester) async {
    final store = _Store()..failing = true;
    await _pump(tester, location: '/chapter/1-john/2', store: store);
    await _finish(tester, 'Mark as Read');
    expect(find.byType(ChapterReaderScreen), findsOneWidget);
    _expectEvents([]);

    store.failing = false;
    await _tap(tester, 'Mark as Read');

    expect(find.byType(ChapterReaderScreen), findsNothing);
    _expectEvents([_extended(1)]);
  });
}
