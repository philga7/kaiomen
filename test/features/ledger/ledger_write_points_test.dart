import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/providers/quiz_results_provider.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/providers/chapter_reader_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/ledger/providers/ledger_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../support/file_asset_bundle.dart';
import '../../support/in_memory_local_store.dart';

class _Bible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 1;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: 'genesis',
      name: 'Genesis',
      testament: 'old',
      chapterCount: 50,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) =>
      throw UnimplementedError();
}

class _FailLedgerWrite extends InMemoryLocalStore {
  _FailLedgerWrite() : super(currentBook: 'Genesis', currentChapter: 1);

  @override
  Future<void> writeLedgerEntry(LedgerEntry entry) =>
      Future.error(StateError('disk full'));
}

void main() {
  var now = DateTime(2026, 12, 19, 9);

  ProviderContainer make(InMemoryLocalStore store) {
    final container = ProviderContainer(
      overrides: [
        bundledStoryOverride,
        bibleContentServiceProvider.overrideWithValue(_Bible()),
        localStoreServiceProvider.overrideWithValue(store),
        streakClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() => now = DateTime(2026, 12, 19, 9));

  group('chapter read', () {
    test('marking a chapter read logs it with the day and 0 XP', () async {
      final store = InMemoryLocalStore(
        currentBook: 'Genesis',
        currentChapter: 1,
      );
      final container = make(store);
      final ok = await container
          .read(chapterReaderProvider.notifier)
          .markAsRead((book: 'genesis', chapter: 1));
      expect(ok, isTrue);

      final entry = store.ledger.single;
      expect(entry.kind, LedgerEntryKind.chapterRead);
      expect(entry.title, 'Genesis 1');
      expect(entry.date, '2026-12-19');
      expect(entry.xp, 0);
      expect(container.read(ledgerProvider).entries.single.id, entry.id);
    });

    test('marking an already-read chapter again logs another read', () async {
      final store = InMemoryLocalStore(
        currentBook: 'Genesis',
        currentChapter: 1,
      );
      final container = make(store);
      final reader = container.read(chapterReaderProvider.notifier);
      await reader.markAsRead((book: 'genesis', chapter: 1));
      now = DateTime(2026, 12, 19, 10);
      await reader.markAsRead((book: 'genesis', chapter: 1));
      expect(store.ledger.map((e) => e.title), ['Genesis 1', 'Genesis 1']);
    });

    test('a failed mark logs nothing', () async {
      final store = InMemoryLocalStore(
        currentBook: 'Genesis',
        currentChapter: 1,
      );
      final container = make(store);
      final ok = await container
          .read(chapterReaderProvider.notifier)
          .markAsRead((book: 'genesis', chapter: 99));
      expect(ok, isFalse);
      expect(store.ledger, isEmpty);
    });

    test('a failed log write still marks the chapter and the streak', () async {
      final store = _FailLedgerWrite();
      final container = make(store);
      final ok = await container
          .read(chapterReaderProvider.notifier)
          .markAsRead((book: 'genesis', chapter: 1));
      expect(ok, isTrue);
      expect(store.stats.streakCount, 1);
      expect(
        store.readDisciplineProgress().completedChapters,
        contains('Genesis_1'),
      );
      expect(container.read(ledgerProvider).entries, isEmpty);
    });
  });

  group('quiz score', () {
    test('a finish logs the score and the XP it paid', () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(onboardingComplete: true),
      );
      final container = make(store);
      await container
          .read(quizResultsProvider.notifier)
          .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);

      final entry = store.ledger.single;
      expect(entry.kind, LedgerEntryKind.quizScored);
      expect(entry.title, 'The Arrival');
      expect(entry.detail, 'Quiz 2 of 2');
      expect(entry.xp, 75);
    });

    test('a retake that earns no XP is logged with 0 XP', () async {
      final store = InMemoryLocalStore(
        settings: const UserSettings(onboardingComplete: true),
      );
      final container = make(store);
      final quiz = container.read(quizResultsProvider.notifier);
      await quiz.recordFinish(storyId: '1', correctCount: 2, questionCount: 2);
      now = DateTime(2026, 12, 19, 10);
      await quiz.recordFinish(storyId: '1', correctCount: 1, questionCount: 2);

      final entries = container.read(ledgerProvider).entries;
      expect(entries, hasLength(2));
      expect(entries.first.detail, 'Quiz 1 of 2');
      expect(entries.first.xp, 0);
      expect(entries.last.xp, 75);
    });

    test('a quiz save that fails logs nothing', () async {
      final store = _FailQuizStore();
      final container = make(store);
      await expectLater(
        container
            .read(quizResultsProvider.notifier)
            .recordFinish(storyId: '1', correctCount: 2, questionCount: 2),
        throwsStateError,
      );
      expect(store.ledger, isEmpty);
    });
  });

  group('rest day', () {
    // 2026-12-13 is a Sunday.
    InMemoryLocalStore restStore({required String lastRead}) =>
        InMemoryLocalStore(
          settings: const UserSettings(sabbathDay: SabbathDay.sunday),
          stats: UserStats(
            streakCount: 4,
            longestStreak: 4,
            lastReadDate: lastRead,
          ),
        );

    test('a streak carried over the Sabbath logs one rest day', () async {
      final store = restStore(lastRead: '2026-12-12');
      final container = make(store);
      now = DateTime(2026, 12, 14, 8);
      await container.read(streakProvider.future);
      await container.read(streakProvider.notifier).recordReading();
      expect(store.stats.streakCount, 5);

      final rest = store.ledger.single;
      expect(rest.kind, LedgerEntryKind.restDay);
      expect(rest.date, '2026-12-13');
      expect(rest.xp, isNull);

      // A second read the same day and a read the next day add no rest day.
      await container.read(streakProvider.notifier).recordReading();
      now = DateTime(2026, 12, 15, 8);
      await container.read(streakProvider.notifier).recordReading();
      expect(
        store.ledger.where((e) => e.kind == LedgerEntryKind.restDay),
        hasLength(1),
      );
    });

    test('a streak that starts over logs no rest day', () async {
      final store = restStore(lastRead: '2026-12-10');
      final container = make(store);
      now = DateTime(2026, 12, 14, 8);
      await container.read(streakProvider.future);
      await container.read(streakProvider.notifier).recordReading();
      expect(store.stats.streakCount, 1);
      expect(store.ledger, isEmpty);
    });

    test('Grace Reset logs a Sabbath it bridges over', () async {
      // Read Saturday, rest Sunday, miss Monday, Grace Reset on Tuesday.
      final store = restStore(lastRead: '2026-12-12');
      final container = make(store);
      now = DateTime(2026, 12, 15, 8);
      await container.read(streakProvider.future);
      await container.read(streakProvider.notifier).invokeGraceReset();
      await container.read(streakProvider.notifier).recordReading();
      expect(store.stats.streakCount, 5);
      final rest = store.ledger.where((e) => e.kind == LedgerEntryKind.restDay);
      expect(rest.map((e) => e.date), ['2026-12-13']);
    });

    test('reading on the Sabbath itself logs no rest day', () async {
      final store = restStore(lastRead: '2026-12-12');
      final container = make(store);
      now = DateTime(2026, 12, 13, 8);
      await container.read(streakProvider.future);
      await container.read(streakProvider.notifier).recordReading();
      expect(store.ledger, isEmpty);
    });
  });
}

class _FailQuizStore extends InMemoryLocalStore {
  _FailQuizStore()
    : super(settings: const UserSettings(onboardingComplete: true));

  @override
  Future<void> writeQuizResults(results) =>
      Future.error(StateError('disk full'));
}
