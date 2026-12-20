import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../../support/in_memory_local_store.dart';

const _genesisOpening =
    'In the beginning, God created the heavens and the earth.';

class _GenesisBible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 3;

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
        verses: [BibleVerse(number: 1, text: _genesisOpening)],
      );
    }
    throw BibleContentNotFoundException(bookSlug, chapter);
  }
}

Future<void> _pumpHome(WidgetTester tester, {required int chapter}) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bibleContentServiceProvider.overrideWithValue(_GenesisBible()),
        localStoreServiceProvider.overrideWithValue(
          InMemoryLocalStore(
            settings: const UserSettings(onboardingComplete: true),
            currentBook: 'Genesis',
            currentChapter: chapter,
          ),
        ),
        isGuestUserProvider.overrideWithValue(false),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('the Discipline row shows its chapter\'s reading minutes', (
    tester,
  ) async {
    await _pumpHome(tester, chapter: 1);

    expect(find.text('Genesis 1'), findsOneWidget);
    expect(find.text('1 min'), findsOneWidget);
    // The Ledger row drops the verse teaser (KIN-173).
    expect(find.text(_genesisOpening), findsNothing);
    expect(find.text('6 min'), findsNothing);
  });

  testWidgets('no minutes when the chapter cannot be opened', (tester) async {
    await _pumpHome(tester, chapter: 2);

    expect(find.text('Genesis 2'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d+ min$')), findsNothing);
  });
}
