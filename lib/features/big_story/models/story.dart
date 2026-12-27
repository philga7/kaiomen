/// Big Story content, read from `assets/content/big_story/`.
///
/// No Bible text is stored with a story apart from each answer's quote: verses
/// come from the bundled WEB books through [StoryPassage].
library;

/// A run of verses; [start] and [end] are `chapter:verse`, both included.
class StoryPassage {
  const StoryPassage({
    required this.book,
    required this.start,
    required this.end,
  });

  factory StoryPassage.fromJson(Map<String, dynamic> json) {
    return StoryPassage(
      book: json['book'] as String,
      start: json['start'] as String,
      end: json['end'] as String,
    );
  }

  /// Book slug, as in the bundled Bible index.
  final String book;
  final String start;
  final String end;
}

/// One story as listed in the catalog.
class StorySummary {
  const StorySummary({
    required this.id,
    required this.title,
    required this.part,
    required this.passages,
    required this.minutes,
  });

  factory StorySummary.fromJson(Map<String, dynamic> json) {
    return StorySummary(
      id: json['id'] as int,
      title: json['title'] as String,
      part: json['part'] as int,
      passages: _passagesFromJson(json['passages']),
      minutes: json['minutes'] as int,
    );
  }

  /// 1 for the first story.
  final int id;
  final String title;

  /// 1 to 4.
  final int part;
  final List<StoryPassage> passages;
  final int minutes;
}

class StoryQuestion {
  const StoryQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.quote,
    required this.reference,
  });

  factory StoryQuestion.fromJson(Map<String, dynamic> json) {
    return StoryQuestion(
      question: json['question'] as String,
      options: _stringsFromJson(json['options']),
      correctIndex: json['correct_index'] as int,
      quote: json['quote'] as String,
      reference: json['reference'] as String,
    );
  }

  final String question;
  final List<String> options;
  final int correctIndex;

  /// Words from the verse at [reference] that explain the answer.
  final String quote;

  /// Such as `Mark 1:10`.
  final String reference;
}

class Story {
  const Story({
    required this.id,
    required this.title,
    required this.part,
    required this.passages,
    required this.contextCard,
    required this.summary,
    required this.bridge,
    required this.questions,
    required this.estimatedMinutes,
    required this.sources,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id'] as int,
      title: json['title'] as String,
      part: json['part'] as int,
      passages: _passagesFromJson(json['passages']),
      contextCard: json['context_card'] as String,
      summary: json['summary'] as String,
      bridge: json['bridge'] as String,
      questions: List<StoryQuestion>.unmodifiable(
        (json['questions'] as List).map(
          (question) =>
              StoryQuestion.fromJson(question as Map<String, dynamic>),
        ),
      ),
      estimatedMinutes: json['estimated_minutes'] as int,
      sources: _stringsFromJson(json['sources']),
    );
  }

  final int id;
  final String title;
  final int part;
  final List<StoryPassage> passages;
  final String contextCard;
  final String summary;
  final String bridge;
  final List<StoryQuestion> questions;
  final int estimatedMinutes;

  /// The commentary notes the words lean on.
  final List<String> sources;
}

List<StoryPassage> _passagesFromJson(Object? json) =>
    List<StoryPassage>.unmodifiable(
      (json as List).map(
        (passage) => StoryPassage.fromJson(passage as Map<String, dynamic>),
      ),
    );

List<String> _stringsFromJson(Object? json) =>
    List<String>.unmodifiable((json as List).map((value) => value as String));
