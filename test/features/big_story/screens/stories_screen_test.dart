import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/story_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/widgets/ledger/ledger_panel.dart';
import 'package:kindling/core/widgets/ledger/ledger_row.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/providers/story_provider.dart';
import 'package:kindling/features/big_story/screens/stories_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

const _indexPath = StoryService.indexAssetPath;

/// Stories titled "Tale N", one per entry of [parts], which gives its part.
FileAssetBundle _catalog(List<int> parts) => FileAssetBundle(
  replace: {
    _indexPath: jsonEncode({
      'stories': [
        for (final (i, part) in parts.indexed)
          {
            'id': i + 1,
            'title': 'Tale ${i + 1}',
            'part': part,
            'passages': [
              {'book': 'mark', 'start': '1:1', 'end': '1:20'},
            ],
            'minutes': 5,
          },
      ],
    }),
  },
);

/// Holds the story list back until [release] completes, then fails once.
class _SlowThenFails extends FileAssetBundle {
  _SlowThenFails(FileAssetBundle source) : super(replace: source.replace);

  final release = Completer<void>();
  bool _failed = false;

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == _indexPath && !_failed) {
      await release.future;
      _failed = true;
      throw StateError('offline');
    }
    return super.loadString(key, cache: cache);
  }
}

/// Finished story indexes and their quiz scores; null when none was saved.
InMemoryLocalStore _store(Map<int, int?> scoresByIndex) => InMemoryLocalStore(
  settings: const UserSettings(onboardingComplete: true),
  bigStoryProgress: BigStoryProgress(
    currentStoryIndex: scoresByIndex.length,
    completedStories: scoresByIndex.keys.toList(),
    quizScores: {
      for (final MapEntry(:key, :value) in scoresByIndex.entries) key: ?value,
    },
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<GoRouter> pump(
    WidgetTester tester, {
    String location = '/stories',
    Map<int, int?> finished = const {},
    FileAssetBundle? bundle,
    Size size = const Size(390, 3000),
    double textScale = 1,
    ThemeData? theme,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/stories', builder: (_, _) => const StoriesScreen()),
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localStoreServiceProvider.overrideWithValue(_store(finished)),
          isGuestUserProvider.overrideWithValue(false),
          storyServiceProvider.overrideWith(
            (ref) => StoryService(bundle: bundle ?? FileAssetBundle()),
          ),
          bibleContentServiceProvider.overrideWith(
            (ref) => BibleContentService(bundle: FileAssetBundle()),
          ),
        ],
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    settle ? await tester.pumpAndSettle() : await tester.pump();
    return router;
  }

  Finder row(int story) => find.byKey(StoriesScreen.rowKey(story));
  Finder inRow(int story, Finder matching) =>
      find.descendant(of: row(story), matching: matching);

  testWidgets('opens from the Big Story row on Home, and Back returns', (
    tester,
  ) async {
    await pump(tester, location: '/home');

    await tester.tap(find.text(AppStrings.homeAllStories));
    await tester.pumpAndSettle();
    expect(find.byType(StoriesScreen), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await tester.pumpAndSettle();
    expect(find.byType(StoriesScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('opened by its address, Back goes Home', (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('lists every live story under its part, in order', (
    tester,
  ) async {
    await pump(tester, bundle: _catalog([1, 1, 2]));

    final tops = [
      for (final finder in [
        find.text('PART 1: THE PROTAGONIST'),
        find.text('Tale 1'),
        find.text('Tale 2'),
        find.text('PART 2: THE BEGINNING'),
        find.text('Tale 3'),
      ])
        tester.getTopLeft(finder).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.byType(LedgerPanel), findsNWidgets(2));
    expect(find.textContaining('PART 3'), findsNothing);
  });

  testWidgets('finished, current and locked look different', (tester) async {
    await pump(tester, finished: {0: 1}, bundle: _catalog([1, 1, 1]));

    expect(inRow(1, find.byIcon(Icons.check_circle)), findsOneWidget);
    expect(inRow(1, find.text('Story 1 · 5 min · Quiz 1 of 2')), findsOne);
    expect(inRow(2, find.byIcon(Icons.play_circle)), findsOneWidget);
    expect(inRow(2, find.text('Story 2 · 5 min')), findsOneWidget);
    expect(inRow(3, find.byIcon(Icons.lock)), findsOneWidget);
    for (final (story, highlighted) in [(1, false), (2, true), (3, false)]) {
      expect(
        tester.widget<LedgerRow>(inRow(story, find.byType(LedgerRow))),
        isA<LedgerRow>().having((r) => r.highlighted, 'lit', highlighted),
      );
    }
  });

  testWidgets('a finished story with no saved score shows no score', (
    tester,
  ) async {
    await pump(tester, finished: {0: null}, bundle: _catalog([1]));

    expect(inRow(1, find.byIcon(Icons.check_circle)), findsOneWidget);
    expect(find.text('Story 1 · 5 min'), findsOneWidget);
  });

  testWidgets('a finished story opens again, and Back returns to the list', (
    tester,
  ) async {
    await pump(tester, finished: {0: 2});

    await tester.tap(row(1));
    await tester.pumpAndSettle();
    expect(find.byType(StoryReaderScreen), findsOneWidget);
    expect(find.text('The Arrival'), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await tester.pumpAndSettle();
    expect(find.byType(StoriesScreen), findsOneWidget);
  });

  testWidgets('the current story opens; a locked one does nothing', (
    tester,
  ) async {
    await pump(tester, finished: {0: 2});

    await tester.tap(row(3), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(StoryReaderScreen), findsNothing);

    await tester.tap(row(2));
    await tester.pumpAndSettle();
    expect(find.byType(StoryReaderScreen), findsOneWidget);
    expect(find.text('Power to Forgive'), findsOneWidget);
  });

  testWidgets('all finished: nothing is highlighted or locked', (tester) async {
    await pump(tester, finished: {0: 2, 1: 2}, bundle: _catalog([1, 2]));

    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
    expect(find.byKey(LedgerRow.highlightBarKey), findsNothing);
    expect(find.byIcon(Icons.lock), findsNothing);
  });

  testWidgets('a story open but not current has no padlock', (tester) async {
    // Progress merged from two devices can skip a story: 1 and 3 finished.
    await pump(
      tester,
      finished: {0: 2, 2: 2},
      bundle: _catalog([1, 1, 1, 1, 1]),
    );

    expect(find.byKey(LedgerRow.highlightBarKey), findsOneWidget);
    expect(inRow(2, find.byKey(LedgerRow.highlightBarKey)), findsOneWidget);
    expect(inRow(4, find.byIcon(Icons.lock)), findsNothing);
    expect(inRow(5, find.byIcon(Icons.lock)), findsOneWidget);
  });

  testWidgets('screen readers hear each story with where it stands', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, finished: {0: 2}, bundle: _catalog([1, 1, 1]));

    expect(
      tester.getSemantics(row(1)),
      isSemantics(
        label: 'Story 1, Tale 1, finished, 5 min, Quiz 2 of 2',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(row(2)),
      isSemantics(
        label: 'Story 2, Tale 2, up next, 5 min',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(row(3)),
      isSemantics(label: 'Story 3, Tale 3, locked, 5 min', hasTapAction: false),
    );
    expect(
      tester.getSemantics(find.text('PART 1: THE PROTAGONIST')),
      isSemantics(label: 'Part 1: The Protagonist', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('shows a loading panel, then an error that Try again clears', (
    tester,
  ) async {
    final bundle = _SlowThenFails(_catalog([1, 1]));
    await pump(tester, bundle: bundle, settle: false);
    expect(find.byKey(LedgerPanel.skeletonKey), findsOneWidget);

    bundle.release.complete();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.storiesLoadError), findsOneWidget);

    await tester.tap(find.text(AppStrings.tryAgain));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.storiesLoadError), findsNothing);
    expect(find.text('Tale 1'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    for (final location in ['/home', '/stories']) {
      testWidgets('$location fits 320 px with double-size text and shows '
          'titles in full, ${brightness.name}', (tester) async {
        await pump(
          tester,
          location: location,
          // Story 4 is "Who Do You Say I Am?", the longest title.
          finished: {0: 2, 1: 2, 2: 2},
          size: const Size(320, 6000),
          textScale: 2,
          theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
        );

        final title = tester.renderObject<RenderParagraph>(
          find.text('Who Do You Say I Am?'),
        );
        expect(title.didExceedMaxLines, isFalse);
        if (location == '/stories') expect(tester.takeException(), isNull);
        // At least as wide as its longest word, so none is split.
        expect(
          title.size.width,
          greaterThanOrEqualTo(title.getMinIntrinsicWidth(double.infinity)),
        );
      });
    }
  }
}
