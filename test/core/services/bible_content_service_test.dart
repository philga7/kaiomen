import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/bible_content_service.dart';

final _fixtureJson = jsonEncode({
  'translation': 'WEB',
  'source': 'eBible.org engwebp_vpl',
  'books': [
    {
      'slug': 'mark',
      'name': 'Mark',
      'testament': 'new',
      'chapters': [
        {
          'number': 1,
          'verses': [
            {'number': 1, 'text': 'The beginning of the Good News.'},
          ],
        },
        {
          'number': 2,
          'verses': [
            {'number': 1, 'text': 'When he entered again into Capernaum.'},
            {'number': 2, 'text': 'Immediately many were gathered together.'},
          ],
        },
      ],
    },
  ],
});

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle({this.failuresBeforeSuccess = 0});

  int failuresBeforeSuccess;
  int loadStringCalls = 0;

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loadStringCalls++;
    expect(key, BibleContentService.webBibleAssetPath);
    if (failuresBeforeSuccess > 0) {
      failuresBeforeSuccess--;
      throw StateError('asset unavailable');
    }
    return _fixtureJson;
  }

  @override
  Future<ByteData> load(String key) => throw UnimplementedError();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('with a fake bundle', () {
    late _FakeBundle bundle;
    late BibleContentService service;

    setUp(() {
      bundle = _FakeBundle();
      service = BibleContentService(bundle: bundle);
    });

    test('loadChapter returns the chapter verses and book name', () async {
      final chapter = await service.loadChapter('mark', 2);
      expect(chapter.bookSlug, 'mark');
      expect(chapter.bookName, 'Mark');
      expect(chapter.number, 2);
      expect(chapter.verses.map((verse) => verse.number), [1, 2]);
      expect(
        chapter.verses.first.text,
        'When he entered again into Capernaum.',
      );
    });

    test('loadChapter slug is case-insensitive', () async {
      final chapter = await service.loadChapter('MARK', 1);
      expect(chapter.verses.single.text, 'The beginning of the Good News.');
    });

    test('unknown book throws BibleContentNotFoundException', () {
      expect(
        service.loadChapter('exodus', 1),
        throwsA(isA<BibleContentNotFoundException>()),
      );
    });

    test('out-of-range chapter throws BibleContentNotFoundException', () {
      expect(
        service.loadChapter('mark', 3),
        throwsA(
          isA<BibleContentNotFoundException>()
              .having((e) => e.bookSlug, 'bookSlug', 'mark')
              .having((e) => e.chapter, 'chapter', 3),
        ),
      );
    });

    test('concurrent and repeated calls load the asset once', () async {
      await Future.wait([service.loadChapter('mark', 1), service.loadBooks()]);
      await service.loadChapter('mark', 2);
      expect(bundle.loadStringCalls, 1);
    });
  });

  test('a failed load clears the memo so the next call retries', () async {
    final bundle = _FakeBundle(failuresBeforeSuccess: 1);
    final service = BibleContentService(bundle: bundle);

    await expectLater(service.loadChapter('mark', 1), throwsStateError);
    final chapter = await service.loadChapter('mark', 1);

    expect(chapter.bookName, 'Mark');
    expect(bundle.loadStringCalls, 2);
  });

  group('with the real rootBundle', () {
    final service = BibleContentService();

    test('loadChapter returns Mark 5:1', () async {
      final chapter = await service.loadChapter('mark', 5);
      expect(chapter.verses.first.number, 1);
      expect(
        chapter.verses.first.text,
        'They came to the other side of the sea, into the country of the '
        'Gadarenes.',
      );
    });

    test('loadBooks returns 66 books', () async {
      final books = await service.loadBooks();
      expect(books, hasLength(66));
    });
  });
}
