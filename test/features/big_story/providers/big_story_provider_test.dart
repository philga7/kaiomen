import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/providers/big_story_provider.dart';

import '../../../support/in_memory_local_store.dart';

class _FailBigStoryWrite extends InMemoryLocalStore {
  var failWrite = true;

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) {
    if (failWrite) return Future.error(StateError('disk full'));
    return super.writeBigStoryProgress(progress);
  }
}

ProviderContainer _container([LocalStoreService? store]) {
  final container = ProviderContainer(
    overrides: [
      if (store != null) localStoreServiceProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

BigStoryProgress _progress(ProviderContainer container) =>
    container.read(bigStoryProvider).requireValue;

BigStoryNotifier _notifier(ProviderContainer container) =>
    container.read(bigStoryProvider.notifier);

void main() {
  test('a fresh reader has only the first story unlocked', () {
    final progress = _progress(_container(InMemoryLocalStore()));

    expect(progress.toMap(), const BigStoryProgress().toMap());
    expect(progress.isUnlocked(0), isTrue);
    expect(progress.isUnlocked(1), isFalse);
    expect(progress.isUnlocked(-1), isFalse);
  });

  test('completing with a score of 0 unlocks the next story only', () async {
    final store = InMemoryLocalStore();
    final container = _container(store);

    await _notifier(container).completeStory(0, quizScore: 0);

    final progress = _progress(container);
    expect(progress.currentStoryIndex, 1);
    expect(progress.completedStories, [0]);
    expect(progress.quizScores, {0: 0});
    expect(progress.isUnlocked(0), isTrue);
    expect(progress.isUnlocked(1), isTrue);
    expect(progress.isUnlocked(2), isFalse);
    expect(store.bigStoryProgress.toMap(), progress.toMap());
  });

  test('a retake keeps the best score and the current story', () async {
    final container = _container(InMemoryLocalStore());
    final notifier = _notifier(container);
    await notifier.completeStory(0, quizScore: 1);
    await notifier.completeStory(1, quizScore: 2);

    await notifier.completeStory(1, quizScore: 0);
    await notifier.completeStory(0, quizScore: 2);

    final progress = _progress(container);
    expect(progress.currentStoryIndex, 2);
    expect(progress.completedStories, [0, 1]);
    expect(progress.quizScores, {0: 2, 1: 2});
  });

  test('completing a locked story is refused', () async {
    final store = InMemoryLocalStore();
    final container = _container(store);

    await expectLater(
      _notifier(container).completeStory(1, quizScore: 2),
      throwsStateError,
    );

    expect(_progress(container).toMap(), const BigStoryProgress().toMap());
    expect(store.bigStoryProgress.toMap(), const BigStoryProgress().toMap());
  });

  test('an index or score out of range is refused', () async {
    final store = InMemoryLocalStore();
    final container = _container(store);
    final notifier = _notifier(container);

    for (final (index, score) in [(-1, 0), (50, 0), (0, -1), (0, 3)]) {
      await expectLater(
        notifier.completeStory(index, quizScore: score),
        throwsRangeError,
        reason: 'story $index, score $score',
      );
    }

    expect(store.bigStoryProgress.toMap(), const BigStoryProgress().toMap());
  });

  test('the last of the 50 stories can be completed', () async {
    final container = _container(
      InMemoryLocalStore(
        bigStoryProgress: BigStoryProgress(
          currentStoryIndex: 49,
          completedStories: List.generate(49, (i) => i),
        ),
      ),
    );

    await _notifier(container).completeStory(49, quizScore: 2);

    final progress = _progress(container);
    expect(progress.currentStoryIndex, 50);
    expect(progress.completedStories, hasLength(50));
    expect(progress.isUnlocked(50), isFalse);
  });

  test('saved progress is loaded and built on', () async {
    final container = _container(
      InMemoryLocalStore(
        bigStoryProgress: const BigStoryProgress(
          currentStoryIndex: 2,
          completedStories: [0, 1],
          quizScores: {0: 2, 1: 1},
        ),
      ),
    );

    expect(_progress(container).isUnlocked(2), isTrue);
    expect(_progress(container).isUnlocked(3), isFalse);

    await _notifier(container).completeStory(2, quizScore: 1);

    expect(_progress(container).completedStories, [0, 1, 2]);
    expect(_progress(container).quizScores, {0: 2, 1: 1, 2: 1});
  });

  test('two quick completions both land', () async {
    final store = InMemoryLocalStore();
    final container = _container(store);
    final notifier = _notifier(container);

    await Future.wait([
      notifier.completeStory(0, quizScore: 1),
      notifier.completeStory(1, quizScore: 2),
    ]);

    expect(store.bigStoryProgress.completedStories, [0, 1]);
    expect(store.bigStoryProgress.quizScores, {0: 1, 1: 2});
    expect(_progress(container).toMap(), store.bigStoryProgress.toMap());
  });

  test('a failed write changes nothing and a retry succeeds', () async {
    final store = _FailBigStoryWrite();
    final container = _container(store);
    final notifier = _notifier(container);

    await expectLater(
      notifier.completeStory(0, quizScore: 2),
      throwsStateError,
    );
    expect(_progress(container).toMap(), const BigStoryProgress().toMap());

    store.failWrite = false;
    await notifier.completeStory(0, quizScore: 2);

    expect(_progress(container).completedStories, [0]);
    expect(store.bigStoryProgress.completedStories, [0]);
  });

  group('with real Hive', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('big_story_test');
      Hive.init(tempDir.path);
      await LocalStoreService.init();
    });

    tearDown(() async {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    });

    test('progress survives closing and reopening the boxes', () async {
      final first = _container();
      await _notifier(first).completeStory(0, quizScore: 2);
      final saved = _progress(first).toMap();

      await Hive.close();
      await LocalStoreService.init();

      final progress = _progress(_container());
      expect(progress.toMap(), saved);
      expect(progress.isUnlocked(1), isTrue);
    });
  });
}
