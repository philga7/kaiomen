import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/providers/quiz_results_provider.dart';
import 'package:kindling/features/gamification/providers/stats_provider.dart';
import 'package:kindling/features/gamification/providers/xp_provider.dart';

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
    expect(store.readBigStoryProgress().quizScores, isEmpty);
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
