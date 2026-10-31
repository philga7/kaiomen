import 'dart:async';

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

import '../../../support/in_memory_local_store.dart';

class _HangingBible implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 0;

  @override
  Future<List<BibleBookSummary>> loadBooks() =>
      Completer<List<BibleBookSummary>>().future;

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) =>
      Completer<BibleChapter>().future;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'Begin Reading opens Genesis 1 on the first tap before the index loads',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(
            path: '/chapter/:book/:chapter',
            builder: (_, state) => Text('opened ${state.uri.path}'),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bibleContentServiceProvider.overrideWithValue(_HangingBible()),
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
      await tester.pump();

      await tester.ensureVisible(find.text('Begin Reading'));
      await tester.tap(find.text('Begin Reading'));
      await tester.pumpAndSettle();

      expect(find.text('opened /chapter/genesis/1'), findsOneWidget);
    },
  );
}
