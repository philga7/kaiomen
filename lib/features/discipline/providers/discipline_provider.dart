import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/bible_content_service.dart';
import '../../../core/services/local_store_service.dart';
import '../models/bible_text.dart';
import '../models/discipline_progress.dart';
import 'bible_content_provider.dart';

class DisciplineNotifier extends Notifier<DisciplineProgress> {
  @override
  DisciplineProgress build() =>
      ref.watch(localStoreServiceProvider).readDisciplineProgress();

  Future<void> markChapterRead(String bookSlug, int chapter) async {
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
      currentBook: next?.book,
      currentChapter: next?.chapter,
      completedChapters: completed.contains(key)
          ? completed
          : List.unmodifiable([...completed, key]),
    );
    await ref.read(localStoreServiceProvider).writeDisciplineProgress(updated);
    state = updated;
  }

  static ({String book, int chapter}) _nextPosition(
    List<BibleBook> books,
    int bookIndex,
    int chapter,
  ) {
    final book = books[bookIndex];
    if (chapter < book.chapterCount) {
      return (book: book.name, chapter: chapter + 1);
    }
    if (bookIndex + 1 < books.length) {
      return (book: books[bookIndex + 1].name, chapter: 1);
    }
    return (book: book.name, chapter: chapter);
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
  // Bundled asset: retrying a missing chapter or failed decode never helps.
  retry: (_, _) => null,
);
