import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/story_service.dart';
import 'package:kindling/features/big_story/providers/story_provider.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';

/// The bundled assets read straight from disk, so a widget test gets them
/// without real async work. [replace] swaps a file's text; a null entry makes
/// that file missing.
class FileAssetBundle extends CachingAssetBundle {
  FileAssetBundle({this.replace = const {}});

  final Map<String, String?> replace;

  @override
  Future<ByteData> load(String key) =>
      throw UnsupportedError('load($key): only loadString is read');

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    if (replace.containsKey(key) && replace[key] == null) {
      return Future.error(FlutterError('Unable to load asset: "$key".'));
    }
    return SynchronousFuture(replace[key] ?? File(key).readAsStringSync());
  }
}

/// How many stories are live, so tests still hold when one is added.
final liveStoryCount =
    (jsonDecode(File('assets/content/big_story/index.json').readAsStringSync())
            as Map<String, dynamic>)['stories']
        .length;

/// The bundled story files, for a test that fakes the Bible itself.
final bundledStoryOverride = storyServiceProvider.overrideWith(
  (ref) => StoryService(bundle: FileAssetBundle()),
);

/// Overrides so story screens read the real bundled content in a widget test.
final bundledContentOverrides = [
  bundledStoryOverride,
  bibleContentServiceProvider.overrideWith(
    (ref) => BibleContentService(bundle: FileAssetBundle()),
  ),
];
