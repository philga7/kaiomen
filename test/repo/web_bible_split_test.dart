import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/web_bible_split.dart';

void main() {
  group('split WEB Bible assets on disk', () {
    late Map<String, dynamic> source;
    late Map<String, dynamic> index;

    setUp(() {
      source =
          jsonDecode(File(webBibleSourcePath).readAsStringSync())
              as Map<String, dynamic>;
      index =
          jsonDecode(File(webBibleIndexAssetPath).readAsStringSync())
              as Map<String, dynamic>;
    });

    test('index translation and source match the source file', () {
      expect(index['translation'], source['translation']);
      expect(index['source'], source['source']);
    });

    test('index has 66 books in order with matching metadata', () {
      final sourceBooks = source['books']! as List;
      final indexBooks = index['books']! as List;
      expect(indexBooks, hasLength(66));
      expect(sourceBooks, hasLength(66));

      for (var i = 0; i < 66; i++) {
        final sourceBook = sourceBooks[i] as Map<String, dynamic>;
        final meta = indexBooks[i] as Map<String, dynamic>;
        final chapters = sourceBook['chapters']! as List;

        expect(meta['slug'], sourceBook['slug']);
        expect(meta['name'], sourceBook['name']);
        expect(meta['testament'], sourceBook['testament']);
        expect(meta['chapterCount'], chapters.length);
      }
    });

    test('each book file decodes equal to the source book', () {
      final sourceBooks = source['books']! as List;

      for (final item in sourceBooks) {
        final sourceBook = item as Map<String, dynamic>;
        final slug = sourceBook['slug']! as String;
        final path = webBibleBookAssetPath(slug);
        final onDisk =
            jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
        expect(onDisk, sourceBook);
      }
    });

    test('total verses across split assets is 31098', () {
      final indexBooks = index['books']! as List;
      final slugs = indexBooks
          .map((book) => (book as Map<String, dynamic>)['slug']! as String)
          .toSet();
      final onDisk = Directory('assets/content/discipline/books')
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .toSet();
      expect(onDisk, slugs.map((slug) => '$slug.json').toSet());

      var verses = 0;
      for (final slug in slugs) {
        final book =
            jsonDecode(File(webBibleBookAssetPath(slug)).readAsStringSync())
                as Map<String, dynamic>;
        final chapters = book['chapters']! as List;
        for (final chapter in chapters) {
          final chapterVerses =
              (chapter as Map<String, dynamic>)['verses']! as List;
          verses += chapterVerses.length;
        }
      }

      expect(verses, 31098);
    });
  });
}
