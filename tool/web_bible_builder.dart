/// Converts the eBible.org `engwebp` VPL text into the bundled WEB Bible JSON.
///
/// Pure Dart (no Flutter, no `dart:io`) so it can be unit-tested directly.
/// See `build_web_bible.dart` for the CLI that writes the asset.
library;

import 'dart:convert';

class WebBookSpec {
  const WebBookSpec(
    this.code,
    this.slug,
    this.name,
    this.testament,
    this.chapterCount,
  );

  /// BibleWorks-style VPL book code, e.g. `GEN`, `SOL`, `1JO`.
  final String code;

  /// Route `:book` segment, e.g. `song-of-solomon`.
  final String slug;
  final String name;

  /// `old` or `new`.
  final String testament;
  final int chapterCount;
}

/// The 66 WEB books in canonical order.
const List<WebBookSpec> webBooks = [
  WebBookSpec('GEN', 'genesis', 'Genesis', 'old', 50),
  WebBookSpec('EXO', 'exodus', 'Exodus', 'old', 40),
  WebBookSpec('LEV', 'leviticus', 'Leviticus', 'old', 27),
  WebBookSpec('NUM', 'numbers', 'Numbers', 'old', 36),
  WebBookSpec('DEU', 'deuteronomy', 'Deuteronomy', 'old', 34),
  WebBookSpec('JOS', 'joshua', 'Joshua', 'old', 24),
  WebBookSpec('JDG', 'judges', 'Judges', 'old', 21),
  WebBookSpec('RUT', 'ruth', 'Ruth', 'old', 4),
  WebBookSpec('1SA', '1-samuel', '1 Samuel', 'old', 31),
  WebBookSpec('2SA', '2-samuel', '2 Samuel', 'old', 24),
  WebBookSpec('1KI', '1-kings', '1 Kings', 'old', 22),
  WebBookSpec('2KI', '2-kings', '2 Kings', 'old', 25),
  WebBookSpec('1CH', '1-chronicles', '1 Chronicles', 'old', 29),
  WebBookSpec('2CH', '2-chronicles', '2 Chronicles', 'old', 36),
  WebBookSpec('EZR', 'ezra', 'Ezra', 'old', 10),
  WebBookSpec('NEH', 'nehemiah', 'Nehemiah', 'old', 13),
  WebBookSpec('EST', 'esther', 'Esther', 'old', 10),
  WebBookSpec('JOB', 'job', 'Job', 'old', 42),
  WebBookSpec('PSA', 'psalms', 'Psalms', 'old', 150),
  WebBookSpec('PRO', 'proverbs', 'Proverbs', 'old', 31),
  WebBookSpec('ECC', 'ecclesiastes', 'Ecclesiastes', 'old', 12),
  WebBookSpec('SOL', 'song-of-solomon', 'Song of Solomon', 'old', 8),
  WebBookSpec('ISA', 'isaiah', 'Isaiah', 'old', 66),
  WebBookSpec('JER', 'jeremiah', 'Jeremiah', 'old', 52),
  WebBookSpec('LAM', 'lamentations', 'Lamentations', 'old', 5),
  WebBookSpec('EZE', 'ezekiel', 'Ezekiel', 'old', 48),
  WebBookSpec('DAN', 'daniel', 'Daniel', 'old', 12),
  WebBookSpec('HOS', 'hosea', 'Hosea', 'old', 14),
  WebBookSpec('JOE', 'joel', 'Joel', 'old', 3),
  WebBookSpec('AMO', 'amos', 'Amos', 'old', 9),
  WebBookSpec('OBA', 'obadiah', 'Obadiah', 'old', 1),
  WebBookSpec('JON', 'jonah', 'Jonah', 'old', 4),
  WebBookSpec('MIC', 'micah', 'Micah', 'old', 7),
  WebBookSpec('NAH', 'nahum', 'Nahum', 'old', 3),
  WebBookSpec('HAB', 'habakkuk', 'Habakkuk', 'old', 3),
  WebBookSpec('ZEP', 'zephaniah', 'Zephaniah', 'old', 3),
  WebBookSpec('HAG', 'haggai', 'Haggai', 'old', 2),
  WebBookSpec('ZEC', 'zechariah', 'Zechariah', 'old', 14),
  WebBookSpec('MAL', 'malachi', 'Malachi', 'old', 4),
  WebBookSpec('MAT', 'matthew', 'Matthew', 'new', 28),
  WebBookSpec('MAR', 'mark', 'Mark', 'new', 16),
  WebBookSpec('LUK', 'luke', 'Luke', 'new', 24),
  WebBookSpec('JOH', 'john', 'John', 'new', 21),
  WebBookSpec('ACT', 'acts', 'Acts', 'new', 28),
  WebBookSpec('ROM', 'romans', 'Romans', 'new', 16),
  WebBookSpec('1CO', '1-corinthians', '1 Corinthians', 'new', 16),
  WebBookSpec('2CO', '2-corinthians', '2 Corinthians', 'new', 13),
  WebBookSpec('GAL', 'galatians', 'Galatians', 'new', 6),
  WebBookSpec('EPH', 'ephesians', 'Ephesians', 'new', 6),
  WebBookSpec('PHI', 'philippians', 'Philippians', 'new', 4),
  WebBookSpec('COL', 'colossians', 'Colossians', 'new', 4),
  WebBookSpec('1TH', '1-thessalonians', '1 Thessalonians', 'new', 5),
  WebBookSpec('2TH', '2-thessalonians', '2 Thessalonians', 'new', 3),
  WebBookSpec('1TI', '1-timothy', '1 Timothy', 'new', 6),
  WebBookSpec('2TI', '2-timothy', '2 Timothy', 'new', 4),
  WebBookSpec('TIT', 'titus', 'Titus', 'new', 3),
  WebBookSpec('PHM', 'philemon', 'Philemon', 'new', 1),
  WebBookSpec('HEB', 'hebrews', 'Hebrews', 'new', 13),
  WebBookSpec('JAM', 'james', 'James', 'new', 5),
  WebBookSpec('1PE', '1-peter', '1 Peter', 'new', 5),
  WebBookSpec('2PE', '2-peter', '2 Peter', 'new', 3),
  WebBookSpec('1JO', '1-john', '1 John', 'new', 5),
  WebBookSpec('2JO', '2-john', '2 John', 'new', 1),
  WebBookSpec('3JO', '3-john', '3 John', 'new', 1),
  WebBookSpec('JUD', 'jude', 'Jude', 'new', 1),
  WebBookSpec('REV', 'revelation', 'Revelation', 'new', 22),
];

