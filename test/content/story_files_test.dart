/// Checks on the Big Story files: the live ones in assets/content/big_story/,
/// which are public on the web, and the drafts in content_drafts/big_story/,
/// which are not bundled.
///
/// Story ids run 1, 2, 3 across both folders: the live stories are 1 to N, and
/// drafts carry on from N + 1. A draft goes live by moving its file and adding
/// its index line.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/big_story/models/story.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';

const _liveDir = 'assets/content/big_story';
const _draftsDir = 'content_drafts/big_story';
const _booksDir = 'assets/content/discipline/books';
const _indexName = 'index.json';

/// The bundled WEB text, one book at a time.
final _books = <String, BibleBook?>{};

BibleBook? _book(String slug) => _books.putIfAbsent(slug, () {
  if (!RegExp(r'^[a-z0-9-]+$').hasMatch(slug)) return null;
  final file = File('$_booksDir/$slug.json');
  if (!file.existsSync()) return null;
  return BibleBook.fromJson(
    jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
  );
});

/// A chapter and verse, ordered as they are read.
typedef _Spot = ({int chapter, int verse});

int _order(_Spot spot) => spot.chapter * 1000 + spot.verse;

_Spot? _spot(String text) {
  final match = RegExp(r'^([1-9]\d*):([1-9]\d*)$').firstMatch(text);
  if (match == null) return null;
  return (chapter: int.parse(match[1]!), verse: int.parse(match[2]!));
}

String? _verseText(BibleBook book, _Spot spot) {
  if (spot.chapter > book.chapterCount) return null;
  for (final verse in book.chapters[spot.chapter - 1].verses) {
    if (verse.number == spot.verse) return verse.text;
  }
  return null;
}

/// Whether [quote] is in [verse] word for word: a match may not start or end
/// part way through a word.
bool _isQuotedFrom(String quote, String verse) {
  if (quote.isEmpty || quote != quote.trim()) return false;
  return RegExp(
    r"(?<![\p{L}\p{N}]|[\p{L}\p{N}]['’-])"
    '${RegExp.escape(quote)}'
    r"(?![\p{L}\p{N}]|['’-][\p{L}\p{N}])",
    unicode: true,
  ).hasMatch(verse);
}

int _wordCount(String text) =>
    text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;

int _sentenceCount(String text) => text
    .split(RegExp(r'(?<=[.!?…]["”’)]*)\s+'))
    .where((sentence) => sentence.trim().isNotEmpty)
    .length;

const _storyFields = {
  'id',
  'title',
  'part',
  'passages',
  'context_card',
  'summary',
  'bridge',
  'questions',
  'estimated_minutes',
  'sources',
};
const _passageFields = {'book', 'start', 'end'};
const _questionFields = {
  'question',
  'options',
  'correct_index',
  'quote',
  'reference',
};

/// Fields a story file may not have. The loader ignores them, so without this
/// a copied `passage_text` would be public and nobody would notice.
List<String> _unknownFields(String name, Map<String, dynamic> json) {
  final errors = <String>[];
  void check(Object? map, Set<String> known) {
    for (final key in (map as Map<String, dynamic>).keys) {
      if (!known.contains(key)) errors.add('[unknown_field] $name: $key');
    }
  }

  check(json, _storyFields);
  for (final passage in json['passages'] as List) {
    check(passage, _passageFields);
  }
  for (final question in json['questions'] as List) {
    check(question, _questionFields);
  }
  return errors;
}

