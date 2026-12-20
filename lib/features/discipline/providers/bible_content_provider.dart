import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/bible_content_service.dart';
import '../models/bible_text.dart';

typedef ChapterRef = ({String book, int chapter});

final bibleContentServiceProvider = Provider<BibleContentService>(
  (ref) => BibleContentService(),
);

final bibleChapterProvider = FutureProvider.autoDispose
    .family<BibleChapter, ChapterRef>(
      (ref, chapterRef) => ref
          .watch(bibleContentServiceProvider)
          .loadChapter(chapterRef.book, chapterRef.chapter),
      // Bundled asset: retrying a missing chapter or failed decode never helps.
      retry: (_, _) => null,
    );

typedef ChapterPosition = ({int index, int total});

/// Where [chapter] of [bookSlug] sits in the whole bundled Bible, such as
/// Genesis 1 = 1 of 1,189. Null when the book is not in the index.
ChapterPosition? chapterPositionIn(
  List<BibleBookSummary> books,
  String bookSlug,
  int chapter,
) {
  var before = 0;
  var total = 0;
  var found = false;
  for (final book in books) {
    if (book.slug == bookSlug) {
      if (chapter < 1 || chapter > book.chapterCount) return null;
      before = total;
      found = true;
    }
    total += book.chapterCount;
  }
  return found ? (index: before + chapter, total: total) : null;
}

/// The reader meta line's "Chapter N of 1,189" (KIN-171), from the bundled
/// book index.
final chapterPositionProvider = FutureProvider.autoDispose
    .family<ChapterPosition?, ChapterRef>((ref, chapterRef) async {
      final books = await ref.watch(bibleContentServiceProvider).loadBooks();
      return chapterPositionIn(books, chapterRef.book, chapterRef.chapter);
    }, retry: (_, _) => null);
