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

class _FakeBibleContentService implements BibleContentService {
  @override
  Future<List<BibleBook>> loadBooks() async => [
    BibleBook(
      slug: 'mark',
      name: 'Mark',
      testament: 'new',
      chapters: [
        for (var number = 1; number <= 16; number++)
          BibleChapter(
            bookSlug: 'mark',
            bookName: 'Mark',
            number: number,
            verses: const [],
          ),
      ],
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async =>
      BibleChapter(
        bookSlug: bookSlug,
        bookName: 'Mark',
        number: chapter,
        verses: const [BibleVerse(number: 1, text: 'Verse')],
      );
}

Future<List<String>> _pumpHomeAtWidth(
  WidgetTester tester, {
  required double width,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final overflows = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final message = details.exceptionAsString();
    if (message.contains('overflowed')) {
      overflows.add(message);
      return;
    }
    previous?.call(details);
  };

  try {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bibleContentServiceProvider.overrideWithValue(
            _FakeBibleContentService(),
          ),
          localStoreServiceProvider.overrideWithValue(
            InMemoryLocalStore(
              settings: const UserSettings(onboardingComplete: true),
            ),
          ),
          // Hide guest nudge so banner copy length is not under test here.
          isGuestUserProvider.overrideWithValue(false),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  } finally {
    FlutterError.onError = previous;
  }

  return overflows;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('Home has no RenderFlex overflow at ${width}px', (
      tester,
    ) async {
      final overflows = await _pumpHomeAtWidth(tester, width: width);

      expect(
        overflows,
        isEmpty,
        reason: 'overflow(s) at ${width}px:\n${overflows.join('\n---\n')}',
      );
      expect(find.text('The Discipline'), findsOneWidget);
    });
  }
}
