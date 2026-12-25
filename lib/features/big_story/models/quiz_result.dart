import '../../../core/utils/saved_values.dart';

/// Best saved quiz finish for one story.
class StoryQuizResult {
  const StoryQuizResult({
    required this.correctCount,
    required this.questionCount,
    required this.xpAwarded,
    this.lastAward,
  });

  factory StoryQuizResult.fromMap(Map<String, dynamic> map) {
    return StoryQuizResult(
      correctCount: savedInt(map['correct_count']) ?? 0,
      questionCount: savedInt(map['question_count']) ?? 0,
      xpAwarded: savedInt(map['xp_awarded']) ?? 0,
      lastAward: savedInt(map['last_award']),
    );
  }

  /// Highest correct-answer count kept for this story.
  final int correctCount;

  /// Question count from the attempt that set [correctCount].
  final int questionCount;

  /// XP already paid for this story through the stats XP total.
  final int xpAwarded;

  /// XP the most recent finish paid. Null on records saved before this field.
  final int? lastAward;

  bool get perfect => questionCount > 0 && correctCount == questionCount;

  Map<String, dynamic> toMap() {
    return {
      'correct_count': correctCount,
      'question_count': questionCount,
      'xp_awarded': xpAwarded,
      if (lastAward != null) 'last_award': lastAward,
    };
  }
}

/// Hive record at `current` in the `quiz_results` box.
///
/// Keys are story ids from the route (`"1"`), not Big Story progress indexes.
class QuizResultRecord {
  const QuizResultRecord({this.byStory = const {}});

  factory QuizResultRecord.fromMap(Map<String, dynamic> map) {
    final raw = savedMap(map['by_story']);
    return QuizResultRecord(
      byStory: Map.unmodifiable({
        for (final entry in raw.entries)
          if (entry.value case final Map<Object?, Object?> result)
            entry.key.toString(): StoryQuizResult.fromMap(savedFields(result)),
      }),
    );
  }

  final Map<String, StoryQuizResult> byStory;

  StoryQuizResult? operator [](String storyId) => byStory[storyId];

  QuizResultRecord withStory(String storyId, StoryQuizResult result) {
    return QuizResultRecord(
      byStory: Map.unmodifiable({...byStory, storyId: result}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'by_story': {
        for (final entry in byStory.entries) entry.key: entry.value.toMap(),
      },
    };
  }
}