/// The field limits of one story.
List<String> _fieldErrors(String name, Story story) {
  final errors = <String>[];
  void check(String code, bool ok, String problem) {
    if (!ok) errors.add('[$code] $name: $problem');
  }

  void text(String code, String value, int min, int max, [int? maxWords]) {
    final sentences = _sentenceCount(value);
    check(
      code,
      sentences >= min && sentences <= max,
      '$sentences sentences, wants $min to $max',
    );
    if (maxWords != null) {
      final words = _wordCount(value);
      check(code, words <= maxWords, '$words words, wants up to $maxWords');
    }
  }

  check('title', story.title.trim().isNotEmpty, 'title is empty');
  check('part', story.part >= 1 && story.part <= 4, 'part ${story.part}');
  check('passages', story.passages.isNotEmpty, 'no passages');
  text('context_card', story.contextCard, 1, 3, 45);
  text('summary', story.summary, 3, 6, 100);
  text('bridge', story.bridge, 1, 2);
  check(
    'questions',
    story.questions.length == 2,
    '${story.questions.length} questions, wants 2',
  );
  for (final question in story.questions) {
    final options = question.options;
    check('question', question.question.trim().isNotEmpty, 'empty question');
    check(
      'options',
      options.length == 4 && options.every((o) => o.trim().isNotEmpty),
      'wants 4 options with words: $options',
    );
    check(
      'different_options',
      options.map((o) => o.trim().toLowerCase()).toSet().length ==
          options.length,
      'options repeat: $options',
    );
    check(
      'correct_index',
      question.correctIndex >= 0 && question.correctIndex < options.length,
      'correct_index ${question.correctIndex}',
    );
  }
  check(
    'minutes',
    story.estimatedMinutes >= 1 && story.estimatedMinutes <= 10,
    'estimated_minutes ${story.estimatedMinutes}',
  );
  check(
    'sources',
    story.sources.isNotEmpty && story.sources.every((s) => s.trim().isNotEmpty),
    'no sources',
  );
  return errors;
}

/// Passages and quotes against the bundled WEB text.
List<String> _textErrors(String name, Story story) {
  final errors = <String>[];
  final ranges = <({BibleBook book, _Spot start, _Spot end})>[];
  for (final passage in story.passages) {
    final book = _book(passage.book);
    final start = _spot(passage.start);
    final end = _spot(passage.end);
    if (book == null ||
        start == null ||
        end == null ||
        _order(start) > _order(end) ||
        _verseText(book, start) == null ||
        _verseText(book, end) == null) {
      errors.add(
        '[passage] $name: ${passage.book} ${passage.start} to '
        '${passage.end} is not in the bundled text',
      );
      continue;
    }
    ranges.add((book: book, start: start, end: end));
  }
  // Quotes can only be placed once every passage is readable.
  if (errors.isNotEmpty) return errors;

  for (final question in story.questions) {
    final reference = question.reference;
    final split = reference.lastIndexOf(' ');
    final spot = _spot(reference.substring(split + 1));
    final bookName = split < 0 ? '' : reference.substring(0, split);
    final cited = ranges.where(
      (range) =>
          spot != null &&
          range.book.name == bookName &&
          _order(spot) >= _order(range.start) &&
          _order(spot) <= _order(range.end),
    );
    if (cited.isEmpty) {
      errors.add('[reference] $name: $reference is not inside the passages');
      continue;
    }
    final verse = _verseText(cited.first.book, spot!);
    if (verse == null || !_isQuotedFrom(question.quote, verse)) {
      errors.add('[quote] $name: not word for word in $reference');
    }
  }
  return errors;
}

