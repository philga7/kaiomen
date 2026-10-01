enum DisciplinePlan { canonical, chronological }

class DisciplineProgress {
  const DisciplineProgress({
    this.activePlan = DisciplinePlan.canonical,
    this.currentBook = 'Genesis',
    this.currentChapter = 1,
    this.completedChapters = const [],
  });

  factory DisciplineProgress.fromMap(Map<String, dynamic> map) {
    final rawChapters = map['completed_chapters'] as List? ?? const [];
    return DisciplineProgress(
      activePlan: DisciplinePlan.values.asNameMap()[map['active_plan']] ??
          DisciplinePlan.canonical,
      currentBook: map['current_book'] as String? ?? 'Genesis',
      currentChapter: (map['current_chapter'] as num?)?.toInt() ?? 1,
      completedChapters: List<String>.unmodifiable(
        rawChapters.map((chapter) => chapter as String),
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
