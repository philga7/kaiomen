import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/story_service.dart';
import 'package:kindling/core/widgets/ledger/now_box.dart';
import 'package:kindling/features/big_story/data/sample_story.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/providers/story_provider.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/shared/widgets/passage_text.dart';
import 'package:kindling/shared/widgets/reader_chrome.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

const _storyPath = 'assets/content/big_story/001.json';

Map<String, dynamic> _storyJson() =>
    jsonDecode(File(_storyPath).readAsStringSync()) as Map<String, dynamic>;

/// Verse text of [chapter] in the bundled WEB book [slug], by verse number.
Map<int, String> _bundledChapter(String slug, int chapter) {
  final book =
      jsonDecode(
            File(
              'assets/content/discipline/books/$slug.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final entry = (book['chapters'] as List)
      .cast<Map<String, dynamic>>()
      .singleWhere((c) => c['number'] == chapter);
  return {
    for (final verse in (entry['verses'] as List).cast<Map<String, dynamic>>())
      verse['number'] as int: verse['text'] as String,
  };
}

/// Holds the story file back until [release] completes.
class _SlowStoryBundle extends FileAssetBundle {
  final release = Completer<void>();

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == _storyPath) await release.future;
    return super.loadString(key, cache: cache);
  }
}

class _Analytics implements AnalyticsService {
  final events = <String>[];

  @override
  void storyStarted({required int storyId, required String storyTitle}) =>
      events.add('started $storyId $storyTitle');

  @override
  void storyCompleted({required int storyId, required int quizScore}) =>
      events.add('completed $storyId $quizScore');

  // Other events, such as the streak's, are not under test.
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late InMemoryLocalStore store;
  late _Analytics analytics;

  setUp(() {
    store = InMemoryLocalStore();
    analytics = _Analytics();
  });

