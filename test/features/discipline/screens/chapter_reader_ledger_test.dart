import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/theme/kindling_colors.dart';
import 'package:kindling/core/widgets/ledger/hairline_progress.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/core/widgets/ledger/now_box.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/shared/widgets/reader_chrome.dart';

import '../../../support/in_memory_local_store.dart';

const _genesis1 = BibleChapter(
  bookSlug: 'genesis',
  bookName: 'Genesis',
  number: 1,
  verses: [
    BibleVerse(number: 1, text: 'In the beginning, God created the heavens.'),
    BibleVerse(number: 2, text: 'The earth was formless and empty.'),
    BibleVerse(number: 3, text: 'God said, “Let there be light.”'),
  ],
);

class _FakeBibleContentService implements BibleContentService {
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
    BibleBookSummary(
      slug: 'exodus',
      name: 'Exodus',
      testament: 'old',
      chapterCount: 1139,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    if (bookSlug == 'genesis' && chapter == 1) return _genesis1;
    throw BibleContentNotFoundException(bookSlug, chapter);
  }
}

Future<void> _pump(WidgetTester tester, ThemeData theme) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bibleContentServiceProvider.overrideWithValue(
          _FakeBibleContentService(),
        ),
        localStoreServiceProvider.overrideWithValue(InMemoryLocalStore()),
      ],
      child: MaterialApp.router(
        theme: theme,
        routerConfig: GoRouter(
          initialLocation: '/chapter/genesis/1',
          routes: [
            GoRoute(
              path: '/chapter/:book/:chapter',
              builder: (context, state) => const ChapterReaderScreen(),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final (name, theme) in [
    ('light', () => AppTheme.light),
    ('dark', () => AppTheme.dark),
  ]) {
    testWidgets('$name: Ledger header, meta line and hairline footer '
        '(KIN-171)', (tester) async {
      await _pump(tester, theme());
      final colors = KindlingColors.of(
        tester.element(find.byType(ReaderHeader)),
      );

      // Header: back, mono kicker, Lora title, WEB chip, 1px rule.
      expect(find.byTooltip(AppStrings.backTooltip), findsOneWidget);
      expect(find.text('THE DISCIPLINE'), findsOneWidget);
      final title = tester.widget<Text>(find.text('Genesis 1'));
      expect(title.style?.fontFamily, contains('Lora'));
      expect(find.widgetWithText(LabelChip, AppStrings.webChip), findsOne);
      final rule = tester.widget<DecoratedBox>(
        find.byKey(ReaderHeader.ruleKey),
      );
      final border = (rule.decoration as BoxDecoration).border! as Border;
      expect(border.bottom.width, 1);
      expect(border.bottom.color, colors.rule);

      // Meta line: verse count, reading time, canonical position.
      expect(
        find.text('3 VERSES · ~1 MIN · CHAPTER 1 OF 1,189'),
        findsOneWidget,
      );

      // No NOW box on Discipline chapters until there is content.
      expect(find.byType(NowBox), findsNothing);

      // Footer: kicker, mono verse label, hairline, no old bars.
      expect(find.text(AppStrings.chapterProgress), findsOneWidget);
      expect(find.text('verse 3 of 3 · 100%'), findsOneWidget);
      expect(find.byType(HairlineProgress), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // Mark as Read stays inline after the last verse (KIN-178), full width.
      final button = tester.getRect(find.byType(ReaderPrimaryButton));
      final list = tester.getRect(find.byType(ListView));
      expect(button.width, closeTo(list.width - 48, 0.5));
      expect(
        tester.getRect(find.bySemanticsLabel(RegExp(r'^3 God said'))).bottom,
        lessThanOrEqualTo(button.top),
      );
    });
  }

  testWidgets('verse numbers are read with their verse', (tester) async {
    await _pump(tester, AppTheme.light);

    expect(
      find.bySemanticsLabel('1 In the beginning, God created the heavens.'),
      findsOneWidget,
    );
  });
}
