import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/providers/big_story_provider.dart';
import 'package:kindling/features/big_story/providers/quiz_results_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../support/fake_analytics_backend.dart';
import '../../support/fake_auth_backend.dart';
import '../../support/in_memory_local_store.dart';

// KIN-204: before KIN-127 a finished quiz saved a result but no Big Story
// progress. Story 1's progress is filled in from that result.

QuizResultRecord _results(int score, {String storyId = '1'}) =>
    QuizResultRecord(
      byStory: {
        storyId: StoryQuizResult(
          correctCount: score,
          questionCount: 2,
          xpAwarded: score == 2 ? 75 : 50,
        ),
      },
    );

const _filledIn = {
  'current_story_index': 1,
  'completed_stories': [0],
  'quiz_scores': {'0': 1},
};

/// Counts progress writes, and can hold them back or fail them.
class _Store extends InMemoryLocalStore {
  _Store({
    super.settings,
    super.stats,
    super.quizResults,
    super.bigStoryProgress,
  });

  int writes = 0;

  /// How many of the next writes fail.
  int failures = 0;
  Completer<void>? gate;

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) async {
    writes++;
    final fails = failures > 0;
    if (fails) failures--;
    await gate?.future;
    if (fails) throw StateError('disk full');
    await super.writeBigStoryProgress(progress);
  }
}

class _FailXpStore extends _Store {
  @override
  Future<void> writeStats(UserStats value) async =>
      throw StateError('disk full');
}

/// Throws before returning a Future, as a Hive box that is not open does.
class _ThrowingStore extends InMemoryLocalStore {
  _ThrowingStore() : super(quizResults: _results(1));

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) =>
      throw StateError('box not open');
}

class _CountingHiveStore extends LocalStoreService {
  int writes = 0;

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) {
    writes++;
    return super.writeBigStoryProgress(progress);
  }
}

/// One launch of the app's providers over [store].
ProviderContainer _launch(LocalStoreService store) {
  final container = ProviderContainer(
    overrides: [localStoreServiceProvider.overrideWithValue(store)],
  );
  addTearDown(container.dispose);
  return container;
}

BigStoryProgress _progress(ProviderContainer container) =>
    container.read(bigStoryProvider).requireValue;

