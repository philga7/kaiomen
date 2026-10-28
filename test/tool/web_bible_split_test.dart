import 'package:flutter_test/flutter_test.dart';

import '../../tool/web_bible_split.dart';

void main() {
  group('splitWebBible', () {
    final inputBook = <String, dynamic>{
      'slug': 'sample',
      'name': 'Sample Book',
      'testament': 'old',
      'chapters': [
        {
          'number': 1,
          'verses': [
            {'number': 1, 'text': 'First.'},
            {'number': 2, 'text': 'Second.'},
          ],
        },
        {
          'number': 2,
          'verses': [
            {'number': 1, 'text': 'Chapter two.'},
          ],
        },
      ],
    };

    test('index lists the book with chapterCount 2', () {
      final split = splitWebBible(<String, dynamic>{
        'translation': 'WEB',
        'source': 'test',
        'books': [inputBook],
      });

      final books = split.index['books']! as List;
      expect(books, hasLength(1));
      expect(books.single, <String, dynamic>{
        'slug': 'sample',
        'name': 'Sample Book',
        'testament': 'old',
        'chapterCount': 2,
      });
    });

    test('stored book map equals the input book', () {
      final split = splitWebBible(<String, dynamic>{
        'translation': 'WEB',
        'source': 'test',
        'books': [inputBook],
      });

      expect(split.booksBySlug['sample'], same(inputBook));
      expect(split.booksBySlug['sample'], inputBook);
    });

    test('missing books throws FormatException', () {
      expect(
        () => splitWebBible(<String, dynamic>{
          'translation': 'WEB',
          'source': 'test',
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
