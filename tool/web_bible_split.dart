/// Splits the bundled WEB Bible JSON into a per-book index and book assets.
///
/// Pure Dart (no Flutter, no `dart:io`) so it can be unit-tested directly.
/// See `split_web_bible.dart` for the CLI that writes the assets.
library;

const webBibleSourcePath = 'assets/content/discipline/web_bible.json';
const webBibleIndexAssetPath = 'assets/content/discipline/web_bible_index.json';

String webBibleBookAssetPath(String slug) =>
    'assets/content/discipline/books/$slug.json';

/// Result of splitting a WEB Bible map into an index and per-book payloads.
class WebBibleSplit {
  const WebBibleSplit({required this.index, required this.booksBySlug});

  /// Index with `translation`, `source`, and compact book metadata.
  final Map<String, dynamic> index;

  /// Full book maps keyed by slug, in source order.
  final Map<String, Map<String, dynamic>> booksBySlug;
}

/// Builds the index and per-book maps from a decoded [bible] asset.
WebBibleSplit splitWebBible(Map<String, dynamic> bible) {
  if (!bible.containsKey('translation')) {
    throw FormatException('Missing translation');
  }
  if (!bible.containsKey('source')) {
    throw FormatException('Missing source');
  }
  final booksRaw = bible['books'];
  if (booksRaw is! List) {
    throw FormatException('Missing books');
  }

  final translation = bible['translation'];
  final source = bible['source'];
  final bookEntries = <Map<String, dynamic>>[];
  final booksBySlug = <String, Map<String, dynamic>>{};

  for (final item in booksRaw) {
    if (item is! Map<String, dynamic>) {
      throw FormatException('Invalid book entry');
    }
    final book = item;
    final slug = book['slug'];
    if (slug is! String) {
      throw FormatException('Book missing slug');
    }
    final chapters = book['chapters'];
    if (chapters is! List) {
      throw FormatException('Book missing chapters');
    }

    bookEntries.add(<String, dynamic>{
      'slug': slug,
      'name': book['name'],
      'testament': book['testament'],
      'chapterCount': chapters.length,
    });
    booksBySlug[slug] = book;
  }

  final index = <String, dynamic>{
    'translation': translation,
    'source': source,
    'books': bookEntries,
  };

  return WebBibleSplit(index: index, booksBySlug: booksBySlug);
}
