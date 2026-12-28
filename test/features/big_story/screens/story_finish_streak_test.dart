import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<InMemoryLocalStore> pumpReader(
    WidgetTester tester, {
    String start = '/story/1',
    DateTime Function()? clock,
  }) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = InMemoryLocalStore();
    final router = GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
        GoRoute(path: '/quiz/:id', builder: (_, _) => const QuizScreen()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...bundledContentOverrides,
          localStoreServiceProvider.overrideWithValue(store),
          streakClockProvider.overrideWithValue(
            clock ?? () => DateTime(2026, 11, 15, 12),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> finishStory(WidgetTester tester) async {
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -10000),
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take the quiz'));
    await tester.pumpAndSettle();
  }

  testWidgets('a fresh guest who has not finished has no streak', (
    tester,
  ) async {
    final store = await pumpReader(tester);
    expect(store.stats.streakCount, 0);
    expect(store.stats.lastReadDate, isNull);
  });

  testWidgets('finishing the story records day 1 and persists it', (
    tester,
  ) async {
    final store = await pumpReader(tester);
    await finishStory(tester);
    expect(store.stats.streakCount, 1);
    expect(store.stats.lastReadDate, '2026-11-15');
  });

  testWidgets('a same-day second story finish does not add another day', (
    tester,
  ) async {
    final store = await pumpReader(tester);
    await finishStory(tester);
    final router = GoRouter.of(tester.element(find.byType(QuizScreen)));
    router.go('/story/1');
    await tester.pumpAndSettle();
    await finishStory(tester);
    expect(store.stats.streakCount, 1);
  });

  testWidgets('opening the quiz alone does not record a streak', (
    tester,
  ) async {
    final store = await pumpReader(tester, start: '/quiz/1');
    expect(store.stats.streakCount, 0);
  });

  testWidgets('finishing the story logs it in the reading history', (
    tester,
  ) async {
    final store = await pumpReader(tester);
    await finishStory(tester);
    final entry = store.ledger.single;
    expect(entry.kind, LedgerEntryKind.storyCompleted);
    expect(entry.title, 'The Arrival');
    expect(entry.date, '2026-11-15');
    expect(entry.xp, 0);
  });
}
