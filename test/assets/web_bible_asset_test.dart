import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/web_bible_builder.dart';

void main() {
  late Map<String, dynamic> bible;
  late List<dynamic> books;

  setUpAll(() {
    bible =
        jsonDecode(
              File(
                'assets/content/discipline/web_bible.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    books = bible['books'] as List<dynamic>;
  });

  Map<String, dynamic> book(String slug) =>
      books.cast<Map<String, dynamic>>().singleWhere((b) => b['slug'] == slug);

  List<dynamic> verses(String slug, int chapter) {
    final chapters = book(slug)['chapters'] as List<dynamic>;
    final match = chapters.cast<Map<String, dynamic>>().singleWhere(
      (c) => c['number'] == chapter,
    );
    return match['verses'] as List<dynamic>;
  }

  String verseText(String slug, int chapter, int verse) =>
      verses(slug, chapter).cast<Map<String, dynamic>>().singleWhere(
            (v) => v['number'] == verse,
          )['text']
          as String;

  test('is the WEB translation', () {
    expect(bible['translation'], 'WEB');
  });

  test('books match the WEB book table', () {
    expect(books, hasLength(webBooks.length));
    for (var i = 0; i < webBooks.length; i++) {
      final spec = webBooks[i];
      final asset = books[i] as Map<String, dynamic>;
      expect(asset['slug'], spec.slug);
      expect(asset['name'], spec.name);
      expect(asset['testament'], spec.testament);
      expect(asset['chapters'] as List<dynamic>, hasLength(spec.chapterCount));
    }
  });

  test('has 1189 non-empty chapters and 31098 ascending verses', () {
    var chapterCount = 0;
    var verseCount = 0;
    for (final b in books.cast<Map<String, dynamic>>()) {
      for (final c
          in (b['chapters'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        chapterCount++;
        final numbers = (c['verses'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map((v) => v['number'] as int)
            .toList();
        expect(numbers, isNotEmpty, reason: '${b['slug']} ${c['number']}');
        for (var i = 1; i < numbers.length; i++) {
          expect(
            numbers[i],
            greaterThan(numbers[i - 1]),
            reason: '${b['slug']} ${c['number']}',
          );
        }
        verseCount += numbers.length;
      }
    }
    expect(chapterCount, 1189);
    expect(verseCount, 31098);
  });

  test('spot-checks known verses', () {
    expect(
      verseText('genesis', 1, 1),
      'In the beginning, God created the heavens and the earth.',
    );
    expect(
      verseText('john', 3, 16),
      'For God so loved the world, that he gave his only born Son, that '
      'whoever believes in him should not perish, but have eternal life.',
    );
    expect(
      verseText('mark', 5, 1),
      'They came to the other side of the sea, into the country of the '
      'Gadarenes.',
    );
  });

  test('Psalms 119 has 176 verses ending at 176', () {
    final psalm119 = verses('psalms', 119);
    expect(psalm119, hasLength(176));
    expect((psalm119.last as Map<String, dynamic>)['number'], 176);
  });

  test('Luke 17 skips the omitted verse 36', () {
    final numbers = verses(
      'luke',
      17,
    ).cast<Map<String, dynamic>>().map((v) => v['number']).toList();
    expect(numbers, containsAll(<int>[35, 37]));
    expect(numbers, isNot(contains(36)));
  });
}
