import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/storage/hive_registry.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/sync/models/sync_state.dart';
import 'package:kindling/features/sync/models/synced_progress.dart';

void main() {
  late Directory tempDir;
  const store = LocalStoreService();

  const stats = UserStats(
    streakCount: 2,
    longestStreak: 5,
    totalXp: 150,
    lastReadDate: '2026-09-29',
  );
  const settings = UserSettings(
    sabbathDay: null,
    notificationTime: '06:15',
    theme: ThemePreference.light,
  );
  const bigStory = BigStoryProgress(
    currentStoryIndex: 1,
    completedStories: [0],
    quizScores: {0: 2},
  );
  const quizResults = QuizResultRecord(
    byStory: {
      '1': StoryQuizResult(correctCount: 2, questionCount: 2, xpAwarded: 75),
    },
  );
  const discipline = DisciplineProgress(
    currentBook: 'John',
    currentChapter: 3,
    completedChapters: ['John_1', 'John_2'],
  );

  Future<void> writeAll() async {
    await store.writeStats(stats);
    await store.writeSettings(settings);
    await store.writeBigStoryProgress(bigStory);
    await store.writeDisciplineProgress(discipline);
    await store.writeQuizResults(quizResults);
  }

  void expectAllWritten() {
    expect(store.readStats().toMap(), stats.toMap());
    expect(store.readSettings().toMap(), settings.toMap());
    expect(store.readBigStoryProgress().toMap(), bigStory.toMap());
    expect(store.readDisciplineProgress().toMap(), discipline.toMap());
    expect(store.readQuizResults().toMap(), quizResults.toMap());
    expect(store.readBigStoryProgress().quizScores, {0: 2});
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('local_store_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('reads return defaults when boxes are empty', () {
    expect(store.readStats().toMap(), const UserStats().toMap());
    expect(store.readSettings().toMap(), const UserSettings().toMap());
    expect(
      store.readBigStoryProgress().toMap(),
      const BigStoryProgress().toMap(),
    );
    expect(
      store.readDisciplineProgress().toMap(),
      const DisciplineProgress().toMap(),
    );
    expect(store.readQuizResults().toMap(), const QuizResultRecord().toMap());
  });

  test('writes are returned by subsequent reads', () async {
    await writeAll();

    expectAllWritten();
  });

  test('written values persist across close and re-init', () async {
    await writeAll();
    await Hive.close();

    await LocalStoreService.init();

    expectAllWritten();
  });

  test('init is safe to call again while boxes are open', () async {
    await LocalStoreService.init();

    expect(store.readStats().toMap(), const UserStats().toMap());
  });

  group('sync state', () {
    const state = SyncState(
      uid: 'reader',
      base: SyncedProgress(
        stats: stats,
        settings: settings,
        bigStory: bigStory,
        discipline: discipline,
        quizResults: quizResults,
      ),
    );

    test('is null before the first sync', () {
      expect(store.readSyncState(), isNull);
    });

    test('persists across close and re-init', () async {
      await store.writeSyncState(state);
      await Hive.close();

      await LocalStoreService.init();

      final read = store.readSyncState();
      expect(read?.uid, 'reader');
      expect(read?.base?.toMap(), state.base!.toMap());
    });

    test('keeps whose progress it is before their first sync', () async {
      await store.writeSyncState(const SyncState(uid: 'reader'));
      await Hive.close();

      await LocalStoreService.init();

      final read = store.readSyncState();
      expect(read?.uid, 'reader');
      expect(read?.base, isNull);
    });

    test('keeps when the reading history synced', () async {
      final at = DateTime(2026, 12, 29, 9);
      final readTo = DateTime(2026, 12, 28, 9);
      await store.writeSyncState(
        SyncState(uid: 'reader', historySyncedAt: at, historyReadTo: readTo),
      );
      await Hive.close();

      await LocalStoreService.init();

      expect(store.readSyncState()?.historySyncedAt, at);
      expect(store.readSyncState()?.historyReadTo, readTo);
    });

    test('a wrong-typed history time counts as never synced', () async {
      await Hive.box<Object?>(HiveBoxNames.sync).put(
        LocalStoreService.recordKey,
        {'uid': 'reader', 'history_synced_at': 'x'},
      );

      expect(store.readSyncState()?.uid, 'reader');
      expect(store.readSyncState()?.historySyncedAt, isNull);
    });

    test('clear forgets it', () async {
      await store.writeSyncState(state);

      await store.clearSyncState();

      expect(store.readSyncState(), isNull);
    });

    for (final (name, saved) in <(String, Object)>[
      ('not a map', 'reader'),
      ('no uid', {'base': <String, dynamic>{}}),
      ('a wrong-typed uid', {'uid': 7, 'base': <String, dynamic>{}}),
      ('an empty uid', {'uid': '', 'base': <String, dynamic>{}}),
      ('a wrong-typed base', {'uid': 'reader', 'base': 'x'}),
    ]) {
      test('reads as null when it is damaged: $name', () async {
        await Hive.box<Object?>(
          HiveBoxNames.sync,
        ).put(LocalStoreService.recordKey, saved);
        await Hive.close();

        await LocalStoreService.init();

        expect(store.readSyncState(), isNull);
      });
    }
  });

  test('clearProgress empties everything but settings and sync state', () async {
    await writeAll();
    await store.writeLedgerEntry(
      LedgerEntry(
        id: 'x',
        date: '2026-12-29',
        kind: LedgerEntryKind.chapterRead,
        title: 'John 1',
        recordedAt: DateTime(2026, 12, 29),
      ),
    );
    await store.writeSyncState(const SyncState(uid: 'reader'));

    await store.clearProgress();
    await Hive.close();
    await LocalStoreService.init();

    expect(store.readStats().toMap(), const UserStats().toMap());
    expect(
      store.readBigStoryProgress().toMap(),
      const BigStoryProgress().toMap(),
    );
    expect(
      store.readDisciplineProgress().toMap(),
      const DisciplineProgress().toMap(),
    );
    expect(store.readQuizResults().byStory, isEmpty);
    expect(Hive.box<LedgerEntry>(HiveBoxNames.ledger).isEmpty, isTrue);
    expect(store.readSettings().toMap(), settings.toMap());
    expect(store.readSyncState()?.uid, 'reader');
  });
}
