import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/analytics_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../../../core/utils/xp_calculator.dart';
import '../../gamification/providers/xp_provider.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../models/quiz_result.dart';
import 'big_story_provider.dart';

/// XP for finishing a quiz once: 50, plus 25 when every question is correct.
///
/// The first-story-of-day bonus stays unused.
int xpForQuizFinish({required int correctCount, required int questionCount}) {
  final perfect = questionCount > 0 && correctCount == questionCount;
  return XPCalculator.storySessionXp +
      (perfect ? XPCalculator.perfectQuizBonusXp : 0);
}

/// Saved best quiz result per story. Awards XP only through [xpProvider].
class QuizResultsNotifier extends Notifier<QuizResultRecord> {
  @override
  QuizResultRecord build() =>
      ref.watch(localStoreServiceProvider).readQuizResults();

  /// Saves the best score for [storyId] and pays only the positive XP difference.
  /// The caller must have loaded [storyId] as a live story (`storyProvider`).
  /// Then counts the finish and marks the story completed in
  /// [bigStoryProvider].
  Future<void> recordFinish({
    required String storyId,
    required int correctCount,
    required int questionCount,
  }) => ref
      .read(pendingSavesProvider)
      .track(() => _recordFinish(storyId, correctCount, questionCount));

  Future<void> _recordFinish(
    String storyId,
    int correctCount,
    int questionCount,
  ) async {
    final previous = state[storyId];
    final int bestCorrect;
    final int bestQuestions;
    if (previous == null || correctCount > previous.correctCount) {
      bestCorrect = correctCount;
      bestQuestions = questionCount;
    } else {
      bestCorrect = previous.correctCount;
      bestQuestions = previous.questionCount;
    }
    final owed = xpForQuizFinish(
      correctCount: bestCorrect,
      questionCount: bestQuestions,
    );
    final already = previous?.xpAwarded ?? 0;
    final award = owed > already ? owed - already : 0;
    final next = state.withStory(
      storyId,
      StoryQuizResult(
        correctCount: bestCorrect,
        questionCount: bestQuestions,
        xpAwarded: already + award,
        lastAward: award,
      ),
    );
    final store = ref.read(localStoreServiceProvider);
    // Loaded before this result is saved, or it would count this finish as one
    // from before progress was saved (KIN-204).
    final bigStory = ref.read(bigStoryProvider.notifier);
    final saved = state;
    await store.writeQuizResults(next);
    try {
      if (award > 0) {
        await ref.read(xpProvider.notifier).awardXp(award);
      }
    } catch (error, stack) {
      try {
        await store.writeQuizResults(saved);
      } catch (_) {
        // The score row may still say it was paid. Keep the XP error.
      }
      Error.throwWithStackTrace(error, stack);
    }
    state = next;
    // Route ids are 1-based; progress indexes are 0-based.
    final storyNumber = int.tryParse(storyId);
    if (storyNumber != null) {
      // Counted here so only a saved finish is, with this attempt's score.
      ref
          .read(analyticsServiceProvider)
          .storyCompleted(storyId: storyNumber, quizScore: correctCount);
      try {
        // The best score, so one saved before progress was still counts.
        await bigStory.completeStory(storyNumber - 1, quizScore: bestCorrect);
      } catch (_) {
        // The score and XP are saved; missed progress must not undo them.
      }
    }
    try {
      // Logs this attempt's score and what it paid, 0 on a retake.
      await ref
          .read(ledgerProvider.notifier)
          .recordQuizScored(
            storyId: storyId,
            correctCount: correctCount,
            questionCount: questionCount,
            xp: award,
          );
    } catch (_) {
      // The score and XP are saved; a missed history line must not undo them.
    }
  }
}

final quizResultsProvider =
    NotifierProvider<QuizResultsNotifier, QuizResultRecord>(
      QuizResultsNotifier.new,
    );
