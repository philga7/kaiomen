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