/// Every problem with the story files in [live] and [drafts].
List<String> storyFileErrors(Directory live, Directory drafts) {
  final errors = <String>[];

  Map<int, Story> read(Directory dir) {
    final stories = <int, Story>{};
    if (!dir.existsSync()) return stories;
    final entries = dir.listSync()..sort((a, b) => a.path.compareTo(b.path));
    for (final entry in entries) {
      final name = entry.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      // Any other hidden file would be published with the folder.
      if (name == '.gitkeep') continue;
      if (dir.path == live.path && name == _indexName) continue;
      if (entry is! File || !RegExp(r'^\d{3}\.json$').hasMatch(name)) {
        errors.add('[file] $name: only NNN.json story files belong here');
        continue;
      }
      final Map<String, dynamic> json;
      final Story story;
      try {
        json = jsonDecode(entry.readAsStringSync()) as Map<String, dynamic>;
        story = Story.fromJson(json);
      } on FormatException catch (error) {
        errors.add('[shape] $name: ${error.message}');
        continue;
      } on TypeError catch (error) {
        errors.add('[shape] $name: $error');
        continue;
      }
      if (name != '${story.id.toString().padLeft(3, '0')}.json') {
        errors.add('[name] $name: holds id ${story.id}');
      }
      errors
        ..addAll(_unknownFields(name, json))
        ..addAll(_fieldErrors(name, story))
        ..addAll(_textErrors(name, story));
      if (stories.containsKey(story.id)) {
        errors.add('[ids] $name: id ${story.id} is used twice');
      }
      stories[story.id] = story;
    }
    return stories;
  }

  final published = read(live);
  final drafted = read(drafts);

  final liveIds = published.keys.toList()..sort();
  final draftIds = drafted.keys.toList()..sort();
  final ids = [...liveIds, ...draftIds];
  for (var i = 0; i < ids.length; i++) {
    if (ids[i] != i + 1) {
      errors.add(
        '[ids] live $liveIds then drafts $draftIds should run 1, 2, 3',
      );
      break;
    }
  }

  final index = File('${live.path}/$_indexName');
  final expected = {
    'stories': [
      for (final id in liveIds)
        {
          'id': id,
          'title': published[id]!.title,
          'part': published[id]!.part,
          'passages': [
            for (final p in published[id]!.passages)
              {'book': p.book, 'start': p.start, 'end': p.end},
          ],
          'minutes': published[id]!.estimatedMinutes,
        },
    ],
  };
  Object? listed;
  try {
    listed = jsonDecode(index.readAsStringSync());
  } on FileSystemException {
    listed = null;
  } on FormatException {
    listed = null;
  }
  // A file that could not be read has nothing to compare its line with.
  final unread = errors.any((error) => error.startsWith('[shape]'));
  if (!unread && !equals(expected).matches(listed, {})) {
    errors.add('[index] $_indexName does not match the live story files');
  }
  return errors;
}

/// How many right answers sit in each of the four places, over every story file
/// in [dirs].
List<int> rightAnswerPlaces(List<Directory> dirs) {
  final places = List.filled(4, 0);
  for (final dir in dirs.where((dir) => dir.existsSync())) {
    for (final file in dir.listSync().whereType<File>()) {
      if (!RegExp(r'^\d{3}\.json$').hasMatch(file.uri.pathSegments.last)) {
        continue;
      }
      final story = Story.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      );
      for (final question in story.questions) {
        // An impossible index is reported by storyFileErrors, not here.
        final place = question.correctIndex;
        if (place >= 0 && place < places.length) places[place]++;
      }
    }
  }
  return places;
}

/// Whether no place holds the right answer much more often than another, so a
/// reader can't score by always tapping the same one.
bool isSpread(List<int> places) => places.reduce(max) - places.reduce(min) <= 2;

/// Lines of [pubspec] that would put drafts into the web build.
List<String> draftAssetLines(String pubspec) => [
  for (final line in const LineSplitter().convert(pubspec))
    if (!line.trimLeft().startsWith('#') && line.contains('content_drafts'))
      line,
];

Map<String, dynamic> _story(int id) => {
  'id': id,
  'title': 'Story $id',
  'part': 1,
  'passages': [
    {'book': 'mark', 'start': '1:1', 'end': '1:20'},
  ],
  'context_card': 'One sentence. Two sentences.',
  'summary': 'One. Two. Three.',
  'bridge': 'One.',
  'questions': [
    for (var i = 0; i < 2; i++)
      {
        'question': 'What did they do?',
        'options': ['A', 'B', 'C', 'D'],
        'correct_index': 0,
        'quote': 'Immediately they left their nets, and followed him.',
        'reference': 'Mark 1:18',
      },
  ],
  'estimated_minutes': 5,
  'sources': ['A commentary note'],
};

Map<String, dynamic> _indexEntry(Map<String, dynamic> story) => {
  'id': story['id'],
  'title': story['title'],
  'part': story['part'],
  'passages': [
    for (final passage in (story['passages'] as List).cast<Map>())
      {for (final field in _passageFields) field: passage[field]},
  ],
  'minutes': story['estimated_minutes'],
};

