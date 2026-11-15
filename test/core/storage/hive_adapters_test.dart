import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/models/sabbath_day.dart';
import 'package:kindling/core/storage/hive_registry.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hive_adapters_test');
    Hive.init(tempDir.path);
    registerHiveAdapters();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  Future<T?> roundTrip<T>(String boxName, T value) async {
    final box = await Hive.openBox<T>(boxName);
    await box.put('key', value);
    await box.close();
    final reopened = await Hive.openBox<T>(boxName);
    return reopened.get('key');
  }

  test('registerHiveAdapters is idempotent', () {
    expect(registerHiveAdapters, returnsNormally);
    expect(Hive.isAdapterRegistered(HiveTypeIds.userStats), isTrue);
    expect(Hive.isAdapterRegistered(HiveTypeIds.userSettings), isTrue);
    expect(Hive.isAdapterRegistered(HiveTypeIds.bigStoryProgress), isTrue);
    expect(Hive.isAdapterRegistered(HiveTypeIds.disciplineProgress), isTrue);
    expect(Hive.isAdapterRegistered(HiveTypeIds.quizResults), isTrue);
    expect(HiveTypeIds.quizResults, 4);
    expect(HiveBoxNames.quizResults, 'quiz_results');
  });

  test('UserStats survives close and reopen', () async {
    const stats = UserStats(
      streakCount: 4,
      longestStreak: 9,
      totalXp: 320,
      lastReadDate: '2026-09-30',
      graceResetsUsed: 1,
    );

    final read = await roundTrip(HiveBoxNames.stats, stats);

    expect(read?.toMap(), stats.toMap());
  });

  test(
    'UserSettings survives close and reopen with sabbath disabled',
    () async {
      const settings = UserSettings(
        sabbathDay: null,
        notificationEnabled: false,
        notificationTime: '21:30',
        theme: ThemePreference.dark,
        notificationTone: NotificationTone.standard,
        onboardingComplete: true,
      );

      final read = await roundTrip(HiveBoxNames.settings, settings);

      expect(read?.sabbathDay, isNull);
      expect(read?.onboardingComplete, isTrue);
      expect(read?.toMap(), settings.toMap());
    },
  );

  test('UserSettings keeps a non-default sabbath day', () async {
    const settings = UserSettings(sabbathDay: SabbathDay.saturday);

    final read = await roundTrip(HiveBoxNames.settings, settings);

    expect(read?.sabbathDay, SabbathDay.saturday);
  });

  test(
    'BigStoryProgress survives close and reopen with int quiz keys',
    () async {
      const progress = BigStoryProgress(
        currentStoryIndex: 3,
        completedStories: [0, 1, 2],
        quizScores: {0: 2, 1: 1, 2: 0},
      );

      final read = await roundTrip(HiveBoxNames.bigStoryProgress, progress);

      expect(read?.quizScores, {0: 2, 1: 1, 2: 0});
      expect(read?.completedStories, [0, 1, 2]);
      expect(read?.toMap(), progress.toMap());
    },
  );

  test('QuizResultRecord survives close and reopen', () async {
    const record = QuizResultRecord(
      byStory: {
        '1': StoryQuizResult(correctCount: 2, questionCount: 2, xpAwarded: 75),
      },
    );

    final read = await roundTrip(HiveBoxNames.quizResults, record);

    expect(read?.toMap(), record.toMap());
    expect(read?['1']?.perfect, isTrue);
  });

  test('DisciplineProgress survives close and reopen', () async {
    const progress = DisciplineProgress(
      activePlan: DisciplinePlan.chronological,
      currentBook: 'Mark',
      currentChapter: 2,
      completedChapters: ['Mark_1'],
    );

    final read = await roundTrip(HiveBoxNames.disciplineProgress, progress);

    expect(read?.toMap(), progress.toMap());
  });
}