void main() {
  for (final score in [0, 1, 2]) {
    test('a saved result of $score completes story 1 on the first read', () {
      final store = _Store(quizResults: _results(score));

      final first = _launch(store).read(bigStoryProvider);

      expect(first.isLoading, isFalse);
      final progress = first.requireValue;
      expect(progress.completedStories, [0]);
      expect(progress.quizScores, {0: score});
      expect(progress.currentStoryIndex, 1);
      expect(progress.isUnlocked(1), isTrue);
      expect(progress.isUnlocked(2), isFalse);
    });
  }

  test('reading the quiz results first works too', () async {
    final store = _Store(quizResults: _results(1));
    final container = _launch(store);

    expect(container.read(quizResultsProvider).byStory, hasLength(1));
    expect(_progress(container).toMap(), _filledIn);
    await pumpEventQueue();

    expect(store.bigStoryProgress.toMap(), _filledIn);
  });

  test('it is saved once, and later reads, rebuilds and launches write '
      'nothing', () async {
    final store = _Store(quizResults: _results(1));
    final container = _launch(store);
    _progress(container);
    await pumpEventQueue();
    expect(store.bigStoryProgress.toMap(), _filledIn);
    expect(store.writes, 1);

    container.invalidate(bigStoryProvider);
    expect(_progress(container).toMap(), _filledIn);
    await pumpEventQueue();
    final next = _launch(store);
    expect(_progress(next).toMap(), _filledIn);
    await pumpEventQueue();

    expect(store.writes, 1);
  });

  test('a rebuild while the save is running does not repeat it', () async {
    final store = _Store(quizResults: _results(1))..gate = Completer();
    final container = _launch(store);
    _progress(container);
    await pumpEventQueue();

    container.invalidate(bigStoryProvider);
    expect(_progress(container).toMap(), _filledIn);
    await pumpEventQueue();
    store.gate!.complete();
    await pumpEventQueue();

    expect(store.writes, 1);
    expect(store.bigStoryProgress.toMap(), _filledIn);
  });

  test('existing progress is kept', () async {
    final store = _Store(
      quizResults: _results(1),
      bigStoryProgress: const BigStoryProgress(
        currentStoryIndex: 7,
        completedStories: [1, 4],
        quizScores: {0: 2, 1: 0, 4: 2},
      ),
    );

    final progress = _progress(_launch(store));
    await pumpEventQueue();

    expect(progress.currentStoryIndex, 7);
    expect(progress.completedStories, unorderedEquals([0, 1, 4]));
    expect(progress.quizScores, {0: 2, 1: 0, 4: 2});
    expect(store.bigStoryProgress.toMap(), progress.toMap());
  });

  for (final (name, results, saved) in [
    ('no results', const QuizResultRecord(), const BigStoryProgress()),
    (
      'only results for other stories',
      QuizResultRecord(
        byStory: {
          for (final id in ['0', '2', '01', '999', 'x'])
            id: _results(2, storyId: id)[id]!,
        },
      ),
      const BigStoryProgress(
        currentStoryIndex: 3,
        completedStories: [2],
        quizScores: {2: 1},
      ),
    ),
    (
      'story 1 already completed',
      _results(2),
      const BigStoryProgress(
        currentStoryIndex: 1,
        completedStories: [0],
        quizScores: {0: 1},
      ),
    ),
  ]) {
    test('$name: nothing changes and nothing is written', () async {
      final store = _Store(quizResults: results, bigStoryProgress: saved);

      final progress = _progress(_launch(store));
      await pumpEventQueue();

      expect(progress.toMap(), saved.toMap());
      expect(store.bigStoryProgress.toMap(), saved.toMap());
      expect(store.writes, 0);
    });
  }

  for (final (raw, score) in <(Object?, int)>[
    ({'correct_count': 9}, 2),
    ({'correct_count': -3}, 0),
    ({'correct_count': 'two'}, 0),
    ({'correct_count': double.nan}, 0),
    (<Object?, Object?>{}, 0),
  ]) {
    test('the damaged result $raw counts with a score of $score', () async {
      final store = _Store(
        quizResults: QuizResultRecord.fromMap({
          'by_story': {'1': raw},
        }),
      );

      expect(_progress(_launch(store)).quizScores, {0: score});
      await pumpEventQueue();

      expect(store.bigStoryProgress.completedStories, [0]);
      expect(store.bigStoryProgress.quizScores, {0: score});
    });
  }

  for (final raw in <Map<String, dynamic>>[
    {'by_story': 'broken'},
    {
      'by_story': {'1': 'broken'},
    },
  ]) {
    test('the unreadable results $raw change nothing', () async {
      final store = _Store(quizResults: QuizResultRecord.fromMap(raw));

      expect(
        _progress(_launch(store)).toMap(),
        const BigStoryProgress().toMap(),
      );
      await pumpEventQueue();

      expect(store.writes, 0);
    });
  }

  test('after a failed save story 1 still counts, and the next launch saves '
      'it', () async {
    final store = _Store(quizResults: _results(1))..failures = 1;
    final container = _launch(store);
    _progress(container);
    await pumpEventQueue();

    expect(_progress(container).toMap(), _filledIn);
    expect(store.bigStoryProgress.completedStories, isEmpty);

    final next = _launch(store);
    expect(_progress(next).toMap(), _filledIn);
    await pumpEventQueue();

    expect(store.bigStoryProgress.toMap(), _filledIn);
    expect(store.writes, 2);
  });

  test('a store that throws at once is a failed save too', () async {
    final container = _launch(_ThrowingStore());

    expect(_progress(container).toMap(), _filledIn);
    await pumpEventQueue();

    expect(_progress(container).toMap(), _filledIn);
  });

  for (final saveFails in [false, true]) {
    test('quizzes finished while the save is running are kept too'
        '${saveFails ? ', even if it fails' : ''}', () async {
      final store = _Store(quizResults: _results(1))
        ..gate = Completer()
        ..failures = saveFails ? 1 : 0;
      final container = _launch(store);
      _progress(container);
      await pumpEventQueue();
      expect(store.writes, 1);

      final quizzes = container.read(quizResultsProvider.notifier);
      final finish = () async {
        await quizzes.recordFinish(
          storyId: '1',
          correctCount: 2,
          questionCount: 2,
        );
        await quizzes.recordFinish(
          storyId: '2',
          correctCount: 0,
          questionCount: 2,
        );
      }();
      await pumpEventQueue();
      // The finish waits for the save, so the older one can't land on top.
      expect(store.writes, 1);
      store.gate!.complete();
      await finish;
      await pumpEventQueue();

      final progress = _progress(container);
      expect(progress.completedStories, [0, 1]);
      expect(progress.quizScores, {0: 2, 1: 0});
      expect(progress.currentStoryIndex, 2);
      expect(store.bigStoryProgress.toMap(), progress.toMap());
    });
  }

  test('a new finish is not taken for an old one: it saves once, and not at '
      'all when its XP fails', () async {
    final store = _Store();
    await _launch(store)
        .read(quizResultsProvider.notifier)
        .recordFinish(storyId: '1', correctCount: 1, questionCount: 2);
    await pumpEventQueue();
    expect(store.writes, 1);
    expect(store.bigStoryProgress.toMap(), _filledIn);

    final broken = _FailXpStore();
    final container = _launch(broken);
    await expectLater(
      container
          .read(quizResultsProvider.notifier)
          .recordFinish(storyId: '1', correctCount: 1, questionCount: 2),
      throwsStateError,
    );
    await pumpEventQueue();
    expect(broken.writes, 0);
    expect(_progress(container).completedStories, isEmpty);
  });

  test('a rebuild while quizzes are being saved never puts older progress '
      'back', () async {
    final store = _Store();
    final container = _launch(store);
    _progress(container);
    store
      ..gate = Completer()
      ..quizResults = _results(1);
    final notifier = container.read(bigStoryProvider.notifier);
    final finishes = Future.wait([
      notifier.completeStory(0, quizScore: 1),
      notifier.completeStory(1, quizScore: 2),
    ]);
    await pumpEventQueue();

    container.invalidate(bigStoryProvider);
    expect(_progress(container).toMap(), _filledIn);
    store.gate!.complete();
    await finishes;
    await pumpEventQueue();

    expect(store.writes, 2);
    expect(store.bigStoryProgress.completedStories, [0, 1]);
    expect(store.bigStoryProgress.quizScores, {0: 1, 1: 2});
    expect(_progress(container).toMap(), store.bigStoryProgress.toMap());
  });

  test('with real Hive it survives a restart, which writes nothing', () async {
    final tempDir = await Directory.systemTemp.createTemp('fill_in_test');
    addTearDown(() async {
      await Hive.deleteFromDisk();
      await tempDir.delete(recursive: true);
    });
    Hive.init(tempDir.path);
    await LocalStoreService.init();
    final store = _CountingHiveStore();
    await store.writeQuizResults(_results(1));

    // The save starts on its own; closing the boxes waits for it.
    expect(_progress(_launch(store)).toMap(), _filledIn);
    await pumpEventQueue();
    await Hive.close();
    await LocalStoreService.init();

    expect(store.readBigStoryProgress().toMap(), _filledIn);
    expect(_progress(_launch(store)).toMap(), _filledIn);
    await pumpEventQueue();
    expect(store.writes, 1);
  });

  group('opening the app', () {
    const stats = UserStats(
      streakCount: 3,
      longestStreak: 5,
      totalXp: 120,
      lastReadDate: '2026-12-20',
    );

    Future<FakeAnalyticsBackend> open(WidgetTester tester, _Store store) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final analytics = FakeAnalyticsBackend();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            siteHostProvider.overrideWithValue('kaiomen.informedcrew.com'),
            localStoreServiceProvider.overrideWithValue(store),
            firebaseReadyProvider.overrideWithValue(Future.value()),
            analyticsBackendProvider.overrideWithValue(analytics),
            authBackendProvider.overrideWithValue(FakeAuthBackend()),
          ],
          child: const App(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Continue'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Start'), findsNothing);
      return analytics;
    }

    _Store saved({BigStoryProgress progress = const BigStoryProgress()}) =>
        _Store(
          settings: const UserSettings(
            onboardingComplete: true,
            privacyNoticeSeen: true,
          ),
          stats: stats,
          quizResults: _results(1),
          bigStoryProgress: progress,
        );

    testWidgets('Home says Continue, with no XP, history, streak change or '
        'event from the fill-in', (tester) async {
      final store = saved();
      final analytics = await open(tester, store);

      expect(store.bigStoryProgress.toMap(), _filledIn);
      expect(store.stats.toMap(), stats.toMap());
      expect(store.ledger, isEmpty);
      expect(store.quizResults.toMap(), _results(1).toMap());
      // Collection is on, so an event would have been seen.
      expect(analytics.calls, contains(true));
      expect(analytics.events, isEmpty);
    });

    testWidgets('it opens and says Continue when the save fails', (
      tester,
    ) async {
      final store = saved()..failures = 1;
      await open(tester, store);

      expect(store.writes, 1);
      expect(store.bigStoryProgress.completedStories, isEmpty);
    });
  });
}