  Future<GoRouter> pump(
    WidgetTester tester,
    String location, {
    FileAssetBundle? bundle,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(390, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final assets = bundle ?? FileAssetBundle();
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
        GoRoute(path: '/quiz/:id', builder: (_, _) => const QuizScreen()),
        GoRoute(
          path: '/completion/:id',
          builder: (_, _) => const CompletionScreen(),
        ),
        GoRoute(path: '/home', builder: (_, _) => const Text('home')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStoreServiceProvider.overrideWithValue(store),
          analyticsServiceProvider.overrideWithValue(analytics),
          storyServiceProvider.overrideWith(
            (ref) => StoryService(bundle: assets),
          ),
          bibleContentServiceProvider.overrideWith(
            (ref) => BibleContentService(bundle: assets),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return router;
  }

  List<(int, String)> shownVerses(WidgetTester tester) => [
    for (final passage in tester.widgetList<PassageText>(
      find.byType(PassageText),
    ))
      (passage.verseNumber, passage.text),
  ];

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> takeQuiz(WidgetTester tester) async {
    await tap(tester, 'The Spirit, like a dove');
    await tap(tester, 'Next question');
    await tap(tester, 'Left their nets and followed him');
    await tap(tester, 'Finish quiz');
  }

  testWidgets('the reader shows the story file and the exact WEB verses', (
    tester,
  ) async {
    await pump(tester, '/story/1');
    final json = _storyJson();
    final mark1 = _bundledChapter('mark', 1);

    expect(find.text('The Arrival'), findsOneWidget);
    expect(find.text('MARK 1:1–20'), findsOneWidget);
    expect(
      find.textContaining(
        '20 VERSES · ~5 MIN · STORY 1 OF $liveStoryCount · PART 1: THE PROTAGONIST',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<NowBox>(find.byType(NowBox)).text,
      json['context_card'],
    );
    expect(shownVerses(tester), [for (var n = 1; n <= 20; n++) (n, mark1[n]!)]);
    expect(find.text('WHAT JUST HAPPENED?'), findsOneWidget);
    expect(find.text(json['summary'] as String), findsOneWidget);
    expect(find.text(json['bridge'] as String), findsOneWidget);
    expect(find.text(AppStrings.takeQuiz), findsOneWidget);
    expect(analytics.events, ['started 1 The Arrival']);
  });

  testWidgets('a second passage gets its own heading', (tester) async {
    final json = _storyJson()
      ..['passages'] = [
        {'book': 'mark', 'start': '1:44', 'end': '2:2'},
        {'book': 'genesis', 'start': '1:1', 'end': '1:2'},
      ];
    await pump(
      tester,
      '/story/1',
      bundle: FileAssetBundle(replace: {_storyPath: jsonEncode(json)}),
    );
    final mark1 = _bundledChapter('mark', 1);
    final mark2 = _bundledChapter('mark', 2);
    final genesis = _bundledChapter('genesis', 1);

    expect(shownVerses(tester), [
      (44, mark1[44]!),
      (45, mark1[45]!),
      (1, mark2[1]!),
      (2, mark2[2]!),
      (1, genesis[1]!),
      (2, genesis[2]!),
    ]);
    expect(find.text('MARK 1:44–2:2; GENESIS 1:1–2'), findsOneWidget);
    expect(find.text('GENESIS 1:1–2'), findsOneWidget);
  });

  testWidgets('the quiz and Why come from the file', (tester) async {
    await pump(tester, '/quiz/1');

    expect(
      find.text('What came down on Jesus after he was baptized?'),
      findsOneWidget,
    );
    await tap(tester, 'The Spirit, like a dove');
    expect(
      tester.widget<NowBox>(find.byType(NowBox)).text,
      '“he saw the heavens parting and the Spirit descending on him like a '
      'dove” (Mark 1:10)',
    );
  });

  testWidgets('completion shows the real reference', (tester) async {
    await pump(tester, '/completion/1');

    expect(find.text('The Arrival · Mark 1:1–20'), findsOneWidget);
  });

  testWidgets('completion still shows when the reference cannot load', (
    tester,
  ) async {
    await pump(
      tester,
      '/completion/1',
      bundle: FileAssetBundle(
        replace: {'assets/content/discipline/web_bible_index.json': null},
      ),
    );

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(find.text('The Arrival'), findsOneWidget);
    expect(find.text(AppStrings.storyLoadError), findsNothing);
  });

  for (final location in [
    for (final page in ['story', 'quiz', 'completion'])
      for (final id in ['7', '01', 'abc']) '/$page/$id',
  ]) {
    testWidgets('$location is not a live story: couldn\'t load, and nothing '
        'is saved or counted', (tester) async {
      await pump(tester, location);

      expect(find.text(AppStrings.storyLoadError), findsOneWidget);
      expect(find.text(AppStrings.backToHome), findsOneWidget);
      expect(find.byType(PassageText), findsNothing);
      expect(find.byKey(QuizScreen.answerRowKey('A')), findsNothing);
      expect(find.byType(ReaderPrimaryButton), findsNothing);
      expect(find.textContaining('XP'), findsNothing);
      expect(store.readStats().totalXp, 0);
      expect(store.ledger, isEmpty);
      expect(store.readQuizResults().byStory, isEmpty);
      expect(store.readBigStoryProgress().completedStories, isEmpty);
      expect(analytics.events, isEmpty);

      await tap(tester, AppStrings.backToHome);
      expect(find.text('home'), findsOneWidget);
    });
  }

  for (final page in ['story', 'quiz', 'completion']) {
    testWidgets('a missing story file: /$page/1 says it couldn\'t load', (
      tester,
    ) async {
      await pump(
        tester,
        '/$page/1',
        bundle: FileAssetBundle(replace: {_storyPath: null}),
      );

      expect(find.text(AppStrings.storyLoadError), findsOneWidget);
      expect(analytics.events, isEmpty);
    });
  }

  testWidgets('the quiz cannot be answered until its story has loaded, then '
      'pays once', (tester) async {
    final bundle = _SlowStoryBundle();
    await pump(tester, '/quiz/1', bundle: bundle, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(QuizScreen.answerRowKey('A')), findsNothing);
    expect(find.text('Finish quiz'), findsNothing);

    bundle.release.complete();
    await tester.pumpAndSettle();
    await takeQuiz(tester);

    expect(store.readStats().totalXp, 75);
    expect(store.ledger, hasLength(1));
    expect(analytics.events, ['completed 1 2']);
  });

  testWidgets('a story 1 finished before stays finished and a retake pays 0', (
    tester,
  ) async {
    store = InMemoryLocalStore(
      quizResults: const QuizResultRecord(
        byStory: {
          '1': StoryQuizResult(
            correctCount: 2,
            questionCount: 2,
            xpAwarded: 75,
          ),
        },
      ),
      bigStoryProgress: const BigStoryProgress(
        currentStoryIndex: 1,
        completedStories: [0],
        quizScores: {0: 2},
      ),
    );
    await pump(tester, '/quiz/1');
    expect(store.readBigStoryProgress().completedStories, [0]);
    await takeQuiz(tester);

    expect(find.text(AppStrings.retakeAlreadyEarned), findsOneWidget);
    expect(store.readStats().totalXp, 0);
    expect(store.readBigStoryProgress().completedStories, [0]);
  });

  test('Home\'s stand-in for story 1 matches the catalog', () async {
    final catalog = await StoryService(bundle: FileAssetBundle()).loadCatalog();

    expect(sampleStory.id, '${catalog.first.id}');
    expect(sampleStory.title, catalog.first.title);
    expect(sampleStoryMinutes, catalog.first.minutes);
  });
}
