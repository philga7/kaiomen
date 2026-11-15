import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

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
}
