import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/discipline/models/bible_text.dart';

class BibleContentNotFoundException implements Exception {
  const BibleContentNotFoundException(this.bookSlug, this.chapter);

  final String bookSlug;
  final int chapter;

  @override
  String toString() => 'BibleContentNotFoundException: $bookSlug $chapter';
}

BibleText _decodeBibleText(String raw) =>
    BibleText.fromJson(jsonDecode(raw) as Map<String, dynamic>);

class BibleContentService {
  BibleContentService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String webBibleAssetPath =
      'assets/content/discipline/web_bible.json';

  final AssetBundle _bundle;
  Future<BibleText>? _bibleText;

  Future<List<BibleBook>> loadBooks() async => (await _load()).books;

  /// Throws [BibleContentNotFoundException] for an unknown book or chapter.
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    final text = await _load();
    final match = text.chapter(bookSlug, chapter);
    if (match == null) {
      throw BibleContentNotFoundException(bookSlug, chapter);
    }
    return match;
  }

  Future<BibleText> _load() =>
      _bibleText ??= _decode().catchError(_clearMemoAndRethrow);

  Never _clearMemoAndRethrow(Object error, StackTrace stackTrace) {
    _bibleText = null;
    Error.throwWithStackTrace(error, stackTrace);
  }

  Future<BibleText> _decode() async {
    final raw = await _bundle.loadString(webBibleAssetPath, cache: false);
    return compute(_decodeBibleText, raw);
  }
}
