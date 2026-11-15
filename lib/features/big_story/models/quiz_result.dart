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
      correctCount: (map['correct_count'] as num?)?.toInt() ?? 0,
      questionCount: (map['question_count'] as num?)?.toInt() ?? 0,
      xpAwarded: (map['xp_awarded'] as num?)?.toInt() ?? 0,
      lastAward: (map['last_award'] as num?)?.toInt(),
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
    final raw = map['by_story'] as Map? ?? const {};
    return QuizResultRecord(
      byStory: Map.unmodifiable({
        for (final entry in raw.entries)
          entry.key.toString(): StoryQuizResult.fromMap(
            Map<String, dynamic>.from(entry.value as Map),
          ),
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
