import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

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

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'the Big Story row shows The Arrival as Story 1 of 1 and Start opens it',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(
            path: '/story/:id',
            builder: (_, state) => Text('opened ${state.uri.path}'),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bundledStoryOverride,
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
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('The Arrival'), findsOneWidget);
      expect(find.text('Story 1 of 1 · 5 min'), findsOneWidget);
      expect(find.textContaining('Story 12'), findsNothing);
      expect(find.textContaining('of 50'), findsNothing);
      // The empty progress bar went with the gradient hero (KIN-173).
      expect(find.byType(LinearProgressIndicator), findsNothing);

      expect(find.text('Continue'), findsNothing);
      await tester.ensureVisible(find.text('Start'));
      await tester.tap(find.text('Start'));
      await tester.pumpAndSettle();

      expect(find.text('opened /story/1'), findsOneWidget);
    },
  );
}
