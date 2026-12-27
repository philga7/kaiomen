import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/services/story_service.dart';

const _indexPath = StoryService.indexAssetPath;
final _firstPath = StoryService.storyAssetPath(1);
final _secondPath = StoryService.storyAssetPath(2);

const _passages = [
  {'book': 'mark', 'start': '1:1', 'end': '1:20'},
  {'book': 'mark', 'start': '2:1', 'end': '2:12'},
];

final _indexJson = jsonEncode({
  'stories': [
    for (final id in [1, 2])
      {
        'id': id,
        'title': 'Story $id',
        'part': 1,
        'passages': _passages,
        'minutes': 5,
      },
  ],
});

final _storyJson = jsonEncode({
  'id': 1,
  'title': 'Story 1',
  'part': 1,
  'passages': _passages,
  'context_card': 'Context.',
  'summary': 'Summary.',
  'bridge': 'Bridge.',
  'questions': [
    {
      'question': 'Who?',
      'options': ['A', 'B', 'C', 'D'],
      'correct_index': 2,
      'quote': 'Quote',
      'reference': 'Mark 1:1',
    },
  ],
  'estimated_minutes': 5,
  'sources': ['Note'],
});

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.assets);

  final Map<String, String> assets;
  final List<String> loadKeys = [];

  @override
  Future<ByteData> load(String key) async {
    loadKeys.add(key);
    final value = assets[key];
    if (value == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
  }
}

void main() {
  _FakeBundle bundle([Map<String, String> assets = const {}]) =>
      _FakeBundle({_indexPath: _indexJson, _firstPath: _storyJson, ...assets});

  test('story paths are three digits', () {
    expect(_firstPath, 'assets/content/big_story/001.json');
  });

  test('loads the catalog in order, once, without opening stories', () async {
    final assets = bundle();
    final service = StoryService(bundle: assets);

    final catalog = await service.loadCatalog();
    await service.loadCatalog();

    expect(catalog.map((s) => s.id), [1, 2]);
    expect(catalog.first.title, 'Story 1');
    expect(catalog.first.part, 1);
    expect(catalog.first.minutes, 5);
    expect(catalog.first.passages.last.start, '2:1');
    expect(assets.loadKeys, [_indexPath]);
  });

  test('loads a story', () async {
    final story = await StoryService(bundle: bundle()).loadStory(1);

    expect(story.id, 1);
    expect(story.title, 'Story 1');
    expect(story.part, 1);
    expect(story.passages.map((p) => '${p.book} ${p.start} ${p.end}'), [
      'mark 1:1 1:20',
      'mark 2:1 2:12',
    ]);
    expect(story.contextCard, 'Context.');
    expect(story.summary, 'Summary.');
    expect(story.bridge, 'Bridge.');
    expect(story.estimatedMinutes, 5);
    expect(story.sources, ['Note']);
    final question = story.questions.single;
    expect(question.question, 'Who?');
    expect(question.options, ['A', 'B', 'C', 'D']);
    expect(question.correctIndex, 2);
    expect(question.quote, 'Quote');
    expect(question.reference, 'Mark 1:1');
  });

  test('a story outside the catalog is not found or read', () async {
    final assets = bundle();

    await expectLater(
      StoryService(bundle: assets).loadStory(3),
      throwsA(isA<StoryNotFoundException>()),
    );
    expect(assets.loadKeys, [_indexPath]);
  });

  test('a listed story with no file throws', () async {
    await expectLater(
      StoryService(bundle: bundle()).loadStory(2),
      throwsA(isA<StoryAssetMissingException>()),
    );
  });

  test('a malformed story throws', () async {
    for (final raw in ['{', '{"id": 2}', '[]']) {
      await expectLater(
        StoryService(bundle: bundle({_secondPath: raw})).loadStory(2),
        throwsA(isA<StoryAssetMalformedException>()),
      );
    }
  });

  test('a failed catalog load is tried again', () async {
    final assets = bundle()..assets.remove(_indexPath);
    final service = StoryService(bundle: assets);
    await expectLater(
      service.loadCatalog(),
      throwsA(isA<StoryAssetMissingException>()),
    );

    assets.assets[_indexPath] = '{"stories": 1}';
    await expectLater(
      service.loadCatalog(),
      throwsA(isA<StoryAssetMalformedException>()),
    );

    assets.assets[_indexPath] = _indexJson;
    expect(await service.loadCatalog(), hasLength(2));
  });

  test('every listed story loads from the bundled assets', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final service = StoryService();

    final catalog = await service.loadCatalog();

    expect(catalog, isNotEmpty);
    for (final summary in catalog) {
      expect((await service.loadStory(summary.id)).title, summary.title);
    }
  });
}
