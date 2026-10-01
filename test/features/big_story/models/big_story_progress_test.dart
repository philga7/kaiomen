import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';

void main() {
  const defaultMap = <String, dynamic>{
    'current_story_index': 0,
    'completed_stories': <int>[],
    'quiz_scores': <String, int>{},
  };

  test('defaults encode to the expected map', () {
    expect(const BigStoryProgress().toMap(), defaultMap);
  });

  test('non-default instance round-trips through toMap/fromMap', () {
    const progress = BigStoryProgress(
      currentStoryIndex: 3,
      completedStories: [0, 1, 2],
      quizScores: {0: 2, 1: 1, 2: 0},
    );
    final map = progress.toMap();

    expect(BigStoryProgress.fromMap(map).toMap(), map);
  });

  test('fromMap({}) yields defaults', () {
    expect(BigStoryProgress.fromMap({}).toMap(), defaultMap);
  });

  test('toMap writes quiz_scores with String keys', () {
    const progress = BigStoryProgress(quizScores: {3: 2});

    expect(progress.toMap()['quiz_scores'], <String, int>{'3': 2});
  });

  test('fromMap accepts int or String quiz_scores keys', () {
    final fromInt = BigStoryProgress.fromMap({
      'quiz_scores': {3: 2},
    });
    final fromString = BigStoryProgress.fromMap({
      'quiz_scores': {'3': 2},
    });

    expect(fromInt.quizScores, {3: 2});
    expect(fromString.quizScores, {3: 2});
  });

  test('fromMap accepts untyped Hive-style collections', () {
    final progress = BigStoryProgress.fromMap({
      'completed_stories': <dynamic>[0, 1],
      'quiz_scores': <dynamic, dynamic>{'0': 2},
    });

    expect(progress.completedStories, [0, 1]);
    expect(progress.quizScores, {0: 2});
  });

  test('collections from fromMap are unmodifiable', () {
    final progress = BigStoryProgress.fromMap({
      'completed_stories': [0],
      'quiz_scores': {'0': 2},
    });

    expect(() => progress.completedStories.add(1), throwsUnsupportedError);
    expect(() => progress.quizScores[1] = 1, throwsUnsupportedError);
  });
}
