import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/local_store_service.dart';
import '../models/big_story_progress.dart';

/// Story units in The Big Story (Tech Spec §5.2); indexes run 0–49.
const _storyCount = 50;

/// Questions per story quiz, so the highest score.
const _maxQuizScore = 2;

/// Stories unlock in order (Tech Spec §5.2).
extension BigStoryUnlock on BigStoryProgress {
  /// Whether the 0-based [storyIndex] is open to read: the first story always,
  /// any other once the one before it is completed.
  bool isUnlocked(int storyIndex) =>
      storyIndex >= 0 &&
      storyIndex < _storyCount &&
      (storyIndex == 0 || completedStories.contains(storyIndex - 1));
}

/// Saved Big Story progress. Hive only.
///
/// [BigStoryProgress.currentStoryIndex] is the story after the furthest one
/// completed, so it equals the story count once the last one is done.
class BigStoryNotifier extends AsyncNotifier<BigStoryProgress> {
  Future<void> _pendingCompletion = Future.value();

  // Returned without a Future so saved progress shows on the first read.
  @override
  FutureOr<BigStoryProgress> build() =>
      ref.watch(localStoreServiceProvider).readBigStoryProgress();

  /// Records that the quiz for [storyIndex] was finished with [quizScore]
  /// (any score unlocks the next story). A retake keeps the best score.
  ///
  /// Fails with a [RangeError] for an index or score out of range, a
  /// [StateError] for a locked story, or the store's error when the save
  /// fails; progress is unchanged in each case.
  ///
  /// Completions run one at a time so each builds on the previous saved state.
  Future<void> completeStory(int storyIndex, {required int quizScore}) {
    final completion = _pendingCompletion.then(
      (_) => _completeStory(storyIndex, quizScore),
    );
    _pendingCompletion = completion.then((_) {}, onError: (_) {});
    return completion;
  }

  Future<void> _completeStory(int storyIndex, int quizScore) async {
    RangeError.checkValueInInterval(
      storyIndex,
      0,
      _storyCount - 1,
      'storyIndex',
    );
    RangeError.checkValueInInterval(quizScore, 0, _maxQuizScore, 'quizScore');
    final progress = await future;
    if (!progress.isUnlocked(storyIndex)) {
      throw StateError('Big Story $storyIndex is locked');
    }

    final completed = progress.completedStories;
    final updated = progress.copyWith(
      currentStoryIndex: max(progress.currentStoryIndex, storyIndex + 1),
      completedStories: completed.contains(storyIndex)
          ? completed
          : List.unmodifiable([...completed, storyIndex]),
      quizScores: Map.unmodifiable({
        ...progress.quizScores,
        storyIndex: max(progress.quizScores[storyIndex] ?? 0, quizScore),
      }),
    );
    await ref.read(localStoreServiceProvider).writeBigStoryProgress(updated);
    state = AsyncData(updated);
  }
}

final bigStoryProvider =
    AsyncNotifierProvider<BigStoryNotifier, BigStoryProgress>(
      BigStoryNotifier.new,
    );
