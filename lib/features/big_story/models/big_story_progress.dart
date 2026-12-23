import '../../../core/utils/saved_values.dart';

class BigStoryProgress {
  const BigStoryProgress({
    this.currentStoryIndex = 0,
    this.completedStories = const [],
    this.quizScores = const {},
  });

  factory BigStoryProgress.fromMap(Map<String, dynamic> map) {
    final rawStories = savedList(map['completed_stories']);
    final rawScores = savedMap(map['quiz_scores']);
    return BigStoryProgress(
      currentStoryIndex: savedInt(map['current_story_index']) ?? 0,
      completedStories: List<int>.unmodifiable(
        rawStories.map(savedInt).nonNulls,
      ),
      quizScores: Map<int, int>.unmodifiable({
        for (final entry in rawScores.entries)
          if ((int.tryParse(entry.key.toString()), savedInt(entry.value)) case (
            final story?,
            final score?,
          ))
            story: score,
      }),
    );
  }

  /// 0-based; 0 means not started.
  final int currentStoryIndex;
  final List<int> completedStories;

  /// Story index -> quiz score (0–2).
  final Map<int, int> quizScores;

  /// `quiz_scores` keys are written as Strings so the map is Firestore-safe.
  Map<String, dynamic> toMap() {
    return {
      'current_story_index': currentStoryIndex,
      'completed_stories': completedStories,
      'quiz_scores': {
        for (final entry in quizScores.entries)
          entry.key.toString(): entry.value,
      },
    };
  }

  BigStoryProgress copyWith({
    int? currentStoryIndex,
    List<int>? completedStories,
    Map<int, int>? quizScores,
  }) {
    return BigStoryProgress(
      currentStoryIndex: currentStoryIndex ?? this.currentStoryIndex,
      completedStories: completedStories ?? this.completedStories,
      quizScores: quizScores ?? this.quizScores,
    );
  }
}
