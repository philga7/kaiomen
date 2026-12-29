import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/services/story_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/providers/big_story_provider.dart';
import 'package:kindling/features/big_story/providers/story_provider.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../support/file_asset_bundle.dart';
import '../../support/in_memory_local_store.dart';

const _indexPath = StoryService.indexAssetPath;

/// A story title, as written or in an uppercased kicker.
final _anyTale = RegExp('tale', caseSensitive: false);

/// A catalog of [count] live stories, each a copy of story 1 titled "Tale N".
FileAssetBundle _catalogOf(int count) {
  final story =
      jsonDecode(File(StoryService.storyAssetPath(1)).readAsStringSync())
          as Map<String, dynamic>;
  return FileAssetBundle(
    replace: {
      _indexPath: jsonEncode({
        'stories': [
          for (var id = 1; id <= count; id++)
            {
              'id': id,
              'title': 'Tale $id',
              'part': 1,
              'passages': story['passages'],
              'minutes': id + 2,
            },
        ],
      }),
      for (var id = 1; id <= count; id++)
        StoryService.storyAssetPath(id): jsonEncode({
          ...story,
          'id': id,
          'title': 'Tale $id',
        }),
    },
  );
}

/// Holds the story list back until [release] completes.
class _SlowCatalog extends FileAssetBundle {
  _SlowCatalog(FileAssetBundle source) : super(replace: source.replace);

  final release = Completer<void>();

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == _indexPath) await release.future;
    return super.loadString(key, cache: cache);
  }
}

/// Fails to load the story list the first time.
class _FailsOnce extends FileAssetBundle {
  _FailsOnce(FileAssetBundle source) : super(replace: source.replace);

  bool _failed = false;

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key == _indexPath && !_failed) {
      _failed = true;
      throw StateError('offline');
    }
    return super.loadString(key, cache: cache);
  }
}

/// Holds saved progress back until [release] completes.
class _SlowProgress extends BigStoryNotifier {
  _SlowProgress(this.release);

  final Completer<void> release;

  @override
  Future<BigStoryProgress> build() async {
    await release.future;
    return ref.watch(localStoreServiceProvider).readBigStoryProgress();
  }
}

class _FailProgressWrite extends InMemoryLocalStore {
  _FailProgressWrite()
    : super(settings: const UserSettings(onboardingComplete: true));

  @override
  Future<void> writeBigStoryProgress(BigStoryProgress progress) =>
      Future.error(StateError('disk full'));
}

