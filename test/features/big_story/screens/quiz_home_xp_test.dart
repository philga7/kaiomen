import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/screens/completion_screen.dart';
import 'package:kindling/features/big_story/screens/quiz_screen.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/providers/streak_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/gamification/screens/profile_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

import '../../../support/file_asset_bundle.dart';
import '../../../support/in_memory_local_store.dart';

class _GenesisBible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 1;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: 'genesis',
      name: 'Genesis',
      testament: 'old',
      chapterCount: 50,
    ),
    // For the story's reference on the completion page.
    BibleBookSummary(
      slug: 'mark',
      name: 'Mark',
      testament: 'new',
      chapterCount: 16,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    return const BibleChapter(
      bookSlug: 'genesis',
      bookName: 'Genesis',
      number: 1,
      verses: [BibleVerse(number: 1, text: 'In the beginning.')],
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Home and Profile show the XP from a finished quiz', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = InMemoryLocalStore(
      settings: const UserSettings(onboardingComplete: true),
      currentBook: 'Genesis',
      currentChapter: 1,
    );
    final router = GoRouter(
      initialLocation: '/quiz/1',
      routes: [
        GoRoute(path: '/quiz/:id', builder: (_, _) => const QuizScreen()),
        GoRoute(
          path: '/completion/:id',
          builder: (_, _) => const CompletionScreen(),
        ),
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bundledStoryOverride,
          bibleContentServiceProvider.overrideWithValue(_GenesisBible()),
          localStoreServiceProvider.overrideWithValue(store),
          streakClockProvider.overrideWithValue(() => DateTime(2026, 11, 14)),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('The Spirit, like a dove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('C').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish quiz'));
    await tester.pumpAndSettle();

    expect(find.text('+50 XP'), findsOneWidget);
    expect(find.text('+25 bonus for perfect score'), findsOneWidget);

    await tester.tap(find.text(AppStrings.returnHome));
    await tester.pumpAndSettle();

    expect(find.text('75 XP · Seeker'), findsOneWidget);
    expect(find.text('+75 XP'), findsOneWidget);
    // The finished quiz completed the story (KIN-127).
    expect(find.text(AppStrings.continueLabel), findsOneWidget);
    expect(find.text(AppStrings.startLabel), findsNothing);

    router.go('/profile');
    await tester.pumpAndSettle();

    expect(find.text('75 XP'), findsOneWidget);
    expect(store.readBigStoryProgress().completedStories, [0]);
  });
}
