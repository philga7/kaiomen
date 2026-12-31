import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/models/big_story_progress.dart';
import 'package:kindling/features/big_story/models/quiz_result.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';
import '../../../support/themed_app.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('completion goes home and offers no 47-day streak', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(
      tester,
      router,
      quizResults: const QuizResultRecord(
        byStory: {
          '1': StoryQuizResult(
            correctCount: 2,
            questionCount: 2,
            xpAwarded: 75,
          ),
        },
      ),
    );

    expect(find.textContaining('47'), findsNothing);
    expect(find.textContaining('Story 2'), findsNothing);
    expect(find.text('Continue to Story 2'), findsNothing);
    expect(find.textContaining('The Arrival'), findsOneWidget);
    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('+25 bonus for perfect score'), findsOneWidget);
    expect(find.text('Return Home'), findsOneWidget);
    expect(find.text(AppStrings.nextStory), findsOneWidget);

    await tester.tap(find.text('Return Home'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.textContaining('opened /story/'), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('Return Home has an outline only with keyboard focus in dark: '
        '${dark ? 'dark' : 'light'}', (tester) async {
      useKeyboard();
      final router = _router();
      addTearDown(router.dispose);
      await _pump(tester, router, theme: dark ? AppTheme.dark : null);

      BorderSide side() {
        final material = tester.widget<Material>(
          find
              .ancestor(
                of: find.text(AppStrings.returnHome),
                matching: find.byType(Material),
              )
              .first,
        );
        return (material.shape! as RoundedRectangleBorder).side;
      }

      expect(side(), BorderSide.none);

      Focus.of(tester.element(find.text(AppStrings.returnHome))).requestFocus();
      await tester.pumpAndSettle();
      expect(
        side(),
        dark
            ? const BorderSide(color: AppColors.amberLight, width: 2)
            : BorderSide.none,
      );
    });
  }

  testWidgets('a hand-typed perfect flag shows no XP lines and pays nothing', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);
    final store = InMemoryLocalStore(
      settings: const UserSettings(onboardingComplete: true),
      bigStoryProgress: const BigStoryProgress(completedStories: [0]),
    );

    await _pump(tester, router, store: store);

    expect(find.text('Story Complete!'), findsOneWidget);
    expect(find.text('+50 XP'), findsNothing);
    expect(find.text('+25 bonus for perfect score'), findsNothing);
    expect(store.readStats().totalXp, 0);
  });

  testWidgets('a saved miss ignores a hand-typed perfect flag', (tester) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(
      tester,
      router,
      quizResults: const QuizResultRecord(
        byStory: {
          '1': StoryQuizResult(
            correctCount: 1,
            questionCount: 2,
            xpAwarded: 50,
          ),
        },
      ),
    );

    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('+25 bonus for perfect score'), findsNothing);
  });

  for (final c in [('worse retake', 2, 2, 75), ('tied retake', 1, 2, 50)]) {
    testWidgets('a ${c.$1} that paid 0 shows the already-earned line', (
      tester,
    ) async {
      final router = _router();
      addTearDown(router.dispose);

      await _pump(
        tester,
        router,
        quizResults: QuizResultRecord(
          byStory: {
            '1': StoryQuizResult(
              correctCount: c.$2,
              questionCount: c.$3,
              xpAwarded: c.$4,
              lastAward: 0,
            ),
          },
        ),
      );

      expect(
        find.text("Already earned. This retake didn't add XP."),
        findsOneWidget,
      );
      expect(find.text('+50 XP'), findsNothing);
      expect(find.text('+25 bonus for perfect score'), findsNothing);
    });
  }

  testWidgets('a first paying finish keeps the XP lines', (tester) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(
      tester,
      router,
      quizResults: const QuizResultRecord(
        byStory: {
          '1': StoryQuizResult(
            correctCount: 2,
            questionCount: 2,
            xpAwarded: 75,
            lastAward: 75,
          ),
        },
      ),
    );

    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('+25 bonus for perfect score'), findsOneWidget);
    expect(find.textContaining('Already earned'), findsNothing);
  });

  testWidgets('an upgrade-to-perfect retake shows only the 25 it credited', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(
      tester,
      router,
      quizResults: const QuizResultRecord(
        byStory: {
          '1': StoryQuizResult(
            correctCount: 2,
            questionCount: 2,
            xpAwarded: 75,
            lastAward: 25,
          ),
        },
      ),
    );

    expect(find.text('+25 XP'), findsOneWidget);
    expect(find.text('+50 XP'), findsNothing);
    expect(find.text('+25 bonus for perfect score'), findsNothing);
    expect(find.textContaining('Already earned'), findsNothing);
  });

  testWidgets('a first finish that paid 50 shows +50 XP', (tester) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(
      tester,
      router,
      quizResults: const QuizResultRecord(
        byStory: {
          '1': StoryQuizResult(
            correctCount: 1,
            questionCount: 2,
            xpAwarded: 50,
            lastAward: 50,
          ),
        },
      ),
    );

    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('+25 bonus for perfect score'), findsNothing);
  });

  testWidgets('a fresh guest sees a streak of 0 days', (tester) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(tester, router);

    expect(find.text('0 days'), findsOneWidget);
    expect(find.textContaining('47'), findsNothing);
    expect(find.textContaining('-day streak'), findsNothing);
  });

  testWidgets('a saved streak of 3 days is the streak on screen', (
    tester,
  ) async {
    final router = _router();
    addTearDown(router.dispose);

    await _pump(tester, router, stats: const UserStats(streakCount: 3));

    expect(find.text('3 days'), findsOneWidget);
    expect(find.text('0 days'), findsNothing);
    expect(find.textContaining('47'), findsNothing);
  });
}

GoRouter _router() {
  return GoRouter(
    initialLocation: '/completion/1?perfect=1',
    routes: [
      GoRoute(
        path: '/completion/:id',
        builder: (_, _) => const CompletionScreen(),
      ),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
      GoRoute(
        path: '/story/:id',
        builder: (_, state) => Text('opened ${state.uri.path}'),
      ),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  GoRouter router, {
  UserStats stats = const UserStats(),
  QuizResultRecord quizResults = const QuizResultRecord(),
  InMemoryLocalStore? store,
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...bundledContentOverrides,
        localStoreServiceProvider.overrideWithValue(
          store ??
              InMemoryLocalStore(
                settings: const UserSettings(onboardingComplete: true),
                stats: stats,
                quizResults: quizResults,
                bigStoryProgress: const BigStoryProgress(completedStories: [0]),
              ),
        ),
        streakClockProvider.overrideWithValue(() => DateTime(2026, 11, 4)),
      ],
      child: MaterialApp.router(
        theme: theme ?? AppTheme.light,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
