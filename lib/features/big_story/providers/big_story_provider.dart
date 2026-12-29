import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../models/big_story_progress.dart';

/// Story units in The Big Story (Tech Spec §5.2); indexes run 0–49. No more
/// than this are ever live.
const bigStoryLength = 50;

/// Questions per story quiz, so the highest score.
const _maxQuizScore = 2;

/// Route id of the first story in the saved quiz results; its index is 0.
const _firstStoryId = '1';

/// Stories unlock in order (Tech Spec §5.2).
extension BigStoryUnlock on BigStoryProgress {
  /// Whether the 0-based [storyIndex] is open to read: the first story always,
  /// any other once the one before it is completed.
  bool isUnlocked(int storyIndex) =>
      storyIndex >= 0 &&
      storyIndex < bigStoryLength &&
      (storyIndex == 0 || completedStories.contains(storyIndex - 1));
}

/// Where the reader stands among the [liveCount] live stories, by story
/// number: 1 for the first, as in its address.
extension LiveStories on BigStoryProgress {
  bool isFinished(int story) => completedStories.contains(story - 1);

  /// Whether [story] is live and either finished or unlocked.
  bool canOpen(int story, int liveCount) =>
      story >= 1 &&
      story <= liveCount &&
      (isFinished(story) || isUnlocked(story - 1));

  /// The first live story not yet finished; null when the reader has finished
  /// them all.
  int? currentStory(int liveCount) {
    for (var story = 1; story <= liveCount; story++) {
      if (!isFinished(story)) return story;
    }
    return null;
  }
}

/// Saved Big Story progress. Hive only.
///
/// [BigStoryProgress.currentStoryIndex] is the story after the furthest one
/// completed, so it equals the story count once the last one is done.
class BigStoryNotifier extends AsyncNotifier<BigStoryProgress> {
  Future<void> _pendingSave = Future.value();

  // Returned without a Future so saved progress shows on the first read.
  @override
  FutureOr<BigStoryProgress> build() {
    final store = ref.watch(localStoreServiceProvider);
    final filledIn = _filledIn(store);
    if (filledIn == null) return store.readBigStoryProgress();
    _enqueue(() async {
      // Read again: a save ahead of this one may have changed progress, or
      // already filled it in.
      if (_filledIn(store) case final latest?) {
        await store.writeBigStoryProgress(latest);
      }
    }).ignore(); // After a failed save, the next launch tries again.
    return filledIn;
  }

  /// Saved progress with the first story completed, for a quiz finished before
  /// progress was saved (KIN-204). Null when there is nothing to fill in.
  ///
  /// Reads the store, not `quizResultsProvider`, which itself uses this one.
  static BigStoryProgress? _filledIn(LocalStoreService store) {
    final saved = store.readBigStoryProgress();
    if (saved.completedStories.contains(0)) return null;
    final result = store.readQuizResults()[_firstStoryId];
    if (result == null) return null;
    return _completed(saved, 0, result.correctCount.clamp(0, _maxQuizScore));
  }

  /// [progress] with [storyIndex] completed; nothing in it is lowered.
  static BigStoryProgress _completed(
    BigStoryProgress progress,
    int storyIndex,
    int quizScore,
  ) {
    final completed = progress.completedStories;
    return progress.copyWith(
      currentStoryIndex: max(progress.currentStoryIndex, storyIndex + 1),
      completedStories: completed.contains(storyIndex)
          ? completed
          : List.unmodifiable([...completed, storyIndex]),
      quizScores: Map.unmodifiable({
        ...progress.quizScores,
        storyIndex: max(progress.quizScores[storyIndex] ?? 0, quizScore),
      }),
    );
  }

  /// Runs [save] after every earlier one, whether or not those worked.
  Future<void> _enqueue(Future<void> Function() save) {
    final result = ref
        .read(pendingSavesProvider)
        .track(() => _pendingSave.then((_) => save()));
    _pendingSave = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Records that the quiz for [storyIndex] was finished with [quizScore]
  /// (any score unlocks the next story). A retake keeps the best score.
  ///
  /// Fails with a [RangeError] for an index or score out of range, a
  /// [StateError] for a locked story, or the store's error when the save
  /// fails; progress is unchanged in each case.
  ///
  /// Saves run one at a time so each builds on the previous saved state.
  Future<void> completeStory(int storyIndex, {required int quizScore}) =>
      _enqueue(() => _completeStory(storyIndex, quizScore));

  Future<void> _completeStory(int storyIndex, int quizScore) async {
    RangeError.checkValueInInterval(
      storyIndex,
      0,
      bigStoryLength - 1,
      'storyIndex',
    );
    RangeError.checkValueInInterval(quizScore, 0, _maxQuizScore, 'quizScore');
    final progress = await future;
    if (!progress.isUnlocked(storyIndex)) {
      throw StateError('Big Story $storyIndex is locked');
    }

    final updated = _completed(progress, storyIndex, quizScore);
    await ref.read(localStoreServiceProvider).writeBigStoryProgress(updated);
    state = AsyncData(updated);
  }
}

final bigStoryProvider =
    AsyncNotifierProvider<BigStoryNotifier, BigStoryProgress>(
      BigStoryNotifier.new,
    );
