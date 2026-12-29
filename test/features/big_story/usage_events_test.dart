import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/app.dart';
import 'package:kindling/core/router/app_router.dart';
import 'package:kindling/core/services/analytics_service.dart';
import 'package:kindling/core/services/auth_service.dart';
import 'package:kindling/core/services/firebase_ready.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/settings_provider.dart';

import '../../support/file_asset_bundle.dart';
import '../../support/fake_analytics_backend.dart';
import '../../support/fake_auth_backend.dart';
import '../../support/in_memory_local_store.dart';

const _onboarded = UserSettings(
  onboardingComplete: true,
  privacyNoticeSeen: true,
);

/// Fails the score write, then the XP write, while the matching flag is set.
class _FailingStore extends InMemoryLocalStore {
  _FailingStore() : super(settings: _onboarded);

  bool failScore = false;
  bool failXp = false;

  @override
  Future<void> writeQuizResults(QuizResultRecord results) async {
    if (failScore) throw StateError('disk full');
    await super.writeQuizResults(results);
  }

  @override
  Future<void> writeStats(UserStats value) async {
    if (failXp && value.totalXp > 0) throw StateError('disk full');
    await super.writeStats(value);
  }
}

late FakeAnalyticsBackend _analytics;

/// This feature's events. Finishing a reading also counts streak events.
List<(String, Map<String, Object>)> get _events =>
    _analytics.events.where((event) => event.$1.startsWith('story_')).toList();

const _started = (
  'story_started',
  {'story_id': 1, 'story_title': 'The Arrival'},
);

(String, Map<String, Object>) _completed(int score) =>
    ('story_completed', {'story_id': 1, 'quiz_score': score});

void _expectEvents(List<(String, Map<String, Object>)> expected) {
  expect(_events.map((event) => event.$1), expected.map((event) => event.$1));
  for (var i = 0; i < expected.length; i++) {
    expect(_events[i].$2, expected[i].$2);
  }
}

