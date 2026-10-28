import 'dart:collection';
import 'dart:convert';

import 'package:flutter/services.dart';

import '../../features/discipline/models/bible_text.dart';

class BibleContentNotFoundException implements Exception {
  const BibleContentNotFoundException(this.bookSlug, this.chapter);

  final String bookSlug;
  final int chapter;

  @override
  String toString() => 'BibleContentNotFoundException: $bookSlug $chapter';
}

class BibleChunkMissingException implements Exception {
  BibleChunkMissingException(this.assetPath);

  final String assetPath;

  @override
  String toString() => 'BibleChunkMissingException: $assetPath';
}

class BibleChunkMalformedException implements Exception {
  BibleChunkMalformedException(this.assetPath, this.reason);

  final String assetPath;
  final String reason;

  @override
  String toString() => 'BibleChunkMalformedException: $assetPath ($reason)';
}

class BibleContentService {
  BibleContentService({AssetBundle? bundle, this.parsedBookCacheLimit = 3})
    : assert(parsedBookCacheLimit >= 0, 'parsedBookCacheLimit must be >= 0'),
      _bundle = bundle ?? rootBundle;

  static const String indexAssetPath =
      'assets/content/discipline/web_bible_index.json';

  static String bookAssetPath(String slug) =>
      'assets/content/discipline/books/$slug.json';

  final AssetBundle _bundle;
  final int parsedBookCacheLimit;

  Future<List<BibleBookSummary>>? _indexFuture;
  final LinkedHashMap<String, BibleBook> _parsedBooks = LinkedHashMap();
  final Map<String, Future<BibleBook>> _inFlightBooks = {};

  Future<List<BibleBookSummary>> loadBooks() async => await _loadIndex();

  /// Throws [BibleContentNotFoundException] for an unknown book or chapter.
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    final slug = bookSlug.trim().toLowerCase();
    final books = await _loadIndex();
    final index = books.indexWhere((book) => book.slug == slug);
    if (index < 0) {
      throw BibleContentNotFoundException(bookSlug, chapter);
    }
    final summary = books[index];
    if (chapter < 1 || chapter > summary.chapterCount) {
      throw BibleContentNotFoundException(bookSlug, chapter);
    }

    final book = await _loadBook(slug);
    if (chapter > book.chapters.length) {
      throw BibleChunkMalformedException(
        bookAssetPath(slug),
        'chapters must be contiguous and start at 1',
      );
    }
    return book.chapters[chapter - 1];
  }

  Future<List<BibleBookSummary>> _loadIndex() {
    return _indexFuture ??= _decodeIndex().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      _indexFuture = null;
      return Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<List<BibleBookSummary>> _decodeIndex() async {
    final assetPath = indexAssetPath;
    try {
      final raw = await _bundle.loadString(assetPath, cache: false);
      final json = jsonDecode(raw);
      final booksRaw = (json as Map<String, dynamic>)['books'] as List;
      return List<BibleBookSummary>.unmodifiable(
        booksRaw.map(
          (book) => BibleBookSummary.fromJson(book as Map<String, dynamic>),
        ),
      );
    } on FormatException catch (error) {
      throw BibleChunkMalformedException(assetPath, error.message);
    } on TypeError catch (error) {
      throw BibleChunkMalformedException(assetPath, error.toString());
    }
  }

  Future<BibleBook> _loadBook(String slug) async {
    final cached = _parsedBooks[slug];
    if (cached != null) {
      _touchBookCache(slug, cached);
      return cached;
    }

    final inFlight = _inFlightBooks[slug];
    if (inFlight != null) {
      return inFlight;
    }

    final load = _decodeBook(slug);
    _inFlightBooks[slug] = load;
    try {
      final book = await load;
      _rememberBook(slug, book);
      return book;
    } finally {
      _inFlightBooks.remove(slug);
    }
  }

  Future<BibleBook> _decodeBook(String slug) async {
    final assetPath = bookAssetPath(slug);
    final String raw;
    try {
      raw = await _bundle.loadString(assetPath, cache: false);
    } catch (error) {
      throw BibleChunkMissingException(assetPath);
    }
    try {
      final book = BibleBook.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      _requireContiguousChapters(book, assetPath);
      return book;
    } on BibleChunkMalformedException {
      rethrow;
    } on FormatException catch (error) {
      throw BibleChunkMalformedException(assetPath, error.message);
    } on TypeError catch (error) {
      throw BibleChunkMalformedException(assetPath, error.toString());
    }
  }

  void _requireContiguousChapters(BibleBook book, String assetPath) {
    for (var i = 0; i < book.chapters.length; i++) {
      if (book.chapters[i].number != i + 1) {
        throw BibleChunkMalformedException(
          assetPath,
          'chapters must be contiguous and start at 1',
        );
      }
    }
  }

  void _touchBookCache(String slug, BibleBook book) {
    _parsedBooks.remove(slug);
    _parsedBooks[slug] = book;
  }

  void _rememberBook(String slug, BibleBook book) {
    _parsedBooks[slug] = book;
    while (_parsedBooks.length > parsedBookCacheLimit &&
        _parsedBooks.isNotEmpty) {
      _parsedBooks.remove(_parsedBooks.keys.first);
    }
  }
}