/// A store where the first [finished] stories are done.
InMemoryLocalStore _finished(int finished) => InMemoryLocalStore(
  settings: const UserSettings(onboardingComplete: true),
  bigStoryProgress: BigStoryProgress(
    currentStoryIndex: finished,
    completedStories: [for (var i = 0; i < finished; i++) i],
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<GoRouter> pump(
    WidgetTester tester,
    String location, {
    required InMemoryLocalStore store,
    required FileAssetBundle bundle,
    Completer<void>? progress,
    Size size = const Size(390, 6000),
    ThemeData? theme,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
        GoRoute(path: '/quiz/:id', builder: (_, _) => const QuizScreen()),
        GoRoute(
          path: '/completion/:id',
          builder: (_, _) => const CompletionScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          localStoreServiceProvider.overrideWithValue(store),
          isGuestUserProvider.overrideWithValue(false),
          storyServiceProvider.overrideWith(
            (ref) => StoryService(bundle: bundle),
          ),
          bibleContentServiceProvider.overrideWith(
            (ref) => BibleContentService(bundle: FileAssetBundle()),
          ),
          if (progress != null)
            bigStoryProvider.overrideWith(() => _SlowProgress(progress)),
        ],
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return router;
  }

  String path(GoRouter router) =>
      router.routerDelegate.currentConfiguration.uri.path;

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  group('Home', () {
    testWidgets('shows the first story of the live ones, and Start', (
      tester,
    ) async {
      final router = await pump(
        tester,
        '/home',
        store: _finished(0),
        bundle: _catalogOf(3),
      );

      expect(find.text('Story 1 of 3 · 3 min'), findsOneWidget);
      expect(find.text('Tale 1'), findsOneWidget);
      expect(find.text('Part 1: The Protagonist'), findsOneWidget);
      await tap(tester, 'Start');
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(find.text('Tale 1'), findsOneWidget);
      expect(path(router), '/home'); // pushed over Home
    });

    testWidgets('shows the current story and Continue', (tester) async {
      await pump(tester, '/home', store: _finished(2), bundle: _catalogOf(3));

      expect(find.text('Story 3 of 3 · 5 min'), findsOneWidget);
      expect(find.text('Tale 3'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('all finished: the caught-up line, and its button opens the '
        'last story', (tester) async {
      await pump(tester, '/home', store: _finished(3), bundle: _catalogOf(3));

      expect(find.text(AppStrings.caughtUp), findsOneWidget);
      expect(find.text('Tale 3'), findsOneWidget);
      await tap(tester, AppStrings.homeReadAgain);
      expect(find.byType(StoryReaderScreen), findsOneWidget);
      expect(find.text('Tale 3'), findsOneWidget);
    });

    testWidgets('a later release shows its new story by itself', (
      tester,
    ) async {
      final store = _finished(3);
      await pump(tester, '/home', store: store, bundle: _catalogOf(3));
      expect(find.text(AppStrings.caughtUp), findsOneWidget);

      await pump(tester, '/home', store: store, bundle: _catalogOf(5));

      expect(find.text(AppStrings.caughtUp), findsNothing);
      expect(find.text('Story 4 of 5 · 6 min'), findsOneWidget);
    });

    testWidgets('never counts above 50', (tester) async {
      await pump(tester, '/home', store: _finished(50), bundle: _catalogOf(51));

      expect(find.text('Story 50 of 50 · 52 min'), findsOneWidget);
      expect(find.text(AppStrings.caughtUp), findsOneWidget);
    });

    testWidgets('shows no story while the list and progress load', (
      tester,
    ) async {
      final bundle = _SlowCatalog(_catalogOf(3));
      final progress = Completer<void>();
      await pump(
        tester,
        '/home',
        store: _finished(2),
        bundle: bundle,
        progress: progress,
        settle: false,
      );

      expect(find.textContaining('Tale'), findsNothing);
      bundle.release.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Tale'), findsNothing);

      progress.complete();
      await tester.pumpAndSettle();
      expect(find.text('Tale 3'), findsOneWidget);
    });

    testWidgets('still works when the story list cannot load', (tester) async {
      await pump(
        tester,
        '/home',
        store: _finished(0),
        bundle: FileAssetBundle(replace: {_indexPath: null}),
      );

      expect(find.text(AppStrings.storyLoadError), findsOneWidget);
      expect(find.text('Start'), findsNothing);
      expect(find.text(AppStrings.homeRead), findsOneWidget);
      expect(find.byKey(HomeScreen.streakPanelKey), findsOneWidget);
    });

    testWidgets('Try again loads a story list that failed', (tester) async {
      await pump(
        tester,
        '/home',
        store: _finished(1),
        bundle: _FailsOnce(_catalogOf(3)),
      );
      expect(find.text(AppStrings.storyLoadError), findsOneWidget);

      await tap(tester, AppStrings.tryAgain);

      expect(find.text(AppStrings.storyLoadError), findsNothing);
      expect(find.text('Tale 2'), findsOneWidget);
      expect(find.text(AppStrings.continueLabel), findsOneWidget);
    });
  });

  group('completion', () {
    testWidgets('Next story opens the next one', (tester) async {
      final router = await pump(
        tester,
        '/completion/1',
        store: _finished(1),
        bundle: _catalogOf(3),
      );

      expect(find.text(AppStrings.caughtUp), findsNothing);
      expect(find.text(AppStrings.returnHome), findsOneWidget);
      await tap(tester, AppStrings.nextStory);

      expect(path(router), '/story/2');
      expect(find.text('Tale 2'), findsOneWidget);
    });

    testWidgets('after the last live story: the caught-up line', (
      tester,
    ) async {
      await pump(
        tester,
        '/completion/3',
        store: _finished(3),
        bundle: _catalogOf(3),
      );

      expect(find.text(AppStrings.caughtUp), findsOneWidget);
      expect(find.text(AppStrings.nextStory), findsNothing);
      expect(find.text(AppStrings.returnHome), findsOneWidget);
    });

    testWidgets('finishing the quiz still lands here when progress cannot be '
        'saved, with no next story', (tester) async {
      final router = await pump(
        tester,
        '/quiz/1',
        store: _FailProgressWrite(),
        bundle: _catalogOf(3),
      );
      await tap(tester, 'The Spirit, like a dove');
      await tap(tester, 'Next question');
      await tap(tester, 'Left their nets and followed him');
      await tap(tester, 'Finish quiz');

      expect(path(router), '/completion/1');
      expect(find.text('Story Complete!'), findsOneWidget);
      expect(find.text(AppStrings.nextStory), findsNothing);
      expect(find.text(AppStrings.caughtUp), findsNothing);
    });
  });

  // Of three live stories, one is finished: 1 finished, 2 current, 3 locked.
  group('addresses', () {
    for (final page in ['story', 'quiz', 'completion']) {
      for (final id in ['3', '4', '999', '01', 'abc', '0']) {
        testWidgets('/$page/$id is locked or unknown: Home', (tester) async {
          final store = _finished(1);
          final router = await pump(
            tester,
            '/$page/$id',
            store: store,
            bundle: _catalogOf(3),
          );

          expect(path(router), '/home');
          expect(store.readStats().totalXp, 0);
          expect(store.readQuizResults().byStory, isEmpty);
          expect(store.ledger, isEmpty);
        });
      }
    }

    for (final location in [
      '/story/1',
      '/story/2',
      '/quiz/1',
      '/quiz/2',
      '/completion/1',
    ]) {
      testWidgets('$location opens', (tester) async {
        final router = await pump(
          tester,
          location,
          store: _finished(1),
          bundle: _catalogOf(3),
        );

        expect(path(router), location);
        expect(find.textContaining(_anyTale), findsWidgets);
      });
    }

    testWidgets('the current story has no completion page until its quiz is '
        'done', (tester) async {
      final router = await pump(
        tester,
        '/completion/2',
        store: _finished(1),
        bundle: _catalogOf(3),
      );

      expect(path(router), '/home');
    });

    testWidgets('a locked story paid before has no completion page', (
      tester,
    ) async {
      final store = _finished(0)
        ..quizResults = const QuizResultRecord(
          byStory: {
            '2': StoryQuizResult(
              correctCount: 2,
              questionCount: 2,
              xpAwarded: 75,
            ),
          },
        );
      final router = await pump(
        tester,
        '/completion/2',
        store: store,
        bundle: _catalogOf(3),
      );

      expect(path(router), '/home');
    });

    for (final page in ['story', 'quiz', 'completion']) {
      testWidgets('/$page/2 waits for the list and progress before deciding', (
        tester,
      ) async {
        final bundle = _SlowCatalog(_catalogOf(3));
        final progress = Completer<void>();
        final router = await pump(
          tester,
          '/$page/2',
          store: _finished(2),
          bundle: bundle,
          progress: progress,
          settle: false,
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        bundle.release.complete();
        await tester.pump();
        await tester.pump();
        expect(path(router), '/$page/2');

        progress.complete();
        await tester.pumpAndSettle();
        expect(path(router), '/$page/2');
        expect(find.textContaining(_anyTale), findsWidgets);
      });
    }

    testWidgets('a locked link leaves no browser history entry', (
      tester,
    ) async {
      // Otherwise Back returns to the locked address, which sends them Home
      // again, for good.
      final reported = <Map<Object?, Object?>>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.navigation, (
        call,
      ) async {
        if (call.method == 'routeInformationUpdated') {
          reported.add(call.arguments as Map<Object?, Object?>);
        }
        return null;
      });
      addTearDown(
        () =>
            messenger.setMockMethodCallHandler(SystemChannels.navigation, null),
      );

      await pump(
        tester,
        '/story/3',
        store: _finished(0),
        bundle: _catalogOf(3),
      );

      expect(reported.last['uri'], '/home');
      expect(reported.last['replace'], isTrue);
    });

    testWidgets('a story list that cannot load says so', (tester) async {
      await pump(
        tester,
        '/quiz/1',
        store: _finished(0),
        bundle: FileAssetBundle(replace: {_indexPath: null}),
      );

      expect(find.text(AppStrings.storyLoadError), findsOneWidget);
    });
  });

  for (final brightness in Brightness.values) {
    for (final location in ['/home', '/completion/2', '/completion/3']) {
      testWidgets('$location fits 320 px, ${brightness.name}', (tester) async {
        await pump(
          tester,
          location,
          store: _finished(3),
          bundle: _catalogOf(3),
          size: const Size(320, 640),
          theme: brightness == Brightness.dark ? AppTheme.dark : AppTheme.light,
        );

        expect(tester.takeException(), isNull);
      });
    }
  }
}
