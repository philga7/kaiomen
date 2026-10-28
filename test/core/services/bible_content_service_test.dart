import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';

const _indexPath = BibleContentService.indexAssetPath;
final _markBookPath = BibleContentService.bookAssetPath('mark');
final _lukeBookPath = BibleContentService.bookAssetPath('luke');
final _johnBookPath = BibleContentService.bookAssetPath('john');

final _markBookJson = jsonEncode({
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
});

final _indexJson = jsonEncode({
  'translation': 'WEB',
  'source': 'eBible.org engwebp_vpl',
  'books': [
    {'slug': 'mark', 'name': 'Mark', 'testament': 'new', 'chapterCount': 2},
    {'slug': 'luke', 'name': 'Luke', 'testament': 'new', 'chapterCount': 1},
    {'slug': 'john', 'name': 'John', 'testament': 'new', 'chapterCount': 1},
  ],
});

String _minimalBookJson(String slug, String name) => jsonEncode({
  'slug': slug,
  'name': name,
  'testament': 'new',
  'chapters': [
    {
      'number': 1,
      'verses': [
        {'number': 1, 'text': 'Verse'},
      ],
    },
  ],
});

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle({
    Map<String, String>? assets,
    this.markBookMalformed = false,
    this.markBookFailuresBeforeSuccess = 0,
    Duration? delayOnMarkBook,
  }) : _assets = {
         _indexPath: _indexJson,
         _markBookPath: _markBookJson,
         _lukeBookPath: _minimalBookJson('luke', 'Luke'),
         _johnBookPath: _minimalBookJson('john', 'John'),
         ...?assets,
       },
       _delayOnMarkBook = delayOnMarkBook;

  final Map<String, String> _assets;
  bool markBookMalformed;
  int markBookFailuresBeforeSuccess;
  final Duration? _delayOnMarkBook;

  final List<String> loadKeys = [];

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    loadKeys.add(key);
    expect(cache, isFalse);

    if (key == _markBookPath && _delayOnMarkBook != null) {
      await Future<void>.delayed(_delayOnMarkBook);
    }

    if (key == _markBookPath && markBookFailuresBeforeSuccess > 0) {
      markBookFailuresBeforeSuccess--;
      throw FlutterError('asset missing: $key');
    }

    if (key == _markBookPath && markBookMalformed) {
      return '{';
    }

    final value = _assets[key];
    if (value == null) {
      throw FlutterError('asset missing: $key');
    }
    return value;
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
      expect(bundle.loadKeys, [_indexPath, _markBookPath]);
    });

    test(
      'a second loadChapter for the same book does not reload assets',
      () async {
        await service.loadChapter('mark', 2);
        bundle.loadKeys.clear();
        await service.loadChapter('mark', 1);
        expect(bundle.loadKeys, isEmpty);
      },
    );

    test('unknown book throws and does not request a book file', () async {
      bundle.loadKeys.clear();
      await expectLater(
        service.loadChapter('exodus', 1),
        throwsA(isA<BibleContentNotFoundException>()),
      );
      expect(bundle.loadKeys, [_indexPath]);
    });

    test('gapped chapter numbers throw BibleChunkMalformedException', () async {
      final gapped = jsonEncode({
        'slug': 'mark',
        'name': 'Mark',
        'testament': 'new',
        'chapters': [
          {
            'number': 1,
            'verses': [
              {'number': 1, 'text': 'One.'},
            ],
          },
          {
            'number': 3,
            'verses': [
              {'number': 1, 'text': 'Three.'},
            ],
          },
        ],
      });
      bundle = _FakeBundle(assets: {_markBookPath: gapped});
      service = BibleContentService(bundle: bundle);

      await expectLater(
        service.loadChapter('mark', 1),
        throwsA(
          isA<BibleChunkMalformedException>().having(
            (error) => error.assetPath,
            'assetPath',
            _markBookPath,
          ),
        ),
      );
    });

    test('malformed book file throws and is not cached', () async {
      bundle = _FakeBundle(markBookMalformed: true);
      service = BibleContentService(bundle: bundle);

      await expectLater(
        service.loadChapter('mark', 1),
        throwsA(isA<BibleChunkMalformedException>()),
      );
      expect(bundle.loadKeys, [_indexPath, _markBookPath]);

      bundle.markBookMalformed = false;
      bundle.loadKeys.clear();
      final chapter = await service.loadChapter('mark', 1);
      expect(chapter.verses.single.text, 'The beginning of the Good News.');
      expect(bundle.loadKeys, [_markBookPath]);
    });

    test('loadChapter slug is case-insensitive', () async {
      final chapter = await service.loadChapter('MARK', 1);
      expect(chapter.verses.single.text, 'The beginning of the Good News.');
    });

    test(
      'out-of-range chapter throws and does not load the book file',
      () async {
        bundle.loadKeys.clear();
        await expectLater(
          service.loadChapter('mark', 3),
          throwsA(
            isA<BibleContentNotFoundException>()
                .having((e) => e.bookSlug, 'bookSlug', 'mark')
                .having((e) => e.chapter, 'chapter', 3),
          ),
        );
        expect(bundle.loadKeys, [_indexPath]);
      },
    );

    test('overlapping loadChapter calls load the book file once', () async {
      bundle = _FakeBundle(delayOnMarkBook: const Duration(milliseconds: 50));
      service = BibleContentService(bundle: bundle);

      final first = service.loadChapter('mark', 1);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final second = service.loadChapter('mark', 2);
      await Future.wait([first, second]);

      expect(
        bundle.loadKeys.where((key) => key == _markBookPath),
        hasLength(1),
      );
    });

    test('missing book asset throws and is not cached', () async {
      bundle = _FakeBundle(markBookFailuresBeforeSuccess: 1);
      service = BibleContentService(bundle: bundle);

      await expectLater(
        service.loadChapter('mark', 1),
        throwsA(
          isA<BibleChunkMissingException>().having(
            (e) => e.assetPath,
            'assetPath',
            _markBookPath,
          ),
        ),
      );

      final chapter = await service.loadChapter('mark', 1);
      expect(chapter.verses.single.text, 'The beginning of the Good News.');
      expect(
        bundle.loadKeys.where((key) => key == _markBookPath),
        hasLength(2),
      );
    });

    test('loadBooks returns summaries from the index only', () async {
      final books = await service.loadBooks();
      expect(books, hasLength(3));
      expect(books.first, isA<BibleBookSummary>());
      expect(books.first.slug, 'mark');
      expect(books.first.name, 'Mark');
      expect(books.first.testament, 'new');
      expect(books.first.chapterCount, 2);
      expect(bundle.loadKeys, [_indexPath]);
    });

    test('parsedBookCacheLimit evicts least-recently-used books', () async {
      service = BibleContentService(bundle: bundle, parsedBookCacheLimit: 2);

      await service.loadChapter('mark', 1);
      await service.loadChapter('luke', 1);
      await service.loadChapter('john', 1);
      bundle.loadKeys.clear();
      await service.loadChapter('mark', 1);

      expect(bundle.loadKeys, [_markBookPath]);
    });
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
      expect(books.first.slug, 'genesis');
      expect(books.first.chapterCount, 50);
    });
  });
}
