import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/providers/big_story_provider.dart';
import 'package:kindling/features/big_story/providers/quiz_results_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';
import 'package:kindling/features/gamification/providers/xp_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/in_memory_local_store.dart';

class _FailXpWrite extends InMemoryLocalStore {
  _FailXpWrite()
    : super(settings: const UserSettings(onboardingComplete: true));

  var failStatsWrite = true;

  @override
  Future<void> writeStats(UserStats value) {
    if (failStatsWrite) return Future.error(StateError('disk full'));
    return super.writeStats(value);
  }
}

class _FailQuizWrite extends InMemoryLocalStore {
  _FailQuizWrite()
    : super(settings: const UserSettings(onboardingComplete: true));

  var failQuizWrite = true;

  @override
  Future<void> writeQuizResults(QuizResultRecord results) {
    if (failQuizWrite) return Future.error(StateError('disk full'));
    return super.writeQuizResults(results);
  }
}

class _FailProgressWrite extends InMemoryLocalStore {
  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) =>
      Future.error(StateError('disk full'));
}

void main() {
  late Directory tempDir;
  const store = LocalStoreService();

  ProviderContainer createContainer() {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('quiz_results_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('a perfect finish pays 75 and a miss pays 50', () async {
    final perfect = createContainer();
    await perfect
        .read(quizResultsProvider.notifier)
        .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);
    expect(perfect.read(xpProvider).totalXp, 75);
    expect(store.readStats().totalXp, 75);

    final miss = createContainer();
    await miss
        .read(quizResultsProvider.notifier)
        .recordFinish(storyId: '2', correctCount: 1, questionCount: 2);
    expect(store.readStats().totalXp, 125);
    expect(miss.read(quizResultsProvider)['2']?.perfect, isFalse);
  });

  test('a better retake pays only the difference and keeps the best', () async {
    final container = createContainer();
    final notifier = container.read(quizResultsProvider.notifier);

    await notifier.recordFinish(
      storyId: '1',
      correctCount: 0,
      questionCount: 2,
    );
    expect(container.read(xpProvider).totalXp, 50);

    await notifier.recordFinish(
      storyId: '1',
      correctCount: 1,
      questionCount: 2,
    );
    expect(container.read(xpProvider).totalXp, 50);
    expect(container.read(quizResultsProvider)['1']?.correctCount, 1);

    await notifier.recordFinish(
      storyId: '1',
      correctCount: 2,
      questionCount: 2,
    );
    expect(container.read(xpProvider).totalXp, 75);
    expect(container.read(quizResultsProvider)['1']?.xpAwarded, 75);
    expect(store.readBigStoryProgress().quizScores, {0: 2});
  });

  group('Big Story progress (KIN-127)', () {
    for (final score in [0, 1, 2]) {
      test('a finish with $score correct completes the story and survives a '
          'reload', () async {
        await createContainer()
            .read(quizResultsProvider.notifier)
            .recordFinish(storyId: '1', correctCount: score, questionCount: 2);

        await Hive.close();
        await LocalStoreService.init();

        final progress = createContainer().read(bigStoryProvider).requireValue;
        expect(progress.completedStories, [0]);
        expect(progress.quizScores, {0: score});
      });
    }

    test('a worse retake keeps the best score', () async {
      final container = createContainer();
      final notifier = container.read(quizResultsProvider.notifier);
      for (final score in [2, 0]) {
        await notifier.recordFinish(
          storyId: '1',
          correctCount: score,
          questionCount: 2,
        );
      }

      expect(store.readBigStoryProgress().completedStories, [0]);
      expect(store.readBigStoryProgress().quizScores, {0: 2});
    });

    test('a retake after a finish saved before progress was keeps that best '
        'score', () async {
      await store.writeQuizResults(
        const QuizResultRecord(
          byStory: {
            '1': StoryQuizResult(
              correctCount: 2,
              questionCount: 2,
              xpAwarded: 75,
            ),
          },
        ),
      );
      await createContainer()
          .read(quizResultsProvider.notifier)
          .recordFinish(storyId: '1', correctCount: 1, questionCount: 2);

      expect(store.readBigStoryProgress().quizScores, {0: 2});
    });

    test(
      'a failed progress save keeps the result, XP and ledger line',
      () async {
        final store = _FailProgressWrite();
        final container = ProviderContainer(
          overrides: [localStoreServiceProvider.overrideWithValue(store)],
        );
        addTearDown(container.dispose);

        await container
            .read(quizResultsProvider.notifier)
            .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);

        expect(store.quizResults['1']?.correctCount, 2);
        expect(store.stats.totalXp, 75);
        expect(store.ledger.single.xp, 75);
        expect(store.bigStoryProgress.completedStories, isEmpty);
      },
    );

    for (final id in ['0', '2', '51', 'abc']) {
      test('route id "$id" is saved as a quiz only, not as progress', () async {
        await createContainer()
            .read(quizResultsProvider.notifier)
            .recordFinish(storyId: id, correctCount: 2, questionCount: 2);

        expect(store.readQuizResults()[id]?.xpAwarded, 75);
        expect(store.readBigStoryProgress().completedStories, isEmpty);
      });
    }
  });

  test('lastAward records what each finish paid', () async {
    final container = createContainer();
    final notifier = container.read(quizResultsProvider.notifier);
    await notifier.recordFinish(
      storyId: '1',
      correctCount: 1,
      questionCount: 2,
    );
    expect(container.read(quizResultsProvider)['1']?.lastAward, 50);
    await notifier.recordFinish(
      storyId: '1',
      correctCount: 1,
      questionCount: 2,
    );
    expect(container.read(quizResultsProvider)['1']?.lastAward, 0);
    expect(container.read(quizResultsProvider)['1']?.xpAwarded, 50);
    await notifier.recordFinish(
      storyId: '1',
      correctCount: 2,
      questionCount: 2,
    );
    expect(container.read(quizResultsProvider)['1']?.lastAward, 25);
  });

  test('an old saved record without last_award reads as unknown', () {
    final result = StoryQuizResult.fromMap(const {
      'correct_count': 1,
      'question_count': 2,
      'xp_awarded': 50,
    });
    expect(result.lastAward, isNull);
  });

  test('a worse retake does not replace the best or pay again', () async {
    final container = createContainer();
    final notifier = container.read(quizResultsProvider.notifier);
    await notifier.recordFinish(
      storyId: '1',
      correctCount: 2,
      questionCount: 2,
    );
    await notifier.recordFinish(
      storyId: '1',
      correctCount: 0,
      questionCount: 2,
    );

    expect(container.read(xpProvider).totalXp, 75);
    expect(container.read(statsProvider).totalXp, 75);
    expect(container.read(quizResultsProvider)['1']?.correctCount, 2);
    expect(container.read(quizResultsProvider)['1']?.perfect, isTrue);
  });

  test('a failed score write pays nothing and a retry pays once', () async {
    final store = _FailQuizWrite();
    final container = ProviderContainer(
      overrides: [localStoreServiceProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await expectLater(
      container
          .read(quizResultsProvider.notifier)
          .recordFinish(storyId: '1', correctCount: 2, questionCount: 2),
      throwsStateError,
    );
    expect(store.readStats().totalXp, 0);
    expect(store.readQuizResults()['1'], isNull);

    store.failQuizWrite = false;
    await container
        .read(quizResultsProvider.notifier)
        .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);

    expect(store.readStats().totalXp, 75);
    expect(store.readQuizResults()['1']?.xpAwarded, 75);
  });

  test(
    'a failed XP write rolls the score back and a retry pays once',
    () async {
      final store = _FailXpWrite();
      final container = ProviderContainer(
        overrides: [localStoreServiceProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);

      await expectLater(
        container
            .read(quizResultsProvider.notifier)
            .recordFinish(storyId: '1', correctCount: 2, questionCount: 2),
        throwsStateError,
      );
      expect(store.readStats().totalXp, 0);
      expect(store.readQuizResults()['1'], isNull);

      store.failStatsWrite = false;
      await container
          .read(quizResultsProvider.notifier)
          .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);

      expect(store.readStats().totalXp, 75);
      expect(store.readQuizResults()['1']?.xpAwarded, 75);
    },
  );

  test('a new container after reload shows the saved XP', () async {
    final first = ProviderContainer();
    await first
        .read(quizResultsProvider.notifier)
        .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);
    first.dispose();

    final reloaded = ProviderContainer();
    addTearDown(reloaded.dispose);
    expect(reloaded.read(quizResultsProvider)['1']?.xpAwarded, 75);
    expect(reloaded.read(xpProvider).totalXp, 75);
    await reloaded
        .read(quizResultsProvider.notifier)
        .recordFinish(storyId: '1', correctCount: 2, questionCount: 2);
    expect(store.readStats().totalXp, 75);
  });
}
