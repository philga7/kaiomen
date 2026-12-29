import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/bible_content_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/services/pending_saves.dart';
import '../../../core/utils/reading_time.dart';
import '../../ledger/providers/ledger_provider.dart';
import '../models/bible_text.dart';
import '../models/discipline_progress.dart';
import 'bible_content_provider.dart';

class DisciplineNotifier extends Notifier<DisciplineProgress> {
  Future<void> _pendingMark = Future.value();

  @override
  DisciplineProgress build() =>
      ref.watch(localStoreServiceProvider).readDisciplineProgress();

  /// Marks run one at a time so each builds on the previous saved state.
  /// Returns the book name the chapter was saved under.
  Future<String> markChapterRead(String bookSlug, int chapter) {
    final mark = ref
        .read(pendingSavesProvider)
        .track(
          () => _pendingMark.then((_) => _markChapterRead(bookSlug, chapter)),
        );
    _pendingMark = mark.then((_) {}, onError: (_) {});
    return mark;
  }

  Future<String> _markChapterRead(String bookSlug, int chapter) async {
    final books = await ref.read(bibleContentServiceProvider).loadBooks();
    final slug = bookSlug.trim().toLowerCase();
    final index = books.indexWhere((candidate) => candidate.slug == slug);
    if (index < 0 || chapter < 1 || chapter > books[index].chapterCount) {
      throw BibleContentNotFoundException(bookSlug, chapter);
    }
    final book = books[index];
    final key = DisciplineProgress.chapterKey(book.name, chapter);
    final completed = state.completedChapters;
    final isCurrent =
        book.name == state.currentBook && chapter == state.currentChapter;
    final next = isCurrent ? _nextPosition(books, index, chapter) : null;

    final updated = state.copyWith(
      currentBook: next?.bookName,
      currentChapter: next?.chapter,
      completedChapters: completed.contains(key)
          ? completed
          : List.unmodifiable([...completed, key]),
    );
    await ref.read(localStoreServiceProvider).writeDisciplineProgress(updated);
    state = updated;
    try {
      // Chapters pay no XP yet, so the history line says 0.
      await ref
          .read(ledgerProvider.notifier)
          .recordChapterRead(bookName: book.name, chapter: chapter, xp: 0);
    } catch (_) {
      // The chapter is saved; a missed history line must not undo it.
    }
    return book.name;
  }

  static ({String bookName, int chapter}) _nextPosition(
    List<BibleBookSummary> books,
    int bookIndex,
    int chapter,
  ) {
    final book = books[bookIndex];
    if (chapter < book.chapterCount) {
      return (bookName: book.name, chapter: chapter + 1);
    }
    if (bookIndex + 1 < books.length) {
      return (bookName: books[bookIndex + 1].name, chapter: 1);
    }
    return (bookName: book.name, chapter: chapter);
  }
}

final disciplineProvider =
    NotifierProvider<DisciplineNotifier, DisciplineProgress>(
      DisciplineNotifier.new,
    );

final disciplineCurrentChapterProvider = FutureProvider<ChapterRef>(
  (ref) async {
    final progress = ref.watch(disciplineProvider);
    final books = await ref.watch(bibleContentServiceProvider).loadBooks();
    final book = books.firstWhere((book) => book.name == progress.currentBook);
    return (book: book.slug, chapter: progress.currentChapter);
  },
  // Bundled asset and Hive-held name: a failed lookup won't fix itself on retry.
  retry: (_, _) => null,
);

/// Reading minutes for the chapter [disciplineProvider] is on, or null when
/// that chapter cannot be opened. Home shows it on the Discipline row.
///
/// Looks the chapter up itself so a missing book does not listen to
/// [disciplineCurrentChapterProvider]'s error (that error is how `/discipline`
/// falls back to Home).
final disciplineChapterMinutesProvider = FutureProvider<int?>((ref) async {
  final progress = ref.watch(disciplineProvider);
  final service = ref.watch(bibleContentServiceProvider);
  try {
    final books = await service.loadBooks();
    final index = books.indexWhere((book) => book.name == progress.currentBook);
    if (index < 0) return null;
    final chapter = await service.loadChapter(
      books[index].slug,
      progress.currentChapter,
    );
    if (chapter.verses.isEmpty) return null;
    return readingMinutes(chapter.verses.map((verse) => verse.text));
  } catch (_) {
    return null;
  }
});

/// Path for the current chapter. Uses the loaded slug when the index is ready,
/// and a name-based slug before that so the first tap is not dropped.
String disciplineChapterPath(
  DisciplineProgress progress,
  ChapterRef? resolved,
) {
  if (resolved != null) {
    return '/chapter/${resolved.book}/${resolved.chapter}';
  }
  final slug = progress.currentBook.trim().toLowerCase().replaceAll(
    RegExp(r'\s+'),
    '-',
  );
  return '/chapter/$slug/${progress.currentChapter}';
}
