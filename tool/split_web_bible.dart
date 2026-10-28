/// Writes the WEB Bible index and per-book JSON assets from
/// [webBibleSourcePath].
///
/// Regenerate with `dart run tool/split_web_bible.dart` from the repo root.
library;

import 'dart:convert';
import 'dart:io';

import 'web_bible_split.dart';

void main() {
  final sourceFile = File(webBibleSourcePath);
  final bible =
      jsonDecode(sourceFile.readAsStringSync()) as Map<String, dynamic>;
  final split = splitWebBible(bible);

  final indexFile = File(webBibleIndexAssetPath);
  indexFile.parent.createSync(recursive: true);
  indexFile.writeAsStringSync(jsonEncode(split.index));

  final booksDir = Directory('assets/content/discipline/books');
  booksDir.createSync(recursive: true);

  var verseCount = 0;
  for (final entry in split.booksBySlug.entries) {
    final book = entry.value;
    final path = webBibleBookAssetPath(entry.key);
    File(path).writeAsStringSync(jsonEncode(book));

    final chapters = book['chapters']! as List;
    for (final chapter in chapters) {
      final verses = (chapter as Map<String, dynamic>)['verses']! as List;
      verseCount += verses.length;
    }
  }

  stdout.writeln('${split.booksBySlug.length} books, $verseCount verses');
}
