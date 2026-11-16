import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/providers/chapter_reader_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';

import '../../../support/in_memory_local_store.dart';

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
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) =>
      throw UnimplementedError();
}

void main() {
  ProviderContainer make(InMemoryLocalStore store) {
    final container = ProviderContainer(
      overrides: [
        bibleContentServiceProvider.overrideWithValue(_Bible()),
        localStoreServiceProvider.overrideWithValue(store),
        streakClockProvider.overrideWithValue(() => DateTime(2026, 11, 15, 9)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('a fresh guest who has not finished has no streak', () {
    final store = InMemoryLocalStore();
    make(store);
    expect(store.stats.streakCount, 0);
  });

  test('finishing a chapter records day 1 and persists it', () async {
    final store = InMemoryLocalStore();
    final container = make(store);
    final ok = await container.read(chapterReaderProvider.notifier).markAsRead((
      book: 'mark',
      chapter: 5,
    ));
    expect(ok, isTrue);
    expect(store.stats.streakCount, 1);
    expect(store.stats.lastReadDate, '2026-11-15');
  });

  test('a same-day second chapter finish does not add another day', () async {
    final store = InMemoryLocalStore();
    final container = make(store);
    final notifier = container.read(chapterReaderProvider.notifier);
    await notifier.markAsRead((book: 'mark', chapter: 5));
    await notifier.markAsRead((book: 'mark', chapter: 6));
    expect(store.stats.streakCount, 1);
  });

  test('a failed chapter mark does not record a streak', () async {
    final store = InMemoryLocalStore();
    final container = make(store);
    final ok = await container.read(chapterReaderProvider.notifier).markAsRead((
      book: 'nope',
      chapter: 1,
    ));
    expect(ok, isFalse);
    expect(store.stats.streakCount, 0);
  });
}
