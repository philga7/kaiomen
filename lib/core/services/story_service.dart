import 'dart:convert';

import 'package:flutter/services.dart';

import '../../features/big_story/models/story.dart';

class StoryNotFoundException implements Exception {
  const StoryNotFoundException(this.id);

  final int id;

  @override
  String toString() => 'StoryNotFoundException: $id';
}

class StoryAssetMissingException implements Exception {
  StoryAssetMissingException(this.assetPath);

  final String assetPath;

  @override
  String toString() => 'StoryAssetMissingException: $assetPath';
}

class StoryAssetMalformedException implements Exception {
  StoryAssetMalformedException(this.assetPath, this.reason);

  final String assetPath;
  final String reason;

  @override
  String toString() => 'StoryAssetMalformedException: $assetPath ($reason)';
}

/// The bundled Big Story: the list of live stories, and each story's file.
class StoryService {
  StoryService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String indexAssetPath = 'assets/content/big_story/index.json';

  static String storyAssetPath(int id) =>
      'assets/content/big_story/${id.toString().padLeft(3, '0')}.json';

  final AssetBundle _bundle;

  Future<List<StorySummary>>? _catalogFuture;

  /// The live stories, in reading order.
  Future<List<StorySummary>> loadCatalog() {
    return _catalogFuture ??= _decodeCatalog().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      _catalogFuture = null;
      return Error.throwWithStackTrace(error, stackTrace);
    });
  }

  /// Throws [StoryNotFoundException] for a story the catalog does not list.
  Future<Story> loadStory(int id) async {
    final catalog = await loadCatalog();
    if (!catalog.any((story) => story.id == id)) {
      throw StoryNotFoundException(id);
    }
    return _decode(storyAssetPath(id), Story.fromJson);
  }

  Future<List<StorySummary>> _decodeCatalog() {
    return _decode(
      indexAssetPath,
      (json) => List<StorySummary>.unmodifiable(
        (json['stories'] as List).map(
          (story) => StorySummary.fromJson(story as Map<String, dynamic>),
        ),
      ),
    );
  }

  Future<T> _decode<T>(
    String assetPath,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final String raw;
    try {
      raw = await _bundle.loadString(assetPath, cache: false);
    } catch (error) {
      throw StoryAssetMissingException(assetPath);
    }
    try {
      return fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on FormatException catch (error) {
      throw StoryAssetMalformedException(assetPath, error.message);
    } on TypeError catch (error) {
      throw StoryAssetMalformedException(assetPath, error.toString());
    }
  }
}
