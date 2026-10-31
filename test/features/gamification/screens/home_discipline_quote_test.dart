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

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('the Discipline card quotes the first verse of its chapter', (
    tester,
  ) async {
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
              currentChapter: 1,
            ),
          ),
          isGuestUserProvider.overrideWithValue(false),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Genesis 1'), findsOneWidget);
    expect(find.text(_genesisOpening), findsOneWidget);
    expect(find.textContaining('Daughter, your faith'), findsNothing);
    expect(find.text('6 min'), findsOneWidget);
  });
}
