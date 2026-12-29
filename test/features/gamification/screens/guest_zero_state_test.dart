import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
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
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    if (bookSlug == 'genesis' && chapter == 1) {
      return const BibleChapter(
        bookSlug: 'genesis',
        bookName: 'Genesis',
        number: 1,
        verses: [
          BibleVerse(
            number: 1,
            text: 'In the beginning, God created the heavens and the earth.',
          ),
        ],
      );
    }
    throw BibleContentNotFoundException(bookSlug, chapter);
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  UserStats stats = const UserStats(),
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bundledStoryOverride,
        bibleContentServiceProvider.overrideWithValue(_GenesisBible()),
        localStoreServiceProvider.overrideWithValue(
          InMemoryLocalStore(
            settings: const UserSettings(onboardingComplete: true),
            stats: stats,
            currentBook: 'Genesis',
            currentChapter: 1,
          ),
        ),
        streakClockProvider.overrideWithValue(() => DateTime(2026, 10, 31)),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('an empty guest sees a zero state on Home and Profile', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, const HomeScreen());

    expect(find.text('SEEKER'), findsOneWidget);
    expect(find.text('0 XP · Seeker'), findsOneWidget);
    expect(find.text('500 to Sojourner'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('days in a row'), findsOneWidget);
    expect(find.textContaining('best'), findsNothing);
    expect(find.textContaining('Lvl'), findsNothing);
    expect(find.textContaining('Story 1 of $liveStoryCount ·'), findsOneWidget);
    expect(
      find.text('Your reading history starts with your first chapter.'),
      findsOneWidget,
    );

    await _pump(tester, const ProfileScreen());

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Seeker'), findsWidgets);
    expect(find.text('0 XP'), findsOneWidget);
    expect(find.text('500 XP to Sojourner'), findsOneWidget);
    expect(find.text('0 Days'), findsOneWidget);
    expect(find.text('Active'), findsNothing);
    expect(find.textContaining('Lvl'), findsNothing);
    expect(find.text('Milestones'), findsNothing);
    expect(find.text('First Spark'), findsNothing);
    expect(find.text('Alex S.'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Read day')), findsNothing);
    semantics.dispose();
  });

  testWidgets('Home and Profile show seeded XP and streak', (tester) async {
    final semantics = tester.ensureSemantics();
    const stats = UserStats(totalXp: 120, streakCount: 3);

    await _pump(tester, const HomeScreen(), stats: stats);

    expect(find.text('SEEKER'), findsOneWidget);
    expect(find.text('120 XP · Seeker'), findsOneWidget);
    expect(find.text('380 to Sojourner'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('days in a row'), findsOneWidget);
    expect(find.textContaining('Lvl'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Read day')), findsNothing);

    await _pump(tester, const ProfileScreen(), stats: stats);

    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Seeker'), findsWidgets);
    expect(find.text('120 XP'), findsOneWidget);
    expect(find.text('380 XP to Sojourner'), findsOneWidget);
    expect(find.text('3 Days'), findsOneWidget);
    expect(find.textContaining('Lvl'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Read day')), findsNothing);
    semantics.dispose();
  });

  testWidgets('a one-day streak reads as one day', (tester) async {
    final semantics = tester.ensureSemantics();
    const stats = UserStats(streakCount: 1, totalXp: 0);

    await _pump(tester, const HomeScreen(), stats: stats);
    expect(find.text('day in a row'), findsOneWidget);
    expect(find.text('days in a row'), findsNothing);

    await _pump(tester, const ProfileScreen(), stats: stats);
    expect(find.text('1 Day'), findsOneWidget);
    expect(find.text('1 Days'), findsNothing);
    semantics.dispose();
  });

  testWidgets('the activity grid fills only a stored reading date', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      const ProfileScreen(),
      stats: const UserStats(lastReadDate: '2026-10-15', streakCount: 1),
    );

    expect(find.bySemanticsLabel('Read day 15'), findsOneWidget);
    expect(find.bySemanticsLabel('Read day 14'), findsNothing);
    expect(find.bySemanticsLabel('Read day 31'), findsNothing);
    semantics.dispose();
  });
}