void main() {
  test('the story files pass every check', () {
    expect(
      storyFileErrors(Directory(_liveDir), Directory(_draftsDir)),
      isEmpty,
    );
    expect(File('$_liveDir/001.json').existsSync(), isTrue);
  });

  test('the right answers are spread over the four places', () {
    final places = rightAnswerPlaces([
      Directory(_liveDir),
      Directory(_draftsDir),
    ]);
    expect(isSpread(places), isTrue, reason: 'right answers by place: $places');
  });

  test('drafts are not in the web build', () {
    expect(draftAssetLines(File('pubspec.yaml').readAsStringSync()), isEmpty);
  });

  test('a drafts folder in pubspec assets is caught', () {
    expect(
      draftAssetLines('flutter:\n  assets:\n    - content_drafts/big_story/\n'),
      hasLength(1),
    );
  });

  group('checks on fixtures', () {
    late Directory root;
    late Directory live;
    late Directory drafts;

    setUp(() {
      root = Directory.systemTemp.createTempSync('story_files_test');
      live = Directory('${root.path}/live')..createSync();
      drafts = Directory('${root.path}/drafts');
    });

    tearDown(() => root.deleteSync(recursive: true));

    void write(Directory dir, Map<String, dynamic> story, {String? name}) {
      dir.createSync();
      final file = name ?? '${story['id'].toString().padLeft(3, '0')}.json';
      File('${dir.path}/$file').writeAsStringSync(jsonEncode(story));
    }

    void writeIndex(List<Map<String, dynamic>> stories) {
      File('${live.path}/$_indexName').writeAsStringSync(
        jsonEncode({'stories': stories.map(_indexEntry).toList()}),
      );
    }

    /// One live story, changed by [change], with a matching index.
    List<String> errorsFor(void Function(Map<String, dynamic> story) change) {
      final story = _story(1);
      change(story);
      write(live, story, name: '001.json');
      writeIndex([story]);
      return storyFileErrors(live, drafts);
    }

    Matcher only(String code) =>
        allOf(isNotEmpty, everyElement(startsWith('[$code]')));

    Map<String, dynamic> question(Map<String, dynamic> story, [int at = 0]) =>
        (story['questions'] as List)[at] as Map<String, dynamic>;

    test('a good story passes with no drafts folder', () {
      expect(errorsFor((_) {}), isEmpty);
    });

    test('a good story passes with an empty drafts folder', () {
      drafts.createSync();
      expect(errorsFor((_) {}), isEmpty);
    });

    test('drafts carry on from the last live story', () {
      write(drafts, _story(2));
      write(drafts, _story(3));
      expect(errorsFor((_) {}), isEmpty);
    });

    test('a passage may cross chapters and a story may have two', () {
      expect(
        errorsFor((story) {
          story['passages'] = [
            {'book': 'genesis', 'start': '1:1', 'end': '2:3'},
            {'book': 'mark', 'start': '1:14', 'end': '2:2'},
          ];
        }),
        isEmpty,
      );
    });

    test('right answers are counted by place in both folders', () {
      write(live, _story(1));
      writeIndex([_story(1)]);
      final draft = _story(2);
      question(draft, 1)['correct_index'] = 3;
      write(drafts, draft);
      expect(rightAnswerPlaces([live, drafts]), [3, 0, 0, 1]);
    });

    test('right answers that favor one place are not spread', () {
      expect(isSpread([3, 0, 0, 1]), isFalse);
      expect(isSpread([3, 2, 3, 2]), isTrue);
      expect(isSpread([3, 1, 3, 1]), isTrue);
    });

    final broken = <String, (String, void Function(Map<String, dynamic>))>{
      'a verse copied into the story': (
        'unknown_field',
        (s) => s['passage_text'] = 'Words from a verse',
      ),
      'a verse copied into a passage': (
        'unknown_field',
        (s) => ((s['passages'] as List).first as Map)['text'] = 'Words',
      ),
      'an unknown field in a question': (
        'unknown_field',
        (s) => question(s, 1)['explanation'] = 'Words',
      ),
      'a missing field': ('shape', (s) => s.remove('bridge')),
      'a wrong type': ('shape', (s) => s['part'] = '1'),
      'an empty title': ('title', (s) => s['title'] = ' '),
      'part 0': ('part', (s) => s['part'] = 0),
      'part 5': ('part', (s) => s['part'] = 5),
      'no context card': ('context_card', (s) => s['context_card'] = ''),
      'a 4 sentence context card': (
        'context_card',
        (s) => s['context_card'] = 'A. B? C! D.',
      ),
      'a 46 word context card': (
        'context_card',
        (s) => s['context_card'] = '${'word ' * 45}word.',
      ),
      'a 2 sentence summary': ('summary', (s) => s['summary'] = 'A. B.'),
      'a 7 sentence summary': (
        'summary',
        (s) => s['summary'] = 'A. B. C. D. E. F. “G.”',
      ),
      'a 101 word summary': (
        'summary',
        (s) => s['summary'] = 'A. B. ${'word ' * 98}word.',
      ),
      'no bridge': ('bridge', (s) => s['bridge'] = ''),
      'a 3 sentence bridge': ('bridge', (s) => s['bridge'] = 'A. B. C.'),
      'one question': (
        'questions',
        (s) => (s['questions'] as List).removeLast(),
      ),
      'an empty question': ('question', (s) => question(s)['question'] = ''),
      'three options': (
        'options',
        (s) => question(s)['options'] = ['A', 'B', 'C'],
      ),
      'an empty option': (
        'options',
        (s) => question(s)['options'] = ['A', 'B', 'C', ''],
      ),
      'a second question with three options': (
        'options',
        (s) => question(s, 1)['options'] = ['A', 'B', 'C'],
      ),
      'a repeated option': (
        'different_options',
        (s) => question(s)['options'] = ['A', 'B', 'C', 'a '],
      ),
      'correct_index -1': (
        'correct_index',
        (s) => question(s)['correct_index'] = -1,
      ),
      'correct_index 4': (
        'correct_index',
        (s) => question(s)['correct_index'] = 4,
      ),
      '0 minutes': ('minutes', (s) => s['estimated_minutes'] = 0),
      '11 minutes': ('minutes', (s) => s['estimated_minutes'] = 11),
      'no sources': ('sources', (s) => s['sources'] = <String>[]),
      'a blank source': ('sources', (s) => s['sources'] = [' ']),
      'an unknown book': (
        'passage',
        (s) => s['passages'] = [
          {'book': 'marc', 'start': '1:1', 'end': '1:20'},
        ],
      ),
      'a verse past the end of the chapter': (
        'passage',
        (s) => s['passages'] = [
          {'book': 'mark', 'start': '1:1', 'end': '1:99'},
        ],
      ),
      'a passage that starts past the end of a chapter': (
        'passage',
        (s) => s['passages'] = [
          {'book': 'mark', 'start': '1:99', 'end': '2:2'},
        ],
      ),
      'a chapter past the end of the book': (
        'passage',
        (s) => s['passages'] = [
          {'book': 'mark', 'start': '1:1', 'end': '17:1'},
        ],
      ),
      'a passage that ends before it starts': (
        'passage',
        (s) => s['passages'] = [
          {'book': 'mark', 'start': '1:20', 'end': '1:1'},
        ],
      ),
      'no passages': (
        'passages',
        (s) {
          s['passages'] = <Object>[];
          s['questions'] = <Object>[];
        },
      ),
      'a quote with a changed word': (
        'quote',
        (s) => question(s)['quote'] = 'At once they left their nets',
      ),
      'a quote that cuts a word short': (
        'quote',
        (s) => question(s)['quote'] = 'they left their net',
      ),
      'a quote that starts mid-word': (
        'quote',
        (s) => question(s)['quote'] = 'mmediately they left their nets',
      ),
      'a second question with a wrong quote': (
        'quote',
        (s) => question(s, 1)['quote'] = 'At once they left their nets',
      ),
      'an empty quote': ('quote', (s) => question(s)['quote'] = ''),
      'a quote from another verse': (
        'quote',
        (s) => question(s)['reference'] = 'Mark 1:17',
      ),
      'a verse before the passages': (
        'reference',
        (s) {
          s['passages'] = [
            {'book': 'mark', 'start': '1:14', 'end': '1:20'},
          ];
          question(s)
            ..['reference'] = 'Mark 1:10'
            ..['quote'] = 'the Spirit descending on him like a dove';
        },
      ),
      'a verse after the passages': (
        'reference',
        (s) => question(s)['reference'] = 'Mark 1:21',
      ),
      'a reference to another book': (
        'reference',
        (s) => question(s)['reference'] = 'Luke 1:18',
      ),
      'a reference with no verse': (
        'reference',
        (s) => question(s)['reference'] = 'Mark',
      ),
    };

    for (final MapEntry(key: label, value: (code, change)) in broken.entries) {
      test('$label fails', () {
        // "no passages" also drops the questions, which have nowhere to cite.
        final errors = errorsFor(change);
        expect(errors, contains(startsWith('[$code]')));
        if (label != 'no passages') expect(errors, only(code));
      });
    }

    test('a file that is not JSON fails', () {
      writeIndex([]);
      File('${live.path}/001.json').writeAsStringSync('{');
      expect(storyFileErrors(live, drafts), only('shape'));
    });

    test('a file that is not a story file fails', () {
      write(live, _story(1));
      write(live, _story(2), name: 'story_two.json');
      writeIndex([_story(1)]);
      expect(storyFileErrors(live, drafts), only('file'));
    });

    test('a hidden file fails, except .gitkeep', () {
      write(live, _story(1));
      writeIndex([_story(1)]);
      File('${live.path}/.gitkeep').createSync();
      expect(storyFileErrors(live, drafts), isEmpty);
      write(live, _story(2), name: '.002.json');
      expect(storyFileErrors(live, drafts), only('file'));
    });

    test('drafts are checked like live stories', () {
      write(drafts, _story(2)..['part'] = 9);
      expect(errorsFor((_) {}), only('part'));
    });

    test('a file name that is not its id fails', () {
      write(live, _story(1), name: '002.json');
      writeIndex([_story(1)]);
      expect(storyFileErrors(live, drafts), only('name'));
    });

    test('a gap in the live ids fails', () {
      write(live, _story(1));
      write(live, _story(3));
      writeIndex([_story(1), _story(3)]);
      expect(storyFileErrors(live, drafts), only('ids'));
    });

    test('a gap before the drafts fails', () {
      write(drafts, _story(3));
      expect(errorsFor((_) {}), only('ids'));
    });

    test('a draft that repeats a live id fails', () {
      write(drafts, _story(1));
      expect(errorsFor((_) {}), only('ids'));
    });

    test('a missing index fails', () {
      write(live, _story(1));
      expect(storyFileErrors(live, drafts), only('index'));
    });

    test('an index that lists a draft fails', () {
      write(live, _story(1));
      write(drafts, _story(2));
      writeIndex([_story(1), _story(2)]);
      expect(storyFileErrors(live, drafts), only('index'));
    });

    test('an index out of order fails', () {
      write(live, _story(1));
      write(live, _story(2));
      writeIndex([_story(2), _story(1)]);
      expect(storyFileErrors(live, drafts), only('index'));
    });

    for (final entry in <String, Object>{
      'title': 'Another',
      'part': 2,
      'passages': <Object>[],
      'minutes': 6,
    }.entries) {
      test('an index with another ${entry.key} fails', () {
        write(live, _story(1));
        File('${live.path}/$_indexName').writeAsStringSync(
          jsonEncode({
            'stories': [_indexEntry(_story(1))..[entry.key] = entry.value],
          }),
        );
        expect(storyFileErrors(live, drafts), only('index'));
      });
    }
  });
}
