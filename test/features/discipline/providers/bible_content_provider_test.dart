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
  _FakeBibleContentService({this.throwNotFound = false});

  @override
  final int parsedBookCacheLimit = 3;

  final bool throwNotFound;
  final requests = <(String, int)>[];

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    requests.add((bookSlug, chapter));
    if (throwNotFound) throw BibleContentNotFoundException(bookSlug, chapter);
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
      const ref = (book: 'mark', chapter: 5);
      final subscription = container.listen(
        bibleChapterProvider(ref),
        (_, _) {},
      );
      addTearDown(subscription.close);

      final chapter = await container.read(bibleChapterProvider(ref).future);

      expect(chapter, same(_chapter));
      expect(service.requests, [('mark', 5)]);
    },
  );

  test('bibleChapterProvider fails fast without retrying', () async {
    final service = _FakeBibleContentService(throwNotFound: true);
    final container = ProviderContainer(
      overrides: [bibleContentServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    const ref = (book: 'mark', chapter: 99);
    final subscription = container.listen(bibleChapterProvider(ref), (_, _) {});
    addTearDown(subscription.close);

    await expectLater(
      container.read(bibleChapterProvider(ref).future),
      throwsA(isA<BibleContentNotFoundException>()),
    );
    await pumpEventQueue();

    final state = subscription.read();
    expect(state, isA<AsyncError<BibleChapter>>());
    expect(state.retrying, isFalse);
    expect(service.requests, [('mark', 99)]);
  });
}
