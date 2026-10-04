import 'package:flutter_test/flutter_test.dart';

import '../../tool/web_bible_builder.dart';

/// One plain-word verse per chapter for every table book, in order.
String validVpl() {
  final buffer = StringBuffer();
  for (final book in webBooks) {
    for (var chapter = 1; chapter <= book.chapterCount; chapter++) {
      buffer.writeln('${book.code} $chapter:1 Word');
    }
  }
  return buffer.toString();
}

List<Map<String, Object>> booksOf(Map<String, Object> bible) =>
    bible['books']! as List<Map<String, Object>>;

List<Map<String, Object>> chaptersOf(Map<String, Object> book) =>
    book['chapters']! as List<Map<String, Object>>;

List<Map<String, Object>> versesOf(Map<String, Object> chapter) =>
    chapter['verses']! as List<Map<String, Object>>;

Map<String, Object> bookBySlug(Map<String, Object> bible, String slug) =>
    booksOf(bible).singleWhere((book) => book['slug'] == slug);

Matcher throwsFormatContaining(String fragment) => throwsA(
  isA<FormatException>().having(
    (e) => e.message,
    'message',
    contains(fragment),
  ),
);

void main() {
  group('webBooks', () {
    test(
      'has 66 books with unique codes and slugs totalling 1189 chapters',
      () {
        expect(webBooks, hasLength(66));
        expect(webBooks.map((b) => b.code).toSet(), hasLength(66));
        expect(webBooks.map((b) => b.slug).toSet(), hasLength(66));
        expect(webBooks.fold<int>(0, (sum, b) => sum + b.chapterCount), 1189);
      },
    );
  });

  group('buildWebBible', () {
    test('builds every table book in order with its chapters', () {
      final bible = buildWebBible(validVpl());

      expect(bible['translation'], 'WEB');
      expect(bible['source'], 'eBible.org engwebp_vpl');
      final books = booksOf(bible);
      expect(books, hasLength(webBooks.length));
      for (var i = 0; i < webBooks.length; i++) {
        final spec = webBooks[i];
        final book = books[i];
        expect(book['slug'], spec.slug);
        expect(book['name'], spec.name);
        expect(book['testament'], spec.testament);
        expect(
          chaptersOf(book).map((c) => c['number']),
          List.generate(spec.chapterCount, (n) => n + 1),
        );
        expect(versesOf(chaptersOf(book).first), [
          {'number': 1, 'text': 'Word'},
        ]);
      }
    });

    test('omits empty-text verses and keeps following verse numbers', () {
      final vpl = validVpl().replaceFirst(
        'LUK 17:1 Word\n',
        'LUK 17:1 Word\nLUK 17:36\nLUK 17:37 Next\n',
      );

      final luke17 = chaptersOf(bookBySlug(buildWebBible(vpl), 'luke'))[16];

      expect(versesOf(luke17).map((v) => v['number']), [1, 37]);
      expect(versesOf(luke17).last['text'], 'Next');
    });

    test(
      'copies punctuation and curly quotes verbatim and trims trailing spaces',
      () {
        const text =
            'God said, “Let there be light,” and—there was light’s glow.';
        final vpl = validVpl().replaceFirst('GEN 1:1 Word', 'GEN 1:1 $text   ');

        final genesis1 = chaptersOf(
          bookBySlug(buildWebBible(vpl), 'genesis'),
        )[0];

        expect(versesOf(genesis1).single['text'], text);
      },
    );

    test('rejects a malformed line', () {
      final vpl = validVpl().replaceFirst('GEN 2:1 Word', 'GEN 2-1 Word');
      expect(() => buildWebBible(vpl), throwsFormatContaining('GEN 2-1 Word'));
    });

    test('rejects an unknown book code', () {
      final vpl = '${validVpl()}XYZ 1:1 Word\n';
      expect(() => buildWebBible(vpl), throwsFormatContaining('XYZ 1:1 Word'));
    });

    test('rejects a book out of table order', () {
      final vpl = '${validVpl()}GEN 1:1 Again\n';
      expect(() => buildWebBible(vpl), throwsFormatContaining('GEN 1:1 Again'));
    });

    test('rejects a skipped chapter', () {
      final vpl = validVpl().replaceFirst('GEN 2:1 Word\n', '');
      expect(() => buildWebBible(vpl), throwsFormatContaining('GEN 3:1 Word'));
    });

    test('rejects a verse going backwards', () {
      final vpl = validVpl().replaceFirst(
        'GEN 1:1 Word\n',
        'GEN 1:1 Word\nGEN 1:2 Two\nGEN 1:1 Back\n',
      );
      expect(() => buildWebBible(vpl), throwsFormatContaining('GEN 1:1 Back'));
    });

    test('rejects a book whose final chapter count differs from the table', () {
      final vpl = validVpl().replaceFirst('RUT 4:1 Word\n', '');
      expect(
        () => buildWebBible(vpl),
        throwsFormatContaining('RUT ended at chapter 3'),
      );
    });

    test('rejects a missing book', () {
      final vpl = validVpl().replaceFirst('OBA 1:1 Word\n', '');
      expect(
        () => buildWebBible(vpl),
        throwsFormatContaining('Missing book OBA'),
      );
    });

    test('rejects a missing final book', () {
      final vpl = validVpl().replaceAll(
        RegExp(r'^REV .*\n', multiLine: true),
        '',
      );
      expect(
        () => buildWebBible(vpl),
        throwsFormatContaining('Missing book REV'),
      );
    });
  });

  test('encodeWebBible produces compact JSON', () {
    expect(
      encodeWebBible({'translation': 'WEB', 'books': <Object>[]}),
      '{"translation":"WEB","books":[]}',
    );
  });
}
