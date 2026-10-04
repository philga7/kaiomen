import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';

void main() {
  final fixture = <String, dynamic>{
    'translation': 'WEB',
    'source': 'eBible.org engwebp_vpl',
    'books': [
      {
        'slug': 'genesis',
        'name': 'Genesis',
        'testament': 'old',
        'chapters': [
          {
            'number': 1,
            'verses': [
              {'number': 1, 'text': 'In the beginning.'},
              {'number': 2, 'text': 'The earth was formless.'},
            ],
          },
        ],
      },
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
              {'number': 3, 'text': 'Four people came.'},
            ],
          },
        ],
      },
    ],
  };

  late BibleText text;

  setUp(() {
    text = BibleText.fromJson(fixture);
  });

  test('fromJson maps translation and books in order', () {
    expect(text.translation, 'WEB');
    expect(text.books.map((book) => book.slug), ['genesis', 'mark']);

    final genesis = text.books.first;
    expect(genesis.name, 'Genesis');
    expect(genesis.testament, 'old');
    expect(genesis.chapterCount, 1);

    final mark = text.books.last;
    expect(mark.name, 'Mark');
    expect(mark.testament, 'new');
    expect(mark.chapterCount, 2);
    expect(mark.chapters.map((chapter) => chapter.number), [1, 2]);
  });

  test('chapters carry parent book slug/name and verses in order', () {
    final chapter = text.books.last.chapters[1];
    expect(chapter.bookSlug, 'mark');
    expect(chapter.bookName, 'Mark');
    expect(chapter.number, 2);
    expect(chapter.verses.map((verse) => verse.number), [1, 3]);
    expect(chapter.verses.first.text, 'When he entered again into Capernaum.');
  });

  test('book lookup is case-insensitive and trims', () {
    expect(text.book('MARK')?.name, 'Mark');
    expect(text.book('  Genesis ')?.name, 'Genesis');
    expect(text.book('exodus'), isNull);
  });

  test('chapter lookup hits and misses', () {
    expect(text.chapter('mark', 2)?.verses.length, 2);
    expect(text.chapter('Genesis', 1)?.bookName, 'Genesis');
    expect(text.chapter('exodus', 1), isNull);
    expect(text.chapter('mark', 0), isNull);
    expect(text.chapter('mark', 3), isNull);
  });

  test('lists from fromJson are unmodifiable', () {
    final book = text.books.first;
    final chapter = book.chapters.first;
    expect(() => text.books.add(book), throwsUnsupportedError);
    expect(() => book.chapters.add(chapter), throwsUnsupportedError);
    expect(
      () => chapter.verses.add(const BibleVerse(number: 9, text: 'x')),
      throwsUnsupportedError,
    );
  });
}
