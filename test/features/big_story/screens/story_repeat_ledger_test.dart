import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/widgets/ledger/ledger_row.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

/// KIN-180: the QA run that filled Home's ledger with repeated story rows.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('quiz retakes and closing the quiz add no second story row, so '
      'Home keeps the quiz rows (KIN-180)', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = InMemoryLocalStore(
      settings: const UserSettings(onboardingComplete: true),
    );
    // Each read is a minute later, so rows have a clear order.
    var now = DateTime(2026, 12, 21, 19);
    final router = GoRouter(
      initialLocation: '/home',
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
        overrides: [
          ...bundledContentOverrides,
          localStoreServiceProvider.overrideWithValue(store),
          isGuestUserProvider.overrideWithValue(false),
          showHomeGuestNudgeProvider.overrideWithValue(false),
          streakClockProvider.overrideWithValue(
            () => now = now.add(const Duration(minutes: 1)),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> continueToQuiz() async {
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -10000),
      );
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tap(find.text('Take the quiz'));
    }

    Future<void> takeQuiz(String first, String second) async {
      await tap(find.text(first));
      await tap(find.text('Next question'));
      await tap(find.text(second));
      await tap(find.text('Finish quiz'));
      await tap(find.text('Return Home'));
    }

    // First finish (1 of 2), then two retakes with both answers right.
    await tap(find.text('Start'));
    await continueToQuiz();
    await takeQuiz('The Spirit, like a dove', 'Asked for proof');
    for (var retake = 0; retake < 2; retake++) {
      // Home has moved on to story 2, so story 1 is reopened by its address.
      unawaited(router.push('/story/1'));
      await tester.pumpAndSettle();
      await continueToQuiz();
      await takeQuiz(
        'The Spirit, like a dove',
        'Left their nets and followed him',
      );
    }
    // Open the quiz and close it before answering, more than once, then
    // go back to Home.
    unawaited(router.push('/story/1'));
    await tester.pumpAndSettle();
    for (var open = 0; open < 3; open++) {
      await continueToQuiz();
      await tap(find.byTooltip('Close'));
    }
    router.go('/home');
    await tester.pumpAndSettle();

    final newestThree = find.descendant(
      of: find.byKey(HomeScreen.ledgerPanelKey),
      matching: find.byType(LedgerRow),
    );
    final texts = [
      for (var i = 0; i < 3; i++)
        tester
            .widgetList<Text>(
              find.descendant(
                of: newestThree.at(i),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
            .join(' | '),
    ];
    expect(texts[0], allOf(contains('Quiz 2 of 2'), contains('+0 XP')));
    expect(texts[1], allOf(contains('Quiz 2 of 2'), contains('+25 XP')));
    expect(texts[2], allOf(contains('Quiz 1 of 2'), contains('+50 XP')));

    expect(
      store.ledger.where((e) => e.kind == LedgerEntryKind.storyCompleted),
      hasLength(1),
    );
    expect(store.stats.totalXp, 75);
  });
}
