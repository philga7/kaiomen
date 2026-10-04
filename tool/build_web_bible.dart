/// Regenerates `assets/content/discipline/web_bible.json` from the eBible.org
/// World English Bible VPL package.
///
/// Source: https://ebible.org/Scriptures/engwebp_vpl.zip
/// (zip sha256 `f02f675fcd002e6a4a65c4d79a1906b73754a5f366980bbb01fbc60fb39edc84`).
/// The WEB is public domain; "World English Bible" is a trademark of
/// eBible.org, so the text must not be altered.
///
/// Download and unzip:
///
///     curl -LO https://ebible.org/Scriptures/engwebp_vpl.zip
///     unzip engwebp_vpl.zip
///
/// Regenerate (from the repo root):
///
///     dart run tool/build_web_bible.dart path/to/engwebp_vpl.txt
library;

import 'dart:io';

import 'web_bible_builder.dart';

const String _outputPath = 'assets/content/discipline/web_bible.json';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/build_web_bible.dart <path/to/engwebp_vpl.txt>',
    );
    exit(64);
  }

  final bible = buildWebBible(File(args.single).readAsStringSync());

  final output = File(_outputPath);
  output.parent.createSync(recursive: true);
  output.writeAsStringSync(encodeWebBible(bible));

  final books = bible['books']! as List<Map<String, Object>>;
  var chapters = 0;
  var verses = 0;
  for (final book in books) {
    final bookChapters = book['chapters']! as List<Map<String, Object>>;
    chapters += bookChapters.length;
    for (final chapter in bookChapters) {
      verses += (chapter['verses']! as List<Map<String, Object>>).length;
    }
  }

  stdout.writeln('Wrote $_outputPath');
  stdout.writeln('books: ${books.length}');
  stdout.writeln('chapters: $chapters');
  stdout.writeln('verses: $verses');
}
