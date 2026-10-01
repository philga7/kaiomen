import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';

void main() {
  const defaultMap = <String, dynamic>{
    'active_plan': 'canonical',
    'current_book': 'Genesis',
    'current_chapter': 1,
    'completed_chapters': <String>[],
  };

  test('defaults encode to the expected map', () {
    expect(const DisciplineProgress().toMap(), defaultMap);
  });

  test('non-default instance round-trips through toMap/fromMap', () {
    const progress = DisciplineProgress(
      activePlan: DisciplinePlan.chronological,
      currentBook: 'Mark',
      currentChapter: 3,
      completedChapters: ['Mark_1', 'Mark_2'],
    );
    final map = progress.toMap();

    expect(DisciplineProgress.fromMap(map).toMap(), map);
  });

  test('fromMap({}) yields defaults', () {
    expect(DisciplineProgress.fromMap({}).toMap(), defaultMap);
  });

  test('chapterKey joins book and chapter', () {
    expect(DisciplineProgress.chapterKey('Mark', 1), 'Mark_1');
  });

  test('unknown active_plan falls back to canonical', () {
    final progress = DisciplineProgress.fromMap({'active_plan': 'random'});

    expect(progress.activePlan, DisciplinePlan.canonical);
  });

  test('completed_chapters from fromMap is unmodifiable', () {
    final progress = DisciplineProgress.fromMap({
      'completed_chapters': <dynamic>['Mark_1'],
    });

    expect(progress.completedChapters, ['Mark_1']);
    expect(
      () => progress.completedChapters.add('Mark_2'),
      throwsUnsupportedError,
    );
  });
}
