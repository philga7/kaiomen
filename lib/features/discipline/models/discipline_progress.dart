import '../../../core/utils/saved_values.dart';

enum DisciplinePlan { canonical, chronological }

class DisciplineProgress {
  const DisciplineProgress({
    this.activePlan = DisciplinePlan.canonical,
    this.currentBook = 'Genesis',
    this.currentChapter = 1,
    this.completedChapters = const [],
  });

  factory DisciplineProgress.fromMap(Map<String, dynamic> map) {
    final rawChapters = savedList(map['completed_chapters']);
    return DisciplineProgress(
      activePlan: DisciplinePlan.values.asNameMap()[map['active_plan']] ??
          DisciplinePlan.canonical,
      currentBook: savedString(map['current_book']) ?? 'Genesis',
      currentChapter: savedInt(map['current_chapter']) ?? 1,
      completedChapters: List<String>.unmodifiable(
        rawChapters.whereType<String>(),
      ),
    );
  }

  final DisciplinePlan activePlan;
  final String currentBook;
  final int currentChapter;

  /// Keys from [chapterKey], e.g. `Mark_1`.
  final List<String> completedChapters;

  static String chapterKey(String book, int chapter) => '${book}_$chapter';

  Map<String, dynamic> toMap() {
    return {
      'active_plan': activePlan.name,
      'current_book': currentBook,
      'current_chapter': currentChapter,
      'completed_chapters': completedChapters,
    };
  }

  DisciplineProgress copyWith({
    DisciplinePlan? activePlan,
    String? currentBook,
    int? currentChapter,
    List<String>? completedChapters,
  }) {
    return DisciplineProgress(
      activePlan: activePlan ?? this.activePlan,
      currentBook: currentBook ?? this.currentBook,
      currentChapter: currentChapter ?? this.currentChapter,
      completedChapters: completedChapters ?? this.completedChapters,
    );
  }
}