final RegExp _vplLine = RegExp(r'^(\S+) (\d+):(\d+)(?: (.*))?$');

/// Parses VPL text (`<CODE> <chapter>:<verse> <text>` per line) into the
/// bundled JSON shape. Verses with empty text are omitted.
///
/// Throws [FormatException] on malformed lines, unknown codes, books out of
/// order or missing, chapters that skip or go backwards, verses that go
/// backwards, or a book whose final chapter count differs from [webBooks].
Map<String, Object> buildWebBible(String vplText) {
  final codeIndex = {
    for (var i = 0; i < webBooks.length; i++) webBooks[i].code: i,
  };
  final books = <Map<String, Object>>[];

  var bookIndex = -1;
  List<Map<String, Object>>? chapters;
  List<Map<String, Object>>? verses;
  var chapterNumber = 0;
  var lastVerseNumber = 0;

  void finishBook(String context) {
    if (bookIndex < 0) return;
    final spec = webBooks[bookIndex];
    if (chapterNumber != spec.chapterCount) {
      throw FormatException(
        '${spec.code} ended at chapter $chapterNumber, expected '
        '${spec.chapterCount} ($context)',
      );
    }
  }

  for (final rawLine in LineSplitter.split(vplText)) {
    final line = rawLine.trimRight();
    if (line.isEmpty) continue;

    final match = _vplLine.firstMatch(line);
    if (match == null) {
      throw FormatException('Malformed VPL line: $line');
    }
    final code = match.group(1)!;
    final chapter = int.parse(match.group(2)!);
    final verse = int.parse(match.group(3)!);
    final text = match.group(4) ?? '';

    final index = codeIndex[code];
    if (index == null) {
      throw FormatException('Unknown book code "$code": $line');
    }

    if (index != bookIndex) {
      if (index < bookIndex) {
        throw FormatException('Book $code out of order: $line');
      }
      if (index > bookIndex + 1) {
        throw FormatException(
          'Missing book ${webBooks[bookIndex + 1].code} before: $line',
        );
      }
      finishBook('before: $line');
      final spec = webBooks[index];
      chapters = <Map<String, Object>>[];
      books.add(<String, Object>{
        'slug': spec.slug,
        'name': spec.name,
        'testament': spec.testament,
        'chapters': chapters,
      });
      bookIndex = index;
      chapterNumber = 0;
    }

    if (chapter != chapterNumber) {
      if (chapter < chapterNumber) {
        throw FormatException('Chapter went backwards: $line');
      }
      if (chapter != chapterNumber + 1) {
        throw FormatException(
          'Chapter skipped (expected ${chapterNumber + 1}): $line',
        );
      }
      verses = <Map<String, Object>>[];
      chapters!.add(<String, Object>{'number': chapter, 'verses': verses});
      chapterNumber = chapter;
      lastVerseNumber = 0;
    }

    if (verse <= lastVerseNumber) {
      throw FormatException('Verse went backwards: $line');
    }
    lastVerseNumber = verse;

    if (text.isNotEmpty) {
      verses!.add(<String, Object>{'number': verse, 'text': text});
    }
  }

  if (bookIndex < webBooks.length - 1) {
    throw FormatException(
      'Missing book ${webBooks[bookIndex + 1].code} at end of input',
    );
  }
  finishBook('at end of input');

  return <String, Object>{
    'translation': 'WEB',
    'source': 'eBible.org engwebp_vpl',
    'books': books,
  };
}

String encodeWebBible(Map<String, Object> bible) => jsonEncode(bible);
