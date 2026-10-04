import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';

const _chapter = BibleChapter(
  bookSlug: 'mark',
  bookName: 'Mark',
  number: 5,
  verses: [BibleVerse(number: 1, text: 'They came to the other side.')],
);

class _FakeBibleContentService implements BibleContentService {
  final requests = <(String, int)>[];

  @override
  Future<List<BibleBook>> loadBooks() async => const [];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    requests.add((bookSlug, chapter));
    return _chapter;
  }
}

void main() {
  test(
    'bibleChapterProvider loads through bibleContentServiceProvider',
    () async {
      final service = _FakeBibleContentService();
      final container = ProviderContainer(
        overrides: [bibleContentServiceProvider.overrideWithValue(service)],
      );
      addTearDown(container.dispose);

      final chapter = await container.read(
        bibleChapterProvider((book: 'mark', chapter: 5)).future,
      );

      expect(chapter, same(_chapter));
      expect(service.requests, [('mark', 5)]);
    },
  );
}