/// The whole app on the counted site.
Future<ProviderContainer> _pump(
  WidgetTester tester, {
  String location = '/home',
  InMemoryLocalStore? store,
  Object? analyticsError,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  // The default test font is far wider than the app's; layout is not under
  // test.
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('overflowed')) return;
    originalOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = originalOnError);

  tester.platformDispatcher.defaultRouteNameTestValue = location;
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

  _analytics = FakeAnalyticsBackend(error: analyticsError);
  final container = ProviderContainer(
    overrides: [
      ...bundledContentOverrides,
      siteHostProvider.overrideWithValue('kaiomen.informedcrew.com'),
      localStoreServiceProvider.overrideWithValue(
        store ?? InMemoryLocalStore(settings: _onboarded),
      ),
      firebaseReadyProvider.overrideWithValue(Future.value()),
      analyticsBackendProvider.overrideWithValue(_analytics),
      authBackendProvider.overrideWithValue(FakeAuthBackend()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const App()),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openFromHome(WidgetTester tester, [String button = 'Start']) =>
    _tap(tester, find.widgetWithText(FilledButton, button));

Future<void> _continueToQuiz(WidgetTester tester) async {
  await tester.drag(
    find.byType(SingleChildScrollView).last,
    const Offset(0, -10000),
  );
  await tester.pumpAndSettle();
  await tester.pumpAndSettle();
  await _tap(tester, find.text('Take the quiz'));
  expect(find.byType(QuizScreen), findsOneWidget);
}

Future<void> _answerBoth(
  WidgetTester tester,
  String first,
  String second,
) async {
  await _tap(tester, find.text(first));
  await _tap(tester, find.text('Next question'));
  await _tap(tester, find.text(second));
}

Future<void> _takeQuiz(WidgetTester tester, String first, String second) async {
  await _answerBoth(tester, first, second);
  await _tap(tester, find.text('Finish quiz'));
  expect(find.byType(CompletionScreen), findsOneWidget);
}

void main() {
  group('story_started', () {
    testWidgets('once on opening, not on a theme change, a rebuild or coming '
        'back from the quiz', (tester) async {
      final app = await _pump(tester);
      expect(_events, isEmpty);

      await _openFromHome(tester);
      _expectEvents([_started]);

      app.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(500, 1400);
      await tester.pumpAndSettle();
      app.read(routerProvider).refresh();
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await _continueToQuiz(tester);
        await _tap(tester, find.byTooltip('Close'));
        expect(find.byType(StoryReaderScreen), findsOneWidget);
      }

      _expectEvents([_started]);
    });

    testWidgets('again each time the story is opened again', (tester) async {
      await _pump(tester);
      await _openFromHome(tester);
      await _tap(tester, find.byTooltip('Back'));
      await _openFromHome(tester);

      _expectEvents([_started, _started]);
    });

    testWidgets('opened by its address counts once', (tester) async {
      await _pump(tester, location: '/story/1');

      _expectEvents([_started]);
    });

    testWidgets('a story rebuilt underneath the quiz is not an opening', (
      tester,
    ) async {
      final app = await _pump(tester);
      final GoRouter router = app.read(routerProvider);
      await _openFromHome(tester);
      await _continueToQuiz(tester);
      // What a browser does when it restores a history entry.
      final onQuiz = router.routerDelegate.currentConfiguration;
      router.go('/home');
      await tester.pumpAndSettle();
      router.restore(onQuiz);
      await tester.pumpAndSettle();
      expect(find.byType(QuizScreen), findsOneWidget);
      await _tap(tester, find.byTooltip('Close'));
      expect(find.byType(StoryReaderScreen), findsOneWidget);

      _expectEvents([_started]);
    });

    testWidgets('a story that does not exist is not counted', (tester) async {
      await _pump(tester, location: '/story/7');

      expect(_events, isEmpty);
    });
  });

  group('story_completed', () {
    testWidgets('once per finish, a retake with its own score', (tester) async {
      final app = await _pump(tester);
      await _openFromHome(tester);
      await _continueToQuiz(tester);
      await _takeQuiz(
        tester,
        'The Spirit, like a dove',
        'Left their nets and followed him',
      );
      _expectEvents([_started, _completed(2)]);

      // A worse retake sends its own score, not the best one.
      await _tap(tester, find.text('Return Home'));
      // Home has moved on to story 2, so story 1 is reopened by its address.
      unawaited(app.read(routerProvider).push('/story/1'));
      await tester.pumpAndSettle();
      await _continueToQuiz(tester);
      await _takeQuiz(tester, 'Fire', 'Asked for proof');

      _expectEvents([_started, _completed(2), _started, _completed(0)]);
    });

    testWidgets('a double tap on Finish quiz counts once', (tester) async {
      await _pump(tester, location: '/quiz/1');
      await _answerBoth(tester, 'The Spirit, like a dove', 'Asked for proof');
      await tester.tap(find.text('Finish quiz'));
      await tester.tap(find.text('Finish quiz'));
      await tester.pumpAndSettle();

      _expectEvents([_completed(1)]);
    });

    testWidgets('the quiz of a story that does not exist is not counted', (
      tester,
    ) async {
      await _pump(tester, location: '/quiz/7');
      // There is no quiz to take.
      expect(find.byType(QuizScreen), findsNothing);

      _expectEvents([]);
    });

    testWidgets('closing the quiz counts no finish', (tester) async {
      await _pump(tester);
      await _openFromHome(tester);
      await _continueToQuiz(tester);
      await _answerBoth(
        tester,
        'The Spirit, like a dove',
        'Left their nets and followed him',
      );
      await _tap(tester, find.byTooltip('Close'));

      _expectEvents([_started]);
    });

    testWidgets('the completion page opened by its address, and Back from it, '
        'count nothing', (tester) async {
      await _pump(
        tester,
        location: '/completion/1',
        store: InMemoryLocalStore(
          settings: _onboarded,
          bigStoryProgress: const BigStoryProgress(completedStories: [0]),
        ),
      );
      expect(find.byType(CompletionScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(_events, isEmpty);
    });

    testWidgets('going back to the completion page counts nothing more', (
      tester,
    ) async {
      final app = await _pump(tester, location: '/quiz/1');
      await _takeQuiz(
        tester,
        'The Spirit, like a dove',
        'Left their nets and followed him',
      );
      final router = app.read(routerProvider);
      final finished = router.routerDelegate.currentConfiguration;
      router.go('/home');
      await tester.pumpAndSettle();
      router.restore(finished);
      await tester.pumpAndSettle();
      expect(find.byType(CompletionScreen), findsOneWidget);

      _expectEvents([_completed(2)]);
    });

    for (final failing in ['score', 'XP']) {
      testWidgets('nothing when the $failing save fails, once when a retry '
          'works', (tester) async {
        final store = _FailingStore()
          ..failScore = failing == 'score'
          ..failXp = failing == 'XP';
        await _pump(tester, location: '/quiz/1', store: store);
        await _answerBoth(
          tester,
          'The Spirit, like a dove',
          'Left their nets and followed him',
        );
        await _tap(tester, find.text('Finish quiz'));
        expect(find.byType(QuizScreen), findsOneWidget);
        expect(_events, isEmpty);

        store
          ..failScore = false
          ..failXp = false;
        await _tap(tester, find.text('Finish quiz'));

        expect(find.byType(CompletionScreen), findsOneWidget);
        _expectEvents([_completed(2)]);
      });
    }
  });

  testWidgets('a throwing analytics backend changes nothing on screen', (
    tester,
  ) async {
    await _pump(tester, analyticsError: StateError('blocked'));
    await _openFromHome(tester);
    await _continueToQuiz(tester);
    await _takeQuiz(
      tester,
      'The Spirit, like a dove',
      'Left their nets and followed him',
    );

    expect(tester.takeException(), isNull);
    expect(_events, hasLength(2));
  });
}
