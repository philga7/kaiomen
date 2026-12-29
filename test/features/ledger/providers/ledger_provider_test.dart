import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/storage/hive_registry.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/ledger/providers/ledger_provider.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

class _FailLedgerWrite extends InMemoryLocalStore {
  @override
  Future<void> writeLedgerEntry(LedgerEntry entry) =>
      Future.error(StateError('disk full'));
}

class _FailFirstLedgerWrite extends InMemoryLocalStore {
  var _failed = false;

  @override
  Future<void> writeLedgerEntry(LedgerEntry entry) {
    if (_failed) return super.writeLedgerEntry(entry);
    _failed = true;
    return Future.error(StateError('disk full'));
  }
}

void main() {
  var now = DateTime(2026, 12, 19, 9);

  ProviderContainer make(LocalStoreService store) {
    final container = ProviderContainer(
      overrides: [
        ...bundledContentOverrides,
        localStoreServiceProvider.overrideWithValue(store),
        streakClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() => now = DateTime(2026, 12, 19, 9));

  test('an install with no log starts empty, with nothing back-filled', () {
    final store = InMemoryLocalStore();
    final log = make(store).read(ledgerProvider);
    expect(log.entries, isEmpty);
    expect(log.recent(5), isEmpty);
    expect(log.byMonth(), isEmpty);
  });

  test('entries come newest first, by date then by time recorded', () async {
    final store = InMemoryLocalStore();
    final container = make(store);
    final ledger = container.read(ledgerProvider.notifier);

    now = DateTime(2026, 11, 30, 20);
    await ledger.recordChapterRead(bookName: 'Genesis', chapter: 1, xp: 0);
    now = DateTime(2026, 12, 1, 8);
    await ledger.recordChapterRead(bookName: 'Genesis', chapter: 2, xp: 0);
    now = DateTime(2026, 12, 1, 9);
    await ledger.recordChapterRead(bookName: 'Genesis', chapter: 3, xp: 0);

    final titles = container
        .read(ledgerProvider)
        .entries
        .map((e) => e.title)
        .toList();
    expect(titles, ['Genesis 3', 'Genesis 2', 'Genesis 1']);
    expect(container.read(ledgerProvider).entries.first.date, '2026-12-01');

    // A fresh read from storage gives the same order.
    final reread = make(store).read(ledgerProvider);
    expect(reread.entries.map((e) => e.title), titles);
  });

  test('recent(n) keeps the n newest entries', () async {
    final container = make(InMemoryLocalStore());
    final ledger = container.read(ledgerProvider.notifier);
    for (var chapter = 1; chapter <= 4; chapter++) {
      now = DateTime(2026, 12, chapter, 9);
      await ledger.recordChapterRead(bookName: 'Mark', chapter: chapter, xp: 0);
    }
    final recent = container.read(ledgerProvider).recent(2);
    expect(recent.map((e) => e.title), ['Mark 4', 'Mark 3']);
    expect(container.read(ledgerProvider).recent(10), hasLength(4));
  });

  test('byMonth groups by local month, newest month first', () async {
    final container = make(InMemoryLocalStore());
    final ledger = container.read(ledgerProvider.notifier);
    now = DateTime(2026, 10, 31, 23, 59);
    await ledger.recordChapterRead(bookName: 'Mark', chapter: 1, xp: 0);
    now = DateTime(2026, 11, 1, 0, 1);
    await ledger.recordChapterRead(bookName: 'Mark', chapter: 2, xp: 0);
    now = DateTime(2026, 11, 20);
    await ledger.recordChapterRead(bookName: 'Mark', chapter: 3, xp: 0);

    final months = container.read(ledgerProvider).byMonth();
    expect(months.keys.toList(), ['2026-11', '2026-10']);
    expect(months['2026-11']!.map((e) => e.title), ['Mark 3', 'Mark 2']);
    expect(months['2026-10']!.map((e) => e.title), ['Mark 1']);
  });

  test(
    'a rest day is recorded once, dated the Sabbath, with null XP',
    () async {
      final store = InMemoryLocalStore();
      final container = make(store);
      final ledger = container.read(ledgerProvider.notifier);
      now = DateTime(2026, 12, 14, 8);
      await ledger.recordRestDay(DateTime(2026, 12, 13));
      await ledger.recordRestDay(DateTime(2026, 12, 13, 15));

      final entries = container.read(ledgerProvider).entries;
      expect(entries, hasLength(1));
      expect(entries.single.kind, LedgerEntryKind.restDay);
      expect(entries.single.date, '2026-12-13');
      expect(entries.single.xp, isNull);
      expect(store.ledger, hasLength(1));
    },
  );

  test('ids are unique even when the clock does not move', () async {
    final container = make(InMemoryLocalStore());
    final ledger = container.read(ledgerProvider.notifier);
    await ledger.recordChapterRead(bookName: 'Mark', chapter: 1, xp: 0);
    await ledger.recordChapterRead(bookName: 'Mark', chapter: 1, xp: 0);
    final ids = container.read(ledgerProvider).entries.map((e) => e.id);
    expect(ids.toSet(), hasLength(2));
  });

  test('a failed Hive write rolls the entry back in memory', () async {
    final container = make(_FailLedgerWrite());
    final ledger = container.read(ledgerProvider.notifier);
    await expectLater(
      ledger.recordChapterRead(bookName: 'Mark', chapter: 1, xp: 0),
      throwsStateError,
    );
    expect(container.read(ledgerProvider).entries, isEmpty);
  });

  group('story completed, once per story per day (KIN-180)', () {
    test('finishing the same story again that day adds no row', () async {
      final store = InMemoryLocalStore();
      final container = make(store);
      final ledger = container.read(ledgerProvider.notifier);
      await ledger.recordStoryCompleted(storyId: '1');
      final first = store.ledger.single;
      now = DateTime(2026, 12, 19, 23, 59);
      await ledger.recordStoryCompleted(storyId: '1');

      expect(store.ledger.single, same(first));
      expect(container.read(ledgerProvider).entries, hasLength(1));
    });

    test('rereading on another day adds a row', () async {
      final store = InMemoryLocalStore();
      final ledger = make(store).read(ledgerProvider.notifier);
      now = DateTime(2026, 12, 19, 23, 59);
      await ledger.recordStoryCompleted(storyId: '1');
      now = DateTime(2026, 12, 20, 0, 1);
      await ledger.recordStoryCompleted(storyId: '1');

      expect(store.ledger.map((e) => e.date), ['2026-12-19', '2026-12-20']);
    });

    test('two different stories on one day each get a row', () async {
      final store = InMemoryLocalStore();
      final ledger = make(store).read(ledgerProvider.notifier);
      await ledger.recordStoryCompleted(storyId: '1');
      await ledger.recordStoryCompleted(storyId: '999');

      expect(store.ledger.map((e) => e.title), ['The Arrival', 'Story 999']);
    });

    test('a row already saved today with a random id counts', () async {
      final saved = LedgerEntry(
        id: 'storyCompleted-1-abc',
        date: '2026-12-19',
        kind: LedgerEntryKind.storyCompleted,
        title: 'The Arrival',
        xp: 0,
        recordedAt: DateTime(2026, 12, 19, 8),
      );
      final store = InMemoryLocalStore()..ledger.add(saved);
      await make(
        store,
      ).read(ledgerProvider.notifier).recordStoryCompleted(storyId: '1');

      expect(store.ledger.single, same(saved));
    });

    test('a quiz row for the story does not count as finishing it', () async {
      final store = InMemoryLocalStore();
      final ledger = make(store).read(ledgerProvider.notifier);
      await ledger.recordQuizScored(
        storyId: '1',
        correctCount: 2,
        questionCount: 2,
        xp: 75,
      );
      await ledger.recordStoryCompleted(storyId: '1');

      expect(store.ledger.map((e) => e.kind), [
        LedgerEntryKind.quizScored,
        LedgerEntryKind.storyCompleted,
      ]);
    });

    test('a failed save can be retried the same day', () async {
      final store = _FailFirstLedgerWrite();
      final container = make(store);
      final ledger = container.read(ledgerProvider.notifier);
      await expectLater(
        ledger.recordStoryCompleted(storyId: '1'),
        throwsStateError,
      );
      expect(container.read(ledgerProvider).entries, isEmpty);
      await ledger.recordStoryCompleted(storyId: '1');

      expect(store.ledger.single.title, 'The Arrival');
    });
  });

  test('a story finished on two devices on one day shows once', () {
    LedgerEntry finished(String id, int day, int hour, {String? title}) =>
        LedgerEntry(
          id: id,
          date: '2026-12-$day',
          kind: LedgerEntryKind.storyCompleted,
          title: title ?? 'The Arrival',
          xp: 0,
          recordedAt: DateTime(2026, 12, day, hour),
        );
    final log = LedgerLog([
      finished('later', 19, 12),
      finished('first', 19, 8),
      finished('other', 19, 9, title: 'The Garden'),
      finished('next-day', 20, 8),
    ]);

    expect(log.entries.map((e) => e.id), ['next-day', 'other', 'first']);
  });

  group('with real Hive', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('ledger_test');
      Hive.init(tempDir.path);
      await LocalStoreService.init();
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    });

    test('clearLedger deletes every entry, damaged ones too', () async {
      const store = LocalStoreService();
      final box = Hive.box<LedgerEntry>(HiveBoxNames.ledger);
      await make(
        store,
      ).read(ledgerProvider.notifier).recordRestDay(DateTime(2026, 12, 13));
      await box.put('damaged', LedgerEntry.fromMap(const {}));

      final cleared = store.clearLedger();
      expect(store.readLedgerEntries(), isEmpty, reason: 'at once');
      await cleared;

      expect(box.isEmpty, isTrue);
    });

    test('entries persist and load back newest first', () async {
      const store = LocalStoreService();
      expect(store.readLedgerEntries(), isEmpty);
      final container = make(store);
      await container
          .read(ledgerProvider.notifier)
          .recordQuizScored(
            storyId: '1',
            correctCount: 1,
            questionCount: 2,
            xp: 50,
          );
      final saved = store.readLedgerEntries();
      expect(saved, hasLength(1));
      expect(saved.single.kind, LedgerEntryKind.quizScored);
      expect(saved.single.title, 'The Arrival');
      expect(saved.single.detail, 'Quiz 1 of 2');
      expect(saved.single.xp, 50);
    });
  });
}
