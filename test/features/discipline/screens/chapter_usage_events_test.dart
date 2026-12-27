import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../../support/fake_analytics_backend.dart';
import '../../../support/fake_auth_backend.dart';
import '../../../support/in_memory_local_store.dart';

const _onboarded = UserSettings(
  onboardingComplete: true,
  privacyNoticeSeen: true,
);

// Wednesday. The default Sabbath is Sunday.
final _wednesday = DateTime(2026, 11, 18, 12);

/// Last read Monday, so only Tuesday was missed.
const _missedOneDay = UserStats(
  streakCount: 5,
  longestStreak: 5,
  lastReadDate: '2026-11-16',
);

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

/// Fails the chapter write, or the streak write, while the flag is set.
class _FailingStore extends InMemoryLocalStore {
  _FailingStore({super.stats})
    : super(settings: _onboarded, currentBook: '1 John', currentChapter: 2);

  bool failChapter = false;
  bool failStreak = false;

  @override
  Future<void> writeDisciplineProgress(DisciplineProgress progress) async {
    if (failChapter) throw StateError('disk full');
    await super.writeDisciplineProgress(progress);
  }

  @override
  Future<void> writeStats(UserStats value) async {
    if (failStreak) throw StateError('disk full');
    await super.writeStats(value);
  }
}

late FakeAnalyticsBackend _analytics;

/// This feature's events. Finishing a reading also counts streak events.
List<(String, Map<String, Object>)> get _events =>
    _analytics.events.where((event) => event.$1 == 'chapter_read').toList();

(String, Map<String, Object>) _read(int chapter) => (
  'chapter_read',
  {'book': '1 John', 'chapter': chapter, 'plan': 'canonical'},
);

void _expectEvents(List<(String, Map<String, Object>)> expected) {
  expect(_events.map((event) => event.$1), expected.map((event) => event.$1));
  for (var i = 0; i < expected.length; i++) {
    expect(_events[i].$2, expected[i].$2);
  }
}

/// The whole app on the counted site, opened on 1 John 2.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  _FailingStore? store,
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

  tester.platformDispatcher.defaultRouteNameTestValue = '/chapter/1-john/2';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

  _analytics = FakeAnalyticsBackend(error: analyticsError);
  final container = ProviderContainer(
    overrides: [
      siteHostProvider.overrideWithValue('kaiomen.informedcrew.com'),
      localStoreServiceProvider.overrideWithValue(store ?? _FailingStore()),
      bibleContentServiceProvider.overrideWithValue(_Bible()),
      streakClockProvider.overrideWithValue(() => _wednesday),
      firebaseReadyProvider.overrideWithValue(firebaseReady ?? Future.value()),
      analyticsBackendProvider.overrideWithValue(_analytics),
      authBackendProvider.overrideWithValue(FakeAuthBackend()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const App()),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _finish(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Mark as Read'));
}

Future<void> _open(
  WidgetTester tester,
  ProviderContainer app,
  int chapter,
) async {
  app.read(routerProvider).go('/chapter/1-john/$chapter');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a finish counts once, with the stored book and plan', (
    tester,
  ) async {
    await _pump(tester);
    await _finish(tester);

    expect(find.byType(ChapterReaderScreen), findsNothing);
    _expectEvents([_read(2)]);
  });

  testWidgets('opening, rebuilding and refreshing count nothing', (
    tester,
  ) async {
    final app = await _pump(tester);
    app.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(500, 1400);
    await tester.pumpAndSettle();
    app.read(routerProvider).refresh();
    await tester.pumpAndSettle();
    await _open(tester, app, 3);

    expect(_events, isEmpty);
  });

  testWidgets('a double tap counts once', (tester) async {
    await _pump(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as Read'));
    await tester.tap(find.text('Mark as Read'), warnIfMissed: false);
    await tester.pumpAndSettle();

    _expectEvents([_read(2)]);
  });

  testWidgets('the same chapter finished again is a reading, so counts again', (
    tester,
  ) async {
    final store = _FailingStore();
    final app = await _pump(tester, store: store);
    await _finish(tester);
    await _open(tester, app, 2);
    await _finish(tester);

    expect(store.ledger, hasLength(2));
    _expectEvents([_read(2), _read(2)]);
  });

  for (final (answer, streak) in [('Keep my streak', 6), ('Start fresh', 1)]) {
    testWidgets('Grace Reset, $answer: counted once, after the answer', (
      tester,
    ) async {
      final store = _FailingStore(stats: _missedOneDay);
      await _pump(tester, store: store);
      await _finish(tester);
      expect(find.text(answer), findsOneWidget);
      expect(_events, isEmpty);

      await _tap(tester, find.text(answer));

      expect(store.stats.streakCount, streak);
      _expectEvents([_read(2)]);
    });
  }

  testWidgets('backing out of the Grace Reset offer counts nothing', (
    tester,
  ) async {
    await _pump(tester, store: _FailingStore(stats: _missedOneDay));
    await _finish(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(ChapterReaderScreen), findsOneWidget);
    expect(_events, isEmpty);
  });

  for (final failing in ['chapter', 'streak']) {
    testWidgets('nothing when the $failing save fails, once when a retry '
        'works', (tester) async {
      final store = _FailingStore()
        ..failChapter = failing == 'chapter'
        ..failStreak = failing == 'streak';
      await _pump(tester, store: store);
      await _finish(tester);
      expect(find.byType(ChapterReaderScreen), findsOneWidget);
      expect(_events, isEmpty);

      store
        ..failChapter = false
        ..failStreak = false;
      await _tap(tester, find.text('Mark as Read'));

      expect(find.byType(ChapterReaderScreen), findsNothing);
      _expectEvents([_read(2)]);
    });
  }

  testWidgets('nothing with the Settings switch off', (tester) async {
    final app = await _pump(tester);
    app.read(settingsProvider.notifier).setAnalyticsEnabled(false);
    await tester.pumpAndSettle();
    await _finish(tester);

    expect(find.byType(ChapterReaderScreen), findsNothing);
    expect(_events, isEmpty);
  });

  testWidgets('a throwing analytics backend changes nothing on screen', (
    tester,
  ) async {
    await _pump(tester, analyticsError: StateError('blocked'));
    await _finish(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(ChapterReaderScreen), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    _expectEvents([_read(2)]);
  });

  testWidgets('the finish does not wait for analytics', (tester) async {
    await _pump(tester, firebaseReady: Completer<void>().future);
    await _finish(tester);

    expect(find.byType(ChapterReaderScreen), findsNothing);
    expect(_events, isEmpty);
    // Lets the service's wait for Firebase run out.
    await tester.pump(const Duration(seconds: 16));
  });
}
